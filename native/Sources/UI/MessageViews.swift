import SwiftUI
import Combine
import AVKit
import AVFoundation
import Photos

struct VoiceView: View {
    let m: Message
    let mine: Bool
    @ObservedObject private var player = AudioPlayer.shared
    @State private var text: String?

    private var isCurrent: Bool { player.currentId == m.id }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                Button {
                    if let u = m.mediaURL { player.toggle(id: m.id, url: u, chatId: m.chatId, senderId: m.senderId, duration: Double(m.duration)); Listened.mark(m, mine: mine) }
                } label: {
                    Image(systemName: isCurrent && player.playing ? "pause.fill" : "play.fill")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 42, height: 42)
                        .background(Circle().fill(mine ? Color.white.opacity(0.25) : Theme.a1))
                }
                .overlay {
                    if let u = m.mediaURL.flatMap(URL.init(string:)) { IncomingRing(url: u, pending: isCurrent && player.playing && player.position == 0) }
                }
                .disabled(m.mediaURL == nil)
                VStack(alignment: .leading, spacing: 5) {
                    WaveBars(wave: m.wave, progress: isCurrent ? player.progress : 0, mine: mine)
                    HStack(spacing: 5) {
                        Text(isCurrent && player.position > 0 ? Fmt.duration(player.position) : Fmt.duration(m.duration))
                            .font(.caption).foregroundColor(mine ? .white.opacity(0.75) : Theme.muted)
                        if Listened.unheard(m, mine: mine) { UnheardDot(mine: mine) }
                        if isCurrent {
                            Button { player.cycleSpeed() } label: {
                                Text(player.speed == 1.25 ? "1,25×" : player.speed == 1.5 ? "1,5×" : player.speed == 2 ? "2×" : "1×").font(.system(size: 11, weight: .semibold)).foregroundColor(mine ? .white : Theme.a1)
                                    .padding(.horizontal, 6).padding(.vertical, 3).background((mine ? Color.white : Theme.a1).opacity(0.13), in: Capsule())
                            }.buttonStyle(.plain).accessibilityLabel("Скорость голосового")
                        }
                    }
                    .animation(.spring(response: 0.3), value: Listened.unheard(m, mine: mine))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                TranscribeButton(m: m, mine: mine, ext: "m4a", text: $text)
            }
            if let t = text {
                Text(t).font(.system(size: 15)).foregroundColor(mine ? .white : Theme.text).fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(minWidth:0,idealWidth:252,maxWidth:252,alignment:.leading)
        .task(id: m.mediaURL) {
            guard !mine, let u = m.mediaURL.flatMap(URL.init(string:)),
                  !["webm","ogg","opus"].contains(u.pathExtension.lowercased()),
                  AutoDownloadSettings.shared.allow(.voice, bytes: m.fileSize) else { return }
            _ = await FileStore.shared.fetch(u, .voice)
        }
    }
}

/// Кнопка расшифровки справа от голосового или кружка; со значком замка, пока нет Premium
struct TranscribeButton: View {
    let m: Message
    let mine: Bool
    let ext: String
    @Binding var text: String?
    @EnvironmentObject var model: AppModel
    @State private var busy = false
    @State private var showOffer = false

    var body: some View {
        Button {
            if !model.isPremium { showOffer = true; return }
            if text != nil { text = nil; return }
            guard let u = m.mediaURL, !busy else { return }
            busy = true
            Task {
                switch await Transcriber.run(urlString: u, ext: ext) {
                case .success(let t): text = t
                case .failure(let e): model.say(e.localizedDescription)
                }
                busy = false
            }
        } label: {
            ZStack {
                if busy { ProgressView().tint(mine ? .white : Theme.a1) }
                else {
                    HStack(spacing: 1) {
                        Image(systemName: "arrow.right").font(.system(size: 10, weight: .bold))
                        Text("A").font(.system(size: 15, weight: .heavy))
                    }
                }
            }
            .foregroundColor(mine ? .white : Theme.a1)
            .frame(width: 38, height: 32)
            .background(RoundedRectangle(cornerRadius: 11).fill(mine ? Color.white.opacity(0.2) : Theme.a1.opacity(0.14)))
            .overlay(alignment: .bottomTrailing) {
                if !model.isPremium { Image(systemName: "lock.fill").font(.system(size: 9, weight: .bold)).foregroundColor(mine ? .white : Theme.a1).padding(.trailing, 4).padding(.bottom, 3) }
            }
        }
        .buttonStyle(BouncyButtonStyle())
        .sheet(isPresented: $showOffer) {
            TranscriptionPremiumOffer { showOffer = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { model.askPremium() } }
                .presentationDetents([.height(470), .large])
                .presentationDragIndicator(.visible)
        }
    }
}

private struct TranscriptionPremiumOffer: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var example = false
    @State private var appeared = false
    let openPremium: () -> Void
    var body: some View {
        ScrollView {
            VStack(spacing: 13) {
                HStack { Spacer(); Button { dismiss() } label: { Image(systemName: "xmark.circle.fill").font(.title2).foregroundColor(Theme.muted) } }
                Image(systemName: "text.quote").font(.system(size: 35, weight: .semibold)).foregroundColor(.white)
                    .frame(width: 76, height: 76)
                    .background(RoundedRectangle(cornerRadius: 25).fill(LinearGradient(colors: [Color(hex: 0xB69AFF), Color(hex: 0x7652D0)], startPoint: .topLeading, endPoint: .bottomTrailing)))
                    .scaleEffect(appeared || reduced ? 1 : 0.55)
                Text("✦ LUMO PREMIUM").font(.system(size: 11, weight: .bold)).foregroundColor(Theme.a1)
                Text("Голосовые. Теперь и текстом.").font(.system(size: 25, weight: .bold)).foregroundColor(Theme.text).multilineTextAlignment(.center)
                Text("Читай голосовые сообщения, когда неудобно их слушать. Расшифровка доступна с Lumo Premium.").font(.subheadline).foregroundColor(Theme.muted).multilineTextAlignment(.center)
                VStack(alignment: .leading, spacing: 9) {
                    HStack { Image(systemName: "waveform"); Spacer(); Text("0:12") }.foregroundColor(Theme.a1)
                    Divider()
                    if example { Text("ПРИМЕР РАСШИФРОВКИ").font(.caption2.bold()).foregroundColor(Theme.a1); Text("Давай встретимся завтра вечером. Я как раз хотел кое-что тебе рассказать.").font(.footnote).foregroundColor(Theme.text) }
                    else { HStack { Text("Давай встретимся завтра вечером…").font(.footnote).foregroundColor(Theme.muted).blur(radius: 3); Spacer(); Button("Пример") { withAnimation(.easeInOut(duration: 0.2)) { example = true } }.font(.caption.bold()).foregroundColor(Theme.a1) } }
                }.padding(12).background(Theme.bg, in: RoundedRectangle(cornerRadius: 16))
                Button(action: openPremium) { Text("✦ Открыть Premium").font(.headline).foregroundColor(.white).frame(maxWidth: .infinity).padding(14).background(RoundedRectangle(cornerRadius: 16).fill(Theme.accent)) }.buttonStyle(BouncyButtonStyle())
                Button("Не сейчас") { dismiss() }.foregroundColor(Theme.muted)
            }.padding(.horizontal, 22).padding(.bottom, 20).padding(.top, 8)
        }.background(Theme.panel.ignoresSafeArea()).onAppear { withAnimation(reduced ? nil : .spring(response: 0.42, dampingFraction: 0.72)) { appeared = true } }
    }
}

struct WaveBars: View {
    let wave: [Int]
    let progress: Double
    let mine: Bool

    var body: some View {
        let src = wave.isEmpty ? Array(repeating: 6, count: 40) : wave
        GeometryReader { g in
            let n = max(1, Int(g.size.width / 4.5))
            HStack(alignment: .center, spacing: 2) {
                ForEach(0..<n, id: \.self) { i in
                    let v = src[min(src.count - 1, i * src.count / n)]
                    let done = Double(i) / Double(n) < progress
                    Capsule()
                        .fill(mine ? (done ? Color.white : Color.white.opacity(0.45)) : (done ? Theme.a1 : Theme.muted.opacity(0.45)))
                        .frame(width: 2.5, height: 4 + CGFloat(min(31, max(0, v))) / 31 * 20)
                }
            }
            .frame(width: g.size.width, height: g.size.height, alignment: .leading)
        }
        .frame(height: 24)
    }
}

/// Видео в пузыре: пропорции как у самого видео; короткие (до 30 с) скачиваются и сами играют по кругу без звука.
/// Нажатие открывает видео на весь экран — с начала и со звуком.
struct VideoThumb: View {
    let url: URL
    var dur: Double = 0
    var autoplay = false
    var bytes: Int? = nil
    var tile = false
    var open: (() -> Void)? = nil
    @Environment(\.scenePhase) private var phase
    @State private var thumb: UIImage?
    @State private var player: AVQueuePlayer?
    @State private var looper: AVPlayerLooper?
    @State private var local: URL?
    @State private var duration: Double = 0
    @State private var visible = false
    @State private var loading = false
    @State private var manual = false

    private var height: CGFloat {
        guard let t = thumb, t.size.width > 0 else { return 180 }
        return min(360, max(140, 250 * t.size.height / t.size.width))
    }

    private var surface: some View {
        Color.black.opacity(0.14)
            .overlay {
                if let t = thumb { Image(uiImage: t).resizable().scaledToFill() }
            }
            .overlay { if let p = player { PlayerLayerView(player: p).allowsHitTesting(false) } }
            .overlay {
                if loading { IncomingRing(url: url, pending: true, side: 50) }
                else if player == nil {
                    Image(systemName: local == nil && autoplay ? "arrow.down" : "play.fill")
                        .font(.system(size: 19, weight: .bold)).foregroundColor(.white)
                        .frame(width: 46, height: 46).background(Circle().fill(Color.black.opacity(0.45)))
                }
            }
            .overlay(alignment: .topLeading) {
                if duration > 0 || dur > 0 {
                    HStack(spacing: 4) {
                        Text(Fmt.duration(duration > 0 ? duration : dur)).monospacedDigit()
                        if player != nil { Image(systemName: "speaker.slash.fill").font(.system(size: 9, weight: .bold)) }
                    }
                    .font(.system(size: 11, weight: .semibold)).foregroundColor(.white)
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .background(Capsule().fill(Color.black.opacity(0.45))).padding(6)
                }
            }
            .clipped().contentShape(Rectangle())
    }

    var body: some View {
        Group {
            if tile { surface }
            else { surface.frame(minWidth: 0, idealWidth: 250, maxWidth: 250).frame(height: height)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous)) }
        }
        .clipVisibility { visible = $0 }
        .task(id: url) {
            if !autoplay { thumb = await Media.thumbnail(url); return }
            await prepare()
        }
        .task(id: visible && phase == .active && duration > 0 && duration <= 20 && local != nil) {
            guard visible, phase == .active, duration > 0, duration <= 20, let file = local else { stop(); return }
            try? await Task.sleep(nanoseconds: 120_000_000)
            guard !Task.isCancelled, player == nil else { return }
            let q = AVQueuePlayer()
            q.isMuted = true
            q.preventsDisplaySleepDuringVideoPlayback = false
            looper = AVPlayerLooper(player: q, templateItem: AVPlayerItem(url: file))
            if let t = ClipPosition.read(file), t > 0, t < duration {
                q.seek(to: CMTime(seconds: t, preferredTimescale: 600), toleranceBefore: .zero, toleranceAfter: .zero) { _ in }
            }
            player = q
            q.play()
        }
        .onDisappear { stop() }
        .simultaneousGesture(TapGesture().onEnded {
            guard let open else { return }
            if local == nil && !loading && !manual {
                manual = true
                Task { await prepare() }
            } else {
                if let file = local, let p = player { ClipPosition.remember(p.currentTime().seconds, for: file) }
                open()
            }
        })
    }

    private func stop() {
        if let p = player {
            p.pause()
            if let file = local { ClipPosition.remember(p.currentTime().seconds, for: file) }
        }
        looper?.disableLooping()
        looper = nil
        player = nil
    }

    private func prepare() async {
        var file = url.isFileURL ? url : MediaCache.shared.local(url)
        if file == nil {
            guard manual || AutoDownloadSettings.shared.allow(.video, bytes: bytes) else { return }
            loading = true
            file = await MediaCache.shared.fetch(url)
            loading = false
        }
        guard !Task.isCancelled, let file, file.isFileURL else { manual = false; return }
        local = file
        let d = (try? await AVURLAsset(url: file).load(.duration))?.seconds ?? 0
        guard !Task.isCancelled else { return }
        if d.isFinite && d > 0 { duration = d }
        thumb = await Media.thumbnail(file)
    }
}

struct PlayerLayerView: UIViewRepresentable {
    let player: AVPlayer
    var fill = true

    final class V: UIView {
        override class var layerClass: AnyClass { AVPlayerLayer.self }
        var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
    }

    func makeUIView(context: Context) -> V {
        let v = V()
        v.playerLayer.player = player
        v.playerLayer.videoGravity = fill ? .resizeAspectFill : .resizeAspect
        return v
    }

    func updateUIView(_ v: V, context: Context) { v.playerLayer.player = player }
}

/// Видеосообщение-кружок: нажали — играет прямо в чате
struct VideoNoteView: View {
    let url: URL
    let message: Message
    var onPlay: (() -> Void)? = nil
    private let mp = MiniNotePlayer.shared
    @State private var activePlayer: AVPlayer?
    @State private var thumb: UIImage?
    @State private var progress: Double = 0
    @State private var paused = false
    private var side: CGFloat { activePlayer == nil ? 210 : min(UIScreen.main.bounds.width - 70, 310) }

    var body: some View {
        ZStack {
            if let p = activePlayer { PlayerLayerView(player: p) }
            else if let t = thumb { Image(uiImage: t).resizable().scaledToFill() }
            else { Theme.panel }
            if activePlayer == nil || paused {
                Image(systemName: "play.fill").font(.system(size: 26, weight: .bold)).foregroundColor(.white)
                    .frame(width: 58, height: 58).background(Circle().fill(Color.black.opacity(0.4)))
            }
        }
        .aspectRatio(1,contentMode:.fit).frame(minWidth:0,idealWidth:side,maxWidth:side)
        .clipShape(Circle())
        .overlay { IncomingRing(url: url, side: 58) }
        .overlay(Circle().stroke(Theme.accent, lineWidth: 3).opacity(activePlayer == nil ? 1 : 0.35))
        .overlay(Circle().trim(from: 0, to: progress).stroke(.white.opacity(0.9), style: StrokeStyle(lineWidth: 3.5, lineCap: .round)).rotationEffect(.degrees(-90)).padding(1.5))
        .contentShape(Circle())
        .onTapGesture {
            if mp.messageId == message.id, mp.player != nil { mp.toggle() }
            else { mp.play(url, messageId: message.id, chatId: message.chatId, senderId: message.senderId, inline: true); onPlay?() }
        }
        .onReceive(mp.$player) { p in
            let selected = mp.messageId == message.id ? p : nil
            if activePlayer !== selected {
                withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) { activePlayer = selected }
                if selected != nil { mp.inlineVisible = true }
                else { progress = 0; paused = false }
            }
        }
        .onReceive(mp.$progress) { v in if activePlayer != nil { progress = v } }
        .onReceive(mp.$paused) { v in if activePlayer != nil { paused = v } }
        .onAppear {
            if mp.messageId == message.id, let p = mp.player {
                activePlayer = p; progress = mp.progress; paused = mp.paused; mp.inlineVisible = true
            }
        }
        .onDisappear {
            if mp.messageId == message.id { mp.inlineVisible = false }
        }
        .task {
            if MediaCache.shared.local(url) != nil || AutoDownloadSettings.shared.current.enabled {
                let file = await MediaCache.shared.fetch(url)
                if file.isFileURL { thumb = await Media.thumbnail(file) }
            }
        }
    }
}

/// Сохранение фото и видео прямо в галерею
@MainActor
enum Gallery {
    static func saveImage(_ url: URL) async {
        let m = AppModel.shared
        var img = ImageCache.shared.get(url)
        if img == nil, let (d, _) = try? await URLSession.shared.data(from: url.px) { img = UIImage(data: d) }
        guard let image = img else { m.say("Не удалось сохранить"); return }
        guard await ok() else { m.say("Нет доступа к галерее: разрешите в настройках"); return }
        do {
            try await PHPhotoLibrary.shared().performChanges { PHAssetChangeRequest.creationRequestForAsset(from: image) }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            m.say("Сохранено в галерею")
        } catch { m.say("Не удалось сохранить") }
    }
    static func saveVideo(_ url: URL) async {
        let m = AppModel.shared
        guard await ok() else { m.say("Нет доступа к галерее: разрешите в настройках"); return }
        m.say("Сохраняю…")
        do {
            let (tmp, _) = try await URLSession.shared.download(from: url.px)
            let dst = FileManager.default.temporaryDirectory.appendingPathComponent("lumo-\(UUID().uuidString).mp4")
            try? FileManager.default.removeItem(at: dst)
            try FileManager.default.moveItem(at: tmp, to: dst)
            try await PHPhotoLibrary.shared().performChanges { PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: dst) }
            try? FileManager.default.removeItem(at: dst)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            m.say("Сохранено в галерею")
        } catch { m.say("Не удалось сохранить") }
    }
    private static func ok() async -> Bool {
        let st = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        if st == .authorized || st == .limited { return true }
        let n = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        return n == .authorized || n == .limited
    }
}

struct ImageScreen: View {
    let url: URL
    var source: Message? = nil
    var protected = false
    @Environment(\.dismiss) private var dismiss
    @State private var scale: CGFloat = 1
    @State private var last: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var controlsVisible = true
    @State private var sharing: ShareImageItem?
    @State private var forwarding = false
    @State private var failed = false

    var body: some View {
        VStack(spacing:10) {
            HStack {
                HeroGlassButton(icon:"xmark",light:true) { dismiss() }.accessibilityLabel("Закрыть")
                Spacer()
                if !protected {
                    HeroGlassButton(icon:"arrow.down.to.line",light:true) { Task { await Gallery.saveImage(url) } }.accessibilityLabel("Сохранить")
                }
            }
            .opacity(controlsVisible ? 1 : 0).allowsHitTesting(controlsVisible)
            GeometryReader { geo in
            CachedImage(url: url) { img in img.resizable().scaledToFit() } placeholder: { IncomingRing(url: url, pending: true) }
                .frame(width:geo.size.width,height:geo.size.height)
                .scaleEffect(scale)
                .offset(offset)
                .gesture(MagnificationGesture()
                    .onChanged { v in scale = max(1, min(5, last * v)) }
                    .onEnded { _ in last = scale; if scale <= 1 { withAnimation(Motion.snappy) { offset = .zero } } })
                .simultaneousGesture(DragGesture()
                    .onChanged { v in offset = v.translation }
                    .onEnded { v in
                        if scale <= 1 && v.translation.height > 120 { dismiss() }
                        else if scale <= 1 { withAnimation(Motion.snappy) { offset = .zero } }
                    })
                .onTapGesture(count: 2) { withAnimation(Motion.snappy) { scale = scale > 1 ? 1 : 2.5; last = scale; offset = .zero } }
                .onTapGesture { withAnimation(.easeOut(duration: 0.18)) { controlsVisible.toggle() } }
            }.clipShape(RoundedRectangle(cornerRadius:18))
            if !protected {
                HStack(spacing:20) {
                    if source != nil {
                        HeroGlassButton(icon:"arrowshape.turn.up.right",light:true) { forwarding = true }.accessibilityLabel("Переслать в Люмо")
                    }
                    HeroGlassButton(icon:"square.and.arrow.up",light:true) {
                        Task {
                            if let image = await ImageCache.shared.load(url) { sharing = ShareImageItem(item:image) }
                            else { failed = true }
                        }
                    }.accessibilityLabel("Поделиться фото")
                }
                .opacity(controlsVisible ? 1 : 0).allowsHitTesting(controlsVisible)
            }
        }
        .padding(.horizontal,14).padding(.vertical,10)
        .background(Color.black.ignoresSafeArea())
        .alert("Не удалось загрузить фото",isPresented:$failed) { Button("OK") {} }
        .sheet(item:$sharing) { ShareSheet(items:[$0.item]) }
        .sheet(isPresented:$forwarding) {
            if let source { ForwardView(messages:[source]).environmentObject(AppModel.shared) }
        }
    }
}

/// Кружок в маленьком окошке справа сверху (как в Telegram) — проигрывается поверх приложения
@MainActor
final class MiniNotePlayer: ObservableObject {
    static let shared = MiniNotePlayer()
    @Published var player: AVPlayer?
    @Published var progress: Double = 0
    @Published var paused = false
    @Published var inlineVisible = false
    private(set) var messageId: Int?
    private(set) var chatId: String?
    private(set) var senderId: String?
    @Published private(set) var speed: Float = 1
    private var speedKey: String { "lm_voice_speed_" + (AppModel.shared.myId ?? "local") }
    private var observer: Any?
    private var endObs: NSObjectProtocol?

    func play(_ url: URL, messageId: Int? = nil, chatId: String? = nil, senderId: String? = nil, inline: Bool = false) {
        stop()
        self.messageId = messageId; self.chatId = chatId; self.senderId = senderId; self.inlineVisible = inline
        let saved = UserDefaults.standard.float(forKey: speedKey)
        speed = [Float(1), 1.25, 1.5, 2].contains(saved) ? saved : 1
        AudioPlayer.shared.stop()
        if AudioManager.shared.playing { AudioManager.shared.pause() }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
        let p = AVPlayer(url: MediaCache.shared.local(url) ?? url.px)
        if MediaCache.shared.local(url) == nil { Task { _ = await MediaCache.shared.fetch(url) } }
        observer = p.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.25, preferredTimescale: 600), queue: .main) { @Sendable t in
            Task { @MainActor in
                let mp = MiniNotePlayer.shared
                guard mp.player === p, let d = p.currentItem?.duration.seconds, d.isFinite, d > 0 else { return }
                mp.progress = min(1, max(0, t.seconds / d))
            }
        }
        endObs = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: p.currentItem, queue: .main) { @Sendable _ in
            Task { @MainActor in if MiniNotePlayer.shared.player === p { MiniNotePlayer.shared.stop() } }
        }
        paused = false
        progress = 0
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { player = p }
        p.playImmediately(atRate: speed)
    }

    func toggle() {
        guard let p = player else { return }
        if !paused { p.pause(); paused = true } else { p.playImmediately(atRate: speed); paused = false }
    }

    func cycleSpeed() {
        speed = speed == 1 ? 1.25 : speed == 1.25 ? 1.5 : speed == 1.5 ? 2 : 1
        UserDefaults.standard.set(speed, forKey: speedKey)
        if !paused { player?.rate = speed }
    }

    func seek(_ fraction: Double) {
        guard let p = player, let d = p.currentItem?.duration.seconds, d.isFinite, d > 0 else { return }
        let f = min(1, max(0, fraction))
        p.seek(to: CMTime(seconds: d * f, preferredTimescale: 600)); progress = f
    }

    func stop() {
        if let o = observer { player?.removeTimeObserver(o) }
        observer = nil
        if let e = endObs { NotificationCenter.default.removeObserver(e) }
        endObs = nil
        player?.pause()
        withAnimation(.easeOut(duration: 0.2)) { player = nil }
        progress = 0; paused = false; inlineVisible = false; messageId = nil; chatId = nil; senderId = nil
    }
}

struct MiniNoteOverlay: View {
    @EnvironmentObject private var model: AppModel
    @ObservedObject private var mp = MiniNotePlayer.shared
    @State private var drag: CGFloat = 0

    var body: some View {
        if let p = mp.player, model.loggedIn, model.tab != .chats {
            ZStack(alignment: .topTrailing) {
                ZStack {
                    PlayerLayerView(player: p)
                        .frame(width: 150, height: 150)
                        .clipShape(Circle())
                    Circle().trim(from: 0, to: mp.progress)
                        .stroke(Color.white.opacity(0.9), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 146, height: 146)
                    if mp.paused {
                        Image(systemName: "play.fill").font(.system(size: 26, weight: .bold)).foregroundColor(.white)
                            .frame(width: 54, height: 54).background(Circle().fill(Color.black.opacity(0.4)))
                    }
                }
                .shadow(color: .black.opacity(0.35), radius: 12, y: 4)
                .onTapGesture { mp.toggle() }
                Button { mp.stop() } label: {
                    Image(systemName: "xmark").font(.system(size: 11, weight: .bold)).foregroundColor(.white)
                        .frame(width: 26, height: 26).background(Circle().fill(Color.black.opacity(0.6)))
                }
                .offset(x: 4, y: -4)
            }
            .offset(x: drag)
            .opacity(1 - min(0.8, Double(drag / 220)))
            .gesture(DragGesture(minimumDistance: 12).onChanged { v in
                drag = max(0, v.translation.width)
            }.onEnded { v in
                if v.translation.width > 65 || v.predictedEndTranslation.width > 130 {
                    withAnimation(.easeOut(duration: 0.18)) { drag = 220; mp.stop() }
                }
                withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { drag = 0 }
            })
            .padding(.top, 54).padding(.trailing, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            .transition(.scale(scale: 0.3, anchor: .topTrailing).combined(with: .opacity))
            .onAppear { drag = 0 }
        }
    }
}


/// Глобальная плашка голосового, независимая от навигации.
struct VoicePlaybackBar: View {
    @EnvironmentObject private var model: AppModel
    @ObservedObject private var audio = AudioPlayer.shared
    @ObservedObject private var note = MiniNotePlayer.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var excludingChat: String? = nil
    var inFolders = false
    private var isVideo: Bool { note.player != nil && note.messageId != nil }
    private var activeId: Int? { isVideo ? note.messageId : audio.currentId }
    private var activeChat: String? { isVideo ? note.chatId : audio.chatId }
    private var activeSender: String? { isVideo ? note.senderId : audio.senderId }
    private var playing: Bool { isVideo ? !note.paused : audio.playing }
    private var speed: Float { isVideo ? note.speed : audio.speed }
    private var progress: Double { isVideo ? note.progress : audio.progress }
    private var visible: Bool { activeId != nil && activeChat != nil && activeChat != excludingChat && model.loggedIn }
    private func toggle() { if isVideo { note.toggle() } else if audio.playing { audio.pause() } else { audio.resume() } }
    private func close() { if isVideo { note.stop() } else { audio.stop() } }
    private func cycle() { if isVideo { note.cycleSpeed() } else { audio.cycleSpeed() } }
    private func seek(_ f: Double) { if isVideo { note.seek(f) } else { audio.seek(f) } }

    var body: some View {
        VStack(spacing: 0) {
            if visible, let id = activeId, let chat = activeChat {
                VStack(spacing: 0) {
                    if inFolders { Rectangle().fill(Theme.line).frame(height: 0.5) }
                    ZStack(alignment: .bottomLeading) {
                        HStack(spacing: 2) {
                            if isVideo, let p = note.player, !note.inlineVisible || model.path.last != chat {
                                PlayerLayerView(player: p).frame(width: 34, height: 34).clipShape(Circle()).allowsHitTesting(false)
                            }
                            Button { toggle() } label: {
                                Image(systemName: playing ? "pause.fill" : "play.fill")
                                    .font(.system(size: 19, weight: .bold)).foregroundColor(Theme.text)
                                    .frame(width: 44, height: 44)
                            }.buttonStyle(.plain).accessibilityLabel(playing ? "Пауза" : "Продолжить")
                            Button {
                                model.pendingJump = id
                                if model.tab != .chats || model.path.last != chat { model.open(chat) }
                            } label: {
                                VStack(spacing: 2) {
                                    Text(model.displayName(activeSender)).font(.system(size: 14, weight: .medium)).foregroundColor(Theme.text).lineLimit(1)
                                    Text(isVideo ? "Видеосообщение" : "Голосовое сообщение").font(.system(size: 12)).foregroundColor(Theme.muted).lineLimit(1)
                                }.frame(maxWidth: .infinity).contentShape(Rectangle())
                            }.buttonStyle(.plain)
                            Button { cycle() } label: {
                                VStack(spacing: 2) {
                                    HStack(spacing: 2) { ForEach(0..<3) { i in Capsule().frame(width: CGFloat(3+i*2), height: 1.5) } }
                                    Text(speed == 1.25 ? "1,25×" : speed == 1.5 ? "1,5×" : speed == 2 ? "2×" : "1×").font(.system(size: 13, weight: .medium))
                                    HStack(spacing: 2) { ForEach(0..<3) { i in Capsule().frame(width: CGFloat(3+i*2), height: 1.5) } }
                                }.foregroundColor(Theme.muted).frame(width: 38, height: 44)
                            }.buttonStyle(.plain).accessibilityLabel("Скорость")
                            Button { close() } label: {
                                Image(systemName: "xmark").font(.system(size: 16, weight: .medium)).foregroundColor(Theme.text).frame(width: 38, height: 44)
                            }.buttonStyle(.plain).accessibilityLabel("Закрыть плеер")
                        }.padding(.horizontal, 5).frame(height: 48)
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Rectangle().fill(Color.clear)
                                Rectangle().fill(Theme.text).frame(width: max(0, min(g.size.width, g.size.width * progress)), height: 2)
                            }.frame(maxHeight: .infinity, alignment: .bottom)
                                .contentShape(Rectangle())
                                .gesture(DragGesture(minimumDistance: 0).onEnded { v in seek(Double(v.location.x / max(1, g.size.width))) })
                        }.frame(height: 9)
                    }
                }
                .background { if !inFolders { Color.clear.lumoGlass(Capsule()) } }
                .clipShape(RoundedRectangle(cornerRadius: inFolders ? 0 : 24))
                .padding(.horizontal, inFolders ? 0 : 14)
                .padding(.vertical, inFolders ? 0 : 4)
                .transition(reduceMotion ? .opacity : .asymmetric(insertion: .opacity.combined(with: .scale(scale: 0.86, anchor: .top)), removal: .opacity.combined(with: .scale(scale: 0.18, anchor: .top))))
            }
        }
        .clipped()
        .animation(reduceMotion ? nil : .spring(response: 0.44, dampingFraction: 0.86), value: visible)
    }
}

