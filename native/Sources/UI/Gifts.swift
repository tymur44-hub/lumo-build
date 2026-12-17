import SwiftUI
import WebKit

struct Gift: Identifiable { let id: String; let name: String; let rarity: String; let price: Int; let supply: Int; let sold: Int
    var left: Int { max(0, supply - sold) } }
struct OwnedGift: Identifiable { let id: Int; let giftId: String; let name: String; let rarity: String; let serial: Int; let supply: Int; let from: String?; var at: String? = nil; var to: String? = nil; var hidden: Bool = false; var price: Int? = nil }

func isoUtc(_ d: Date) -> String {
    let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "UTC"); f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
    return f.string(from: d)
}
struct GiftTarget: Identifiable { let id: String }

func rarityName(_ r: String) -> String {
    switch r { case "rare": return "Редкий"; case "epic": return "Эпический"; case "legendary": return "Легендарный"; case "mythic": return "Мифический"; case "ultra": return "Божественный"; default: return r }
}
func rarityColor(_ r: String) -> Color {
    switch r { case "rare": return Color(hex: 0x22c7e0); case "epic": return Color(hex: 0xff8a3d); case "legendary": return Color(hex: 0xb069ff); case "mythic": return Color(hex: 0xffc247); case "ultra": return Color(hex: 0xff2ec4); default: return .gray }
}

@MainActor
final class GiftStore: ObservableObject {
    static let shared = GiftStore()
    @Published var catalog: [Gift] = []
    @Published var mine: [OwnedGift] = []
    @Published var of: [String: [OwnedGift]] = [:]
    /// Рисунки подарков с сервера (SVG): новые подарки появляются без обновления приложения
    @Published var art: [String: String] = [:]

    private func parse(_ a: [JSON], owner: String?) -> [OwnedGift] {
        a.map { OwnedGift(id: $0.int("id") ?? 0, giftId: $0.str("gift_id") ?? "", name: $0.str("name") ?? "", rarity: $0.str("rarity") ?? "",
                          serial: $0.int("serial") ?? 0, supply: $0.int("supply") ?? 0, from: $0.str("from_user"), at: $0.str("at"), to: owner,
                          hidden: $0.bool("hidden"), price: $0.int("price")) }
    }

    func load() async {
        guard let a = (try? await API.shared.rpc("lm_gift_list")) as? [JSON] else { return }
        catalog = a.map { Gift(id: $0.str("id") ?? "", name: $0.str("name") ?? "", rarity: $0.str("rarity") ?? "", price: $0.int("price") ?? 0, supply: $0.int("supply") ?? 0, sold: $0.int("sold") ?? 0) }
        if let o = (try? await API.shared.rpc("lm_gift_art")) as? JSON {
            var m: [String: String] = [:]
            for (k, v) in o { if let sv = v as? String, sv.contains("<svg") { m[k] = sv } }
            art = m
        }
        await loadUser(nil)
    }

    private var artAt = Date.distantPast
    /// Рисунки серверных подарков (тех, что не вшиты в приложение) — не чаще раза в минуту
    func ensureArt() async {
        guard Date().timeIntervalSince(artAt) > 60 else { return }
        artAt = Date()
        if let o = (try? await API.shared.rpc("lm_gift_art")) as? JSON {
            var m = art
            for (k, v) in o { if let sv = v as? String, sv.contains("<svg") { m[k] = sv } }
            art = m
        }
    }

    func loadUser(_ user: String?) async {
        let params: JSON = user.map { ["p_user": $0] } ?? [:]
        guard let a = (try? await API.shared.rpc("lm_gift_mine", params)) as? [JSON] else { return }
        let l = parse(a, owner: user ?? AppModel.shared.myId)
        if user == nil { mine = l }
        of[user ?? ""] = l
    }

    func buy(_ id: String, to: String?) async throws -> Int {
        var params: JSON = ["p_gift": id]
        if let t = to { params["p_to"] = t }
        let r = try await API.shared.rpc("lm_gift_buy", params) as? JSON
        await Lumens.shared.load()
        await load()
        if let t = to { await loadUser(t) }
        return r?.int("serial") ?? 0
    }

    func hide(_ id: Int, _ hidden: Bool) async throws {
        _ = try await API.shared.rpc("lm_gift_hide", ["p_owned_id": id, "p_hidden": hidden])
        await loadUser(nil)
    }

    func sell(_ id: Int) async throws -> Int {
        let r = try await API.shared.rpc("lm_gift_sell", ["p_owned_id": id]) as? JSON
        await Lumens.shared.load()
        await loadUser(nil)
        return r?.int("refund") ?? 0
    }
}

struct GiftThumb: View {
    let id: String
    @ObservedObject private var store = GiftStore.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var artwork: String? {
        if let source = store.art[id] { return source.replacingOccurrences(of: "<feMergeNode in=\"SourceGraphic\"/></filter>", with: "<feMergeNode in=\"SourceGraphic\"/></feMerge></filter>") }
        guard let u = Bundle.main.url(forResource: "gift_" + id, withExtension: "svg") else { return nil }
        return try? String(contentsOf: u, encoding: .utf8)
    }

    var body: some View {
        Group {
            if let svg = artwork {
                GiftWebView(svg: svg, animated: !reduceMotion).allowsHitTesting(false)
            } else if let u = Bundle.main.url(forResource: "gift_" + id, withExtension: "png"), let img = UIImage(contentsOfFile: u.path) {
                Image(uiImage: img).resizable().scaledToFit().task { await store.ensureArt() }
            } else {
                ZStack {
                    LinearGradient(colors: [Color(hex: 0x35345f), Color(hex: 0x20243f)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    Image(systemName: "gift.fill").font(.system(size: 38, weight: .medium)).foregroundStyle(.white.opacity(0.75))
                }
                .task { await store.ensureArt() }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct GiftWebView: UIViewRepresentable {
    let svg: String
    var animated: Bool = true

    final class Coordinator { var html = "" }
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.defaultWebpagePreferences.allowsContentJavaScript = false
        let w = WKWebView(frame: .zero, configuration: config)
        w.isOpaque = false
        w.backgroundColor = .clear
        w.scrollView.backgroundColor = .clear
        w.scrollView.isScrollEnabled = false
        w.isUserInteractionEnabled = false
        return w
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        let motionCSS = animated ? "" : "svg,svg *{animation:none!important;transition:none!important}"
        let html = """
        <!doctype html><html><head><meta name='viewport' content='width=device-width,initial-scale=1,maximum-scale=1'>
        <meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline'; img-src data:">
        <style>html,body{margin:0;width:100%;height:100%;background:transparent;overflow:hidden}body{display:flex;align-items:center;justify-content:center}body>svg{width:100%!important;height:100%!important;max-width:100%;max-height:100%;display:block}\(motionCSS)</style>
        </head><body>\(svg)</body></html>
        """
        guard context.coordinator.html != html else { return }
        context.coordinator.html = html
        uiView.loadHTMLString(html, baseURL: nil)
    }
}

struct GiftAnimated: View {
    let id: String
    var body: some View {
        GiftThumb(id: id)
    }
}

struct RarityBadge: View {
    let r: String
    var body: some View {
        Text(rarityName(r).uppercased()).font(.system(size: 10.5, weight: .bold)).foregroundColor(rarityColor(r))
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(RoundedRectangle(cornerRadius: 10).fill(rarityColor(r).opacity(0.18)))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(rarityColor(r).opacity(0.6), lineWidth: 1))
    }
}

private func giftGlassBG() -> some View {
    ZStack {
        LinearGradient(colors: [Color(hex: 0x1a1030), Color(hex: 0x0b0a18)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
        Circle().fill(Color(hex: 0xff9a3d).opacity(0.45)).frame(width: 300).blur(radius: 70).offset(x: -110, y: -220)
        Circle().fill(Color(hex: 0x7c5cff).opacity(0.5)).frame(width: 340).blur(radius: 80).offset(x: 120, y: 260)
    }
}

struct GiftDetailSheet: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject private var lumens = Lumens.shared
    @ObservedObject private var store = GiftStore.shared
    @Environment(\.dismiss) private var dismiss
    let gift: Gift
    var to: String? = nil
    var onDone: (() -> Void)? = nil
    @State private var busy = false
    @State private var done: Int?
    private var owner: Bool { model.staffRole == "owner" }
    private var cur: Gift { store.catalog.first { $0.id == gift.id } ?? gift }

    var body: some View {
        ZStack {
            giftGlassBG()
            ScrollView {
                VStack(spacing: 12) {
                    GiftAnimated(id: gift.id).padding(.top, 20)
                    if let n = done {
                        Text("Готово!").font(.system(size: 26, weight: .black)).foregroundColor(.white)
                        Text(to != nil ? "\(gift.name) №\(n) подарен: \(model.displayName(to))" : "\(gift.name) №\(n) теперь у вас")
                            .foregroundColor(.white.opacity(0.85)).multilineTextAlignment(.center)
                    } else {
                        Text(gift.name).font(.system(size: 24, weight: .black)).foregroundColor(.white)
                        RarityBadge(r: gift.rarity)
                        Text("Осталось \(cur.left) из \(cur.supply)").font(.system(size: 13)).foregroundColor(.white.opacity(0.75))
                        if let t = to { Text("Получатель: \(model.displayName(t))").font(.system(size: 13)).foregroundColor(.white.opacity(0.75)) }
                        Button { buy() } label: {
                            ZStack {
                                if busy { ProgressView().tint(.white) }
                                else if cur.left <= 0 { Text("Раскуплено").font(.system(size: 17, weight: .bold)).foregroundColor(.white) }
                                else {
                                    HStack(spacing: 6) {
                                        Text(to != nil ? "Подарить за" : "Купить за").font(.system(size: 17, weight: .bold))
                                        Text(owner ? "0" : "\(gift.price)").font(.system(size: 17, weight: .black))
                                        LumenGem(size: 20)
                                    }.foregroundColor(.white)
                                }
                            }
                            .frame(maxWidth: .infinity).frame(height: 54)
                            .background(cur.left > 0 ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(Color.gray.opacity(0.4)), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(.white.opacity(0.5), lineWidth: 1))
                        }
                        .disabled(busy || cur.left <= 0)
                        Text(owner ? "Вы владелец: подарки не списывают люмены" : "На вашем счёте: \(lumens.balance) \(lumenWord(lumens.balance))")
                            .font(.system(size: 12)).foregroundColor(.white.opacity(0.7))
                        Button("Закрыть") { dismiss() }.font(.system(size: 15)).foregroundColor(.white.opacity(0.7))
                    }
                }
                .padding(20)
            }
            .opacity(done == nil ? 1 : 0)
        }
        .overlay {
            if let n = done {
                GiftCelebration(giftId: gift.id, to: to, name: gift.name, serial: n, supply: gift.supply) { dismiss(); onDone?() }
                    .environmentObject(model).transition(.opacity)
            }
        }
        .preferredColorScheme(.dark)
        .task { await lumens.load() }
    }

    private func buy() {
        guard !busy else { return }
        busy = true
        Task {
            defer { busy = false }
            do {
                let n = try await store.buy(gift.id, to: to)
                withAnimation(.easeIn(duration: 0.25)) { done = n }
            } catch { model.say(error.localizedDescription) }
        }
    }
}

struct OwnedGiftSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State var o: OwnedGift
    @ObservedObject private var store = GiftStore.shared
    @State private var busy = false
    @State private var confirmSell = false
    private var price: Int? { o.price ?? store.catalog.first { $0.id == o.giftId }?.price }
    private var refund: Int { max(1, Int(Double(price ?? 0) * 0.5)) }
    private var toId: String? { o.to ?? model.myId }
    private var fromId: String? { o.from ?? toId }
    private var isMine: Bool { toId == model.myId }
    private var canManage: Bool { o.id > 0 && isMine }
    private var titleText: String { isMine ? (fromId == model.myId ? "Ваш подарок" : "Подарок Вам") : "Подарок для " + model.displayName(toId) }
    private var dateText: String {
        guard let s = o.at else { return "—" }
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "UTC"); f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        guard let d = f.date(from: String(s.prefix(19))) else { return "—" }
        let o = DateFormatter(); o.locale = Locale(identifier: "ru_RU"); o.dateFormat = "dd.MM.yyyy 'в' HH:mm"
        return o.string(from: d)
    }
    private func row(_ label: String, @ViewBuilder _ content: () -> some View) -> some View {
        HStack(spacing: 0) {
            Text(label).font(.system(size: 16, weight: .semibold)).foregroundColor(Theme.text)
                .frame(maxWidth: .infinity, alignment: .leading).padding(14)
                .frame(width: 120).background(Theme.panel2)
            HStack(spacing: 6) { content() }.frame(maxWidth: .infinity, alignment: .leading).padding(14)
        }
    }
    var body: some View {
        VStack(spacing: 8) {
            Color.clear.frame(height: 0).task { if store.catalog.isEmpty { await store.load() } }
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 16, weight: .bold)).foregroundColor(Theme.text)
                        .frame(width: 42, height: 42).background(Theme.panel2, in: Circle())
                }
                Spacer()
            }
            GiftAnimated(id: o.giftId).frame(width: 220, height: 220)
            Text(titleText).font(.system(size: 24, weight: .black)).foregroundColor(Theme.text)
            Text("\(o.name) №\(o.serial) из \(o.supply) · \(rarityName(o.rarity))").font(.system(size: 15, weight: .semibold))
                .foregroundColor(rarityColor(o.rarity)).multilineTextAlignment(.center)
            Text(isMine ? "Подарок хранится в вашем профиле." : "Подарок хранится в профиле получателя.").font(.system(size: 14)).foregroundColor(Theme.muted)
            VStack(spacing: 0) {
                row("От") {
                    if let f = fromId, f != model.myId {
                        let pr = model.profiles[f]
                        AvatarView(name: pr?.name ?? model.displayName(f), url: pr?.avatarURL, color: pr?.color ?? 0, size: 30)
                        Text(model.displayName(f)).font(.system(size: 16, weight: .semibold)).foregroundColor(Theme.a1).lineLimit(1)
                    } else { Text("Вы").font(.system(size: 16)).foregroundColor(Theme.text) }
                }
                Divider().overlay(Theme.line)
                row("Дата") { Text(dateText).font(.system(size: 16)).foregroundColor(Theme.text) }
                Divider().overlay(Theme.line)
                row("Стоимость") {
                    if let p = price { Text("\(p)").font(.system(size: 16)).foregroundColor(Theme.text); LumenGem(size: 18); Text(lumenWord(p)).font(.system(size: 16)).foregroundColor(Theme.text) }
                    else { Text("—").foregroundColor(Theme.text) }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.line, lineWidth: 1))
            .padding(.top, 6)
            if o.hidden { Text("Скрыт из профиля").font(.system(size: 13)).foregroundColor(Theme.muted).padding(.top, 4) }
            if canManage {
                HStack(spacing: 10) {
                    Button {
                        guard !busy else { return }; busy = true
                        Task { do { try await store.hide(o.id, !o.hidden); o.hidden.toggle() } catch { model.say(error.localizedDescription) }; busy = false }
                    } label: {
                        Text(o.hidden ? "Показать" : "Скрыть").font(.system(size: 14, weight: .semibold)).foregroundColor(Theme.text)
                            .frame(maxWidth: .infinity).frame(height: 48).background(Theme.panel2, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    Button { if !busy { confirmSell = true } } label: {
                        Text("Обменять").font(.system(size: 14, weight: .semibold)).foregroundColor(Theme.danger)
                            .frame(maxWidth: .infinity).frame(height: 48).background(Theme.panel2, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }
                .padding(.top, 10)
            }
            Button { dismiss() } label: {
                Text("OK").font(.system(size: 17, weight: .black)).foregroundColor(.white)
                    .frame(maxWidth: .infinity).frame(height: 54)
                    .background(Theme.accent, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .padding(.top, 6)
        }
        .padding(18)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.panel.ignoresSafeArea())
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .alert("Обменять подарок?", isPresented: $confirmSell) {
            Button("Отмена", role: .cancel) {}
            Button("Обменять", role: .destructive) {
                busy = true
                Task { do { let r = try await store.sell(o.id); model.say("Получено: \(r) \(lumenWord(r))"); dismiss() } catch { model.say(error.localizedDescription); busy = false } }
            }
        } message: {
            Text("«\(o.name)» пропадёт из профиля. Вы получите \(refund) \(lumenWord(refund)) — это меньше цены подарка.")
        }
    }
}

struct OwnedGrid: View {
    let list: [OwnedGift]
    let onTap: (OwnedGift) -> Void
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
            ForEach(list) { o in
                Button { onTap(o) } label: {
                    VStack(spacing: 4) {
                        GiftThumb(id: o.giftId)
                        Text("№\(o.serial)").font(.system(size: 12, weight: .bold)).foregroundColor(rarityColor(o.rarity))
                        if o.hidden { Text("Скрыт").font(.system(size: 10)).foregroundColor(Theme.muted) }
                    }
                    .padding(6).background(Theme.panel, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .opacity(o.hidden ? 0.5 : 1)
                }.buttonStyle(BouncyButtonStyle(drop: true))
            }
        }
        .padding(.horizontal, 14)
    }
}

private struct CatalogGrid: View {
    @ObservedObject var store = GiftStore.shared
    var onlyRare = false
    var rarityFilter = "all"
    let onPick: (Gift) -> Void
    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            ForEach(store.catalog.filter { (!onlyRare || $0.rarity != "common") && (rarityFilter == "all" || $0.rarity == rarityFilter) }) { g in
                Button { onPick(g) } label: {
                    VStack(spacing: 6) {
                        GiftThumb(id: g.id)
                        Text(g.name).font(.system(size: 15, weight: .bold)).foregroundColor(Theme.text).multilineTextAlignment(.center)
                        RarityBadge(r: g.rarity)
                        HStack(spacing: 4) {
                            LumenGem(size: 16)
                            Text(g.left > 0 ? "\(g.price)" : "Раскуплено").font(.system(size: 15, weight: .black)).foregroundColor(Theme.text)
                        }
                        Text("\(g.left) из \(g.supply)").font(.system(size: 12)).foregroundColor(Theme.muted)
                    }
                    .padding(10).frame(maxWidth: .infinity)
                    .background(LinearGradient(colors: [Theme.a1.opacity(g.rarity == "common" ? 0.05 : 0.16), Theme.panel], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(Theme.line, lineWidth: 0.8))
                }.buttonStyle(BouncyButtonStyle(drop: true))
            }
        }
        .padding(.horizontal, 14)
    }
}

/// Раздел «Подарки»: каталог и мои подарки
struct GiftsView: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject private var store = GiftStore.shared
    @ObservedObject private var lumens = Lumens.shared
    @State private var pick: Gift?
    @State private var view: OwnedGift?
    @State private var catalogFilter = "all"
    @Namespace private var giftFilterSpace
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    LumenGem(size: 22)
                    Text("\(lumens.balance) \(lumenWord(lumens.balance))").font(.system(size: 16, weight: .bold)).foregroundColor(Theme.text)
                }.padding(.horizontal, 18)
                Text("Редкие подарки с ограниченным тиражом. Купите себе или подарите другу из его профиля.")
                    .font(.system(size: 14)).foregroundColor(Theme.muted).padding(.horizontal, 18)
                HStack(spacing: 4) {
                    ForEach(["all", "rare", "legendary"], id: \.self) { key in
                        Button { withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) { catalogFilter = key } } label: {
                            Text(key == "all" ? "Все" : key == "rare" ? "Редкие" : "Легендарные")
                                .font(.system(size: 12, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                                .foregroundColor(Theme.text).frame(maxWidth: .infinity).frame(height: 36)
                                .background { if catalogFilter == key { Color.clear.lumoGlass(Capsule(), tint: Theme.a1.opacity(0.17)).matchedGeometryEffect(id: "giftFilter", in: giftFilterSpace) } }
                        }.buttonStyle(BouncyButtonStyle(drop: true))
                    }
                }.padding(4).lumoGlass(Capsule()).padding(.horizontal, 14)
                CatalogGrid(rarityFilter: catalogFilter) { pick = $0 }
                if !store.mine.isEmpty {
                    HStack(spacing: 5) { SeasonalGiftMark(); Text("МОИ ПОДАРКИ").font(.system(size: 12, weight: .bold)).foregroundColor(Theme.muted) }.padding(.horizontal, 20).padding(.top, 10)
                    OwnedGrid(list: store.mine) { view = $0 }
                }
            }
            .padding(.vertical, 10).padding(.bottom, 30)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("Подарки").navigationBarTitleDisplayMode(.inline)
        .task { await store.load(); await lumens.load() }
        .sheet(item: $pick) { g in GiftDetailSheet(gift: g).environmentObject(model) }
        .sheet(item: $view) { o in OwnedGiftSheet(o: o).environmentObject(model) }
    }
}

/// Выбор подарка для человека: Premium в подарок и каталог подарков
struct GiftShopSheet: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject private var lumens = Lumens.shared
    @Environment(\.dismiss) private var dismiss
    let user: String
    @State private var pick: Gift?
    @State private var info = false
    @State private var rare = false
    @State private var wallet = false
    var body: some View {
        let name = model.displayName(user)
        let pr = model.profiles[user]
        ZStack(alignment: .top) {
            Theme.bg.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 8) {
                    ZStack { StarSparkles().frame(width: 300, height: 170)
                        AvatarView(name: name, url: pr?.avatarURL, color: pr?.color ?? 0, size: 104) }
                        .padding(.top, 50)
                    Text("Подарить Premium").font(.system(size: 28, weight: .black)).foregroundColor(Theme.text)
                    Text("Подарите \(name) доступ к дополнительным функциям Lumo.")
                        .font(.system(size: 15)).foregroundColor(Theme.muted).multilineTextAlignment(.center).padding(.horizontal, 28)
                    HStack(spacing: 10) {
                        ForEach(Array([("1 месяц", Color(hex: 0x4CAF50), "", 1, "199 ₽"), ("6 месяцев", Color(hex: 0x22A6FF), "-38%", 6, "1 490 ₽"), ("1 год", Color(hex: 0xFF5B5B), "-58%", 12, "2 490 ₽")].enumerated()), id: \.offset) { _, t in
                            Button { Pay.shared.showPlans(to: user, months: t.3) } label: {
                                VStack(spacing: 4) {
                                    Image(systemName: "gift.fill").font(.system(size: 30)).foregroundColor(t.1).frame(width: 64, height: 64)
                                        .background(t.1.opacity(0.22), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    Text(t.0).font(.system(size: 15, weight: .black)).foregroundColor(Theme.text).padding(.top, 4)
                                    Text("Premium").font(.system(size: 13)).foregroundColor(Theme.muted)
                                    Text(t.4).font(.system(size: 13, weight: .bold)).foregroundColor(Theme.a1)
                                        .padding(.horizontal, 12).padding(.vertical, 5).background(Theme.a1.opacity(0.15), in: Capsule()).padding(.top, 4)
                                }
                                .frame(maxWidth: .infinity).padding(.vertical, 14)
                                .background(Theme.panel, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                                .overlay(alignment: .topTrailing) {
                                    if !t.2.isEmpty {
                                        Text(t.2).font(.system(size: 10.5, weight: .black)).foregroundColor(.white)
                                            .padding(.horizontal, 6).padding(.vertical, 2)
                                            .background(LinearGradient(colors: [Theme.a1, Color(hex: 0xB069FF)], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 8))
                                            .padding(6)
                                    }
                                }
                            }.buttonStyle(BouncyButtonStyle(drop: true))
                        }
                    }
                    .padding(.horizontal, 14).padding(.top, 6)
                    Text("Оплата картой через ЮMoney прямо в Lumo. Premium включится у получателя сразу после оплаты.")
                        .font(.system(size: 12)).foregroundColor(Theme.muted).multilineTextAlignment(.center).padding(.horizontal, 24)
                    Text("Отправить подарок").font(.system(size: 26, weight: .black)).foregroundColor(Theme.text).padding(.top, 22)
                    Text("Дарите \(name) подарки, которые можно хранить в профиле.")
                        .font(.system(size: 15)).foregroundColor(Theme.muted).multilineTextAlignment(.center).padding(.horizontal, 28)
                    Button { info = true } label: { Text("Подробнее о люменах ›").font(.system(size: 15, weight: .semibold)).foregroundColor(Theme.a1) }
                    HStack(spacing: 8) {
                        chip("Все", !rare) { rare = false }
                        chip("Коллекционные", rare) { rare = true }
                    }
                    CatalogGrid(onlyRare: rare) { pick = $0 }.padding(.bottom, 30)
                }
            }
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 16, weight: .bold)).foregroundColor(Theme.text)
                        .frame(width: 44, height: 44).lumoGlass(Circle(), interactive: true)
                }.buttonStyle(BouncyButtonStyle())
                Spacer()
                // баланс — кнопка: открывает люмены
                Button { wallet = true } label: {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Баланс").font(.system(size: 13)).foregroundColor(Theme.muted)
                        HStack(spacing: 4) {
                            LumenGem(size: 18)
                            Text("\(lumens.balance)").font(.system(size: 16, weight: .black)).foregroundColor(Theme.text)
                            Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold)).foregroundColor(Theme.muted)
                        }
                    }
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(Theme.panel, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }.buttonStyle(BouncyButtonStyle())
            }
            .padding(.horizontal, 16).padding(.top, 8)
        }
        .task { await GiftStore.shared.load(); await Lumens.shared.load() }
        .sheet(item: $pick) { g in GiftDetailSheet(gift: g, to: user, onDone: { dismiss() }).environmentObject(model) }
        .sheet(isPresented: $info) { LumenInfoSheet().presentationDetents([.large]) }
        .sheet(isPresented: $wallet, onDismiss: { Task { await Lumens.shared.load() } }) {
            NavigationStack {
                WalletView().environmentObject(model)
                    .toolbar { ToolbarItem(placement: .cancellationAction) { LumoToolbarIcon(symbol: "xmark", label: "Закрыть") { wallet = false } } }
            }
        }
    }

    private func chip(_ t: String, _ on: Bool, _ a: @escaping () -> Void) -> some View {
        Button(action: a) {
            Text(t).font(.system(size: 15, weight: .semibold)).foregroundColor(on ? Theme.text : Theme.muted)
                .padding(.horizontal, 16).padding(.vertical, 8)
                .lumoGlass(Capsule(), interactive: true, tint: on ? Theme.a1.opacity(0.18) : nil)
        }.buttonStyle(BouncyButtonStyle()).animation(.spring(response: 0.3, dampingFraction: 0.7), value: on)
    }
}

/// Мерцающие звёздочки за аватаром
struct StarSparkles: View {
    var body: some View {
        TimelineView(.animation) { tl in
            let ph = tl.date.timeIntervalSinceReferenceDate / 2.6
            Canvas { ctx, size in
                var g = SeededGen(seed: 7)
                for i in 0..<34 {
                    let x = g.next() * size.width, y = g.next() * size.height, s = 3 + g.next() * 7
                    let a = (sin((ph + Double(i) * 0.13) * 6.283) + 1) / 2 * 0.8 + 0.1
                    var p = Path(); p.move(to: CGPoint(x: x - s, y: y)); p.addLine(to: CGPoint(x: x + s, y: y)); p.move(to: CGPoint(x: x, y: y - s)); p.addLine(to: CGPoint(x: x, y: y + s))
                    ctx.stroke(p, with: .color(Color(hex: 0xFFB020).opacity(a)), lineWidth: 1.6)
                }
            }
        }
    }
}
private struct SeededGen {
    var s: UInt64
    init(seed: UInt64) { s = seed &* 6364136223846793005 &+ 1442695040888963407 }
    mutating func next() -> CGFloat { s = s &* 6364136223846793005 &+ 1442695040888963407; return CGFloat((s >> 33) & 0xFFFFFF) / CGFloat(0xFFFFFF) }
}

/// «Для чего нужны люмены?»
struct LumenInfoSheet: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        VStack(spacing: 10) {
            ZStack { StarSparkles().frame(width: 280, height: 140); LumenGem(size: 84, interactive: true) }.padding(.top, 10)
            Text("Для чего нужны люмены?").font(.system(size: 22, weight: .black)).foregroundColor(Theme.text)
            Text("Возможности люменов Lumo:").font(.system(size: 14)).foregroundColor(Theme.muted)
            VStack(alignment: .leading, spacing: 16) {
                row("gift", "Подарки друзьям", "Дарите друзьям подарки, которые они смогут добавить в профиль.")
                row("paperplane", "Переводы в чате", "Отправляйте люмены другу прямо в переписке.")
                row("lock", "Платные сообщения", "Установите цену, и незнакомцы смогут написать вам только за люмены.")
                row("star", "Ежедневный бонус", "Заходите каждый день и получайте люмены, серия увеличивает награду.")
                row("creditcard", "Покупка картой", "Пополняйте баланс банковской картой прямо в Lumo — люмены зачисляются автоматически.")
            }
            .padding(.horizontal, 22).padding(.top, 10)
            Spacer()
            Button { dismiss() } label: {
                Text("OK").font(.system(size: 17, weight: .black)).foregroundColor(.white).frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(LinearGradient(colors: [Theme.a1, Theme.a2], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }.buttonStyle(BouncyButtonStyle()).padding(.horizontal, 20).padding(.bottom, 14)
        }
        .background(Theme.bg.ignoresSafeArea())
    }
    private func row(_ icon: String, _ t: String, _ d: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon).font(.system(size: 22)).foregroundColor(Theme.a1).frame(width: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(t).font(.system(size: 16, weight: .bold)).foregroundColor(Theme.text)
                Text(d).font(.system(size: 14)).foregroundColor(Theme.muted)
            }
        }
    }
}

/// Подарки человека в его профиле
struct ProfileGiftsRow: View {
    @ObservedObject private var store = GiftStore.shared
    @EnvironmentObject var model: AppModel
    let userId: String
    @State private var view: OwnedGift?
    var body: some View {
        // контейнер не должен быть пустым: у пустой группы .task не запускается — подарки так и не загружались
        VStack(spacing: 0) {
            Color.clear.frame(height: 0)
            let l = store.of[userId] ?? []
            if !l.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("ПОДАРКИ · \(l.count)").font(.system(size: 12, weight: .bold)).foregroundColor(Theme.muted).padding(.horizontal, 6)
                    OwnedGrid(list: l) { view = $0 }.padding(.horizontal, -14)
                }
            } else if store.of[userId] != nil {
                VStack(spacing: 6) {
                    Image(systemName: "gift").font(.system(size: 28)).foregroundColor(Theme.muted)
                    Text("Пока нет подарков").font(.subheadline).foregroundColor(Theme.muted)
                }
                .frame(maxWidth: .infinity).padding(.vertical, 22)
            }
        }
        .task { await store.loadUser(userId); await store.ensureArt() }
        .sheet(item: $view) { o in OwnedGiftSheet(o: o).environmentObject(model) }
    }
}

/// Подарок в переписке: плашка «кто отправил» и карточка с подарком
struct GiftMessageCard: View {
    @EnvironmentObject var model: AppModel
    let m: Message
    let chat: ChatItem?
    @State private var open: OwnedGift?
    private var mine: Bool { m.senderId == model.myId }
    var body: some View {
        let gid = m.meta.str("gift_id") ?? ""
        let name = m.meta.str("name") ?? ""
        let rarity = m.meta.str("rarity") ?? ""
        let serial = m.meta.int("serial") ?? 0
        let supply = m.meta.int("supply") ?? 0
        let price = m.meta.int("price") ?? 0
        let c = rarityColor(rarity)
        let who = mine ? "Вы отправили подарок: \(model.displayName(chat?.peerId))" : "\(model.displayName(m.senderId)) отправил(а) Вам подарок"
        VStack(spacing: 10) {
            Text("\(who) стоимостью \(price) \(lumenWord(price))")
                .font(.system(size: 14, weight: .semibold)).foregroundColor(Theme.text).multilineTextAlignment(.center)
                .padding(.horizontal, 14).padding(.vertical, 6).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                .padding(.horizontal, 24)
            VStack(spacing: 6) {
                GiftThumb(id: gid).frame(width: 150, height: 150)
                Text("Подарок").font(.system(size: 18, weight: .black)).foregroundColor(Theme.text).padding(.top, 4)
                Text("\(name) №\(serial) из \(supply)").font(.system(size: 14, weight: .bold)).foregroundColor(c).multilineTextAlignment(.center)
                Text(mine ? "Подарок появится в профиле получателя." : "Подарок добавлен в ваш профиль.")
                    .font(.system(size: 13)).foregroundColor(Theme.muted).multilineTextAlignment(.center)
                Button { open = OwnedGift(id: 0, giftId: gid, name: name, rarity: rarity, serial: serial, supply: supply, from: m.senderId, at: isoUtc(m.createdAt), to: mine ? chat?.peerId : model.myId, price: price) } label: {
                    Text("Посмотреть").font(.system(size: 16, weight: .bold)).foregroundColor(Theme.text)
                        .padding(.horizontal, 26).padding(.vertical, 10).background(Capsule().fill(c.opacity(0.3)))
                }.padding(.top, 6)
            }
            .padding(16).frame(width: 250)
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(LinearGradient(colors: [c.opacity(0.35), Theme.panel], startPoint: .top, endPoint: .bottom)))
            .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(c.opacity(0.45), lineWidth: 1))
        }
        .frame(maxWidth: .infinity).padding(.vertical, 8)
        .sheet(item: $open) { o in OwnedGiftSheet(o: o).environmentObject(model) }
    }
}



// Confirmed by the server, not a balance-changing action.
struct WalletReceiptCard: View {
    @EnvironmentObject private var model: AppModel
    let m: Message
    let chat: ChatItem?
    @State private var details = false
    private var mine: Bool { m.senderId == model.myId }
    private var premium: Bool { m.kind == "premium_gift" }
    private var accent: Color { premium ? Color(hex: 0x8160f5) : Color(hex: 0xf59c35) }
    private var months: Int { m.meta.int("months") ?? 0 }
    private var duration: String {
        switch months { case 1: return "1 месяц"; case 6: return "6 месяцев"; case 12: return "1 год"; default: return "\(months) мес." }
    }
    private var title: String {
        let n = m.meta.int("amount") ?? 0
        return premium ? "Lumo Premium" : "\(mine ? "" : "+")\(n.formatted(.number.locale(Locale(identifier: "ru_RU")))) \(lumenWord(n))"
    }
    private var who: String { mine ? "Вы → \(model.displayName(chat?.peerId))" : model.displayName(m.senderId) }
    private var state: String { premium ? (mine ? "Подписка подарена" : "Подписка активирована") : (mine ? "Люмены отправлены" : "Зачислено на баланс") }
    var body: some View {
        VStack(spacing: 7) {
            ZStack {
                Circle().fill(accent.opacity(0.16)).frame(width: 76, height: 76)
                if premium {
                    Image(systemName: "star.fill").font(.system(size: 49, weight: .semibold)).foregroundColor(accent)
                } else { LumenGem(size: 58, interactive: true) }
            }
            Text(who).font(.system(size: 13)).foregroundColor(Theme.muted)
            Text(title).font(.system(size: 23, weight: .black, design: .rounded)).foregroundColor(Theme.text)
            if premium { Text(duration).font(.system(size: 16, weight: .bold)).foregroundColor(accent) }
            Text(state).font(.system(size: 13)).foregroundColor(Theme.muted)
            Button { details = true } label: {
                Text("Подробнее").font(.system(size: 14, weight: .semibold)).foregroundColor(Theme.text)
                    .frame(maxWidth: .infinity).padding(.vertical, 11)
                    .background(accent.opacity(0.18), in: RoundedRectangle(cornerRadius: 15))
            }.buttonStyle(.plain).padding(.top, 5)
            Text(Fmt.clock(m.createdAt)).font(.system(size: 11)).foregroundColor(Theme.muted).frame(maxWidth: .infinity, alignment: .trailing)
        }
        .multilineTextAlignment(.center).padding(16).frame(maxWidth: 280)
        .background(RoundedRectangle(cornerRadius: 26).fill(LinearGradient(colors: [accent.opacity(0.21), Theme.panel], startPoint: .top, endPoint: .bottom)))
        .overlay(RoundedRectangle(cornerRadius: 26).stroke(accent.opacity(0.38), lineWidth: 1))
        .frame(maxWidth: .infinity).padding(.horizontal, 22).padding(.vertical, 8)
        .sheet(isPresented: $details) {
            WalletDetailView(title: title, name: model.displayName(mine ? chat?.peerId : m.senderId),
                             chat: chat, date: m.createdAt, mine: mine, premium: premium, term: duration)
        }
    }
}

private struct WalletDetailView: View {
    let title: String
    let name: String
    let chat: ChatItem?
    let date: Date
    let mine: Bool
    let premium: Bool
    let term: String
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var floating = false
    private var accent: Color { Color(hex: premium ? 0x8954ff : 0xffab29) }
    private var day: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = "d MMMM yyyy"
        return f.string(from: date)
    }
    private func line(_ label: String, _ value: String, person: Bool = false) -> some View {
        HStack(spacing: 8) {
            Text(label).foregroundColor(Theme.muted)
            Spacer(minLength: 4)
            if person { AvatarView(name: name, url: chat?.displayAvatar, color: chat?.displayColor ?? 0, size: 30) }
            Text(value).fontWeight(.semibold).foregroundColor(Theme.text).multilineTextAlignment(.trailing).lineLimit(2)
        }.font(.system(size: 16)).frame(minHeight: 44)
    }
    private var jewel: some View {
        ZStack {
            Circle().fill(accent.opacity(0.23)).frame(width: 106,height: 106).blur(radius: 24)
            if premium {
                Image(systemName: "star.fill").font(.system(size: 86)).foregroundStyle(LinearGradient(colors: [.purple,accent,.indigo], startPoint: .topLeading, endPoint: .bottomTrailing))
            } else { LumenGem(size: 100, interactive: true) }
            Text("✦").font(.title2).offset(x: -72,y: 14)
            Text("✦").font(.headline).offset(x: 70,y: -24)
        }.foregroundColor(accent).shadow(color: accent.opacity(0.25), radius: 8, y: 6)
        .offset(y: floating ? -4 : 3).accessibilityHidden(true)
        .onAppear { if !reduce { withAnimation(.easeInOut(duration: 1.65).repeatForever(autoreverses: true)) { floating = true } } }
    }
    private var panel: some View {
        VStack(spacing: 10) {
            ZStack(alignment: .trailing) {
                Text(premium ? "Детали подарка" : "Детали перевода").font(.system(size: 21,weight: .bold)).frame(maxWidth: .infinity)
                Button { dismiss() } label: { Image(systemName: "xmark").font(.headline).foregroundColor(Theme.muted).frame(width: 34,height: 34).background(Color.gray.opacity(0.14),in: Circle()).frame(width: 44,height: 44) }.accessibilityLabel("Закрыть")
            }
            ScrollView {
                VStack(spacing: 9) {
                    jewel.padding(.vertical, 6)
                    Text(title).font(.system(size: 31,weight: .heavy,design: .rounded)).lineLimit(1).minimumScaleFactor(0.58)
                    Label(premium ? (mine ? "Подписка подарена" : "Подписка активирована") : "Перевод выполнен", systemImage: "checkmark.circle.fill").font(.headline).foregroundColor(.green)
                    VStack(spacing: 0) {
                        line(mine ? "Получатель" : "Отправитель",name,person: true)
                        if premium { Divider(); line("Срок",term) }
                        Divider()
                        line("Дата",day)
                        Divider()
                        line("Время",Fmt.clock(date))
                    }.padding(.horizontal,16).padding(.vertical,6).background(Color.gray.opacity(0.1),in: RoundedRectangle(cornerRadius: 20)).padding(.top,10)
                }.padding(.horizontal, 2)
            }
            Button { dismiss() } label: {
                Text("Готово").font(.headline).foregroundColor(.white).frame(maxWidth: .infinity,minHeight: 52)
                    .background(LinearGradient(colors: [Color(hex: 0x875aff),Color(hex: 0x6036ed)], startPoint: .leading,endPoint: .trailing),in: Capsule())
            }
        }.foregroundColor(Theme.text).padding(.horizontal,16).padding(.top,18).padding(.bottom,10)
        .background(Theme.panel.ignoresSafeArea())
    }
    var body: some View {
        if #available(iOS 16.0, *) {
            panel.presentationDetents([.height(premium ? 559 : 515), .large]).presentationDragIndicator(.visible)
        } else { panel }
    }
}
