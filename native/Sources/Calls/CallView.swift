import SwiftUI
import AVFoundation
import Combine
import WebRTC

/// Видео собеседника или своё (WebRTC → Metal).
/// Кадр всегда в правильных пропорциях: если пропорции экрана и видео близки — заполняем экран,
/// иначе (например, на iPad горизонтально, а у собеседника вертикальное видео) показываем целиком, без растягивания и обрезки.
struct RTCVideoView: UIViewRepresentable {
    let track: RTCVideoTrack?
    var mirror = false
    var fill = false

    final class Coordinator { var track: RTCVideoTrack? }
    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> AspectVideoView {
        let v = AspectVideoView()
        v.alwaysFill = fill
        if mirror { v.video.transform = CGAffineTransform(scaleX: -1, y: 1) }
        return v
    }

    func updateUIView(_ v: AspectVideoView, context: Context) {
        v.alwaysFill = fill
        v.video.transform = mirror ? CGAffineTransform(scaleX: -1, y: 1) : .identity
        if context.coordinator.track !== track {
            context.coordinator.track?.remove(v.video)
            track?.add(v.video)
            context.coordinator.track = track
        }
    }

    static func dismantleUIView(_ v: AspectVideoView, coordinator: Coordinator) {
        coordinator.track?.remove(v.video)
        coordinator.track = nil
    }
}

final class AspectVideoView: UIView, RTCVideoViewDelegate {
    let video = RTCMTLVideoView(frame: .zero)
    var alwaysFill = false { didSet { if oldValue != alwaysFill { setNeedsLayout() } } }
    private var size = CGSize.zero

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = true
        backgroundColor = .black
        video.videoContentMode = .scaleAspectFit
        video.delegate = self
        addSubview(video)
    }
    required init?(coder: NSCoder) { fatalError() }

    func videoView(_ videoView: RTCVideoRenderer, didChangeVideoSize s: CGSize) {
        DispatchQueue.main.async {
            guard s.width > 0, s.height > 0, s != self.size else { return }
            self.size = s
            self.setNeedsLayout()
            self.layoutIfNeeded()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let b = bounds
        guard size.width > 0, size.height > 0, b.width > 0, b.height > 0 else { video.frame = b; return }
        let vr = size.width / size.height, br = b.width / b.height
        // заполняем, только если обрежется не больше ~25% кадра
        let fill = alwaysFill || max(vr, br) / min(vr, br) < 1.34
        let scale = fill ? max(b.width / size.width, b.height / size.height) : min(b.width / size.width, b.height / size.height)
        let w = size.width * scale, h = size.height * scale
        let t = video.transform
        video.transform = .identity
        video.frame = CGRect(x: (b.width - w) / 2, y: (b.height - h) / 2, width: w, height: h)
        video.transform = t
    }
}

struct CallView: View {
    @EnvironmentObject var calls: CallManager
    @ObservedObject private var vice = ViceState.shared
    @State private var now = Date()
    /// в видеозвонке кнопки сами прячутся через 5 секунд, касание экрана возвращает их
    @State private var uiShown = true
    @State private var selfLarge = false
    private var swapped: Bool { selfLarge && (showRemote || showRelay) && calls.localVideo != nil && !calls.camOff }
    @State private var lastTouch = Date()
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    // при повторном подключении остаётся последний кадр собеседника
    private var showRemote: Bool { calls.video && calls.state == .active && (calls.p2p || calls.reconnecting) && calls.remoteVideo != nil && !calls.peerCamOff }
    private var showRelay: Bool { calls.video && calls.state == .active && !calls.p2p && calls.relayImage != nil && !calls.peerCamOff }

    @GestureState private var pull: CGFloat = 0
    private var collapse: some Gesture {
        DragGesture(minimumDistance: 12)
            .updating($pull) { v, value, _ in
                guard calls.state != .incoming, v.startLocation.y < 190,
                      v.translation.height > abs(v.translation.width) else { return }
                value = min(320, v.translation.height)
            }
            .onEnded { v in
                guard calls.state != .incoming, v.startLocation.y < 190,
                      v.translation.height > max(45, abs(v.translation.width)),
                      v.predictedEndTranslation.height > 125 || v.translation.height > 110 else { return }
                calls.minimize()
            }
    }
    var body: some View {
        ZStack {
            if vice.on {
                // временная тема: входящий — закат над океаном, разговор — ночная неоновая сетка
                if Vice.generic { EventArt(slot: "call").ignoresSafeArea() } else if calls.state == .incoming { ViceCallSunset() } else { ViceNightWall().ignoresSafeArea() }
            } else {
                RadialGradient(colors: [Theme.a1.opacity(0.48), Color(hex: 0x24243B), Color(hex: 0x11121D)],
                               center: .init(x: 0.5, y: 0.32), startRadius: 0, endRadius: 480)
                    .background(Color(hex: 0x11121D)).ignoresSafeArea()
            }
            if swapped, let lv = calls.localVideo {
                RTCVideoView(track: lv, mirror: calls.front, fill: true).ignoresSafeArea()
            } else if showRemote {
                RTCVideoView(track: calls.remoteVideo).ignoresSafeArea()
            } else if showRelay, let im = calls.relayImage {
                Image(uiImage: im).resizable().scaledToFill().ignoresSafeArea()
            }
            VStack(spacing: 14) {
                if !showRemote && !showRelay {
                    ZStack {
                        if let code = calls.callCode, calls.state == .active {
                            CallCodeBadge(code: code).transition(.scale(scale: 0.6).combined(with: .opacity))
                        }
                    }
                    .frame(height: 60)
                    if vice.on && calls.state == .incoming {
                        VicePlaque(text: calls.video ? "Входящий видеозвонок" : "Входящий звонок").scaleEffect(1.25)
                    }
                    ZStack {
                        if calls.state != .active { PulseRings(size: 130) }
                        AvatarView(name: calls.peerName, url: calls.peerAvatar, color: calls.peerColor, size: 130)
                            .overlay(Circle().stroke(vice.on ? Vice.sun : Color.white.opacity(0.35), lineWidth: vice.on ? 4 : 2))
                            .overlay(Circle().stroke(Color(hex: 0x0c0620), lineWidth: vice.on ? 2 : 0).padding(-3))
                            .shadow(color: vice.on ? Vice.pink.opacity(0.7) : Theme.a1.opacity(0.6), radius: 28)
                    }
                    .frame(height: 170)
                    if vice.on {
                        Text(calls.peerName.uppercased()).viceTitle(38).lineLimit(1).minimumScaleFactor(0.6).padding(.horizontal, 20)
                    } else {
                        Text(calls.peerName).font(.system(size: 32, weight: .semibold)).foregroundColor(.white).lineLimit(1).minimumScaleFactor(0.65).padding(.horizontal, 18)
                    }
                    if calls.state == .active && !calls.muted && !calls.onHold { SpeechBars() }
                    Text(statusLine).font(.system(size: 17, weight: .medium)).monospacedDigit().foregroundColor(.white.opacity(0.75))
                    if vice.on && calls.state == .active && banner == nil {
                        VicePlaque(text: "Отличная связь").transition(.scale.combined(with: .opacity))
                    }
                } else {
                    HStack(spacing: 5) {
                        Text(calls.peerName)
                            .lineLimit(1).truncationMode(.tail)
                        if calls.state == .active && !calls.muted && !calls.onHold { SpeechBars() }
                        Text("· " + statusLine)
                            .monospacedDigit().lineLimit(1).fixedSize()
                            .transaction { $0.animation = nil }
                        Spacer(minLength: 0)
                        if let code = calls.callCode, calls.state == .active {
                            CallCodeBadge(code: code).fixedSize()
                        }
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white).shadow(radius: 6)
                    .padding(.horizontal, 10).padding(.vertical, 10)
                    .lumoGlass(Capsule())
                    .environment(\.colorScheme, .dark)
                    .padding(.leading, 65).padding(.trailing, calls.state == .active ? 66 : 14).padding(.top, 10)
                    .opacity(hideUI ? 0 : 1)
                }
                Spacer()
                controls.padding(.bottom, 30).padding(.horizontal, 10)
                    .opacity(hideUI ? 0 : 1)
                    .offset(y: hideUI ? 40 : 0)
                    .allowsHitTesting(!hideUI)
            }
            VStack {
                if let b = banner {
                    HStack(spacing: 10) {
                        if b.spinner { ProgressView().tint(.white) }
                        else { Image(systemName: b.icon).font(.system(size: 16, weight: .semibold)).foregroundColor(b.color) }
                        Text(b.text).font(.system(size: 15, weight: .semibold)).foregroundColor(.white)
                    }
                    .padding(.horizontal, 18).padding(.vertical, 11)
                    .background(.ultraThinMaterial, in: Capsule())
                    .environment(\.colorScheme, .dark)
                    .padding(.top, 8)
                    .id(b.text)
                    .transition(.move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.9)))
                }
                Spacer()
            }
            .allowsHitTesting(false)
            // стрелка вниз — свернуть звонок, разговор продолжается
            if calls.state != .incoming {
                VStack {
                    HStack {
                        Button { calls.minimize() } label: {
                            Image(systemName: "chevron.down").font(.system(size: 17, weight: .bold)).foregroundColor(.white)
                                .frame(width: 44, height: 44).lumoGlass(Circle(), interactive: true)
                                .environment(\.colorScheme, .dark)
                        }
                        .buttonStyle(BouncyButtonStyle())
                        .padding(.leading, 16).padding(.top, 6)
                        Spacer()
                        if calls.state == .active, let session = calls.callId, let peer = calls.peerId {
                            ExpandCallButton(session: session, peer: peer)
                                .id(session)
                                .padding(.trailing, 16).padding(.top, 6)
                        }
                    }
                    Spacer()
                }
                .opacity(hideUI ? 0 : 1)
                .animation(.easeInOut(duration: 0.3), value: hideUI)
            }
            if calls.video, let lv = calls.localVideo, !calls.camOff, calls.state != .incoming {
                VStack {
                    HStack {
                        Spacer()
                        Group {
                            if swapped {
                                if showRemote { RTCVideoView(track: calls.remoteVideo, fill: true) }
                                else if let im = calls.relayImage { Image(uiImage: im).resizable().scaledToFill() }
                            } else { RTCVideoView(track: lv, mirror: calls.front, fill: true) }
                        }
                            .frame(width: 112, height: 160)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.3)))
                            .contentShape(Rectangle())
                            .onTapGesture { if showRemote || showRelay { selfLarge.toggle(); touch() } }
                            .padding(.trailing, 16).padding(.top, 78)
                    }
                    Spacer()
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { touch() }
        .onReceive(tick) {
            now = $0
            if (showRemote || showRelay) && uiShown && now.timeIntervalSince(lastTouch) > 5 {
                withAnimation(.easeInOut(duration: 0.45)) { uiShown = false }
            }
        }
        .onChange(of: calls.state) { if $0 == .idle { selfLarge = false } }
        .background(Color(hex: 0x11121D).ignoresSafeArea())
        .scaleEffect(1 - pull / 1100, anchor: .top)
        .offset(y: pull)
        .animation(pull == 0 ? .spring(response: 0.36, dampingFraction: 0.76) : nil, value: pull)
        .simultaneousGesture(collapse)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: banner?.text)
        .animation(.spring(response: 0.45, dampingFraction: 0.7), value: calls.callCode)
        .background(Color(hex: 0x11121D).ignoresSafeArea())
        .preferredColorScheme(.dark)
        .statusBarHidden(showRemote || showRelay)
    }

    /// Плашка состояния связи (по важности): удержание, нет интернета, повторное подключение, плохое соединение
    private var banner: (text: String, icon: String, color: Color, spinner: Bool)? {
        guard calls.state == .active || calls.state == .connecting else { return nil }
        if calls.onHold { return ("Звонок на удержании", "pause.circle.fill", .white, false) }
        if calls.peerHold { return ("Собеседник на удержании", "pause.circle.fill", .white, false) }
        if calls.offline { return ("Нет интернета", "wifi.slash", Theme.danger, false) }
        if calls.reconnecting { return ("Повторное подключение…", "", .white, true) }
        if calls.poor { return ("Плохое соединение", "wifi.exclamationmark", Color(hex: 0xffb020), false) }
        return nil
    }

    private var hideUI: Bool { (showRemote || showRelay) && !uiShown }

    private func touch() {
        lastTouch = Date()
        if !uiShown { withAnimation(.easeInOut(duration: 0.3)) { uiShown = true } }
    }

    private var statusLine: String {
        if !calls.statusText.isEmpty { return calls.statusText }
        if let s = calls.startedAt { return Fmt.duration(now.timeIntervalSince(s)) }
        return ""
    }

    @ViewBuilder private var controls: some View {
        if calls.state == .incoming {
            HStack(spacing: 80) {
                RingingButton(icon: "phone.down.fill", color: Theme.danger, label: "Отклонить", answer: false) { calls.endTapped() }
                RingingButton(icon: calls.video ? "video.fill" : "phone.fill", color: Color(hex: 0x2ecc71), label: "Ответить", answer: true) { calls.answerTapped() }
            }
        } else {
            VStack(spacing: 22) {
                HStack(spacing: 4) {
                    roundButton(calls.muted ? "mic.slash.fill" : "mic.fill", color: calls.muted ? .white : Color.white.opacity(0.18),
                                fg: calls.muted ? .black : .white, label: "Микрофон") { calls.toggleMute() }
                    let camOn = calls.localVideo != nil && !calls.camOff
                    roundButton(camOn ? "video.fill" : "video.slash.fill", color: camOn ? Color.white.opacity(0.18) : .white,
                                fg: camOn ? .white : .black, label: "Камера") { calls.toggleCamera() }
                    if camOn {
                        roundButton("arrow.triangle.2.circlepath.camera.fill", color: Color.white.opacity(0.18), label: "Повернуть") { calls.flipCamera() }
                            .transition(.scale.combined(with: .opacity))
                        roundButton("person.crop.rectangle.fill", color: Color.white.opacity(0.18), label: "Фон") {
                            if AppModel.shared.isPremium { AVCaptureDevice.showSystemUserInterface(.videoEffects) }
                            else { AppModel.shared.askPremium() }
                        }
                        .transition(.scale.combined(with: .opacity))
                    }
                    roundButton("speaker.wave.2.fill", color: calls.speaker ? .white : Color.white.opacity(0.18),
                                fg: calls.speaker ? .black : .white, label: "Динамик") { calls.toggleSpeaker() }
                }
                Button { calls.endTapped() } label: {
                    Label("Завершить", systemImage: "phone.down.fill")
                        .font(.system(size: 17, weight: .semibold)).foregroundColor(.white)
                        .padding(.horizontal, 27).frame(height: 54)
                        .lumoGlass(Capsule(), interactive: true, tint: Theme.danger)
                }.buttonStyle(BouncyButtonStyle(drop: true))
            }
        }
    }

    private func roundButton(_ icon: String, color: Color, fg: Color = .white, label: String, action: @escaping () -> Void) -> some View {
        VStack(spacing: 6) {
            Button(action: { lastTouch = Date(); action() }) {
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(fg)
                    .id(icon)
                    .transition(.scale.combined(with: .opacity))
                    .frame(width: 58, height: 58)
                    .lumoGlass(Circle(), interactive: true, tint: color == .white && vice.on ? Vice.sun : color)
                    .overlay(Circle().stroke(.white.opacity(0.28), lineWidth: 0.7).allowsHitTesting(false))
                    .contentShape(Circle())
            }
            .buttonStyle(BouncyButtonStyle(drop: true))
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: icon)
            Text(label).font(.caption).foregroundColor(.white.opacity(0.8)).lineLimit(1).minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Кнопка «пружинит» при нажатии
struct BouncyButtonStyle: ButtonStyle {
    var drop = false
    var glass = false
    @Environment(\.accessibilityReduceMotion) private var reduced

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let moving = pressed && !reduced
        return Group {
            if glass {
                configuration.label
                    .lumoGlass(RoundedRectangle(cornerRadius: 22, style: .continuous), interactive: true)
            } else {
                configuration.label
            }
        }
        .brightness(pressed ? 0.09 : 0)
        .scaleEffect(x: moving ? (drop ? 1.045 : 0.987) : 1,
                     y: moving ? (drop ? 1.10 : 0.95) : 1)
        .animation(reduced ? nil : .interactiveSpring(response: pressed ? 0.15 : 0.31,
                                                       dampingFraction: pressed ? 0.89 : 0.84),
                   value: pressed)
    }
}

/// Кнопки входящего звонка: «Ответить» подпрыгивает, трубка покачивается, вокруг расходятся волны
struct RingingButton: View {
    let icon: String
    let color: Color
    let label: String
    let answer: Bool
    let action: () -> Void
    @State private var t: Double = 0
    private let tick = Timer.publish(every: 1 / 30, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 6) {
            Button(action: action) {
                ZStack {
                    if answer {
                        ForEach(0..<2, id: \.self) { i in
                            let p = (t / 1.6 + Double(i) * 0.5).truncatingRemainder(dividingBy: 1)
                            Circle().stroke(color, lineWidth: 3)
                                .frame(width: 68, height: 68)
                                .scaleEffect(1 + p * 0.8)
                                .opacity(0.7 * (1 - p))
                        }
                    }
                    Circle().fill(.clear).frame(width: 68, height: 68)
                        .lumoGlass(Circle(), interactive: true, tint: color)
                        .shadow(color: color.opacity(0.6), radius: answer ? 10 + 6 * sin(t * 4) : 4)
                    Image(systemName: icon)
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundColor(.white)
                        .rotationEffect(.degrees(answer ? wiggle : 0))
                }
                .offset(y: answer ? -abs(sin(t * 2.4)) * 7 : 0)
                .scaleEffect(answer ? 1 : 1 + 0.04 * sin(t * 3))
            }
            .buttonStyle(BouncyButtonStyle(drop: true))
            Text(label).font(.caption).foregroundColor(.white.opacity(0.85))
        }
        .onReceive(tick) { _ in t += 1 / 30 }
    }

    /// Трубка дрожит, как настоящий звонок: короткая серия покачиваний, потом пауза
    private var wiggle: Double {
        let phase = t.truncatingRemainder(dividingBy: 1.4)
        guard phase < 0.6 else { return 0 }
        return sin(phase * 40) * 16 * (1 - phase / 0.6)
    }
}

private struct SpeechBars: View {
    @State private var levels = Array(repeating: CGFloat.zero, count: 7)
    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<7, id: \.self) { i in
                Capsule().fill(.white).frame(width: 3, height: 3 + 16 * levels[i])
            }
        }
        .frame(height: 20).accessibilityHidden(true)
        .task {
            while !Task.isCancelled {
                let peak = await CallManager.shared.localSpeechLevel()
                guard !Task.isCancelled else { return }
                withAnimation(.easeOut(duration: 0.12)) { levels = Array(levels.dropFirst()) + [peak] }
                try? await Task.sleep(nanoseconds: 135_000_000)
            }
        }
    }
}

private struct ExpandCallButton: View {
    let session: String
    let peer: String
    @EnvironmentObject private var calls: CallManager
    @ObservedObject private var groups = GroupCalls.shared
    @State private var choosing = false
    @State private var selection: [String] = []
    @State private var confirm = false
    @State private var problem: String?
    var body: some View {
        Button { choosing = true } label: {
            ZStack {
                if groups.converting { ProgressView().tint(.white) }
                else { Image(systemName: "person.badge.plus").font(.system(size: 18, weight: .semibold)) }
            }
            .foregroundColor(.white).frame(width: 44, height: 44)
            .lumoGlass(Circle(), interactive: true).environment(\.colorScheme, .dark)
        }
        .buttonStyle(BouncyButtonStyle(drop: true))
        .accessibilityLabel("Добавить участников")
        .disabled(groups.converting || calls.onHold || calls.peerHold)
        .sheet(isPresented: $choosing, onDismiss: { confirm = !selection.isEmpty }) {
            PeoplePicker(title: "В звонок", exclude: [peer], buttonTitle: "Далее", callsOnly: true) {
                selection = $0
            }.environmentObject(AppModel.shared)
        }
        .alert("Перейти в групповой звонок?", isPresented: $confirm) {
            Button("Отмена", role: .cancel) { selection = [] }
            Button("Пригласить") {
                let targets = selection
                selection = []
                Task { problem = await groups.expand(targets, session: session) }
            }
        } message: {
            Text("Создадим отдельную группу. Она останется в чатах. Личный звонок завершится после отправки приглашений. Ваш собеседник и выбранные участники (\(selection.count)) смогут принять или отклонить приглашение.")
        }
        .alert("Групповой звонок", isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })) {
            Button("Понятно") { problem = nil }
        } message: { Text(problem ?? "") }
    }
}
