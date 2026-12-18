import SwiftUI
import AVFoundation
import Photos

private enum QRPanel { case colors, emojis }

struct MyQRView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scan = false
    @AppStorage("lm_qr_tone_v2") private var tone = 0
    @State private var previousTone: Int?
    @State private var wave: CGFloat = 1
    @AppStorage("lm_qr_pattern_v2") private var pattern = "😘"
    @State private var drift = CGSize.zero
    private var emojis: [String] { pattern.split(separator: "|").map(String.init) }
    private func toggleEmoji(_ item: String) {
        if item.isEmpty { pattern = ""; return }
        var next = emojis
        if let i = next.firstIndex(of: item) { next.remove(at: i) }
        else { if next.count >= 6 { next.removeFirst() }; next.append(item) }
        pattern = next.joined(separator: "|")
    }
    @State private var panel = QRPanel.colors
    @State private var panelOpen = false
    @GestureState(resetTransaction: Transaction(animation: .spring(response: 0.3, dampingFraction: 0.9)))
    private var drag: CGFloat = 0
    @State private var revealed = false
    @State private var code: UIImage?
    @State private var shareImage: ShareImageItem?
    private static let tones: [UInt32] = [
        0x26282a, 0x35434b, 0x545e73, 0x70778a, 0x868993, 0x999ba3,
        0xa43d60, 0xc13e64, 0xbc424a, 0xc75441, 0xb65a41, 0xae673a,
        0xa25a30, 0xac5035, 0xa96d20, 0xa18024, 0x89812e, 0x6d8134,
        0x5d873b, 0x4c8c42, 0x358754, 0x368879, 0x317888, 0x34678c,
        0x435b88, 0x505781, 0x635687, 0x79578a, 0x8e5985, 0x975073
    ]
    private static let emojis = ["", "😘","❤️","🔥","😎","😲","❄️","🌸","🎉","🚀","🏆","👻","💎","🥰","🤭","✨","🥳","💜","🌟","😂","🤩","😍","🫶","🎵","🌈","👑","🍀","⚡️","🦋","🪐","🌙","🌷","🐾","🎈"]
    private static let winter = ["🎄","🍬","☕️","🎁","⛄️","🧸","🎅","🦌","🔔","🧦","⭐️","🕯️"]
    private var color: Color { Color(hex: Self.tones[tone]) }
    private var spring: Animation { reduceMotion ? .easeOut(duration: 0.12) : .spring(response: 0.38, dampingFraction: 0.88) }

    var body: some View {
        GeometryReader { geo in
            let height = geo.size.height
            let fullHeight = height + geo.safeAreaInsets.top + geo.safeAreaInsets.bottom
            let tray = min(fullHeight * 0.39, height * 0.48)
            let progress: CGFloat = panelOpen ? max(0.06, 1 - drag / tray) : 0
            let width = min(geo.size.width * 0.74, height * 0.53, 360)
            ZStack {
                ZStack {
                    if let previousTone {
                        backdrop(Self.tones[previousTone])
                        GeometryReader { area in
                            let diameter = 2 * hypot(area.size.width, area.size.height)
                            let origin = CGPoint(x: area.size.width / 2, y: area.size.height * 0.39)
                            backdrop(Self.tones[tone])
                                .mask(Circle().frame(width: diameter, height: diameter)
                                    .scaleEffect(wave).position(origin))
                            Circle().stroke(Color.white.opacity(Double(1 - wave) * 0.55), lineWidth: 3)
                                .frame(width: diameter, height: diameter)
                                .scaleEffect(wave).position(origin)
                        }
                    } else {
                        backdrop(Self.tones[tone])
                    }
                    if !emojis.isEmpty {
                        QRPattern(emojis: emojis, still: reduceMotion, drift: drift)
                            .id(pattern).transition(.opacity)
                    }
                }
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { select(nil) }
                .gesture(DragGesture(minimumDistance: 8)
                    .onChanged { value in
                        guard !reduceMotion, !panelOpen else { return }
                        drift = CGSize(width: max(-100, min(100, value.translation.width * 0.55)),
                                       height: max(-100, min(100, value.translation.height * 0.55)))
                    }
                    .onEnded { _ in withAnimation(.spring(response: 0.7, dampingFraction: 0.72)) { drift = .zero } })

                card(width: width, reveal: revealed)
                    .position(x: geo.size.width / 2, y: fullHeight * (0.465 - 0.125 * progress) - geo.safeAreaInsets.top)

                VStack {
                    HStack {
                        HeroGlassButton(icon: "xmark", light: true) { dismiss() }
                            .accessibilityLabel("Закрыть")
                        Spacer()
                        HeroGlassButton(icon: nil, text: "Сканировать QR-код", light: true) { scan = true }
                    }
                    Spacer()
                    HStack {
                        action("square.and.arrow.up", "Поделиться") { share(width: 320) }
                        Spacer()
                        HStack(spacing: 0) {
                            panelButton("paintpalette", "Цвета", .colors)
                            panelButton("face.smiling", "Эмодзи", .emojis)
                            Button {
                                UIPasteboard.general.string = model.profileLink
                                model.say("Ссылка скопирована")
                            } label: {
                                Image(systemName: "link").font(.title3).foregroundColor(.white)
                                    .frame(width: 50, height: 50).contentShape(Rectangle())
                            }.buttonStyle(BouncyButtonStyle(drop: true, glass: false))
                                .accessibilityLabel("Скопировать ссылку")
                        }
                        .background { Capsule().fill(.clear).lumoGlass(Capsule(), tint: .white.opacity(0.16)).allowsHitTesting(false) }
                        Spacer()
                        action("arrow.down.to.line", "Сохранить QR-код") {
                            Task { await saveQR() }
                        }
                    }
                    .opacity(panelOpen ? 0 : 1)
                    .allowsHitTesting(!panelOpen)
                    .accessibilityHidden(panelOpen)
                }
                .padding(.horizontal, 10)
                picker(panel, travel: tray)
                    .frame(height: tray)
                    .frame(maxWidth: .infinity)
                    .scaleEffect(x: reduceMotion ? 1 : 0.27 + 0.73 * progress,
                                 y: reduceMotion ? 1 : 0.12 + 0.88 * progress,
                                 anchor: .bottom)
                    .opacity(min(1, progress * 4))
                    .offset(y: (geo.safeAreaInsets.bottom - 3) * progress)
                    .allowsHitTesting(panelOpen)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .accessibilityHidden(!panelOpen)
            }
            .frame(width: geo.size.width, height: height)
        }
        .task(id: model.profileLink) {
            code = QRCode.image(model.profileLink, correction: "H")
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.35)) { revealed = true }
        }
        .task(id: tone) {
            guard previousTone != nil else { return }
            do {
                try await Task.sleep(nanoseconds: 16_000_000)
                withAnimation(.easeOut(duration: 0.33)) { wave = 1 }
                try await Task.sleep(nanoseconds: 350_000_000)
                previousTone = nil
            } catch { return }
        }
        .sheet(item: $shareImage) { ShareSheet(items: [$0.item]) }
        .fullScreenCover(isPresented: $scan) { QRScanScreen().environmentObject(model) }
    }

    private func backdrop(_ hex: UInt32) -> some View {
        LinearGradient(colors: [Color(hex: hex).opacity(0.86), Color(hex: hex), Color.black.opacity(0.23)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
            .background(Color(hex: hex))
    }

    private func chooseTone(_ next: Int) {
        guard tone != next else { return }
        previousTone = reduceMotion ? nil : tone
        wave = 0
        tone = next
    }

    private func select(_ value: QRPanel?) {
        if let value { panel = value }
        withAnimation(spring) { panelOpen = value != nil }
    }

    private func panelButton(_ icon: String, _ label: String, _ kind: QRPanel) -> some View {
        Button { select(kind) } label: {
            Image(systemName: icon).font(.title3).foregroundColor(.white)
                .frame(width: 54, height: 50).contentShape(Rectangle())
        }
        .buttonStyle(BouncyButtonStyle(drop: true, glass: false))
        .accessibilityLabel(label)
    }

    private func action(_ symbol: String, _ label: String, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Image(systemName: symbol).font(.title3).foregroundColor(.white)
                .frame(width: 50, height: 50)
                .lumoGlass(Circle(), interactive: true, tint: .white.opacity(0.16))
                .contentShape(Rectangle())
        }
        .buttonStyle(BouncyButtonStyle(drop: true))
        .accessibilityLabel(label)
    }

    private func card(width: CGFloat, reveal: Bool = true) -> some View {
        VStack(spacing: 0) {
            ZStack {
                if let code {
                    Image(uiImage: code).resizable().interpolation(.none).scaledToFit()
                    // Keep the QR modules black for reliable scanning.
                }
            }
            .compositingGroup()
            .mask(Circle().scaleEffect(reveal ? 1.5 : 0.04))
            .aspectRatio(1, contentMode: .fit)
            Text("@" + (model.me?.username ?? "")).textCase(.uppercase)
                .font(.system(size: width * 0.076, weight: .bold, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.5).foregroundStyle(color)
                .padding(.top, 6)
        }
        .padding(width * 0.10)
        .frame(width: width)
        .background(.white, in: RoundedRectangle(cornerRadius: width * 0.14, style: .continuous))
        .compositingGroup()
    }

    private func picker(_ kind: QRPanel, travel: CGFloat) -> some View {
        VStack(spacing: 6) {
            VStack(spacing: 6) {
                Capsule().fill(.secondary.opacity(0.4)).frame(width: 32, height: 4)
                Text(kind == .colors ? "Цвета" : "Эмодзи").font(.caption.weight(.semibold))
            }
            .frame(maxWidth: .infinity).padding(.top, 8).contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 2, coordinateSpace: .global)
                .updating($drag) { value, state, _ in
                    state = max(0, value.translation.height)
                }
                .onEnded { value in
                    if value.translation.height > travel * 0.35 || value.predictedEndTranslation.height > travel * 0.24 {
                        select(nil)
                    }
                })
            .onTapGesture { select(nil) }
            .accessibilityAction(named: Text("Закрыть")) { select(nil) }
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 6), spacing: 8) {
                    if kind == .colors {
                        ForEach(Self.tones.indices, id: \.self) { i in
                            Button { chooseTone(i) } label: {
                                Circle().fill(Color(hex: Self.tones[i]))
                                    .overlay(Circle().inset(by: 3).stroke(.white, lineWidth: tone == i ? 2 : 0))
                            }
                            .accessibilityLabel("Цвет \(i + 1)")
                        }
                    } else {
                        ForEach(Self.emojis, id: \.self) { item in
                            emojiChoice(item)
                        }
                        Section(header: Text("Новогодние").font(.caption.weight(.semibold)).frame(maxWidth: .infinity, alignment: .leading)) {
                            ForEach(Self.winter, id: \.self) { item in emojiChoice(item) }
                        }
                    }
                }.buttonStyle(.plain).padding(10)
            }
        }
        .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 28))
        .clipShape(RoundedRectangle(cornerRadius: 28))
    }

    private func emojiChoice(_ item: String) -> some View {
        Button { withAnimation(spring) { toggleEmoji(item) } } label: {
            Text(item.isEmpty ? "∅" : item).font(.system(size: 28))
                .frame(maxWidth: .infinity, minHeight: 42)
                .background(emojis.contains(item) || (item.isEmpty && emojis.isEmpty) ? Color.secondary.opacity(0.18) : .clear, in: Circle())
        }
        .accessibilityLabel(item.isEmpty ? "Без эмодзи" : item)
    }

    @MainActor private func renderQR(width: CGFloat) -> UIImage? {
        guard code != nil else { return nil }
        let renderer = ImageRenderer(content: ZStack {
            backdrop(Self.tones[tone])
            QRPattern(emojis: emojis, still: true, drift: .zero)
            card(width: width)
        }.frame(width: width + 80, height: width * 1.65))
        renderer.scale = 3
        return renderer.uiImage
    }

    @MainActor private func share(width: CGFloat) {
        if let image = renderQR(width: width) { shareImage = ShareImageItem(item: image) }
        else { shareImage = ShareImageItem(item: model.profileLink) }
    }

    @MainActor private func saveQR() async {
        guard let image = renderQR(width: 320) else { model.say("QR-код ещё загружается"); return }
        let current = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        let permission = current == .notDetermined ? await PHPhotoLibrary.requestAuthorization(for: .addOnly) : current
        guard permission == .authorized || permission == .limited else { model.say("Разрешите сохранение фотографий в настройках"); return }
        do {
            try await PHPhotoLibrary.shared().performChanges { PHAssetChangeRequest.creationRequestForAsset(from: image) }
            model.say("QR-код сохранён")
        } catch { model.say("Не удалось сохранить QR-код") }
    }
}

private struct QRPattern: View, Animatable {
    let emojis: [String]
    let still: Bool
    var drift: CGSize
    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(drift.width, drift.height) }
        set { drift = CGSize(width: newValue.first, height: newValue.second) }
    }
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: still)) { time in
            Canvas { context, size in
                guard !emojis.isEmpty else { return }
                let phase = still ? 0 : time.date.timeIntervalSinceReferenceDate * 0.85
                let step = max(43, size.width / 5)
                let ratios: [CGFloat] = [0.28, 0.35, 0.42, 0.20]
                let symbols = emojis.map { emoji in ratios.map { context.resolve(Text(emoji).font(.system(size: step * $0))) } }
                for row in -2...Int(size.height / step) + 2 {
                    for col in -2...6 {
                        let n = abs(row * 7 + col * 3)
                        let shift = CGFloat(sin(phase + Double(row + col))) * 4
                        let x = (CGFloat(col) + 0.25) * step + shift + drift.width * 0.75
                        let y = (CGFloat(row) + 0.22) * step + shift + drift.height * 0.75
                        context.draw(symbols[n % symbols.count][n % 3], at: CGPoint(x: x, y: y))
                        context.draw(symbols[(n + 1) % symbols.count][3], at: CGPoint(x: x + step / 2 - drift.width * 0.28, y: y + step / 2 - drift.height * 0.28))
                    }
                }
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct ShareImageItem: Identifiable { let id = UUID(); let item: Any }

struct QRScanScreen: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scanning = false
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var loginKey: String?
    @State private var handled = false

    var body: some View {
        ZStack {
            QRScannerView { code in found(code) }.ignoresSafeArea()
            VStack {
                HStack {
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.headline).foregroundColor(.white)
                            .frame(width: 44, height: 44).lumoGlass(Circle(), interactive: true)
                    }
                }
                .padding(16)
                Text("Сканирование QR-кода").font(.title3.weight(.heavy)).foregroundColor(.white)
                Spacer()
                ZStack {
                    RoundedRectangle(cornerRadius: 34).strokeBorder(.white.opacity(0.8), lineWidth: 2)
                    if !reduceMotion {
                        Capsule().fill(LinearGradient(colors: [.clear, .cyan, .white, .cyan, .clear], startPoint: .leading, endPoint: .trailing))
                            .frame(height: 3).shadow(color: .cyan, radius: 7)
                            .offset(y: scanning ? 102 : -102)
                            .onAppear { withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { scanning = true } }
                    }
                }.frame(width: 248, height: 248)
                .background(RoundedRectangle(cornerRadius: 34).strokeBorder(Color.black.opacity(0.35), lineWidth: 6))
                Spacer()
                Label("Поместите в рамку QR-код профиля или код входа на компьютере", systemImage: "qrcode.viewfinder")
                    .font(.subheadline.weight(.medium)).foregroundColor(.white).padding(18)
                    .lumoGlass(RoundedRectangle(cornerRadius: 24)).padding(.horizontal, 24).padding(.bottom, 32)
            }
        }
        .background(Color.black)
        .alert("Войти в ваш аккаунт Lumo на компьютере?", isPresented: Binding(get: { loginKey != nil }, set: { if !$0 { loginKey = nil } })) {
            Button("Отмена", role: .cancel) {
                if let k = loginKey { Task { await model.cancelQR(key: k) } }
                dismiss()
            }
            Button("Войти") {
                if let k = loginKey { model.say("Подтверждаем вход…"); Task { await model.approveQR(key: k) } }
                dismiss()
            }
        } message: {
            Text("Подтверждайте, только если вы сами отсканировали QR-код на своём экране.")
        }
    }

    private func found(_ code: String) {
        guard !handled else { return }
        if let r = code.range(of: #"lmqr=([A-Za-z0-9_-]{16,64})"#, options: .regularExpression) {
            handled = true
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            loginKey = String(code[r].dropFirst(5))
            return
        }
        if let r = code.range(of: #"#@([A-Za-z0-9_]{3,32})"#, options: .regularExpression) {
            handled = true
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            let u = String(code[r].dropFirst(2))
            dismiss()
            Task { await model.openByUsername(u) }
            return
        }
    }
}

struct QRScannerView: UIViewControllerRepresentable {
    let onCode: (String) -> Void

    func makeUIViewController(context: Context) -> ScannerVC {
        let vc = ScannerVC()
        vc.onCode = onCode
        return vc
    }

    func updateUIViewController(_ vc: ScannerVC, context: Context) {}

    final class ScannerVC: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
        var onCode: ((String) -> Void)?
        private let session = AVCaptureSession()
        private var preview: AVCaptureVideoPreviewLayer?

        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = .black
            AVCaptureDevice.requestAccess(for: .video) { @Sendable ok in
                DispatchQueue.main.async { [weak self] in if ok { self?.setup() } }
            }
        }

        private func setup() {
            guard let dev = AVCaptureDevice.default(for: .video), let input = try? AVCaptureDeviceInput(device: dev), session.canAddInput(input) else { return }
            session.addInput(input)
            let out = AVCaptureMetadataOutput()
            guard session.canAddOutput(out) else { return }
            session.addOutput(out)
            out.setMetadataObjectsDelegate(self, queue: .main)
            out.metadataObjectTypes = [.qr]
            let p = AVCaptureVideoPreviewLayer(session: session)
            p.videoGravity = .resizeAspectFill
            p.frame = view.bounds
            view.layer.addSublayer(p)
            preview = p
            let s = session
            DispatchQueue.global(qos: .userInitiated).async { s.startRunning() }
        }

        override func viewDidLayoutSubviews() {
            super.viewDidLayoutSubviews()
            preview?.frame = view.bounds
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            let s = session
            DispatchQueue.global(qos: .userInitiated).async { s.stopRunning() }
        }

        nonisolated func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
            guard let o = metadataObjects.first as? AVMetadataMachineReadableCodeObject, let s = o.stringValue else { return }
            Task { @MainActor in self.onCode?(s) }
        }
    }
}

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession
    final class V: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var preview: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
    func makeUIView(context: Context) -> V {
        let v = V()
        v.preview.session = session
        v.preview.videoGravity = .resizeAspectFill
        return v
    }
    func updateUIView(_ v: V, context: Context) {
        if v.preview.session !== session { v.preview.session = session }
    }
}

/// QR-код профиля другого человека; ниже — его юзернейм (нажатие копирует)
struct UserQRSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let name: String
    let username: String
    let avatar: String?
    let color: Int
    @State private var share = false
    @State private var copied = false
    @State private var appear = false

    private var link: String { "https://lumomess.ru/#@" + username }

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                VStack(spacing: 8) {
                    AvatarView(name: name, url: avatar, color: color, size: 70)
                    Text(name).font(.title3.weight(.heavy)).foregroundColor(Theme.text)
                    ZStack {
                        RoundedRectangle(cornerRadius: 22).fill(Color.white)
                        if let img = QRCode.image(link) {
                            Image(uiImage: img).interpolation(.none).resizable().scaledToFit().padding(14)
                        }
                        Image(systemName: "person.fill").font(.system(size: 20)).foregroundColor(.white)
                            .frame(width: 46, height: 46)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.accent))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white, lineWidth: 4))
                    }
                    .frame(width: 240, height: 240)
                    .scaleEffect(appear ? 1 : 0.85)
                    .opacity(appear ? 1 : 0)
                    .padding(.top, 8)
                    Button {
                        UIPasteboard.general.string = "@" + username
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { copied = true }
                        Task { try? await Task.sleep(nanoseconds: 1_500_000_000); withAnimation(Motion.snappy) { copied = false } }
                    } label: {
                        HStack(spacing: 8) {
                            Text("@" + username).font(.system(size: 22, weight: .bold))
                            Image(systemName: copied ? "checkmark" : "doc.on.doc").font(.system(size: 17, weight: .semibold))
                        }
                        .foregroundStyle(Theme.accent)
                        .padding(.horizontal, 18).padding(.vertical, 10)
                        .background(Capsule().fill(Theme.a1.opacity(0.14)))
                        .shadow(color: Theme.a1.opacity(appear ? 0.45 : 0), radius: 12)
                    }
                    .buttonStyle(BouncyButtonStyle())
                    .padding(.top, 6)
                    Text(copied ? "Скопировано" : "Нажмите, чтобы скопировать").font(.footnote).foregroundColor(Theme.muted)
                }
                .padding(.vertical, 22).frame(maxWidth: .infinity)
                .background(RoundedRectangle(cornerRadius: 24).fill(LinearGradient(colors: [Theme.a1.opacity(0.18), Theme.a2.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing)))
                GradientButton(title: "Поделиться") { share = true }
                Spacer()
            }
            .padding(16)
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("QR-код")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Готово") { dismiss() } } }
            .sheet(isPresented: $share) { ShareSheet(items: [link]) }
            .onAppear { withAnimation(.spring(response: 0.45, dampingFraction: 0.7)) { appear = true } }
        }
    }
}


extension View {
    @ViewBuilder func qrZoomSource(_ space: Namespace.ID) -> some View {
        if #available(iOS 18, *) { matchedTransitionSource(id: "profileQR", in: space) }
        else { self }
    }

    @ViewBuilder func qrZoomDestination(_ space: Namespace.ID) -> some View {
        if #available(iOS 18, *) { navigationTransition(.zoom(sourceID: "profileQR", in: space)) }
        else { self }
    }
}
