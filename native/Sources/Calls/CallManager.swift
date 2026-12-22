import Foundation
import AVFoundation
import CallKit
import Intents
import AudioToolbox
import UserNotifications
import UIKit
import WebRTC
import Network

/// Звонки Lumo: тот же протокол, что у сайта (сигналы через канал lm-call-<id>), звук и видео — WebRTC,
/// входящий звонок показывается системным экраном iOS (CallKit), в том числе на заблокированном экране.
@MainActor
final class CallManager: NSObject, ObservableObject, RTCPeerConnectionDelegate, CXProviderDelegate {
    static let shared = CallManager()

    enum State { case idle, calling, incoming, connecting, active }

    @Published var state: State = .idle { didSet { updateProximity(); updateTone() } }
    @Published var video = false { didSet { updateProximity() } }
    @Published var muted = false
    @Published var speaker = false { didSet { updateProximity() } }
    @Published var camOff = false
    @Published var peerCamOff = false
    @Published var startedAt: Date?
    @Published var peerName = ""
    @Published var peerAvatar: String?
    @Published var peerColor = 0
    @Published var remoteVideo: RTCVideoTrack?
    @Published var localVideo: RTCVideoTrack?
    @Published var showUI = false
    @Published var statusText = "" { didSet { if state == .calling { updateTone() } } }

    private func updateTone() {
        if onHold || peerHold { CallTones.shared.stop(); return }
        if state == .connecting { CallTones.shared.play(.linking); return }
        guard state == .calling else { CallTones.shared.stop(); return }
        CallTones.shared.play(statusText == "Вызов…" ? .ringback : .connecting)
    }
    /// Кадр собеседника через резервный канал (когда прямого соединения нет)
    @Published var relayImage: UIImage?
    @Published var p2p = false
    /// связь прервалась во время разговора — показываем «Повторное подключение…» и восстанавливаем WebRTC
    @Published var reconnecting = false
    /// код проверки: 4 значка из ключей шифрования обоих телефонов (одинаковые у обоих — посередине никого нет)
    @Published var callCode: [Int]?
    /// плохое соединение: много потерь, большая задержка или звук перестал приходить
    @Published var poor = false
    /// у меня нет интернета
    @Published var offline = false
    /// звонок на удержании у меня (обычный звонок, Siri, будильник) / у собеседника
    @Published var onHold = false { didSet { updateTone() } }
    @Published var peerHold = false { didSet { updateTone() } }
    private var statsTimer: Timer?
    private var lastRecv = -1, lastLost = 0
    private var badRuns = 0, goodRuns = 0
    private var pathMonitor: NWPathMonitor?
    private var observersSet = false
    private var downSince: Date?
    private var reconnTimer: Timer?
    /// Звук и видео идут только напрямую через WebRTC (свой TURN), через сервер Supabase — только сигналы
    private let useRelay = false

    private(set) var peerId: String?
    private(set) var callId: String?
    private var role = ""
    private var chatId: String?
    private var secChat: String?
    private var secTask: Task<Void, Never>?
    private var uuid: UUID?
    private var myId: String?
    private var myChannel: Realtime.Channel?
    private var outChannels: [String: Realtime.Channel] = [:]
    private var doneCalls = Set<String>()
    private var pc: RTCPeerConnection?
    private var pendingOffer: JSON?
    private var iceQueue: [RTCIceCandidate] = []
    private var audioTrack: RTCAudioTrack?
    private var micSender: RTCRtpSender?
    private var interruptionVersion = 0
    private var interrupted = false
    private var systemHeld = false
    private var headset: Bool {
        AVAudioSession.sharedInstance().currentRoute.outputs.contains {
            [.bluetoothHFP, .bluetoothA2DP, .bluetoothLE, .headphones, .usbAudio, .carAudio].contains($0.portType)
        }
    }
    private func syncMic() {
        let off = muted || onHold
        audioTrack?.isEnabled = !off
        micSender?.track = off ? nil : audioTrack
        relay.muted = off
    }
    private var capturer: RTCCameraVideoCapturer?
    private var videoSource: RTCVideoSource?
    @Published private(set) var front = true
    private var reRing: Timer?
    private var timeout: Timer?
    private var heartbeat: Timer?
    private var restarts = 0
    /// Когда сняли трубку — в первые секунды после этого системный экран звонка иногда сам «сбрасывает» вызов
    private var answeredAt: Date?
    /// Последний сигнал от собеседника — если связи нет долго, завершаем звонок у себя
    private var lastPeer = Date()
    private var watchdog: Timer?
    private var manualUsed = false
    private let relay = CallRelay()
    private var relayTimer: Timer?
    private var relaySeq = 0
    private var relayRSeq = -1
    private var pendingJPEG: String?
    private var audioActive = false
    /// На некоторых iPhone системный экран звонка (CallKit) недоступен — сразу сбрасывается.
    /// Тогда звоним без него: своё окно звонка, свой звонок-мелодия и уведомление.
    /// Раньше одна ошибка отключала системный экран на 3 дня — теперь только на текущий звонок,
    /// следующий звонок снова пробует показать системное окно «Вам звонят».
    private var callKitBroken = false
    private var reportTries = 0
    private let callObserver = CXCallObserver()
    private var ringTimer: Timer?
    private var iceServers: [RTCIceServer]?
    /// когда получены TURN-серверы (их пароли живут сутки — обновляем каждые 6 часов)
    private var iceAt = Date.distantPast
    private let provider: CXProvider
    private let controller = CXCallController()

    private static let factory: RTCPeerConnectionFactory = {
        _ = RTCInitializeSSL()
        return RTCPeerConnectionFactory(encoderFactory: RTCDefaultVideoEncoderFactory(),
                                        decoderFactory: RTCDefaultVideoDecoderFactory())
    }()

    private override init() {
        let cfg = CXProviderConfiguration()
        cfg.supportsVideo = true
        cfg.maximumCallsPerCallGroup = 1
        cfg.maximumCallGroups = 2   // обычный звонок поверх Lumo: можно поставить Lumo на удержание
        cfg.supportedHandleTypes = [.generic, .phoneNumber]
        cfg.includesCallsInRecents = true
        provider = CXProvider(configuration: cfg)
        super.init()
        provider.setDelegate(self, queue: nil)
        UserDefaults.standard.removeObject(forKey: "lm_ck_broken_at")
        RTCAudioSession.sharedInstance().useManualAudio = true
        RTCAudioSession.sharedInstance().isAudioEnabled = false
        setupObservers()
    }

    // MARK: - окружение звонка: сеть, прерывания звука, наушники

    private func setupObservers() {
        guard !observersSet else { return }
        observersSet = true
        let m = NWPathMonitor()
        m.pathUpdateHandler = { path in
            let off = path.status != .satisfied
            Task { @MainActor in
                let cm = CallManager.shared
                if cm.offline != off { cm.offline = off; if !off { cm.networkChanged() } }
            }
        }
        m.start(queue: DispatchQueue(label: "lumo.callnet"))
        pathMonitor = m
        let nc = NotificationCenter.default
        nc.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { n in
            let type = (n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt).flatMap(AVAudioSession.InterruptionType.init) ?? .began
            let resume = ((n.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt) ?? 0) & AVAudioSession.InterruptionOptions.shouldResume.rawValue != 0
            Task { @MainActor in CallManager.shared.audioInterrupted(began: type == .began, resume: resume) }
        }
        nc.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { _ in
            Task { @MainActor in CallManager.shared.routeChanged() }
        }
    }

    /// Другой звук прервал разговор (звонок по сотовой сети, Siri, будильник) — ставим на удержание, потом возвращаем
    private func audioInterrupted(began: Bool, resume: Bool) {
        guard state == .active || state == .connecting else { return }
        interruptionVersion += 1
        let token = interruptionVersion, id = callId
        if began {
            interrupted = true
            setHold(true, tellPeer: true)
        } else {
            // системный звонок закончился — снимаем удержание и заново включаем звук
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                let cm = CallManager.shared
                guard cm.callId == id, cm.interruptionVersion == token, cm.state == .active || cm.state == .connecting else { return }
                cm.interrupted = false
                cm.setHold(cm.systemHeld, tellPeer: true)
                if !cm.onHold && (cm.uuid == nil || cm.manualUsed) { cm.manualAudio() }
            }
        }
    }

    private func setHold(_ on: Bool, tellPeer: Bool) {
        guard onHold != on else { return }
        onHold = on
        syncMic()
        updateAudio()
        localVideo?.isEnabled = !on && !camOff
        log(on ? "hold_on" : "hold_off")
        if tellPeer, let p = peerId { sig(p, ["t": "hold", "on": on]) }
    }

    /// Подключили/отключили наушники или Bluetooth — переключатель «Динамик» показывает реальное состояние
    private func routeChanged() {
        guard state == .active || state == .connecting else { return }
        let outs = AVAudioSession.sharedInstance().currentRoute.outputs
        let onSpeaker = outs.contains { $0.portType == .builtInSpeaker }
        if speaker != onSpeaker && !outs.isEmpty { speaker = onSpeaker }
        updateProximity()
    }

    // MARK: - каналы сигналов

    func attach(myId id: String) {
        guard myId != id else { return }
        myId = id
        let ch = Realtime.shared.channel("lm-call-" + id)
        ch.onBroadcast = { [weak self] event, payload in
            guard event == "sig" else { return }
            self?.onSig(payload)
        }
        myChannel = ch
    }

    func detach() {
        if state != .idle { hangup() }
        if let id = myId { Realtime.shared.leave("lm-call-" + id) }
        for k in outChannels.keys { Realtime.shared.leave("lm-call-" + k) }
        outChannels = [:]
        myChannel = nil
        myId = nil
    }

    private func outChannel(_ to: String) -> Realtime.Channel {
        if let c = outChannels[to] { return c }
        let c = Realtime.shared.channel("lm-call-" + to)
        outChannels[to] = c
        return c
    }

    /// Защита звонка: ключ личного чата. Если он есть у обоих, данные соединения подписываются, а запасной канал шифруется.
    private func secInit(_ peer: String) {
        secChat = nil
        secTask?.cancel()
        secTask = Task { @MainActor in
            guard let c = AppModel.shared.chats.first(where: { $0.isPrivate && $0.peerId == peer }) else { return }
            await E2E.shared.prepare(c.id, peer: c.peerId)
            if E2E.shared.active(c.id) { secChat = c.id }
        }
    }

    nonisolated private static func sdpFp(_ s: String) -> String {
        guard let re = try? NSRegularExpression(pattern: #"a=fingerprint:(\S+) (\S+)"#, options: [.caseInsensitive]) else { return "" }
        let ns = s as NSString
        var set = Set<String>()
        for m in re.matches(in: s, range: NSRange(location: 0, length: ns.length)) {
            set.insert(ns.substring(with: m.range(at: 1)).lowercased() + " " + ns.substring(with: m.range(at: 2)).uppercased())
        }
        return set.sorted().joined(separator: ",")
    }

    private func signed(_ j: JSON, _ typ: String, _ sdp: String) -> JSON {
        var r = j
        if let c = secChat, let a = E2E.shared.encrypt(c, "lumo-call1|\(callId ?? "")|\(typ)|\(CallManager.sdpFp(sdp))") { r["auth"] = a }
        // Нет ключа на этом устройстве — честно сообщаем, чтобы собеседник не принял это за подмену
        if r["auth"] == nil { r["nokey"] = 1 }
        return r
    }

    private var unverifiedCall: String?
    /// Собеседник без ключа на своём устройстве: звонок идёт, но подлинность не проверена — предупреждаем один раз за звонок
    private func unverified() {
        guard unverifiedCall != callId else { return }
        unverifiedCall = callId
        AppModel.shared.say("У собеседника нет ключа шифрования на этом устройстве — подлинность звонка не проверена")
    }

    private func sdpOk(_ msg: JSON, _ typ: String) -> Bool {
        guard let c = secChat else { return true }
        if msg["auth"] == nil, msg.int("nokey") == 1 { unverified(); return true }
        guard let a = msg.str("auth"), E2E.isEnc(a) else { return false }
        return E2E.shared.decrypt(c, a) == "lumo-call1|\(callId ?? "")|\(typ)|\(CallManager.sdpFp(msg.dict("sdp").str("sdp") ?? ""))"
    }

    private func tampered() {
        if let p = peerId { sig(p, ["t": "hangup"]) }
        end("ended", why: "tampered")
        AppModel.shared.say("Звонок остановлен: данные соединения подменены")
    }

    private func sig(_ to: String, _ data: JSON) {
        guard let me = myId, !to.isEmpty else { return }
        var p = data
        p["from"] = me
        if p["callId"] == nil { p["callId"] = callId ?? "" }
        let payload = p
        let ch: Realtime.Channel? = to == me ? myChannel : outChannel(to)
        guard let channel = ch else { return }
        Task { @MainActor in
            await Realtime.shared.waitJoined(channel)
            Realtime.shared.broadcast(channel, event: "sig", payload: payload)
        }
    }

    // MARK: - исходящий звонок

    private var dialTask: Task<Void, Never>?
    private var preparingCall = false

    // Resolve only the identity supplied by the system. Display names can collide.
    func continueCall(_ activity: NSUserActivity) {
        let people: [INPerson]
        let videoCall: Bool
        switch activity.interaction?.intent {
        case let request as INStartCallIntent:
            people = request.contacts ?? []
            videoCall = request.callCapability == .videoCall
        case let request as INStartAudioCallIntent:
            people = request.contacts ?? []
            videoCall = false
        case let request as INStartVideoCallIntent:
            people = request.contacts ?? []
            videoCall = true
        default: return
        }
        let app = AppModel.shared
        guard people.count == 1, let raw = people.first?.personHandle?.value,
              let account = app.myId, state == .idle else { return }
        dialTask?.cancel()
        dialTask = Task { @MainActor in
            for _ in 0..<150 {
                if app.chatsLoaded && app.me != nil && !ExtraStore.shared.locked && UIApplication.shared.applicationState == .active { break }
                do { try await Task.sleep(nanoseconds: 200_000_000) } catch { return }
            }
            guard !Task.isCancelled, app.myId == account, app.loggedIn, !ExtraStore.shared.locked,
                  app.myBan == nil, UIApplication.shared.applicationState == .active else { return }
            var user: String?
            if raw.hasPrefix("lumo:"), let id = UUID(uuidString: String(raw.dropFirst(5))) {
                user = id.uuidString.lowercased()
            } else if let phone = PhoneStore.normalize(raw) {
                let rows = try? await API.shared.rpc("lm_match_contacts", ["p_phones": [phone]]) as? [JSON]
                let ids = Set((rows ?? []).filter { $0.str("phone").flatMap(PhoneStore.normalize) == phone }.compactMap { $0.str("user_id") })
                if ids.count == 1 { user = ids.first }
            }
            guard !Task.isCancelled, app.myId == account else { return }
            guard let user, user != account, !app.blockedByMe.contains(user), !app.blockedMe.contains(user) else {
                app.say("Контакт недоступен для звонка в Люмо"); return
            }
            if !app.chats.contains(where: { $0.isPrivate && $0.peerId == user }) {
                await app.openDM(user)
            }
            guard !Task.isCancelled, app.myId == account, !ExtraStore.shared.locked, app.myBan == nil,
                  UIApplication.shared.applicationState == .active,
                  let target = app.chats.first(where: { $0.isPrivate && $0.peerId == user && !$0.peerBot }) else { return }
            startCall(chat: target, video: videoCall)
        }
    }

    private func systemHandle(_ id: String) -> CXHandle {
        if let match = PhoneStore.shared.matched.first(where: { $0.id == id }),
           let number = PhoneStore.normalize(match.phone) {
            return CXHandle(type:.phoneNumber, value:"+" + number)
        }
        return CXHandle(type:.generic, value:"lumo:" + id)
    }

    private func updateSystemContact(_ u: UUID) {
        guard let id = peerId, uuid == u else { return }
        let info = CXCallUpdate()
        info.localizedCallerName = peerName
        info.remoteHandle = systemHandle(id)
        info.hasVideo = video
        info.supportsHolding = true
        provider.reportCall(with:u, updated:info)
        Task { @MainActor in
            guard let raw = (try? await API.shared.rpc("lm_phone_of", ["p_user": id])) as? String,
                  let digits = PhoneStore.normalize(raw), uuid == u, peerId == id else { return }
            let update = CXCallUpdate()
            update.remoteHandle = CXHandle(type:.phoneNumber,value:"+" + digits)
            update.localizedCallerName = peerName
            update.hasVideo = video
            update.supportsHolding = true
            provider.reportCall(with:u, updated:update)
        }
    }

    func startCall(chat: ChatItem, video v: Bool) {
        guard state == .idle, !GroupCalls.shared.occupied else { AppModel.shared.say("Вы уже в звонке"); return }
        guard let peer = chat.peerId, let me = AppModel.shared.me, peer != me.id else { return }
        guard chat.isPrivate, !chat.peerBot, !AppModel.shared.isBotUser(peer) else { return }
        guard !preparingCall else { return }
        preparingCall = true
        AudioManager.shared.pause()   // музыку — на паузу на время звонка
        Task {
            defer { preparingCall = false }
            guard await permissions(video: v) else { AppModel.shared.say("Нет доступа к микрофону"); return }
            preparingCall = false
            guard state == .idle, AppModel.shared.myId == me.id else { return }
            callId = randomId()
            role = "caller"
            peerId = peer
            chatId = chat.id
            secInit(peer)
            video = v && AVCaptureDevice.authorizationStatus(for: .video) == .authorized
            speaker = video && !headset
            muted = false
            camOff = false
            peerCamOff = false
            peerName = chat.displayName
            peerAvatar = chat.displayAvatar
            peerColor = chat.displayColor
            state = .calling
            statusText = "Звонок…"
            log("start", ["to": peer, "video": video])
            showUI = true
            BackgroundKeeper.shared.stop()
            lastPeer = Date()
            manualUsed = false
            if callKitBroken {
                uuid = nil
                manualAudio()
            } else {
                let u = UUID()
                uuid = u
                let action = CXStartCallAction(call: u, handle: systemHandle(peer))
                action.isVideo = video
                controller.request(CXTransaction(action: action)) { @Sendable err in
                    if err != nil { Task { @MainActor in CallManager.shared.uuid = nil; CallManager.shared.manualAudio() } }
                }
            }
            _ = outChannel(peer)
            prepareLocalMedia()
            Task { _ = try? await API.shared.function("/call", body: ["peer_id": peer, "video": video]) }
            let ring: JSON = ["t": "ring", "video": video, "name": me.name, "avatar": me.avatarURL ?? NSNull(),
                              "color": me.color, "chatId": chat.id, "rc": ["a": 0, "v": [String]()]]
            sig(peer, ring)
            let cid = callId
            // «Звонок…» — пока не достучались до собеседника; «Вызов…» — у него уже звонит
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 700_000_000)
                self.markRinging(cid)
            }
            reRing = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] t in
                Task { @MainActor in
                    guard let self = self, self.state == .calling, self.callId == cid else { t.invalidate(); return }
                    self.sig(peer, ring)
                    self.markRinging(cid)
                }
            }
            timeout = Timer.scheduledTimer(withTimeInterval: 45, repeats: false) { [weak self] _ in
                Task { @MainActor in
                    guard let self = self, self.state == .calling, self.callId == cid else { return }
                    self.sig(peer, ["t": "cancel"])
                    self.end("missed", why: "timeout_out")
                }
            }
        }
    }

    /// Собеседник в сети (значит, звонок до него дошёл) или его телефон подтвердил вызов
    private func markRinging(_ cid: String?, confirmed: Bool = false) {
        guard state == .calling, callId == cid, statusText == "Звонок…" else { return }
        if confirmed || AppModel.shared.isOnline(peerId) { statusText = "Вызов…" }
    }

    private func permissions(video: Bool) async -> Bool {
        let mic: Bool = await withCheckedContinuation { c in
            AVAudioSession.sharedInstance().requestRecordPermission { @Sendable granted in c.resume(returning: granted) }
        }
        if !mic { return false }
        if video && AVCaptureDevice.authorizationStatus(for: .video) != .authorized {
            _ = await AVCaptureDevice.requestAccess(for: .video)
        }
        return true
    }

    // MARK: - сигналы собеседника

    private func onSig(_ p: JSON) {
        let t = p.str("t") ?? ""
        let from = p.str("from") ?? ""
        let cid = p.str("callId") ?? ""
        if t == "kf" { return }
        if t == "rm" { if useRelay { onRelay(p, from: from, cid: cid) }; return }
        if t == "ring" {
            if GroupCalls.shared.occupied { sig(from, ["t": "busy", "callId": cid]); return }
            if doneCalls.contains(cid) { return }
            if cid != callId { log("ring_in", ["cid": cid, "from": from, "cur": callId ?? ""]) }
            if state != .idle {
                // оба позвонили друг другу одновременно: у кого id меньше — остаётся звонящим, другой отвечает на его вызов
                if state == .calling, role == "caller", from == peerId, cid != callId {
                    if let me = myId, me < from { return }
                    if let mine = callId { sig(from, ["t": "cancel", "callId": mine]) }
                    log("glare_yield")
                    end("glare", why: "glare")
                    onSig(p)
                    return
                }
                if cid != callId {
                    sig(from, ["t": "busy", "callId": cid]); log("reply_busy", ["cid": cid])
                    // пока разговариваю — не теряем вызов: говорим, кто звонил
                    if !doneCalls.contains(cid) {
                        doneCalls.insert(cid)
                        let n = AppModel.shared.aliases[from].flatMap { $0.isEmpty ? nil : $0 } ?? p.str("name") ?? "Lumo"
                        AppModel.shared.say("Пропущен звонок: \(n)")
                        UINotificationFeedbackGenerator().notificationOccurred(.warning)
                    }
                }
                else if state == .incoming { sig(from, ["t": "ringing"]) }
                return
            }
            let cf = AppModel.shared.me?.priv("calls") ?? "all"
            if cf == "none" || (cf == "contacts" && !AppModel.shared.isContact(from)) {
                doneCalls.insert(cid)
                sig(from, ["t": "nocall", "callId": cid])
                return
            }
            callId = cid
            role = "callee"
            peerId = from
            chatId = p.str("chatId")
            secInit(from)
            video = p.bool("video")
            speaker = video && !headset
            muted = false
            camOff = false
            peerCamOff = false
            // имя — как оно записано у меня в контактах
            peerName = AppModel.shared.aliases[from].flatMap { $0.isEmpty ? nil : $0 } ?? p.str("name") ?? "Lumo"
            peerAvatar = p.str("avatar")
            peerColor = p.int("color") ?? 0
            state = .incoming
            AudioManager.shared.pause()
            statusText = video ? "Входящий видеозвонок" : "Входящий звонок"
            showUI = true
            sig(from, ["t": "ringing"])
            reportIncoming()
            timeout = Timer.scheduledTimer(withTimeInterval: 50, repeats: false) { [weak self] _ in
                Task { @MainActor in
                    guard let self = self, self.state == .incoming, self.callId == cid else { return }
                    self.end("missed", remote: true, why: "timeout_in")
                }
            }
            return
        }
        if t == "taken" {
            if state == .incoming && cid == callId { end("elsewhere", remote: true, why: "taken") }
            return
        }
        guard state != .idle, cid == callId, from == peerId else { return }
        if t != "ice" && t != "hb" { log("sig_" + t) }
        if state == .incoming && (t == "offer" || t == "ice" || t == "hb") { end("elsewhere", remote: true, why: "elsewhere_sig"); return }
        lastPeer = Date()
        switch t {
        case "ringing":
            markRinging(cid, confirmed: true)
        case "accept":
            guard state == .calling else { return }
            reRing?.invalidate()
            timeout?.invalidate()
            state = .connecting
            statusText = "Соединение…"
            startWatchdog()
            startRelay()
            Task {
                await makePC()
                createOffer()
            }
        case "offer":
            if pc == nil { pendingOffer = p; return }
            handleOffer(p)
        case "answer":
            guard let pc = pc, let s = p.dict("sdp").str("sdp") else { return }
            let id = callId
            Task { @MainActor in
                await self.secTask?.value
                guard self.callId == id, self.pc === pc else { return }
                guard self.sdpOk(p, "answer") else { self.tampered(); return }
                pc.setRemoteDescription(RTCSessionDescription(type: .answer, sdp: s)) { @Sendable _ in
                    Task { @MainActor in CallManager.shared.flushIce() }
                }
            }
        case "ice":
            let c = p.dict("c")
            guard let s = c.str("candidate"), !s.isEmpty else { return }
            let cand = RTCIceCandidate(sdp: s, sdpMLineIndex: Int32(c.int("sdpMLineIndex") ?? 0), sdpMid: c.str("sdpMid"))
            if let pc = pc, pc.remoteDescription != nil { pc.add(cand) { @Sendable _ in } } else { iceQueue.append(cand) }
        case "reject":
            end("rejected", why: "peer_reject")
            AppModel.shared.say("Звонок отклонён")
        case "busy":
            end("missed", why: "peer_busy")
            AppModel.shared.say("Абонент занят")
        case "nocall":
            end("missed", why: "peer_nocall")
            AppModel.shared.say("Пользователь ограничил входящие звонки")
        case "cancel":
            end("missed", remote: true, why: "peer_cancel")
        case "hangup":
            end(startedAt != nil ? "ended" : "missed", remote: true, why: "peer_hangup")
        case "media":
            peerCamOff = p.bool("camOff")
            if p.bool("video") && !video {
                // собеседник включил камеру — показываем его видео и включаем громкую связь
                video = true
                speaker = !headset
                applySpeaker()
            }
        case "hb":
            if p["held"] != nil { peerHold = p.bool("held") }
        case "hold":
            peerHold = p.bool("on")
            if peerHold { poor = false }
        case "restart":
            if role == "caller" { createOffer(restart: true) }
        default:
            break
        }
    }

    /// Журнал звонка на сервере (для поиска ошибок в бета-версии)
    private func log(_ ev: String, _ info: JSON = [:]) {
        var i = info
        i["state"] = "\(state)"
        let st = UIApplication.shared.applicationState
        i["app"] = st == .active ? "fg" : st == .background ? "bg" : "inactive"
        i["v"] = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        i["ios"] = UIDevice.current.systemVersion
        i["role"] = role
        let row: JSON = ["call_id": callId ?? (info["cid"] as? String ?? ""), "ev": ev, "info": i]
        Task { _ = try? await API.shared.raw("POST", "/rest/v1/lm_call_log", body: row, headers: ["Prefer": "return=minimal"]) }
    }

    /// Только для скриншотов: показать входящий звонок
    func demoIncoming(name: String) {
        peerName = name
        peerColor = 0
        video = false
        state = .incoming
        AudioManager.shared.pause()
        statusText = "Входящий звонок"
        showUI = true
    }

    /// Аудиозвонок у уха — экран гаснет (датчик приближения)
    private func updateProximity() {
        let on = (state == .calling || state == .connecting || state == .active) && !video && !speaker && !headset
        if UIDevice.current.isProximityMonitoringEnabled != on { UIDevice.current.isProximityMonitoringEnabled = on }
    }

    /// Пока звонят, а Lumo свёрнут — уведомление «вам звонят» каждые 5 секунд
    private var callNotifyTimer: Timer?
    private var callNotifyCount = 0

    private func startCallNotifications() {
        callNotifyTimer?.invalidate()
        callNotifyCount = 0
        postCallNotification()
        callNotifyTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { t in
            Task { @MainActor in
                let cm = CallManager.shared
                guard cm.state == .incoming else { t.invalidate(); return }
                cm.postCallNotification()
            }
        }
    }

    private func postCallNotification() {
        guard state == .incoming, UIApplication.shared.applicationState != .active, let c = chatId ?? peerId else { return }
        let base = "call-" + (callId ?? "")
        let center = UNUserNotificationCenter.current()
        if callNotifyCount > 0 { center.removeDeliveredNotifications(withIdentifiers: [base + "-\(callNotifyCount - 1)"]) }
        Notifier.show(id: base + "-\(callNotifyCount)", title: peerName,
                      body: video ? "Вам звонят по видео — нажмите, чтобы ответить" : "Вам звонят — нажмите, чтобы ответить",
                      chatId: c)
        callNotifyCount += 1
    }

    private func stopCallNotifications() {
        callNotifyTimer?.invalidate()
        callNotifyTimer = nil
        let base = "call-" + (callId ?? "")
        let ids = (0...max(0, callNotifyCount)).map { base + "-\($0)" }
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: ids)
        callNotifyCount = 0
    }

    /// Свой сигнал входящего звонка (если CallKit недоступен)
    private func startOwnRing() {
        ringTimer?.invalidate()
        let ring = {
            AudioServicesPlayAlertSound(SystemSoundID(1005))
        }
        ring()
        // приложение свёрнуто — не даём iOS его усыпить, пока звонит
        if UIApplication.shared.applicationState != .active { BackgroundKeeper.shared.start(force: true) }
        ringTimer = Timer.scheduledTimer(withTimeInterval: 2.5, repeats: true) { t in
            Task { @MainActor in
                guard CallManager.shared.state == .incoming else { t.invalidate(); return }
                AudioServicesPlayAlertSound(SystemSoundID(1005))
            }
        }
        log("own_ring")
    }

    private func stopOwnRing() {
        ringTimer?.invalidate()
        ringTimer = nil
        stopCallNotifications()
    }

    private func reportIncoming() {
        startCallNotifications()
        callKitBroken = false
        reportTries = 0
        reportToCallKit()
    }

    /// закрыть «зависшие» системные звонки Lumo, из‑за которых iOS не показывает новый
    private func endStaleCalls() {
        for c in callObserver.calls where !c.hasEnded && c.uuid != uuid {
            provider.reportCall(with: c.uuid, endedAt: Date(), reason: .remoteEnded)
        }
    }

    private func reportToCallKit() {
        guard state == .incoming else { return }
        reportTries += 1
        endStaleCalls()
        let u = UUID()
        uuid = u
        let up = CXCallUpdate()
        if let id = peerId { up.remoteHandle = systemHandle(id) }
        up.localizedCallerName = peerName
        up.hasVideo = video
        up.supportsHolding = true
        up.supportsGrouping = false
        up.supportsUngrouping = false
        up.supportsDTMF = false
        // свёрнуто — не даём iOS усыпить Lumo, пока звонят (чтобы приходили уведомления и можно было ответить)
        if UIApplication.shared.applicationState == .active { BackgroundKeeper.shared.stop() } else { BackgroundKeeper.shared.start(force: true) }
        provider.reportNewIncomingCall(with: u, update: up) { @Sendable err in
            let e = err.map { "\($0)" }
            Task { @MainActor in
                let cm = CallManager.shared
                if e == nil { cm.updateSystemContact(u) }
                cm.log(e == nil ? "report_ok" : "report_err", ["err": e ?? ""])
                if e != nil {
                    cm.uuid = nil
                    guard cm.state == .incoming else { return }
                    if cm.reportTries < 2 {
                        // вторая попытка через мгновение (после закрытия старых звонков)
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { CallManager.shared.reportToCallKit() }
                    } else {
                        // системный экран так и не показался — звоним своим окном, звуком и уведомлениями
                        cm.callKitBroken = true
                        cm.startOwnRing()
                    }
                }
            }
        }
    }

    // MARK: - действия на экране звонка

    func answerTapped() {
        guard state == .incoming else { return }
        if let u = uuid {
            controller.request(CXTransaction(action: CXAnswerCallAction(call: u))) { @Sendable err in
                if err != nil { Task { @MainActor in CallManager.shared.manualAudio(); await CallManager.shared.acceptCall() } }
            }
        } else {
            manualAudio()
            Task { await acceptCall() }
        }
    }

    func endTapped() {
        if state == .incoming { reject() } else { hangup() }
    }

    func toggleMute() {
        muted.toggle()
        syncMic()
    }

    func toggleSpeaker() {
        speaker.toggle()
        applySpeaker()
    }

    func toggleCamera() {
        // аудиозвонок — включаем камеру прямо во время разговора
        if localVideo == nil { enableVideo(); return }
        camOff.toggle()
        if !camOff && !speaker { speaker = !headset; applySpeaker() }
        localVideo?.isEnabled = !camOff && !onHold
        if let p = peerId { sig(p, ["t": "media", "camOff": camOff]) }
    }

    /// Включить камеру во время аудиозвонка: добавляем видео в соединение и договариваемся заново; включаем громкую связь
    func enableVideo() {
        guard state == .active || state == .connecting else { return }
        Task {
            if AVCaptureDevice.authorizationStatus(for: .video) != .authorized {
                guard await AVCaptureDevice.requestAccess(for: .video) else {
                    AppModel.shared.say("Нет доступа к камере — разрешите его в Настройках iPhone")
                    return
                }
            }
            guard state == .active || state == .connecting, localVideo == nil else { return }
            video = true
            camOff = false
            prepareLocalMedia()
            if let p = pc, let v = localVideo {
                _ = p.add(v, streamIds: ["lm"])
                createOffer()
            }
            speaker = !headset
            configureAudio()
            applySpeaker()
            if let peer = peerId { sig(peer, ["t": "media", "camOff": false, "video": true]) }
            log("video_on")
        }
    }

    func flipCamera() {
        guard let cap = capturer else { return }
        front.toggle()
        cap.stopCapture { @Sendable in
            Task { @MainActor in CallManager.shared.startCapture() }
        }
    }

    private func acceptCall() async {
        guard state == .incoming else { return }
        log("accept_call")
        stopOwnRing()
        BackgroundKeeper.shared.stop()
        timeout?.invalidate()
        answeredAt = Date()
        lastPeer = Date()
        state = .connecting
        startWatchdog()
        statusText = "Соединение…"
        let id = callId
        guard await permissions(video: video) else { reject(); return }
        if video && AVCaptureDevice.authorizationStatus(for: .video) != .authorized { video = false }
        guard callId == id, state == .connecting, let peer = peerId else { return }
        prepareLocalMedia()
        sig(peer, ["t": "accept", "rc": ["a": 0, "v": [String]()]])
        startRelay()
        if let me = myId { sig(me, ["t": "taken"]) }
        await makePC()
        guard callId == id, pc != nil else { return }
        if let po = pendingOffer {
            pendingOffer = nil
            handleOffer(po)
        }
    }

    private func reject() {
        guard state == .incoming, let p = peerId else { return }
        sig(p, ["t": "reject"])
        if let me = myId { sig(me, ["t": "taken"]) }
        end("rejected", why: "self_reject")
    }

    func hangup() {
        guard state != .idle, let p = peerId else { return }
        sig(p, ["t": state == .calling ? "cancel" : "hangup"])
        end(startedAt != nil ? "ended" : "missed", why: "self_hangup")
    }

    func end(_ status: String, remote: Bool = false, why: String = "") {
        guard state != .idle else { return }
        log("end", ["status": status, "remote": remote, "why": why])
        stopOwnRing()
        callKitBroken = false
        let wasCaller = role == "caller"
        let dur = startedAt.map { Int(Date().timeIntervalSince($0).rounded()) } ?? 0
        let cid = chatId
        let wasVideo = video
        if let id = callId { doneCalls.insert(id) }
        reRing?.invalidate()
        timeout?.invalidate()
        heartbeat?.invalidate()
        watchdog?.invalidate()
        watchdog = nil
        answeredAt = nil
        capturer?.stopCapture()
        capturer = nil
        pc?.close()
        pc = nil
        micSender = nil; interrupted = false; systemHeld = false
        audioTrack = nil
        localVideo?.remove(relay)
        localVideo = nil
        relayTimer?.invalidate()
        relayTimer = nil
        relay.stopAudio()
        relayImage = nil
        pendingJPEG = nil
        p2p = false
        reconnTimer?.invalidate()
        reconnTimer = nil
        reconnecting = false
        downSince = nil
        callCode = nil
        statsTimer?.invalidate(); statsTimer = nil
        poor = false; onHold = false; peerHold = false
        audioActive = false
        remoteVideo = nil
        videoSource = nil
        pendingOffer = nil
        iceQueue = []
        secTask?.cancel(); secChat = nil
        if let u = uuid {
            if remote {
                let reason: CXCallEndedReason = status == "missed" ? .unanswered : status == "elsewhere" ? .answeredElsewhere : .remoteEnded
                provider.reportCall(with: u, endedAt: nil, reason: reason)
            } else {
                controller.request(CXTransaction(action: CXEndCallAction(call: u))) { @Sendable _ in }
            }
        }
        uuid = nil
        state = .idle
        startedAt = nil
        callId = nil
        peerId = nil
        role = ""
        showUI = false
        muted = false
        camOff = false
        peerCamOff = false
        statusText = ""
        let rs = RTCAudioSession.sharedInstance()
        rs.isAudioEnabled = false
        if manualUsed {
            // звук включали сами — сами и выключаем, чтобы фон (и входящие звонки при свёрнутом приложении) работал как раньше
            rs.lockForConfiguration()
            try? rs.setActive(false)
            rs.unlockForConfiguration()
            manualUsed = false
        }
        if wasCaller, status != "glare", let c = cid {
            Task { await AppModel.shared.send(chatId: c, kind: "call", meta: ["status": dur > 0 ? "ended" : status, "duration": dur, "video": wasVideo]) }
        }
        if status == "ended" && remote { AppModel.shared.say("Звонок завершён") }
        if UIApplication.shared.applicationState == .background { BackgroundKeeper.shared.start() }
    }

    // MARK: - звук

    private func configureAudio() {
        let s = RTCAudioSession.sharedInstance()
        s.lockForConfiguration()
        try? s.setCategory(.playAndRecord, mode: video ? .videoChat : .voiceChat, options: [.allowBluetooth])
        s.unlockForConfiguration()
    }

    /// Если системный экран звонка недоступен — включаем звук сами
    func manualAudio() {
        manualUsed = true
        BackgroundKeeper.shared.stop()
        configureAudio()
        let s = RTCAudioSession.sharedInstance()
        s.lockForConfiguration()
        try? s.setActive(true)
        s.unlockForConfiguration()
        audioActive = true
        updateAudio()
        applySpeaker()
    }

    private func applySpeaker() {
        let s = RTCAudioSession.sharedInstance()
        s.lockForConfiguration()
        try? s.overrideOutputAudioPort(speaker ? .speaker : .none)
        s.unlockForConfiguration()
    }

    // MARK: - WebRTC

    private func prepareLocalMedia() {
        let f = Self.factory
        if audioTrack == nil {
            let src = f.audioSource(with: RTCMediaConstraints(mandatoryConstraints: nil, optionalConstraints: nil))
            let a = f.audioTrack(with: src, trackId: "a0")
            a.isEnabled = !muted && !onHold
            audioTrack = a
        }
        if video && localVideo == nil {
            let vs = f.videoSource()
            videoSource = vs
            capturer = RTCCameraVideoCapturer(delegate: vs)
            localVideo = f.videoTrack(with: vs, trackId: "v0")
            localVideo?.isEnabled = !camOff && !onHold
            if useRelay { localVideo?.add(relay) }
            front = true
            startCapture()
        }
    }

    private func startCapture() {
        guard let cap = capturer else { return }
        let devices = RTCCameraVideoCapturer.captureDevices()
        guard let dev = devices.first(where: { $0.position == (front ? .front : .back) }) ?? devices.first else { return }
        front = dev.position == .front
        let formats = RTCCameraVideoCapturer.supportedFormats(for: dev)
        func area(_ f: AVCaptureDevice.Format) -> Int {
            let d = CMVideoFormatDescriptionGetDimensions(f.formatDescription)
            return Int(d.width) * Int(d.height)
        }
        let fit = formats.filter {
            let d = CMVideoFormatDescriptionGetDimensions($0.formatDescription)
            return d.width <= 1280 && d.height <= 720
        }
        guard let fmt = fit.max(by: { area($0) < area($1) }) ?? formats.first else { return }
        let maxFps = fmt.videoSupportedFrameRateRanges.map { $0.maxFrameRate }.max() ?? 30
        // камера продолжает снимать, когда Lumo свёрнут во время видеозвонка (окошко поверх других приложений)
        let s = cap.captureSession
        if s.isMultitaskingCameraAccessSupported && !s.isMultitaskingCameraAccessEnabled {
            s.beginConfiguration()
            s.isMultitaskingCameraAccessEnabled = true
            s.commitConfiguration()
        }
        cap.startCapture(with: dev, format: fmt, fps: Int(min(30, maxFps)))
    }

    private func loadIce() async -> [RTCIceServer] {
        if let s = iceServers, Date().timeIntervalSince(iceAt) < 6 * 3600 { return s }
        var list: [RTCIceServer] = []
        if let j = (try? await API.shared.function("/ice")) as? JSON, let arr = j["iceServers"] as? [JSON] {
            for s in arr {
                var urls: [String] = []
                if let u = s["urls"] as? [String] { urls = u } else if let u = s["urls"] as? String { urls = [u] }
                if urls.isEmpty { continue }
                list.append(RTCIceServer(urlStrings: urls, username: s.str("username"), credential: s.str("credential")))
            }
        }
        if list.isEmpty { list = [RTCIceServer(urlStrings: ["stun:stun.l.google.com:19302", "stun:stun.cloudflare.com:3478"])] }
        else { iceAt = Date() }
        iceServers = list
        return list
    }

    private func makePC() async {
        if pc != nil { return }
        let servers = await loadIce()
        guard state != .idle else { return }
        let cfg = RTCConfiguration()
        cfg.iceServers = servers
        cfg.sdpSemantics = .unifiedPlan
        cfg.continualGatheringPolicy = .gatherContinually
        cfg.iceCandidatePoolSize = 4
        // один транспорт на звук и видео, TCP-кандидаты — для сетей, где UDP режется
        cfg.bundlePolicy = .maxBundle
        cfg.rtcpMuxPolicy = .require
        cfg.tcpCandidatePolicy = .enabled
        cfg.candidateNetworkPolicy = .all
        let cons = RTCMediaConstraints(mandatoryConstraints: nil, optionalConstraints: ["DtlsSrtpKeyAgreement": "true"])
        guard let p = Self.factory.peerConnection(with: cfg, constraints: cons, delegate: self) else { return }
        pc = p
        restarts = 0
        if let a = audioTrack { micSender = p.add(a, streamIds: ["lm"]); syncMic() }
        if let v = localVideo { _ = p.add(v, streamIds: ["lm"]) }
    }

    private func createOffer(restart: Bool = false) {
        guard let p = pc else { return }
        var mand = ["OfferToReceiveAudio": "true", "OfferToReceiveVideo": video ? "true" : "false"]
        if restart { mand["IceRestart"] = "true" }
        p.offer(for: RTCMediaConstraints(mandatoryConstraints: mand, optionalConstraints: nil)) { @Sendable sdp, _ in
            guard let sdp = sdp else { return }
            let tuned = RTCSessionDescription(type: sdp.type, sdp: CallManager.opusTune(sdp.sdp))
            Task { @MainActor in
                let cm = CallManager.shared
                guard cm.pc === p else { return }
                p.setLocalDescription(tuned) { @Sendable _ in }
                await cm.secTask?.value
                guard cm.pc === p else { return }
                cm.sig(cm.peerId ?? "", cm.signed(["t": "offer", "sdp": ["type": "offer", "sdp": tuned.sdp]], "offer", tuned.sdp))
            }
        }
    }

    private func handleOffer(_ msg: JSON) {
        guard let p = pc, let s = msg.dict("sdp").str("sdp") else { return }
        let id = callId
        Task { @MainActor in
            await self.secTask?.value
            guard self.callId == id, self.pc === p else { return }
            guard self.sdpOk(msg, "offer") else { self.tampered(); return }
            self.applyOffer(p, s)
        }
    }

    private func applyOffer(_ p: RTCPeerConnection, _ s: String) {
        p.setRemoteDescription(RTCSessionDescription(type: .offer, sdp: s)) { @Sendable err in
            guard err == nil else { return }
            Task { @MainActor in
                let cm = CallManager.shared
                guard cm.pc === p else { return }
                cm.flushIce()
                let cons = RTCMediaConstraints(mandatoryConstraints: ["OfferToReceiveAudio": "true", "OfferToReceiveVideo": "true"], optionalConstraints: nil)
                p.answer(for: cons) { @Sendable sdp, _ in
                    guard let sdp = sdp else { return }
                    let tuned = RTCSessionDescription(type: sdp.type, sdp: CallManager.opusTune(sdp.sdp))
                    Task { @MainActor in
                        let cm2 = CallManager.shared
                        guard cm2.pc === p else { return }
                        p.setLocalDescription(tuned) { @Sendable _ in }
                        await cm2.secTask?.value
                        guard cm2.pc === p else { return }
                        cm2.sig(cm2.peerId ?? "", cm2.signed(["t": "answer", "sdp": ["type": "answer", "sdp": tuned.sdp]], "answer", tuned.sdp))
                    }
                }
            }
        }
    }

    private func flushIce() {
        guard let p = pc else { return }
        for c in iceQueue { p.add(c) { @Sendable _ in } }
        iceQueue = []
    }

    /// Устойчивый звук Opus (как на сайте): коррекция потерь и битрейт 48 кбит/с
    nonisolated static func opusTune(_ sdp: String) -> String {
        guard let r = sdp.range(of: #"a=rtpmap:(\d+) opus/48000"#, options: [.regularExpression, .caseInsensitive]) else { return sdp }
        let line = String(sdp[r])
        guard let pt = line.split(separator: ":").last?.split(separator: " ").first else { return sdp }
        var out: [String] = []
        for l in sdp.components(separatedBy: "\r\n") {
            if l.hasPrefix("a=fmtp:\(pt) ") {
                var q = l
                if !q.contains("useinbandfec") { q += ";useinbandfec=1" }
                if !q.contains("maxaveragebitrate") { q += ";maxaveragebitrate=64000" }
                if !q.contains("maxplaybackrate") { q += ";maxplaybackrate=48000" }
                // без пропусков тишины (иначе «заикание» на плохой сети) и моно — меньше трафика
                if !q.contains("usedtx") { q += ";usedtx=0" }
                if !q.contains("stereo") { q += ";stereo=0;sprop-stereo=0" }
                out.append(q)
            } else { out.append(l) }
        }
        return out.joined(separator: "\r\n")
    }

    /// Качество личного звонка: видео до 2,5 Мбит/с и 30 кадров, звук Opus до 96 кбит/с с высоким приоритетом
    private func tuneSenders() {
        guard let p = pc else { return }
        for snd in p.senders {
            guard let t = snd.track else { continue }
            let params = snd.parameters
            guard let e = params.encodings.first else { continue }
            if t.kind == "video" {
                e.maxBitrateBps = NSNumber(value: 2_500_000)
                e.minBitrateBps = NSNumber(value: 150_000)
                e.maxFramerate = NSNumber(value: 30)
                e.networkPriority = .high
            } else {
                e.maxBitrateBps = NSNumber(value: 96_000)
                e.networkPriority = .high
                e.bitratePriority = 4
            }
            snd.parameters = params
        }
    }

    private func connectionChanged(_ p: RTCPeerConnection, _ s: RTCPeerConnectionState) {
        guard pc === p else { return }
        log("pc", ["s": s.rawValue])
        switch s {
        case .connected:
            restarts = 0
            statusText = ""
            finishReconnect()
            tuneSenders()
            if let l = pc?.localDescription?.sdp, let r = pc?.remoteDescription?.sdp, let c = CallCode.make(localSDP: l, remoteSDP: r), c != callCode {
                callCode = c
            }
            becomeActive()
            p2p = true
            relayImage = nil
            updateAudio()
            applySpeaker()
        case .failed, .disconnected:
            p2p = false
            updateAudio()
            startReconnect(fast: s == .failed)
        default:
            break
        }
    }

    /// Восстановление связи: перезапуск ICE сразу и затем каждые 3 секунды, пока не соединимся (до 45 секунд)
    private func startReconnect(fast: Bool) {
        guard state == .active || state == .connecting else { return }
        if state == .active {
            if downSince == nil { downSince = Date(); log("reconnect_start") }
            reconnecting = true
            statusText = "Повторное подключение…"
        }
        reconnTimer?.invalidate()
        let first: TimeInterval = fast ? 0.3 : 1.0
        reconnTimer = Timer.scheduledTimer(withTimeInterval: first, repeats: false) { _ in
            Task { @MainActor in CallManager.shared.reconnectTick() }
        }
    }

    private func reconnectTick() {
        guard state == .active || state == .connecting, let p = pc else { return }
        if p.connectionState == .connected { finishReconnect(); return }
        if p.connectionState == .closed { return }
        restarts += 1
        if restarts % 4 == 0 { iceServers = nil }
        if role == "caller" { createOffer(restart: true) } else { sig(peerId ?? "", ["t": "restart"]) }
        reconnTimer?.invalidate()
        reconnTimer = Timer.scheduledTimer(withTimeInterval: 3, repeats: false) { _ in
            Task { @MainActor in CallManager.shared.reconnectTick() }
        }
    }

    private func finishReconnect() {
        reconnTimer?.invalidate()
        reconnTimer = nil
        if reconnecting { log("reconnect_ok", ["sec": Int(Date().timeIntervalSince(downSince ?? Date()))]) }
        reconnecting = false
        downSince = nil
        if state == .active { statusText = "" }
    }

    /// Сменилась сеть (Wi-Fi ↔ LTE, VPN) во время звонка — сразу перезапускаем ICE, а не ждём обрыва
    func networkChanged() {
        guard state == .connecting || state == .active, pc != nil else { return }
        restarts = 0
        iceServers = nil
        if role == "caller" { createOffer(restart: true) } else { sig(peerId ?? "", ["t": "restart"]) }
        if pc?.connectionState != .connected { startReconnect(fast: true) }
    }

    /// Разговор начался (прямое соединение или резервный канал)
    private func becomeActive() {
        guard startedAt == nil, state == .connecting else { return }
        startedAt = Date()
        state = .active
        statusText = ""
        if role == "caller", let u = uuid { provider.reportOutgoingCall(with: u, connectedAt: nil) }
        heartbeat?.invalidate()
        heartbeat = Timer.scheduledTimer(withTimeInterval: 4, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self = self, self.state == .active, let peer = self.peerId else { return }
                self.sig(peer, ["t": "hb", "held": self.onHold])
            }
        }
        lastPeer = Date()
        startStats()
    }

    // MARK: - качество связи

    private func startStats() {
        statsTimer?.invalidate()
        lastRecv = -1; lastLost = 0; badRuns = 0; goodRuns = 0; poor = false
        statsTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { _ in
            Task { @MainActor in CallManager.shared.sampleStats() }
        }
    }

    func localSpeechLevel() async -> CGFloat {
        guard state == .active, !muted, !onHold, let p = pc else { return 0 }
        let level: Double = await withCheckedContinuation { result in
            p.statistics { report in
                let peak = report.statistics.values.filter { $0.type == "media-source" }
                    .compactMap { ($0.values["audioLevel"] as? NSNumber)?.doubleValue }.max() ?? 0
                result.resume(returning: peak)
            }
        }
        guard pc === p, !muted, !onHold else { return 0 }
        return CGFloat(min(1, sqrt(max(0, level)) * 1.65))
    }

    private func sampleStats() {
        guard state == .active, let p = pc, p.connectionState == .connected, !reconnecting else { return }
        p.statistics { report in
            var rec = 0, lost = 0
            var rtt = 0.0
            for (_, st) in report.statistics {
                let v = st.values
                if st.type == "inbound-rtp" {
                    rec += (v["packetsReceived"] as? NSNumber)?.intValue ?? 0
                    lost += (v["packetsLost"] as? NSNumber)?.intValue ?? 0
                } else if st.type == "candidate-pair", (v["nominated"] as? NSNumber)?.boolValue == true || (v["state"] as? String) == "succeeded" {
                    if let r = (v["currentRoundTripTime"] as? NSNumber)?.doubleValue { rtt = max(rtt, r) }
                }
            }
            let (r, l, t) = (rec, lost, rtt)
            Task { @MainActor in CallManager.shared.evaluate(recv: r, lost: l, rtt: t) }
        }
    }

    private func evaluate(recv: Int, lost: Int, rtt: Double) {
        defer { lastRecv = recv; lastLost = lost }
        guard lastRecv >= 0, state == .active else { return }
        let dRec = max(0, recv - lastRecv), dLost = max(0, lost - lastLost)
        let total = dRec + dLost
        let ratio = total > 0 ? Double(dLost) / Double(total) : 0
        // собеседник на удержании — тишина нормальна
        let stalled = dRec == 0 && !peerHold && !onHold
        let bad = stalled || ratio > 0.10 || rtt > 0.6 || offline
        if bad { badRuns += 1; goodRuns = 0 } else { goodRuns += 1; badRuns = 0 }
        if !poor && badRuns >= 2 { poor = true; log("poor_on", ["loss": ratio, "rtt": rtt]) }
        else if poor && goodRuns >= 3 { poor = false; log("poor_off") }
    }

    // MARK: - резервный канал (как на сайте)

    private func startRelay() {
        guard useRelay else { return }
        relaySeq = 0
        relayRSeq = -1
        pendingJPEG = nil
        relay.muted = muted || onHold
        relayTimer?.invalidate()
        relayTimer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { _ in
            Task { @MainActor in CallManager.shared.relayTick() }
        }
        updateAudio()
    }

    /// Звук: при прямом соединении — WebRTC, без него — свой (резервный канал)
    private func updateAudio() {
        if onHold { RTCAudioSession.sharedInstance().isAudioEnabled = false; relay.stopAudio(); return }
        let inCall = state == .connecting || state == .active
        let direct = pc?.connectionState == .connected
        guard useRelay else {
            RTCAudioSession.sharedInstance().isAudioEnabled = audioActive
            if relay.running { relay.stopAudio() }
            return
        }
        RTCAudioSession.sharedInstance().isAudioEnabled = audioActive && (!inCall || direct)
        if inCall && !direct && audioActive {
            if !relay.running && relay.startAudio() { applySpeaker() }
        } else if relay.running {
            relay.stopAudio()
        }
    }

    private func relayTick() {
        if onHold { pendingJPEG = nil; return }
        guard state == .connecting || state == .active, let peer = peerId else { return }
        let direct = pc?.connectionState == .connected
        if p2p != direct { p2p = direct }
        if direct { pendingJPEG = nil; return }
        if audioActive && !relay.running { updateAudio() }
        guard let sc = secChat else { pendingJPEG = nil; return }
        var med: JSON = [:]
        var has = false
        if let a = relay.takeAudio() { med["a"] = a; has = true }
        if let v = pendingJPEG { med["v"] = v; pendingJPEG = nil; has = true }
        if video && !camOff {
            relay.takeJPEG { @Sendable j in
                guard let j = j else { return }
                Task { @MainActor in CallManager.shared.pendingJPEG = j }
            }
        }
        guard has, let js = try? JSONSerialization.data(withJSONObject: med), let txt = String(data: js, encoding: .utf8),
              let e = E2E.shared.encrypt(sc, txt) else { return }
        let pl: JSON = ["t": "rm", "s": relaySeq, "e": e]
        relaySeq += 1
        sig(peer, pl)
    }

    private func onRelay(_ p: JSON, from: String, cid: String) {
        guard state == .connecting || state == .active, cid == callId, from == peerId else { return }
        let s = p.int("s") ?? 0
        if s <= relayRSeq && s != 0 { return }
        relayRSeq = s
        lastPeer = Date()
        if state == .connecting { becomeActive() }
        if pc?.connectionState == .connected { return }
        guard let sc = secChat, let enc = p.str("e"), E2E.isEnc(enc), let txt = E2E.shared.decrypt(sc, enc),
              let data = txt.data(using: .utf8), let med = (try? JSONSerialization.jsonObject(with: data)) as? JSON else { return }
        if let a = med.str("a") { relay.play(a) }
        if let v = med.str("v"), let d = Data(base64Encoded: v), let im = UIImage(data: d) { relayImage = im }
    }

    private func startWatchdog() {
        connectingSince = Date()
        watchdog?.invalidate()
        watchdog = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { _ in
            Task { @MainActor in CallManager.shared.checkPeerAlive() }
        }
    }

    private var connectingSince = Date()

    /// Звонок не должен «зависать»: не соединились за 30 секунд или собеседник пропал — завершаем
    private func checkPeerAlive() {
        if state == .connecting {
            if Date().timeIntervalSince(connectingSince) > 30 {
                if let p = peerId { sig(p, ["t": "hangup"]) }
                end("missed", why: "connect_timeout")
                AppModel.shared.say("Не удалось соединиться")
            }
            return
        }
        guard state == .active else { return }
        let connected = pc?.connectionState == .connected
        let silent = Date().timeIntervalSince(lastPeer)
        if (onHold || peerHold) && silent < 600 { return }
        if !connected && downSince == nil { startReconnect(fast: false) }
        let down = downSince.map { Date().timeIntervalSince($0) } ?? 0
        if (!connected && down > 45) || (!connected && silent > 45) || silent > 60 {
            if let p = peerId { sig(p, ["t": "hangup"]) }
            end("ended", why: "peer_lost")
            AppModel.shared.say("Связь с собеседником потеряна")
        }
    }

    // MARK: - RTCPeerConnectionDelegate

    nonisolated func peerConnection(_ peerConnection: RTCPeerConnection, didChange stateChanged: RTCSignalingState) {}
    nonisolated func peerConnection(_ peerConnection: RTCPeerConnection, didAdd stream: RTCMediaStream) {
        guard let v = stream.videoTracks.first else { return }
        Task { @MainActor in self.remoteVideo = v }
    }
    nonisolated func peerConnection(_ peerConnection: RTCPeerConnection, didRemove stream: RTCMediaStream) {}
    nonisolated func peerConnectionShouldNegotiate(_ peerConnection: RTCPeerConnection) {}
    nonisolated func peerConnection(_ peerConnection: RTCPeerConnection, didChange newState: RTCIceConnectionState) {}
    nonisolated func peerConnection(_ peerConnection: RTCPeerConnection, didChange newState: RTCIceGatheringState) {}
    nonisolated func peerConnection(_ peerConnection: RTCPeerConnection, didGenerate candidate: RTCIceCandidate) {
        let c: JSON = ["candidate": candidate.sdp, "sdpMid": candidate.sdpMid ?? NSNull(), "sdpMLineIndex": candidate.sdpMLineIndex]
        Task { @MainActor in
            guard self.pc === peerConnection, let peer = self.peerId else { return }
            self.sig(peer, ["t": "ice", "c": c])
        }
    }
    nonisolated func peerConnection(_ peerConnection: RTCPeerConnection, didRemove candidates: [RTCIceCandidate]) {}
    nonisolated func peerConnection(_ peerConnection: RTCPeerConnection, didOpen dataChannel: RTCDataChannel) {}
    nonisolated func peerConnection(_ peerConnection: RTCPeerConnection, didChange newState: RTCPeerConnectionState) {
        Task { @MainActor in self.connectionChanged(peerConnection, newState) }
    }
    nonisolated func peerConnection(_ peerConnection: RTCPeerConnection, didAdd rtpReceiver: RTCRtpReceiver, streams mediaStreams: [RTCMediaStream]) {
        guard let v = rtpReceiver.track as? RTCVideoTrack else { return }
        Task { @MainActor in
            self.remoteVideo = v
            if !self.video && self.state == .active { self.video = true; self.speaker = !self.headset; self.applySpeaker() }
        }
    }

    // MARK: - CXProviderDelegate (системный экран звонка)

    nonisolated func providerDidReset(_ provider: CXProvider) {
        Task { @MainActor in
            self.log("cx_reset")
            // сброс системного экрана звонка: для текущего звонка продолжаем без него, следующий снова попробует
            let hadCall = self.uuid != nil
            self.uuid = nil
            guard hadCall else { return }
            self.callKitBroken = true
            if self.state == .incoming {
                // системный экран звонка не работает на этом iPhone — звоним своим окном
                self.startOwnRing()
                return
            }
            // уже разговариваем — продолжаем без системного экрана
            if self.state == .connecting || self.state == .active || self.state == .calling { self.manualAudio() }
            else { self.end("missed", remote: true, why: "cx_reset") }
        }
    }

    nonisolated func provider(_ provider: CXProvider, perform action: CXStartCallAction) {
        Task { @MainActor in
            self.configureAudio()
            provider.reportOutgoingCall(with: action.callUUID, startedConnectingAt: nil)
            self.updateSystemContact(action.callUUID)
            action.fulfill()
        }
    }

    nonisolated func provider(_ provider: CXProvider, perform action: CXAnswerCallAction) {
        Task { @MainActor in
            self.log("cx_answer")
            BackgroundKeeper.shared.stop()
            self.configureAudio()
            action.fulfill()
            await self.acceptCall()
        }
    }

    nonisolated func provider(_ provider: CXProvider, perform action: CXEndCallAction) {
        Task { @MainActor in
            self.log("cx_end", ["mine": self.uuid == action.callUUID, "ago": self.answeredAt.map { Date().timeIntervalSince($0) } ?? -1])
            if self.uuid == action.callUUID {
                self.uuid = nil
                if self.state == .incoming { self.reject() }
                else if let a = self.answeredAt, Date().timeIntervalSince(a) < 5,
                        UIApplication.shared.applicationState == .active {
                    // система сбросила вызов сама сразу после ответа — звонок не рвём, звук включаем сами
                    self.manualAudio()
                } else if self.state != .idle { self.hangup() }
            }
            action.fulfill()
        }
    }

    nonisolated func provider(_ provider: CXProvider, perform action: CXSetHeldCallAction) {
        Task { @MainActor in
            self.log("cx_hold", ["on": action.isOnHold])
            if self.uuid == action.callUUID { self.systemHeld = action.isOnHold; self.setHold(self.systemHeld || self.interrupted, tellPeer: true) }
            action.fulfill()
        }
    }

    nonisolated func provider(_ provider: CXProvider, perform action: CXSetMutedCallAction) {
        Task { @MainActor in
            self.muted = action.isMuted
            self.syncMic()
            action.fulfill()
        }
    }

    nonisolated func provider(_ provider: CXProvider, didActivate audioSession: AVAudioSession) {
        RTCAudioSession.sharedInstance().audioSessionDidActivate(audioSession)
        Task { @MainActor in
            self.audioActive = true
            self.updateAudio()
            self.applySpeaker()
            CallTones.shared.resume()
        }
    }

    nonisolated func provider(_ provider: CXProvider, didDeactivate audioSession: AVAudioSession) {
        RTCAudioSession.sharedInstance().audioSessionDidDeactivate(audioSession)
        RTCAudioSession.sharedInstance().isAudioEnabled = false
        Task { @MainActor in
            let cm = CallManager.shared
            cm.audioActive = false
            cm.relay.stopAudio()
            // системный звонок закрылся, а разговор продолжается — возвращаем звук
            guard cm.uuid == nil, cm.state == .connecting || cm.state == .active else { return }
            try? await Task.sleep(nanoseconds: 300_000_000)
            if cm.state == .connecting || cm.state == .active { cm.manualAudio() }
        }
    }
}
