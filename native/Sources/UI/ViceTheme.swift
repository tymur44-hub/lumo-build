import SwiftUI
import UIKit
import QuartzCore

/// Временная тема «Vice Nights» (до 1 декабря): закат над океаном, неон, пальмы.
/// Основные формы и «жидкое стекло» Lumo остаются — тема только добавляет краски.
/// Включает и выключает сервер (look.event), пользователь может отключить её в «Оформлении».
enum Vice {
    static var pink: Color { color("a1", 0xff4f8b) }
    static var orange: Color { color("a2", 0xff8a3d) }
    static var sun: Color { color("badge", 0xffd36b) }
    static let teal = Color(hex: 0x2fd6d0), night = Color(hex: 0x140a2e), violet = Color(hex: 0x7b3ff2)
    static var outGrad: LinearGradient { LinearGradient(colors: [pink, orange], startPoint: .topLeading, endPoint: .bottomTrailing) }
    static var generic: Bool { RemoteConfig.shared.eventDesign != nil }
    static var title: String { RemoteConfig.shared.eventTitle }
    static var description: String { generic ? RemoteConfig.shared.eventDescription : "Закат, неон и пальмы" }
    static func color(_ key: String, _ fallback: UInt32) -> Color { Color(hex: RemoteConfig.shared.eventColor(key) ?? fallback) }
    static var offKey: String { guard let id = RemoteConfig.shared.eventTheme, id != "vice" else { return "vice_off" }; return "lm_event_off_" + id }

    /// тема идёт на сервере (срок не вышел)
    static var available: Bool { RemoteConfig.shared.eventTheme == "vice" || generic }
    static var on: Bool { available && !UserDefaults.standard.bool(forKey: offKey) }
}

/// Наблюдатель для перерисовки при включении/выключении темы
final class ViceState: ObservableObject {
    static let shared = ViceState()
    var off: Bool {
        get { UserDefaults.standard.bool(forKey: Vice.offKey) }
        set { objectWillChange.send(); UserDefaults.standard.set(newValue, forKey: Vice.offKey); Appearance.shared.objectWillChange.send() }
    }
    @MainActor var on: Bool { Vice.available && !off }
}

// Static gradient textures animated by Core Animation, without per-frame SwiftUI layout.
private struct AuroraMotion: UIViewRepresentable {
    let animated: Bool
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var scenePhase

    func makeUIView(context: Context) -> AuroraLayerView {
        AuroraLayerView()
    }

    func updateUIView(_ view: AuroraLayerView, context: Context) {
        view.setMotion(animated && !reduced && scenePhase == .active)
    }
}

private final class AuroraLayerView: UIView {
    private let ribbons = [CAGradientLayer(), CAGradientLayer(), CAGradientLayer()]
    private let snow = CAReplicatorLayer()
    private let flake = CALayer()
    private var moving = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isOpaque = false
        clipsToBounds = true
        for (i, ribbon) in ribbons.enumerated() {
            let tint = i == 1 ? UIColor(red: 0.47, green: 0.33, blue: 0.94, alpha: 1) : UIColor(red: 0.13, green: 0.87, blue: 0.71, alpha: 1)
            ribbon.colors = [tint.withAlphaComponent(0).cgColor, tint.withAlphaComponent(0.23).cgColor, tint.withAlphaComponent(0.08).cgColor, tint.withAlphaComponent(0).cgColor]
            ribbon.locations = [0, 0.38, 0.63, 1]
            ribbon.startPoint = CGPoint(x: 0.15, y: 0)
            ribbon.endPoint = CGPoint(x: 0.85, y: 1)
            layer.addSublayer(ribbon)
        }
        snow.instanceCount = 12
        snow.instanceDelay = 0.75
        flake.backgroundColor = UIColor.white.withAlphaComponent(0.45).cgColor
        flake.bounds = CGRect(x: 0, y: 0, width: 2, height: 2)
        flake.cornerRadius = 1
        snow.addSublayer(flake)
        layer.addSublayer(snow)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for (i, ribbon) in ribbons.enumerated() {
            ribbon.bounds = CGRect(x: 0, y: 0, width: bounds.width * 1.65, height: bounds.height * 0.56)
            ribbon.position = CGPoint(x: bounds.midX, y: bounds.height * (0.18 + CGFloat(i) * 0.13))
            ribbon.transform = CATransform3DMakeRotation(CGFloat(i - 1) * 0.13, 0, 0, 1)
        }
        snow.frame = bounds
        snow.instanceTransform = CATransform3DMakeTranslation(max(1, bounds.width / 12), 0, 0)
        flake.position = CGPoint(x: 4, y: -4)
        CATransaction.commit()
        if moving { startMotion() }
    }

    func setMotion(_ enabled: Bool) {
        guard moving != enabled else { return }
        moving = enabled
        if enabled { startMotion() } else { stopMotion() }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { stopMotion() } else if moving { startMotion() }
    }

    private func stopMotion() {
        ribbons.forEach { $0.removeAllAnimations() }
        flake.removeAllAnimations()
        snow.isHidden = true
    }

    private func startMotion() {
        guard window != nil, bounds.width > 0, bounds.height > 0 else { return }
        snow.isHidden = false
        for (i, ribbon) in ribbons.enumerated() {
            if ribbon.animation(forKey: "drift") != nil { continue }
            let drift = CABasicAnimation(keyPath: "transform.translation.x")
            drift.fromValue = -bounds.width * 0.09
            drift.toValue = bounds.width * 0.09
            drift.duration = 7 + Double(i) * 2
            drift.autoreverses = true
            drift.repeatCount = .infinity
            drift.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            ribbon.add(drift, forKey: "drift")
        }
        flake.removeAllAnimations()
        let fall = CABasicAnimation(keyPath: "position.y")
        fall.fromValue = -4
        fall.toValue = bounds.height + 4
        fall.duration = 9
        fall.repeatCount = .infinity
        fall.timingFunction = CAMediaTimingFunction(name: .linear)
        flake.add(fall, forKey: "fall")
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 1, 1, 0]
        fade.keyTimes = [0, 0.15, 0.8, 1]
        fade.duration = 9
        fade.repeatCount = .infinity
        flake.add(fade, forKey: "fade")
    }
}

/// Нативное оформление на основе серверных данных (только изображения и цвета).
struct EventArt: View {
    let slot: String
    var body: some View {
        GeometryReader { g in
            ZStack {
                LinearGradient(colors: [Vice.color("bg", 0x101a32), Vice.color("end", 0x243b59)], startPoint: .topLeading, endPoint: .bottomTrailing)
                if RemoteConfig.shared.eventTheme == "aurora" { AuroraMotion(animated: slot != "wall") }
                if let url = RemoteConfig.shared.eventImage(slot) ?? RemoteConfig.shared.eventImage("wall") {
                    CachedImage(url: url) { $0.resizable().scaledToFill().frame(width: g.size.width, height: g.size.height).clipped() } placeholder: { Color.clear }
                }
            }.clipped()
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}

/// Небо на закате за шапкой списка чатов: градиент, солнце, город и пальмы, плавно уходит в фон
struct ViceSky: View {
    var height: CGFloat = 250
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        Group {
            if Vice.generic { EventArt(slot: "header") }
            else { TimelineView(.animation(minimumInterval: 1 / 20)) { tl in
                Canvas { ctx, size in ViceSky.draw(&ctx, size, tl.date.timeIntervalSinceReferenceDate) }
            } }
        }
        .frame(height: height)
        .mask(LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.7), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private static func draw(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double) {
                let w = size.width, h = size.height
                // небо
                ctx.fill(Path(CGRect(x: 0, y: 0, width: w, height: h)), with: .linearGradient(
                    Gradient(stops: [.init(color: Color(hex: 0x2a0f52), location: 0), .init(color: Color(hex: 0x8a2c8f), location: 0.38),
                                     .init(color: Color(hex: 0xff4f8b), location: 0.66), .init(color: Color(hex: 0xff9a3d), location: 0.86),
                                     .init(color: Color(hex: 0xffd36b), location: 1)]),
                    startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
                // солнце с полосами, медленно «дышит»
                let r: CGFloat = w * 0.2 * (1 + 0.015 * CGFloat(sin(t * 0.8)))
                let cx: CGFloat = w / 2, cy: CGFloat = h * 0.78
                var sunCtx = ctx
                sunCtx.clip(to: Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)))
                sunCtx.fill(Path(CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)), with: .linearGradient(
                    Gradient(colors: [Color(hex: 0xffe58a), Color(hex: 0xff8a3d)]), startPoint: CGPoint(x: cx, y: cy - r), endPoint: CGPoint(x: cx, y: cy + r)))
                for i in 0..<5 {
                    let y = cy + r * (0.15 + CGFloat(i) * 0.18)
                    sunCtx.fill(Path(CGRect(x: cx - r, y: y, width: r * 2, height: 2 + CGFloat(i))), with: .color(Color(hex: 0xff4f8b).opacity(0.85)))
                }
                // город
                var city = Path()
                city.move(to: CGPoint(x: 0, y: h))
                let blocks: [(CGFloat, CGFloat)] = [(0, 0.16), (0.07, 0.24), (0.12, 0.13), (0.18, 0.34), (0.22, 0.18), (0.3, 0.12), (0.62, 0.15), (0.66, 0.32), (0.69, 0.4), (0.72, 0.28), (0.78, 0.14), (0.85, 0.22), (0.9, 0.11), (1, 0.11)]
                for (i, b) in blocks.enumerated() {
                    let x = w * b.0, top = h - h * b.1
                    city.addLine(to: CGPoint(x: x, y: i == 0 ? top : city.currentPoint!.y))
                    city.addLine(to: CGPoint(x: x, y: top))
                }
                city.addLine(to: CGPoint(x: w, y: h)); city.closeSubpath()
                ctx.fill(city, with: .color(Color(hex: 0x1a0b33)))
                // пальмы, листья чуть покачиваются
                func palm(_ x: CGFloat, _ base: CGFloat, _ top: CGFloat, _ lean: CGFloat, _ ph: Double) {
                    var trunk = Path()
                    trunk.move(to: CGPoint(x: x, y: base))
                    let tip = CGPoint(x: x + lean, y: top)
                    trunk.addQuadCurve(to: tip, control: CGPoint(x: x + lean * 0.2, y: (base + top) / 2))
                    ctx.stroke(trunk, with: .color(Color(hex: 0x120826)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    let sway = CGFloat(sin(t * 1.3 + ph)) * 3
                    for a: CGFloat in [-160, -125, -95, -60, -25, 10] {
                        let rad: CGFloat = a * .pi / 180, len: CGFloat = 40
                        let end = CGPoint(x: tip.x + cos(rad) * len + sway, y: tip.y + sin(rad) * len * 0.55 + 14)
                        var leaf = Path(); leaf.move(to: tip)
                        leaf.addQuadCurve(to: end, control: CGPoint(x: tip.x + cos(rad) * len * 0.6 + sway, y: tip.y + sin(rad) * len * 0.6 - 6))
                        ctx.stroke(leaf, with: .color(Color(hex: 0x120826)), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                    }
                }
                palm(w * 0.1, h, h * 0.36, 10, 0)
                palm(w * 0.88, h, h * 0.46, -12, 1.7)
    }
}

/// Ночная сцена для фона переписки: градиент, неоновая сетка и пальма
struct ViceNightWall: View {
    var body: some View {
        if Vice.generic { EventArt(slot: "wall") } else { legacy }
    }
    private var legacy: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .linearGradient(
                Gradient(colors: [Color(hex: 0x1a0b3a), Color(hex: 0x2b0f4f), Color(hex: 0x4a1559), Color(hex: 0x6b1d55)]),
                startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
            // перспективная сетка внизу
            let horizon = h * 0.62
            for i in 0..<9 {
                let k = CGFloat(i) / 8, y = horizon + (h - horizon) * k * k
                var l = Path(); l.move(to: CGPoint(x: 0, y: y)); l.addLine(to: CGPoint(x: w, y: y))
                ctx.stroke(l, with: .color(Color(hex: 0x2fd6d0).opacity(0.18)), lineWidth: 1)
            }
            for i in -6...6 {
                var l = Path(); l.move(to: CGPoint(x: w / 2 + CGFloat(i) * 14, y: horizon)); l.addLine(to: CGPoint(x: w / 2 + CGFloat(i) * w * 0.28, y: h))
                ctx.stroke(l, with: .color(Color(hex: 0xff4f8b).opacity(0.16)), lineWidth: 1)
            }
            // пальма
            let x = w * 0.78, base = horizon, top = h * 0.3
            var trunk = Path(); trunk.move(to: CGPoint(x: x, y: base)); trunk.addQuadCurve(to: CGPoint(x: x - 14, y: top), control: CGPoint(x: x, y: (base + top) / 2))
            ctx.stroke(trunk, with: .color(Color(hex: 0xff9a3d).opacity(0.18)), style: StrokeStyle(lineWidth: 6, lineCap: .round))
            for a: CGFloat in [-165, -130, -95, -60, -20, 15] {
                let rad: CGFloat = a * .pi / 180, tip = CGPoint(x: x - 14, y: top)
                var leaf = Path(); leaf.move(to: tip)
                leaf.addQuadCurve(to: CGPoint(x: tip.x + cos(rad) * 70, y: tip.y + sin(rad) * 38 + 22), control: CGPoint(x: tip.x + cos(rad) * 42, y: tip.y + sin(rad) * 42 - 8))
                ctx.stroke(leaf, with: .color(Color(hex: 0xff9a3d).opacity(0.18)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
            }
        }
        .accessibilityHidden(true)
    }
}

extension Text {
    /// Заголовок в стиле темы: узкий жирный капслок с неоновым свечением
    @ViewBuilder func viceTitle(_ size: CGFloat) -> some View {
        if Vice.generic { self.font(.system(size: size, weight: .heavy, design: .rounded)).foregroundColor(Theme.text).shadow(color: Vice.pink.opacity(0.35), radius: 5) }
        else { self.font(.system(size: size, weight: .black).width(.condensed))
            .foregroundColor(.white)
            .shadow(color: Color(hex: 0xff4f8b).opacity(0.8), radius: 8)
            .shadow(color: Color(hex: 0x2a0f52), radius: 0, x: 0, y: 2) }
    }
}

/// Плашка-«стикер» как на загрузочных экранах: жёлтая, с чёрной обводкой и тенью, чуть наклонена
struct VicePlaque: View {
    let text: String
    var body: some View {
        if Vice.generic { Text(text).font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(Vice.color("badge_text", 0xffffff)).padding(.horizontal, 12).padding(.vertical, 5).background(Vice.sun, in: RoundedRectangle(cornerRadius: 10)) }
        else { legacy }
    }
    private var legacy: some View {
        Text(text.uppercased())
            .font(.system(size: 12.5, weight: .black).width(.condensed)).tracking(0.8)
            .foregroundColor(Color(hex: 0x140a2e))
            .padding(.horizontal, 11).padding(.vertical, 4)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 7).fill(Color(hex: 0x0c0620)).offset(x: 2.5, y: 2.5)
                    RoundedRectangle(cornerRadius: 7).fill(Vice.sun)
                }
            )
            .rotationEffect(.degrees(-2))
    }
}

// MARK: - Вступление при запуске: комикс-панели, LUMO и плашка VICE NIGHTS

private struct AuroraIntro: View {
    let onDone: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var sky = false
    @State private var mark = false
    @State private var subtitle = false
    @State private var sweep = false
    @State private var leaving = false

    var body: some View {
        GeometryReader { g in
            ZStack {
                Color(hex: 0x080D20)
                EventArt(slot: "intro")
                    .scaleEffect(sky ? 1 : 1.12)
                    .opacity(sky ? 1 : 0)
                glow
                    .scaleEffect(sky ? 1.25 : 0.65)
                    .opacity(sky ? 0.8 : 0)
                VStack(spacing: 16) {
                    Image(systemName: "snowflake")
                        .font(.system(size: 34, weight: .light))
                        .foregroundStyle(Color(hex: 0xB9F9EF))
                        .rotationEffect(.degrees(mark ? 0 : -55))
                        .scaleEffect(mark ? 1 : 0.45)
                        .opacity(mark ? 1 : 0)
                    wordmark(width: g.size.width)
                    Capsule()
                        .fill(LinearGradient(colors: [.clear, Color(hex: 0x22DDB5), Color(hex: 0xB9F9EF), .clear], startPoint: .leading, endPoint: .trailing))
                        .frame(width: subtitle ? 148 : 0, height: 2)
                        .opacity(subtitle ? 1 : 0)
                    Text(Vice.title)
                        .font(.system(size: 21, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.94))
                        .offset(y: subtitle ? 0 : 18)
                        .opacity(subtitle ? 1 : 0)
                    Text("A U R O R A")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color(hex: 0xB9F9EF))
                        .offset(y: subtitle ? 0 : 12)
                        .opacity(subtitle ? 0.85 : 0)
                }
                .scaleEffect(leaving ? 1.06 : 1)
            }
            .frame(width: g.size.width, height: g.size.height)
            .clipped()
        }
        .ignoresSafeArea()
        .opacity(leaving ? 0 : 1)
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .task {
            if reduced {
                sky = true; mark = true; subtitle = true; sweep = true
                try? await Task.sleep(nanoseconds: 1_500_000_000)
            } else {
                withAnimation(.easeOut(duration: 1.1)) { sky = true }
                withAnimation(.spring(response: 0.85, dampingFraction: 0.86).delay(0.2)) { mark = true }
                withAnimation(.easeOut(duration: 0.7).delay(0.85)) { subtitle = true }
                withAnimation(.easeInOut(duration: 1.15).delay(0.65)) { sweep = true }
                try? await Task.sleep(nanoseconds: 2_850_000_000)
            }
            if !Task.isCancelled { finish() }
        }
    }

    private var glow: some View {
        RadialGradient(colors: [Color(hex: 0x22DDB5).opacity(0.18), Color(hex: 0x7955EF).opacity(0.08), .clear], center: .center, startRadius: 8, endRadius: 230)
            .allowsHitTesting(false)
    }

    private func wordmark(width: CGFloat) -> some View {
        let fontSize = min(width * 0.23, 100)
        return Text("LUMO")
            .font(.system(size: fontSize, weight: .black))
            .foregroundStyle(LinearGradient(colors: [.white, Color(hex: 0xDDF9FF), Color(hex: 0x72DCCB)], startPoint: .top, endPoint: .bottom))
            .overlay {
                GeometryReader { g in
                    LinearGradient(colors: [.clear, .white.opacity(0.85), .clear], startPoint: .leading, endPoint: .trailing)
                        .frame(width: g.size.width * 0.32)
                        .offset(x: sweep ? g.size.width : -g.size.width * 0.32)
                }
                .mask(Text("LUMO").font(.system(size: fontSize, weight: .black)))
            }
            .scaleEffect(mark ? 1 : 0.72)
            .offset(y: mark ? 0 : 28)
            .opacity(mark ? 1 : 0)
    }

    private func finish() {
        guard !leaving else { return }
        if reduced { leaving = true; onDone(); return }
        withAnimation(.easeInOut(duration: 0.42)) { leaving = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.44) { onDone() }
    }
}

struct ViceIntro: View {
    var onDone: () -> Void
    @State private var p1 = false
    @State private var p2 = false
    @State private var p3 = false
    @State private var logo = false
    @State private var stamp = false
    @State private var flash = false
    @State private var out = false

    var body: some View {
        if RemoteConfig.shared.eventTheme == "aurora" {
            AuroraIntro(onDone: onDone)
        } else if Vice.generic {
            ZStack { EventArt(slot: "intro"); VStack(spacing: 16) { Text("LUMO").font(.system(size: 64, weight: .black)).foregroundColor(.white); Text(Vice.title).font(.title2.bold()).foregroundColor(.white) }.padding(24).background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 24)).scaleEffect(logo ? 1 : 0.82).opacity(logo ? 1 : 0) }
                .onAppear { withAnimation(.easeOut(duration: 0.85)) { logo = true } }
                .ignoresSafeArea().onTapGesture { onDone() }.task { try? await Task.sleep(nanoseconds: 2_500_000_000); if !Task.isCancelled { onDone() } }
        } else { legacy }
    }
    private var legacy: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                Color(hex: 0x140a2e)
                panel { ViceSky(height: h * 0.46).frame(maxHeight: .infinity, alignment: .bottom) }
                    .frame(width: w * 0.68, height: h * 0.46)
                    .rotationEffect(.degrees(p1 ? -4 : -12))
                    .offset(x: p1 ? -w * 0.2 : -w * 0.6, y: p1 ? -h * 0.28 : -h * 0.4)
                    .opacity(p1 ? 1 : 0)
                panel { VicePalmArt() }
                    .frame(width: w * 0.56, height: h * 0.44)
                    .rotationEffect(.degrees(p2 ? 5 : 14))
                    .offset(x: p2 ? w * 0.26 : w * 0.8, y: p2 ? -h * 0.02 : 0)
                    .opacity(p2 ? 1 : 0)
                panel { ViceNightWall() }
                    .frame(width: w * 0.76, height: h * 0.4)
                    .rotationEffect(.degrees(p3 ? 3 : -6))
                    .offset(x: p3 ? -w * 0.16 : -w * 0.4, y: p3 ? h * 0.33 : h * 0.6)
                    .opacity(p3 ? 1 : 0)
                VStack(spacing: 14) {
                    Text("LUMO")
                        .font(.system(size: min(w * 0.3, 150), weight: .black).width(.condensed))
                        .foregroundStyle(LinearGradient(colors: [Color(hex: 0xffe58a), Color(hex: 0xffb347), Color(hex: 0xff4f8b)], startPoint: .top, endPoint: .bottom))
                        .shadow(color: Color(hex: 0x140a2e), radius: 0, x: 3, y: 3)
                        .shadow(color: Color(hex: 0x140a2e), radius: 0, x: 7, y: 7)
                        .shadow(color: Color(hex: 0xff4f8b).opacity(0.6), radius: 24)
                        .rotationEffect(.degrees(logo ? -4 : -10))
                        .scaleEffect(logo ? 1 : 2.6)
                        .opacity(logo ? 1 : 0)
                    VicePlaque(text: "Vice Nights")
                        .scaleEffect(stamp ? 1.5 : 2.4)
                        .rotationEffect(.degrees(stamp ? 5 : 12))
                        .opacity(stamp ? 1 : 0)
                }
                Color.white.opacity(flash ? 0.85 : 0).allowsHitTesting(false)
            }
            .frame(width: w, height: h)
            .mask(Rectangle().offset(x: out ? w * 1.1 : 0))
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .accessibilityHidden(true)
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.72).delay(0.05)) { p1 = true }
            withAnimation(.spring(response: 0.45, dampingFraction: 0.72).delay(0.2)) { p2 = true }
            withAnimation(.spring(response: 0.45, dampingFraction: 0.72).delay(0.35)) { p3 = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                flash = true
                withAnimation(.easeOut(duration: 0.35)) { flash = false }
                withAnimation(.spring(response: 0.4, dampingFraction: 0.55)) { logo = true }
            }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.5).delay(1.0)) { stamp = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.15) { finish() }
        }
    }

    private func finish() {
        guard !out else { return }
        withAnimation(.easeInOut(duration: 0.5)) { out = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) { onDone() }
    }

    private func panel<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        c().clipped()
            .overlay(Rectangle().stroke(Color(hex: 0x0c0620), lineWidth: 4))
            .padding(5).background(Color.white)
            .shadow(color: .black.opacity(0.35), radius: 0, x: 10, y: 10)
    }
}

/// Неоновые пальмы для вступления
struct VicePalmArt: View {
    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(hex: 0x0f0828)))
            ctx.fill(Path(ellipseIn: CGRect(x: w * 0.55, y: h * 0.12, width: w * 0.36, height: w * 0.36)), with: .color(Color(hex: 0xff4f8b).opacity(0.18)))
            func palm(_ x: CGFloat, _ top: CGFloat, _ c: Color, _ lw: CGFloat, _ len: CGFloat) {
                var t = Path(); t.move(to: CGPoint(x: x, y: h)); t.addQuadCurve(to: CGPoint(x: x + 22, y: top), control: CGPoint(x: x + 4, y: (h + top) / 2))
                ctx.stroke(t, with: .color(c), style: StrokeStyle(lineWidth: lw, lineCap: .round))
                let tip = CGPoint(x: x + 22, y: top)
                for a: CGFloat in [-160, -125, -95, -60, -25, 10] {
                    let r: CGFloat = a * .pi / 180
                    var l = Path(); l.move(to: tip)
                    l.addQuadCurve(to: CGPoint(x: tip.x + cos(r) * len, y: tip.y + sin(r) * len * 0.55 + len * 0.3),
                                   control: CGPoint(x: tip.x + cos(r) * len * 0.6, y: tip.y + sin(r) * len * 0.6 - 8))
                    ctx.stroke(l, with: .color(c), style: StrokeStyle(lineWidth: lw * 0.85, lineCap: .round))
                }
            }
            palm(w * 0.5, h * 0.36, Color(hex: 0xff4f8b), 6, w * 0.3)
            palm(w * 0.2, h * 0.62, Color(hex: 0x2fd6d0).opacity(0.85), 5, w * 0.2)
        }
    }
}

/// Звёзды «уровня розыска» — сколько чатов с непрочитанными (до пяти)
struct ViceStars: View {
    let n: Int
    @State private var pulse = false
    var body: some View {
        if !Vice.generic { HStack(spacing: 1) {
            ForEach(0..<5, id: \.self) { i in
                Image(systemName: "star.fill").font(.system(size: 11, weight: .bold))
                    .foregroundColor(i < n ? Vice.sun : Color.white.opacity(0.3))
                    .shadow(color: i < n ? Vice.sun.opacity(0.9) : .clear, radius: 3)
                    .scaleEffect(i < n && pulse ? 1.15 : 1)
                    .animation(.easeInOut(duration: 0.7).repeatForever().delay(Double(i) * 0.12), value: pulse)
            }
        }
        .onAppear { pulse = true }
        .accessibilityLabel("Чатов с непрочитанными: \(n)") }
    }
}

/// Закат с океаном для входящего звонка
struct ViceCallSunset: View {
    var body: some View {
        if Vice.generic { EventArt(slot: "call").ignoresSafeArea() } else { legacy }
    }
    private var legacy: some View {
        GeometryReader { g in
            ZStack(alignment: .top) {
                ViceNightWall()
                ViceSky(height: g.size.height * 0.82)
            }
        }
        .ignoresSafeArea()
    }
}
