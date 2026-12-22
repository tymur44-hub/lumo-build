import Foundation
import SwiftUI
import UIKit

struct ChatCfg { var reactions: [String]?; var linked: String? }
struct LedgerRow: Identifiable { let id: Int; let delta: Int; let kind: String; let refUser: String?; let at: Date }

let allReactions = ["👍", "❤️", "😂", "😮", "😢", "🔥", "🙏", "👏", "🎉", "🤔", "😍", "👎", "💯", "🤝", "😡", "🥰"]

func lumenWord(_ n: Int) -> String {
    let m = n % 100
    if (11...14).contains(m) { return "люменов" }
    switch n % 10 { case 1: return "люмен"; case 2, 3, 4: return "люмена"; default: return "люменов" }
}
func commentWord(_ n: Int) -> String {
    let m = n % 100
    if (11...14).contains(m) { return "комментариев" }
    switch n % 10 { case 1: return "комментарий"; case 2, 3, 4: return "комментария"; default: return "комментариев" }
}

/// Люмены — внутренняя валюта Lumo, а также настройки каналов (реакции, обсуждение) и счётчики комментариев
@MainActor
final class Lumens: ObservableObject {
    static let shared = Lumens()
    @Published var balance = 0
    @Published var transferLimit: Int?
    @Published var tipLimit: Int?
    @Published var transferWithoutDebit = false
    @Published var streak = 0
    @Published var canClaim = false
    @Published var tips: [Int: Int] = [:]
    @Published var comments: [Int: Int] = [:]
    /// последние комментаторы поста (до трёх) — аватарки в плашке комментариев
    @Published var heads: [Int: [String]] = [:]
    @Published var cfg: [String: ChatCfg] = [:]
    private var askedTips = Set<Int>(), askedComments = Set<Int>()
    private var pendTips = Set<Int>(), pendComments = Set<Int>()
    private var flushTask: Task<Void, Never>?

    func reset() {
        transferLimit = nil; tipLimit = nil; transferWithoutDebit = false
        balance = 0; streak = 0; canClaim = false; tips = [:]; comments = [:]; heads = [:]; cfg = [:]
        askedTips = []; askedComments = []; pendTips = []; pendComments = []
    }

    func load() async {
        guard let j = (try? await API.shared.rpc("lm_wallet_me")) as? JSON else { return }
        transferLimit = j.int("transfer_limit"); tipLimit = j.int("tip_limit"); transferWithoutDebit = j.bool("transfer_without_debit")
        balance = j.int("balance") ?? 0; streak = j.int("streak") ?? 0; canClaim = j.bool("can_claim")
    }

    /// Ежедневный бонус: сколько люменов получено
    func claim() async throws -> Int {
        let j = try await API.shared.rpc("lm_wallet_daily") as? JSON
        await load()
        return j?.int("amount") ?? 0
    }

    func tip(_ msgId: Int, _ amount: Int) async throws {
        _ = try await API.shared.rpc("lm_wallet_tip", ["p_message": msgId, "p_amount": amount])
        await load()
        tips[msgId, default: 0] += amount
    }

    func send(_ user: String, _ amount: Int) async throws {
        _ = try await API.shared.rpc("lm_wallet_send", ["p_user": user, "p_amount": amount])
        await load()
    }

    func history() async -> [LedgerRow] {
        let a = ((try? await API.shared.rpc("lm_wallet_history", ["p_limit": 80])) as? [JSON]) ?? []
        return a.map { LedgerRow(id: $0.int("id") ?? 0, delta: $0.int("delta") ?? 0, kind: $0.str("kind") ?? "", refUser: $0.str("ref_user"), at: $0.date("created_at") ?? Date()) }
    }

    func loadCfg() async {
        guard let rows = try? await API.shared.select("lm_chats", ["select": "id,reactions,linked_chat_id", "type": "eq.channel"]) else { return }
        var out: [String: ChatCfg] = [:]
        for o in rows {
            guard let id = o.str("id") else { continue }
            out[id] = ChatCfg(reactions: o["reactions"] as? [String], linked: o.str("linked_chat_id"))
        }
        cfg = out
    }

    func allowed(_ chatId: String?) -> [String]? { chatId.flatMap { cfg[$0]?.reactions } }
    func linked(_ chatId: String?) -> String? { chatId.flatMap { cfg[$0]?.linked } }

    func setReactions(_ chatId: String, _ list: [String]?) async -> String? {
        do {
            _ = try await API.shared.rpc("lm_set_reactions", ["p_chat": chatId, "p_list": list as Any? ?? NSNull()])
            await loadCfg(); return nil
        } catch { return error.localizedDescription }
    }

    func link(_ channel: String, _ group: String?) async -> String? {
        do {
            _ = try await API.shared.rpc("lm_link_discussion", ["p_channel": channel, "p_group": group as Any? ?? NSNull()])
            await loadCfg(); return nil
        } catch { return error.localizedDescription }
    }

    /// Новая группа для обсуждения (без перехода в неё)
    func createDiscussion(title: String) async -> String? {
        do {
            let p: JSON = ["p_type": "group", "p_title": title, "p_members": [String](), "p_description": ""]
            return try await API.shared.rpc("lm_create_chat", p) as? String
        } catch { return nil }
    }

    /// Подгружаем суммы люменов и число комментариев пачкой
    func request(_ id: Int, withComments: Bool) {
        guard id > 0 else { return }
        if askedTips.insert(id).inserted { pendTips.insert(id) }
        if withComments, askedComments.insert(id).inserted { pendComments.insert(id) }
        if pendTips.isEmpty && pendComments.isEmpty { return }
        flushTask?.cancel()
        flushTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 250_000_000)
            if Task.isCancelled { return }
            await self?.flush()
        }
    }

    func refreshComments(_ id: Int) { askedComments.remove(id); request(id, withComments: true) }

    private func flush() async {
        let t = Array(pendTips), c = Array(pendComments)
        pendTips = []; pendComments = []
        if !t.isEmpty, let a = (try? await API.shared.rpc("lm_tip_totals", ["p_ids": t])) as? [JSON] {
            for o in a { if let id = o.int("message_id") { tips[id] = o.int("total") ?? 0 } }
        }
        if !c.isEmpty {
            // число комментариев и последние комментаторы; на старом сервере — только число
            let withHeads = (try? await API.shared.rpc("lm_comment_heads", ["p_posts": c])) as? [JSON]
            var a: [JSON] = withHeads ?? []
            if withHeads == nil { a = ((try? await API.shared.rpc("lm_comment_counts", ["p_posts": c])) as? [JSON]) ?? [] }
            var got: [Int: Int] = [:], hs: [Int: [String]] = [:]
            for o in a { if let p = o.int("post") { got[p] = o.int("n") ?? 0; hs[p] = (o["heads"] as? [String]) ?? [] } }
            for id in c { comments[id] = got[id] ?? 0; heads[id] = hs[id] ?? [] }
            let ids = Array(Set(hs.values.flatMap { $0 }))
            if !ids.isEmpty { await AppModel.shared.loadProfiles(ids) }
        }
    }
}

/// Значок люмена: огранённый кристалл с четырёхлучевой искрой. Нарисован вручную, без эмодзи
// Convex hexagonal cut. Each face is projected from the same solid on both platforms.
private enum LumenCut {
    typealias V = SIMD3<Double>
    struct Face {
        let vertices: [V]
        let normal: V
        let band: Int
        init(_ points: [V], _ band: Int) {
            vertices = points
            let a = points[1] - points[0], b = points[2] - points[0]
            var n = V(a.y*b.z-a.z*b.y, a.z*b.x-a.x*b.z, a.x*b.y-a.y*b.x)
            let p = points[0]
            if n.x*p.x+n.y*p.y+n.z*p.z < 0 { n = -n }
            normal = n / sqrt(n.x*n.x+n.y*n.y+n.z*n.z)
            self.band = band
        }
    }
    static let facets: [Face] = {
        func ring(_ r: Double, _ z: Double) -> [V] {
            (0..<6).map { i in
                let a = Double(i) * Double.pi / 3 - Double.pi / 2
                return V(cos(a)*r, sin(a)*r, z)
            }
        }
        var result = [Face]()
        let top = ring(0.96, 0.075), bottom = ring(0.96, -0.075)
        for i in 0..<6 {
            let j = (i+1)%6
            result.append(Face([top[i], top[j], bottom[j], bottom[i]], 0))
        }
        for sign in [1.0, -1.0] {
            let a = sign > 0 ? top : bottom
            let b = ring(0.86, 0.19 * sign), c = ring(0.68, 0.27 * sign)
            for i in 0..<6 {
                let j = (i+1)%6
                result.append(Face([a[i], a[j], b[j], b[i]], 1))
                result.append(Face([b[i], b[j], c[i]], 2))
                result.append(Face([c[i], b[j], c[j]], 3))
            }
            result.append(Face(c, 4))
            let star: [V] = (0..<8).map { i in
                let angle = Double(i) * Double.pi / 4
                let radius = i % 2 == 0 ? 0.54 : 0.143
                return V(cos(angle)*radius, sin(angle)*radius, sign*0.27)
            }
            result.append(Face(star, 5))
        }
        return result
    }()

    static func paint(_ ctx: inout GraphicsContext, _ size: CGSize, _ yaw: Double, _ tilt: Double) {
        let ca = cos(yaw), sa = sin(yaw), cb = cos(tilt), sb = sin(tilt)
        let unit = min(size.width,size.height) * 0.49
        func rotate(_ p: V) -> V {
            let z = p.z*ca - p.x*sa
            return V(p.x*ca+p.z*sa, p.y*cb-z*sb, p.y*sb+z*cb)
        }
        func project(_ p: V) -> CGPoint {
            let k = unit * CGFloat(4.5 / (4.5-p.z))
            return CGPoint(x: size.width/2 + CGFloat(p.x)*k, y: size.height/2 + CGFloat(p.y)*k)
        }
        for face in facets {
            let n = rotate(face.normal), p = rotate(face.vertices[0])
            guard n.z * 4.5 > n.x*p.x+n.y*p.y+n.z*p.z else { continue }
            var path = Path()
            path.move(to: project(p))
            for v in face.vertices.dropFirst() { path.addLine(to: project(rotate(v))) }
            path.closeSubpath()
            let light = max(0, -0.44*n.x-0.64*n.y+0.63*n.z)
            let flash = pow(max(0, -0.27*n.x-0.35*n.y+0.897*n.z), 32)
            let l = min(1.0, light * 0.72 + flash*0.70 + (face.band == 3 ? 0.18 : 0))
            let start = CGPoint(x: unit * CGFloat(0.28 + 0.4*n.x), y: 0)
            let end = CGPoint(x: unit * 1.65, y: unit * 1.95)
            let palette: [Color]
            if face.band == 5 {
                palette = [.white, Color(hex: 0xfff5c5), .white]
            } else if face.band == 4 {
                palette = [Color(hex: 0xffec94), Color(hex: 0xffac32), Color(hex: 0xff7134), Color(hex: 0xef3466)]
            } else {
                palette = [Color(red: 1, green: 0.44+0.55*l, blue: 0.08+0.69*l),
                           Color(red: 0.73+0.27*l, green: 0.12+0.63*l, blue: 0.06+0.12*l)]
            }
            ctx.fill(path, with: .linearGradient(Gradient(colors: palette), startPoint: start, endPoint: end))
            if flash > 0.025 { ctx.fill(path, with: .color(.white.opacity(flash*0.52))) }
            ctx.stroke(path, with: .color(.white.opacity(0.16 + l*0.38)), lineWidth: max(0.35, unit*0.012))
        }
    }
}

// Angles in radians. Integrate a decaying release velocity, then align both axes
// with the front using a smooth correction with zero initial and final speed.
private struct LumenSpin {
    var start = Date()
    var origin = SIMD2<Double>.zero
    var travel = SIMD2<Double>.zero
    var duration = 0.0

    init() {}

    init(angle: SIMD2<Double>, velocity: SIMD2<Double>, reduced: Bool) {
        origin = angle
        let peak = min(32.0, max(abs(velocity.x), abs(velocity.y)))
        duration = reduced ? 0.35 : (peak < 4 ? 0.65 : 1.45 + peak * 0.05)
        let turn = 2 * Double.pi
        for axis in 0..<2 {
            let v = min(32.0, max(-32.0, velocity[axis]))
            var target = (angle[axis] / turn).rounded() * turn
            if !reduced && abs(v) >= max(4, peak * 0.28) {
                // Pick a forward face before coasting. No reverse correction at the end.
                let projected = angle[axis] + v * duration / 3
                target = (projected / turn).rounded() * turn
                if (target - angle[axis]) * (v > 0 ? 1 : -1) < Double.pi {
                    target += v > 0 ? turn : -turn
                }
            }
            travel[axis] = target - angle[axis]
        }
    }

    func pose(at date: Date, reduced: Bool) -> SIMD2<Double> {
        let age = max(0, date.timeIntervalSince(start))
        if age < duration {
            let remaining = 1 - age / duration
            return origin + travel * (1 - remaining * remaining * remaining)
        }
        let idle = max(0, age - duration - (duration > 0 ? 1.5 : 0))
        let ramp = min(1.0, idle)
        let angle = (idle - ramp + ramp*ramp*0.5) * Double.pi / 10
        return reduced ? .zero : SIMD2<Double>(angle, 0)
    }
}

private struct LumenTouch: UIViewRepresentable {
    let move: (CGPoint, CGPoint, Bool) -> Void
    let reset: () -> Void

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var owner: LumenTouch
        var recent = CGPoint.zero
        var sampled = 0.0
        init(_ owner: LumenTouch) { self.owner = owner }

        @objc func pan(_ gesture: UIPanGestureRecognizer) {
            let now = CACurrentMediaTime()
            let translation = gesture.translation(in: nil)
            var velocity = gesture.velocity(in: nil)
            let done = gesture.state != .began && gesture.state != .changed
            if gesture.state == .began { recent = .zero }
            if done && now - sampled < 0.09 && hypot(velocity.x, velocity.y) < 30 {
                velocity = recent
            }
            recent = velocity
            sampled = now
            owner.move(translation, velocity, done)
        }
        @objc func doubleTap(_ gesture: UITapGestureRecognizer) { owner.reset() }
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
            guard let view = gestureRecognizer.view, let ancestor = other.view else { return false }
            return other is UIPanGestureRecognizer && view !== ancestor && view.isDescendant(of: ancestor)
        }
    }
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.pan(_:)))
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        view.addGestureRecognizer(pan)
        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.doubleTap(_:)))
        tap.numberOfTapsRequired = 2
        view.addGestureRecognizer(tap)
        return view
    }
    func updateUIView(_ uiView: UIView, context: Context) { context.coordinator.owner = self }
}

struct LumenGem: View {
    var size: CGFloat = 20
    var interactive = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var spin = LumenSpin()
    @State private var dragBase: SIMD2<Double>?
    @State private var dragAngle: SIMD2<Double>?
    private func delta(_ distance: CGPoint) -> SIMD2<Double> {
        SIMD2<Double>(Double(distance.x), -Double(distance.y)) * (4.1 / Double(size))
    }
    private func move(_ distance: CGPoint, _ velocity: CGPoint, _ done: Bool) {
        let base = dragBase ?? spin.pose(at: Date(), reduced: reduced)
        let angle = base + delta(distance)
        if done {
            spin = LumenSpin(angle: angle, velocity: delta(velocity), reduced: reduced)
            dragBase = nil
            dragAngle = nil
        } else {
            dragBase = base
            dragAngle = angle
        }
    }
    private func crystal(_ angle: SIMD2<Double>) -> some View {
        Canvas { ctx, sz in
            LumenCut.paint(&ctx, sz, angle.x, angle.y)
        }.frame(width: size, height: size)
    }
    var body: some View {
        if interactive {
            TimelineView(.animation(minimumInterval: 1.0 / 60)) { tick in
                crystal(dragAngle ?? spin.pose(at: tick.date, reduced: reduced))
            }
            .overlay {
                LumenTouch(move: move, reset: {
                    spin = LumenSpin(angle: spin.pose(at: Date(), reduced: reduced), velocity: .zero, reduced: reduced)
                })
            }
            .contentShape(Circle())
            .accessibilityLabel("Люмен").accessibilityHint("Проведите пальцем, чтобы повернуть кристалл")
        } else { crystal(SIMD2<Double>(-0.22, 0.13)) }
    }
}

struct LumenTarget: Identifiable { let id: String; var msg: Int? = nil }

/// Живая иконка люмена: свечение, покачивание и разлетающиеся искры
struct LumenLive: View {
    var size: CGFloat = 90
    var body: some View {
        TimelineView(.animation) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            let pulse = 1 + 0.07 * sin(t * 3.4)
            ZStack {
                Canvas { ctx, sz in
                    let c = CGPoint(x: sz.width / 2, y: sz.height / 2)
                    let R = min(sz.width, sz.height) / 2
                    ctx.fill(Path(ellipseIn: CGRect(x: c.x - R * 0.9, y: c.y - R * 0.9, width: R * 1.8, height: R * 1.8)),
                             with: .radialGradient(Gradient(colors: [Color(hex: 0xffb347).opacity(0.5 * pulse), .clear]), center: c, startRadius: 0, endRadius: R * 0.9))
                    let cycle = (t / 3).truncatingRemainder(dividingBy: 1)
                    for i in 0..<12 {
                        let ph = (cycle + Double(i) / 12).truncatingRemainder(dividingBy: 1)
                        let ang = Double(i) * .pi / 6 + t * 0.4
                        let d = size * (0.5 + 0.62 * ph)
                        let a = 1 - ph
                        let x = c.x + CGFloat(cos(ang)) * d, y = c.y + CGFloat(sin(ang)) * d
                        let r = CGFloat(3.5 + 4 * (1 - ph))
                        let col = i % 2 == 0 ? Color(hex: 0xffe08a) : Color(hex: 0xff8fb5)
                        var p = Path()
                        p.move(to: CGPoint(x: x - r, y: y)); p.addLine(to: CGPoint(x: x + r, y: y))
                        p.move(to: CGPoint(x: x, y: y - r)); p.addLine(to: CGPoint(x: x, y: y + r))
                        ctx.stroke(p, with: .color(col.opacity(a)), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                    }
                }
                LumenGem(size: size, interactive: true)
            }
        }
        .frame(width: size * 2.2, height: size * 2.2)
    }
}

/// Отправка люменов в стиле «жидкого стекла»
struct SendLumensSheet: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject private var lumens = Lumens.shared
    @Environment(\.dismiss) private var dismiss
    let userId: String
    var msgId: Int? = nil
    @State private var text = "5"
    @State private var busy = false
    @State private var done = false
    @FocusState private var focused: Bool

    private var amount: Int { Int(text) ?? 0 }
    private var owner: Bool { lumens.transferWithoutDebit }

    @State private var reviewing = false
    @State private var failure: String?
    @Environment(\.accessibilityReduceMotion) private var reduced

    private var limit: Int? { msgId == nil ? lumens.transferLimit : lumens.tipLimit }
    private var valid: Bool { amount > 0 && limit.map { amount <= $0 } == true && (owner || amount <= lumens.balance) }

    var body: some View {
        ScrollView {
            VStack(spacing: 19) {
                HStack {
                    Button { if reviewing && !done { reviewing = false } else { dismiss() } } label: {
                        Image(systemName: reviewing && !done ? "chevron.left" : "xmark")
                            .font(.system(size: 17, weight: .semibold)).foregroundColor(Theme.text)
                            .frame(width: 44, height: 44).lumoGlass(Circle(), interactive: true)
                    }.buttonStyle(BouncyButtonStyle(drop: true)).disabled(busy)
                    Spacer()
                    VStack(spacing: 3) {
                        Text(done ? "Готово" : "Перевод люменов").font(.headline).foregroundColor(Theme.text)
                        Text(done ? "Завершено" : reviewing ? "Подтверждение · 2 из 2" : "Сумма · 1 из 2").font(.caption).foregroundColor(Theme.muted)
                    }
                    Spacer()
                    Color.clear.frame(width: 44, height: 44)
                }
                if done {
                    ZStack {
                        Circle().fill(Theme.a1.opacity(0.12)).frame(width: 142, height: 142)
                        Circle().fill(Theme.a1.opacity(0.22)).frame(width: 110, height: 110)
                        Image(systemName: "checkmark.circle.fill").font(.system(size: 76)).foregroundColor(Theme.a1)
                    }.transition(.scale.combined(with: .opacity))
                    Text("Люмены отправлены!").font(.title2.bold()).foregroundColor(Theme.text)
                    Text("\(amount) \(lumenWord(amount)) · \(model.displayName(userId))").foregroundColor(Theme.muted)
                    transferRow("Статус", "Успешно")
                    transferRow("Получатель", model.displayName(userId))
                    actionButton("Готово") { dismiss() }
                } else {
                    HStack(spacing: 12) {
                        AvatarView(name: model.displayName(userId), url: model.profiles[userId]?.avatarURL, color: model.profiles[userId]?.color ?? 0, size: 52)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Получатель").font(.caption).foregroundColor(Theme.muted)
                            Text(model.displayName(userId)).font(.headline).foregroundColor(Theme.text)
                        }
                        Spacer()
                    }.padding(15).background(Theme.panel, in: RoundedRectangle(cornerRadius: 20))
                    if reviewing {
                        HStack(spacing: 19) {
                            LumenGem(size: 48, interactive: true)
                            Image(systemName: "arrow.right").font(.title2).foregroundColor(Theme.a1)
                            AvatarView(name: model.displayName(userId), url: model.profiles[userId]?.avatarURL, color: model.profiles[userId]?.color ?? 0, size: 56)
                        }.padding(.vertical, 8)
                        Text("\(amount.formatted()) \(lumenWord(amount))").font(.system(size: 32, weight: .bold, design: .rounded)).foregroundColor(Theme.text)
                        Text("Проверьте данные перед отправкой").font(.subheadline).foregroundColor(Theme.muted)
                        transferRow("Сумма перевода", "\(amount) лм")
                        transferRow("Остаток", owner ? "Без списания" : "\(max(0, lumens.balance - amount)) лм")
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Lumo Wallet", systemImage: "wallet.bifold.fill").font(.subheadline.weight(.semibold))
                            Text("Доступный баланс").font(.caption).opacity(0.8)
                            Text(lumens.balance.formatted() + " ✦").font(.system(size: 32, weight: .bold, design: .rounded))
                        }.foregroundColor(.white).frame(maxWidth: .infinity, alignment: .leading).padding(20)
                            .background(LinearGradient(colors: [Color(hex: 0x514DE3), Color(hex: 0x8B6EEB)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 25))
                        Text("СУММА ПЕРЕВОДА").font(.caption.weight(.semibold)).foregroundColor(Theme.muted)
                        HStack {
                            TextField("0", text: $text).keyboardType(.numberPad).focused($focused)
                                .multilineTextAlignment(.center).font(.system(size: 44, weight: .bold, design: .rounded)).foregroundColor(Theme.text)
                                .onChange(of: text) { t in
                                    let f = String(t.filter { $0.isASCII && $0.isNumber })
                                    if f != t { text = f }
                                }
                            LumenGem(size: 30)
                        }.padding(12).background(Theme.panel, in: RoundedRectangle(cornerRadius: 20))
                        HStack(spacing: 6) {
                            ForEach([10, 50, 100, 250, 500], id: \.self) { n in
                                Button { text = "\(n)"; focused = false } label: {
                                    Text("\(n)").font(.system(size: 13, weight: .semibold)).foregroundColor(Theme.text)
                                        .frame(maxWidth: .infinity).frame(height: 37)
                                        .lumoGlass(Capsule(), interactive: true, tint: amount == n ? Theme.a1.opacity(0.22) : nil)
                                }.buttonStyle(BouncyButtonStyle(drop: true))
                            }
                        }
                        transferRow("Останется в кошельке", owner ? "Без списания" : valid ? "\(lumens.balance - amount) лм" : "—")
                        if let limit { transferRow("Лимит за перевод", "\(limit.formatted()) лм") }
                        else { Button("Повторить загрузку лимита") { Task { await lumens.load() } } }
                        if let limit, amount > limit { Text("Превышен лимит перевода").font(.footnote).foregroundColor(Theme.danger) }
                        else if !owner && amount > lumens.balance { Text("Недостаточно люменов").font(.footnote).foregroundColor(Theme.danger) }
                    }
                    if let error = failure { Text(error).font(.footnote).foregroundColor(Theme.danger) }
                    actionButton(reviewing ? "Подтвердить перевод" : "Продолжить") {
                        focused = false
                        if reviewing { send() } else { withAnimation(reduced ? nil : .spring(response: 0.32, dampingFraction: 0.85)) { reviewing = true } }
                    }.disabled(!valid || busy)
                }
            }.padding(19)
        }
        .background(Theme.bg.ignoresSafeArea())
        .presentationDetents([.large])
        .interactiveDismissDisabled(busy)
        .task { await lumens.load() }
    }

    private func transferRow(_ title: String, _ value: String) -> some View {
        HStack { Text(title).font(.subheadline).foregroundColor(Theme.muted); Spacer(); Text(value).font(.subheadline.weight(.semibold)).foregroundColor(Theme.text) }
            .padding(15).background(Theme.panel, in: RoundedRectangle(cornerRadius: 17))
    }

    private func actionButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                if busy { ProgressView().tint(.white) }
                else { Text(title).font(.headline).foregroundColor(.white) }
            }.frame(maxWidth: .infinity).frame(height: 52).lumoGlass(Capsule(), interactive: true, tint: Theme.a1)
        }.buttonStyle(BouncyButtonStyle(drop: true))
    }

    private func send() {
        guard valid, !busy, !done else { return }
        failure = nil
        busy = true
        Task {
            defer { busy = false }
            do {
                if let m = msgId { try await lumens.tip(m, amount) } else { try await lumens.send(userId, amount) }
                await lumens.load()
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                withAnimation(reduced ? nil : .spring(response: 0.4, dampingFraction: 0.7)) { done = true }
            } catch { failure = error.localizedDescription }
        }
    }
}

/// Отправить люмены за сообщение
struct TipSheet: View {
    let message: Message
    @EnvironmentObject var model: AppModel
    var body: some View {
        LumenReactSheet(message: message, channelName: model.displayName(message.senderId)).environmentObject(model)
    }
}

/// Сумма люменов под сообщением
struct TipPill: View {
    @ObservedObject private var lumens = Lumens.shared
    let id: Int
    var body: some View {
        if let n = lumens.tips[id], n > 0 {
            HStack(spacing: 4) {
                LumenGem(size: 15)
                Text("\(n)").font(.system(size: 12.5, weight: .bold)).foregroundColor(Theme.text)
            }
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(Capsule().fill(Theme.panel2)).overlay(Capsule().stroke(Theme.line))
        }
    }
}

/// Комментарии к посту канала: сообщения привязанной группы
struct CommentsView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let chatId: String
    let postId: Int
    @State private var list: [Message] = []
    @State private var text = ""
    @State private var busy = false
    @State private var loaded = false
    @State private var failed = false
    @State private var atBottom = true
    @State private var jumpToBottom = false
    @State private var request = 0

    private var channel: ChatItem? { model.chats.first { $0.id == chatId } }
    private var canSend: Bool { !busy && !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left").font(.system(size: 19, weight: .semibold)).foregroundColor(Theme.a1).frame(width: 44, height: 44)
                }.buttonStyle(.plain).accessibilityLabel("Назад")
                VStack(spacing: 2) {
                    Text("Комментарии").font(.system(size: 17, weight: .semibold)).foregroundColor(Theme.text)
                    Text(loaded ? "\(list.count) \(commentWord(list.count))" : (channel?.displayName ?? "Канал"))
                        .font(.system(size: 12)).foregroundColor(Theme.muted).lineLimit(1)
                }.frame(maxWidth: .infinity)
                Color.clear.frame(width: 44, height: 44).accessibilityHidden(true)
            }.padding(.horizontal, 10).padding(.vertical, 4)
            if let post = model.findMessage(postId, in: chatId) {
                HStack(spacing: 10) {
                    Capsule().fill(Theme.a1).frame(width: 3)
                    AvatarView(name: channel?.displayName ?? "Канал", url: channel?.displayAvatar, color: channel?.displayColor ?? 0, size: 36)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(channel?.displayName ?? "Публикация").font(.system(size: 13, weight: .semibold)).foregroundColor(Theme.a1).lineLimit(1)
                        Text(post.preview).font(.system(size: 14)).foregroundColor(Theme.text).lineLimit(2)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }.frame(maxHeight: 65).padding(10).background(Theme.panel, in: RoundedRectangle(cornerRadius: 16)).padding(.horizontal, 14).padding(.bottom, 10)
            }
            Rectangle().fill(Theme.line).frame(height: 0.5)
            if failed && loaded {
                Button { Task { await reload() } } label: { Label("Не удалось обновить · Повторить", systemImage: "arrow.clockwise").font(.caption).foregroundColor(Theme.a1).padding(8) }
            }
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        if !loaded {
                            if failed {
                                Button("Не удалось загрузить. Повторить") { Task { await reload() } }.foregroundColor(Theme.a1).frame(maxWidth: .infinity).padding(32)
                            } else { ProgressView().frame(maxWidth: .infinity).padding(40) }
                        } else if list.isEmpty {
                            VStack(spacing: 10) {
                                Image(systemName: "bubble.left.and.bubble.right").font(.system(size: 36, weight: .light)).foregroundColor(Theme.a1)
                                Text("Пока нет комментариев").font(.system(size: 17, weight: .semibold)).foregroundColor(Theme.text)
                                Text("Начните обсуждение этой публикации.").font(.system(size: 14)).foregroundColor(Theme.muted)
                            }.frame(maxWidth: .infinity).padding(.vertical, 46)
                        }
                        ForEach(list) { c in commentRow(c).id(c.id) }
                        Color.clear.frame(height: 1).id("comment-bottom")
                            .onAppear { atBottom = true }.onDisappear { atBottom = false }
                    }.padding(.horizontal, 14).padding(.vertical, 16)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: list.last?.id) { _ in
                    if atBottom || jumpToBottom { withAnimation(.easeOut(duration: 0.22)) { proxy.scrollTo("comment-bottom", anchor: .bottom) } }
                    jumpToBottom = false
                }
            }
            HStack(alignment: .bottom, spacing: 8) {
                TextField("Написать комментарий…", text: $text, axis: .vertical).lineLimit(1...5)
                    .padding(.horizontal, 15).padding(.vertical, 12).background(Theme.panel2, in: RoundedRectangle(cornerRadius: 23))
                    .onChange(of: text) { v in if v.count > 2000 { text = String(v.prefix(2000)) } }
                Button { send() } label: {
                    ZStack {
                        Circle().fill(canSend ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(Theme.panel2))
                        if busy { ProgressView().tint(Theme.muted) }
                        else { Image(systemName: "arrow.up").font(.system(size: 20, weight: .semibold)).foregroundColor(canSend ? .white : Theme.muted) }
                    }.frame(width: 46, height: 46)
                }.buttonStyle(.plain).disabled(!canSend).accessibilityLabel("Отправить комментарий")
            }.padding(10).background(Theme.panel)
        }
        .background(Theme.bg.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .task {
            while !Task.isCancelled { await reload(); try? await Task.sleep(nanoseconds: 4_000_000_000) }
        }
        .onDisappear { Lumens.shared.refreshComments(postId) }
    }

    private func commentRow(_ c: Message) -> some View {
        let own = c.senderId == model.myId
        return HStack(alignment: .bottom, spacing: 8) {
            if own { Spacer(minLength: 30) }
            if !own {
                AvatarView(name: model.displayName(c.senderId), url: c.senderId.flatMap { model.profiles[$0]?.avatarURL },
                           color: c.senderId.flatMap { model.profiles[$0]?.color } ?? 0, size: 34)
                    .onTapGesture {
                        guard let u = c.senderId else { return }
                        dismiss()
                        Task { try? await Task.sleep(nanoseconds: 350_000_000); await model.openProfile(u) }
                    }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(own ? "Вы" : model.displayName(c.senderId)).font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.nameColor(c.senderId.flatMap { model.profiles[$0]?.color } ?? 0)).lineLimit(1).lumoPerson(c.senderId)
                Text(c.body ?? c.preview).font(.system(size: 16)).foregroundColor(Theme.text).fixedSize(horizontal: false, vertical: true)
                Text(Fmt.clock(c.createdAt)).font(.system(size: 11)).foregroundColor(Theme.muted).frame(maxWidth: .infinity, alignment: .trailing)
            }.padding(.horizontal, 12).padding(.vertical, 9)
                .background(own ? Theme.a1.opacity(0.14) : Theme.panel, in: RoundedRectangle(cornerRadius: 18))
                .frame(maxWidth: 470, alignment: own ? .trailing : .leading)
            if !own { Spacer(minLength: 22) }
        }
    }

    private func reload() async {
        request += 1
        let seq = request
        do {
            guard let a = try await API.shared.rpc("lm_comments", ["p_post": postId]) as? [JSON] else { if seq == request { failed = true }; return }
            let next = a.map { Message(json: $0) }
            await model.loadProfiles(next.compactMap { $0.senderId })
            guard seq == request, !Task.isCancelled else { return }
            if !loaded { jumpToBottom = true }
            list = next; loaded = true; failed = false
        } catch { if seq == request && !Task.isCancelled { failed = true } }
    }

    private func send() {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, !busy else { return }
        busy = true
        Task {
            defer { busy = false }
            do {
                _ = try await API.shared.rpc("lm_comment_add", ["p_post": postId, "p_body": t])
                if text.trimmingCharacters(in: .whitespacesAndNewlines) == t { text = "" }
                jumpToBottom = true; await reload()
            } catch { model.say(error.localizedDescription) }
        }
    }
}

/// Люмены как реакция на пост канала (без имени получателя)
struct LumenReactSheet: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject private var lumens = Lumens.shared
    @Environment(\.dismiss) private var dismiss
    let message: Message
    let channelName: String
    @State private var amount: Double = 10
    @State private var busy = false
    @State private var done = false

    @State private var failure: String?
    @State private var loaded = false
    @State private var reviewing = false

    private var limit: Int {
        let cap = max(0,lumens.tipLimit ?? 0)
        return lumens.transferWithoutDebit ? cap : min(cap,max(0,lumens.balance))
    }

    private var controls: some View {
        VStack(spacing: 16) {
            HStack(spacing: 9) {
                LumenGem(size: 44)
                Text("\(Int(amount))").font(.system(size: 44,weight: .heavy,design:.rounded))
                    .monospacedDigit().minimumScaleFactor(0.55).lineLimit(1)
            }
            if !reviewing {
                HStack(spacing: 6) {
                    ForEach([1,5,10,50,100].filter { $0 <= limit },id: \.self) { value in
                        Button {
                            withAnimation(.easeOut(duration:0.14)) { amount = Double(value) }
                        } label: {
                            Text(String(value)).font(.subheadline.bold()).frame(maxWidth:.infinity).frame(height:40)
                                .foregroundColor(Int(amount) == value ? .white : Theme.text)
                                .background(Int(amount) == value ? Theme.a1 : Theme.panel2,in: Capsule())
                        }.buttonStyle(BouncyButtonStyle())
                    }
                }
                if limit > 1 {
                    Slider(value:$amount,in:1...Double(max(2,limit)),step:1).tint(Theme.a1)
                        .accessibilityLabel("Количество люменов")
                }
            } else {
                Text("Подтвердите реакцию на сообщение").font(.headline)
                Button("Изменить сумму") { reviewing = false }.disabled(busy)
            }
        }
        .padding(18).background(Theme.panel,in:RoundedRectangle(cornerRadius:26))
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName:"xmark").frame(width:40,height:40).lumoGlass(Circle())
                }.disabled(busy).accessibilityLabel("Закрыть")
                Spacer()
                HStack { LumenGem(size:18); Text(String(lumens.balance)).bold() }
                    .padding(.horizontal,14).frame(height:40).lumoGlass(Capsule())
            }
            ScrollView(showsIndicators:false) {
                VStack(spacing:14) {
                    Text(done ? "Реакция отправлена" : "Реакция люменами").font(.title2.bold())
                    Text(channelName).font(.headline).foregroundStyle(Theme.a1)
                    if let text = message.body, !text.isEmpty {
                        Text(text).font(.subheadline).foregroundStyle(Theme.muted).lineLimit(2)
                    }
                    if done {
                        LumenLive(size:92)
                        Text("\(Int(amount)) \(lumenWord(Int(amount)))").font(.title.bold())
                    } else if !loaded { ProgressView() }
                    else if lumens.tipLimit == nil {
                        Text("Не удалось получить лимит реакций")
                        Button("Повторить") { Task { await refresh() } }
                    } else if limit < 1 {
                        Text(lumens.balance < 1 ? "Пополните баланс в кошельке" : "Платные реакции временно недоступны")
                    } else { controls }
                    if let failure { Text(failure).foregroundColor(Theme.danger).font(.footnote) }
                }.frame(maxWidth:.infinity).multilineTextAlignment(.center)
            }
            if loaded && !done && limit > 0 {
                Button {
                    if reviewing { send() } else { reviewing = true }
                } label: {
                    HStack {
                        if busy { ProgressView().tint(.white) }
                        else { Text(reviewing ? "Отправить \(Int(amount)) \(lumenWord(Int(amount)))" : "Продолжить").font(.headline) }
                    }.frame(maxWidth:.infinity).frame(height:54).foregroundColor(.white).background(Theme.accent,in:Capsule())
                }.buttonStyle(BouncyButtonStyle()).disabled(busy || amount > Double(limit))
            }
        }.padding(18).foregroundStyle(Theme.text).background(Theme.bg.ignoresSafeArea())
        .presentationDetents([.height(496),.large]).interactiveDismissDisabled(busy)
        .task { await refresh() }
    }

    private func refresh() async {
        loaded = false
        await lumens.load()
        amount = Double(max(1,min(10,limit)))
        loaded = true
    }

    private func send() {
        let n = Int(amount)
        guard n > 0, n <= limit, !busy, !done, reviewing else { return }
        failure = nil
        busy = true
        Task {
            defer { busy = false }
            do {
                try await lumens.tip(message.id, n)
                withAnimation(.spring()) { done = true }
                try? await Task.sleep(nanoseconds: 1_300_000_000)
                dismiss()
            } catch { failure = error.localizedDescription }
        }
    }
}

/// Кнопка-реакция «люмены» под постом канала
struct LumenReactChip: View {
    let count: Int
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                LumenGem(size: 17)
                if count > 0 { Text("\(count)").font(.system(size: 12.5, weight: .bold)).foregroundColor(Theme.text) }
            }
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background(Capsule().fill(Color(hex: 0xf5b04a).opacity(0.22)))
            .overlay(Capsule().stroke(Color(hex: 0xf5b04a).opacity(0.5)))
        }
        .buttonStyle(BouncyButtonStyle())
    }
}

/// Кто прочитал сообщение в группе и кто поставил реакцию
struct ReadersSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let message: Message
    struct Row: Identifiable { let id: String; let at: Date?; let emoji: String? }
    @State private var rows: [Row] = []
    @State private var loaded = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    if loaded && rows.isEmpty {
                        Text("Пока никто не прочитал").foregroundColor(Theme.muted).padding(40)
                    }
                    ForEach(rows) { r in
                        HStack(spacing: 14) {
                            AvatarView(name: model.displayName(r.id), url: model.profiles[r.id]?.avatarURL, color: model.profiles[r.id]?.color ?? 0, size: 46)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(model.displayName(r.id)).font(.system(size: 17, weight: .semibold)).foregroundColor(Theme.text)
                                if let d = r.at {
                                    HStack(spacing: 4) {
                                        Image(systemName: "checkmark").font(.system(size: 11, weight: .bold))
                                        Text(Fmt.day(d).lowercased() + " в " + Fmt.clock(d)).font(.system(size: 14))
                                    }.foregroundColor(Theme.muted)
                                }
                            }
                            Spacer()
                            if let e = r.emoji { Text(e).font(.system(size: 26)) }
                        }.lumoPerson(r.id)
                        .padding(.horizontal, 18).padding(.vertical, 8)
                    }
                }
                .padding(.top, 6)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Просмотры").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("Готово") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
        .task {
            let r = (try? await API.shared.rpc("lm_msg_readers", ["p_msg": message.id]) as? [[String: Any]]) ?? []
            var seen = Set<String>(); var out: [Row] = []
            for j in r { if let u = j.str("user_id"), !seen.contains(u) { seen.insert(u); out.append(Row(id: u, at: j.date("read_at"), emoji: j.str("emoji"))) } }
            await model.loadProfiles(out.map { $0.id })
            rows = out; loaded = true
        }
    }
}

