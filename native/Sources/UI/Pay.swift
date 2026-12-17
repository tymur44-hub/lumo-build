import SwiftUI
import WebKit
import CoreMotion
import simd

// MARK: - Оплата внутри Lumo
// Окно оплаты открывается поверх любого экрана, без адресной строки и кнопок браузера — только крестик.
// После оплаты ЮMoney возвращает на lumomess.ru/?lumo_paid=1 — окно закрывается само,
// а статус заказа проверяется, пока люмены или Premium не будут зачислены.

let payReturnURL = "https://lumomess.ru/?lumo_paid=1"
let lumenRate = 1.7

func rub(_ v: Double) -> String {
    let f = NumberFormatter(); f.numberStyle = .decimal; f.locale = Locale(identifier: "ru_RU")
    f.maximumFractionDigits = v.rounded() == v ? 0 : 2; f.minimumFractionDigits = f.maximumFractionDigits
    return (f.string(from: NSNumber(value: v)) ?? "\(v)") + " ₽"
}

@MainActor
final class Pay {
    static let shared = Pay()
    private var watching = Set<String>()
    private weak var shown: UIViewController?

    /// Создаёт заказ (люмены или Premium) и открывает окно оплаты
    func buy(kind: String, qty: Int, to: String? = nil) async {
        do {
            var body: JSON = ["action": "create", "kind": kind, "qty": qty, "return_url": payReturnURL]
            if let t = to { body["to"] = t }
            let r = try await API.shared.function("-yoomoney", body: body) as? JSON
            guard let s = r?.str("url"), let u = URL(string: s) else {
                AppModel.shared.say(r?.str("error") ?? "Не удалось создать платёж"); return
            }
            open(u, order: r?.str("order_id"), to: to)
        } catch {
            AppModel.shared.say((error as? APIError)?.message ?? "Не удалось создать платёж, проверьте соединение")
        }
    }

    func open(_ url: URL, order: String?, to: String? = nil) {
        let host = UIHostingController(rootView: PaySheet(url: url) { [weak self] paid in self?.close(paid: paid) })
        host.modalPresentationStyle = .pageSheet
        if let sc = host.sheetPresentationController { sc.detents = [.large()]; sc.prefersGrabberVisible = false; sc.preferredCornerRadius = 22 }
        var top = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first?.rootViewController
        while let p = top?.presentedViewController, !p.isBeingDismissed { top = p }
        top?.present(host, animated: true)
        shown = host
        if let o = order { watch(o, to: to) }
    }

    /// Окно выбора срока Premium поверх любого экрана
    func showPlans(to: String? = nil, months: Int = 12) {
        let host = UIHostingController(rootView: PremiumPlansSheet(to: to, sel: months).environmentObject(AppModel.shared))
        host.modalPresentationStyle = .pageSheet
        var top = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first?.rootViewController
        while let p = top?.presentedViewController, !p.isBeingDismissed { top = p }
        top?.present(host, animated: true)
    }

    private func close(paid: Bool) {
        shown?.dismiss(animated: true)
        shown = nil
        if paid { AppModel.shared.say("Платёж принят. Зачисляем…") }
    }

    /// Проверяем заказ, пока он не оплачен (до 20 минут)
    private func watch(_ order: String, to: String?) {
        guard watching.insert(order).inserted else { return }
        Task { @MainActor in
            defer { watching.remove(order) }
            for _ in 0..<400 {
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                guard let j = (try? await API.shared.rpc("lm_pay_status", ["p_order": order])) as? JSON else { continue }
                if j.str("status") == "paid" {
                    let qty = j.int("qty") ?? 0
                    if j.str("kind") == "prem" {
                        await AppModel.shared.loadMe()
                        AppModel.shared.say(to == nil ? "Оплата прошла. Lumo Premium активирован" : "Оплата прошла. Premium подарен")
                    } else {
                        AppModel.shared.say("Оплата прошла. Начислено \(qty) \(lumenWord(qty))")
                    }
                    await Lumens.shared.load()
                    NotificationCenter.default.post(name: .lumoPaid, object: nil)
                    return
                }
                if j.str("status") == "unknown" { return }
            }
        }
    }
}

extension Notification.Name { static let lumoPaid = Notification.Name("lumoPaid") }

// MARK: - Окно оплаты

private final class PayWebModel: NSObject, ObservableObject, WKNavigationDelegate, WKUIDelegate {
    @Published var progress: Double = 0.05
    @Published var loading = true
    var onPaid: (() -> Void)?
    let web: WKWebView

    override init() {
        let cfg = WKWebViewConfiguration()
        cfg.defaultWebpagePreferences.allowsContentJavaScript = true
        cfg.websiteDataStore = .default()
        web = WKWebView(frame: .zero, configuration: cfg)
        super.init()
        web.navigationDelegate = self
        web.uiDelegate = self
        web.isOpaque = false
        web.backgroundColor = .clear
        web.scrollView.backgroundColor = .clear
        web.addObserver(self, forKeyPath: "estimatedProgress", options: .new, context: nil)
    }
    deinit { web.removeObserver(self, forKeyPath: "estimatedProgress") }

    override func observeValue(forKeyPath k: String?, of o: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
        progress = web.estimatedProgress
    }

    func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let u = a.request.url else { decisionHandler(.allow); return }
        // возврат после оплаты — закрываем окно
        if (u.host ?? "").hasSuffix("lumomess.ru") && u.absoluteString.contains("lumo_paid") {
            decisionHandler(.cancel); onPaid?(); return
        }
        // приложения банков (СБП, SberPay и т.п.) — открываем их
        if let s = u.scheme?.lowercased(), s != "http", s != "https", s != "about", s != "data", s != "blob" {
            decisionHandler(.cancel)
            UIApplication.shared.open(u)
            return
        }
        decisionHandler(.allow)
    }
    // ссылки «в новом окне» открываем здесь же
    func webView(_ w: WKWebView, createWebViewWith c: WKWebViewConfiguration, for a: WKNavigationAction, windowFeatures f: WKWindowFeatures) -> WKWebView? {
        if a.targetFrame == nil, let u = a.request.url { w.load(URLRequest(url: u)) }
        return nil
    }
    func webView(_ w: WKWebView, didStartProvisionalNavigation n: WKNavigation!) { loading = true }
    func webView(_ w: WKWebView, didFinish n: WKNavigation!) { loading = false }
    func webView(_ w: WKWebView, didFail n: WKNavigation!, withError e: Error) { loading = false }
    func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: Error) { loading = false }
}

private struct PayWebRep: UIViewRepresentable {
    let m: PayWebModel
    func makeUIView(context: Context) -> WKWebView { m.web }
    func updateUIView(_ v: WKWebView, context: Context) {}
}

struct PaySheet: View {
    let url: URL
    let onClose: (Bool) -> Void
    @StateObject private var m = PayWebModel()
    @State private var started = false

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                VStack(spacing: 1) {
                    Text("Оплата").font(.system(size: 17, weight: .bold)).foregroundColor(Theme.text)
                    HStack(spacing: 4) {
                        Image(systemName: "lock.fill").font(.system(size: 10, weight: .bold))
                        Text("Банковская карта · ЮMoney").font(.system(size: 12))
                    }.foregroundColor(Theme.muted)
                }
                HStack {
                    Button { onClose(false) } label: {
                        Image(systemName: "xmark").font(.system(size: 15, weight: .bold)).foregroundColor(Theme.text)
                            .frame(width: 36, height: 36).background(Circle().fill(Theme.panel2))
                    }
                    .buttonStyle(BouncyButtonStyle())
                    Spacer()
                }
            }
            .padding(.horizontal, 14).padding(.top, 14).padding(.bottom, 10)
            ZStack(alignment: .top) {
                PayWebRep(m: m).opacity(m.loading && m.progress < 0.3 ? 0 : 1)
                if m.loading && m.progress < 0.3 {
                    VStack(spacing: 14) {
                        LumenLive(size: 46)
                        Text("Открываем оплату…").font(.system(size: 15)).foregroundColor(Theme.muted)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                if m.loading {
                    GeometryReader { g in
                        Capsule().fill(Theme.accent).frame(width: g.size.width * max(0.05, m.progress), height: 2.5)
                            .animation(.easeOut(duration: 0.25), value: m.progress)
                    }.frame(height: 2.5)
                }
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .onAppear {
            guard !started else { return }
            started = true
            m.onPaid = { onClose(true) }
            m.web.load(URLRequest(url: url))
        }
    }
}

// MARK: - Раздел «Люмены» (как «Звёзды» в Telegram)

struct WalletView: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject private var lumens = Lumens.shared
    @State private var rows: [LedgerRow] = []
    @State private var tab = 0
    @State private var busy = false
    @State private var buy = false
    @State private var pickFriend = false
    @State private var sendTo: LumenTarget?
    @State private var loaded = false
    @State private var showGifts = false
    @State private var showInfo = false
    @State private var showHistory = false
    @State private var cardDragging = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Namespace private var walletFilter

    private var shown: [LedgerRow] { tab == 1 ? rows.filter { $0.delta > 0 } : tab == 2 ? rows.filter { $0.delta < 0 } : rows }

    var body: some View {
        ScrollView {
                VStack(spacing: 16) {
                    LiveWalletCard(motionAllowed: !showHistory && !showGifts && !showInfo && !buy && !pickFriend && sendTo == nil, owner: model.me?.name ?? "", accountID: model.myId ?? "", dragging: $cardDragging, front: { balanceCard })
                    HStack(spacing: 8) {
                        quickAction("plus", "Пополнить") { buy = true }
                        quickAction("paperplane.fill", "Отправить") { pickFriend = true }
                        if RemoteConfig.shared.on("gifts") {
                            quickAction("gift.fill", "Подарки") { showGifts = true }
                        }
                        quickAction("clock.arrow.circlepath", "История") { tab = 0; showHistory = true }
                    }
                    HStack {
                        Text("Последние операции").font(.system(size: 21, weight: .bold)).foregroundColor(Theme.text)
                        Spacer()
                    }
                    history(Array(rows.prefix(3)))
                    Button { tab = 0; showHistory = true } label: {
                        HStack(spacing: 8) {
                            Text("Показать все операции").font(.system(size: 15, weight: .semibold))
                            Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold))
                        }.foregroundColor(Theme.a1).frame(maxWidth: .infinity).frame(height: 48)
                            .lumoGlass(Capsule(), interactive: true)
                    }.buttonStyle(BouncyButtonStyle(drop: true))
                    if RemoteConfig.shared.on("gifts") {
                        HStack {
                            Text("На что потратить").font(.system(size: 20, weight: .bold)).foregroundColor(Theme.text)
                            Spacer()
                        }
                        HStack(spacing: 10) {
                            spendTile("gift.fill", "Подарки", "Порадовать друзей") { showGifts = true }
                            spendTile("square.stack.fill", "Коллекции", "Редкие подарки") { showGifts = true }
                        }
                    }
                    earnCard
                    Button { claim() } label: {
                        HStack(spacing: 8) {
                            if busy { ProgressView() } else { Image(systemName: lumens.canClaim ? "sparkles" : "checkmark") }
                            Text(lumens.canClaim ? "Получить бонус дня" : "Бонус получен")
                                .font(.system(size: 16, weight: .semibold))
                        }.foregroundColor(lumens.canClaim ? Theme.a1 : Theme.muted)
                            .frame(maxWidth: .infinity).frame(height: 50)
                            .lumoGlass(Capsule(), interactive: true, tint: Theme.a1.opacity(0.13))
                    }.buttonStyle(BouncyButtonStyle(drop: true)).disabled(!lumens.canClaim || busy)
                    payInfo
                    Color.clear.frame(height: 90)
                }.padding(.horizontal, 16).padding(.top, 12)
        }
        .scrollDisabled(cardDragging)
        .refreshable { await lumens.load(); await reload() }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("Кошелёк").navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showInfo = true } label: { Image(systemName: "info.circle").foregroundColor(Theme.a1) }
                    .accessibilityLabel("О люменах")
            }
        }
        .task { await lumens.load(); await reload() }
        .onReceive(NotificationCenter.default.publisher(for: .lumoPaid)) { _ in Task { await reload() } }
        .sheet(isPresented: $buy) { BuyLumensSheet().environmentObject(model) }
        .sheet(isPresented: $showHistory) {
            NavigationStack {
                ScrollView {
                    VStack(spacing: 14) {
                        segmented
                        history(shown)
                        if rows.count >= 80 {
                            Text("Показаны последние 80 операций, доступных в текущей истории.").font(.footnote).foregroundColor(Theme.muted)
                        }
                    }.padding(16)
                }
                .refreshable { await reload() }
                .background(Theme.bg.ignoresSafeArea())
                .navigationTitle("История операций").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { LumoToolbarIcon(symbol: "xmark", label: "Закрыть") { showHistory = false } } }
            }.presentationDetents([.large])
        }
        .sheet(isPresented: $showInfo) { LumenInfoSheet().presentationDetents([.large]) }
        .sheet(isPresented: $showGifts, onDismiss: { Task { await lumens.load(); await reload() } }) {
            NavigationStack { GiftsView().environmentObject(model) }
        }
        .sheet(isPresented: $pickFriend) {
            WalletRecipientPicker(premium: false) { id in
                pickFriend = false
                Task { try? await Task.sleep(nanoseconds: 450_000_000); sendTo = LumenTarget(id: id) }
            }
            .environmentObject(model)
        }
        .sheet(item: $sendTo, onDismiss: { Task { await lumens.load(); await reload() } }) { t in SendLumensSheet(userId: t.id).environmentObject(model) }
    }

    private var balanceCard: some View {
        ZStack(alignment: .bottomTrailing) {
            RoundedRectangle(cornerRadius: 28).fill(LinearGradient(
                colors: scheme == .dark ? [Color(hex: 0x141526), Color(hex: 0x332454), Color(hex: 0x5351BD)] :
                    [Color(hex: 0x514DE3), Color(hex: 0x7759E9), Color(hex: 0x9388FF)],
                startPoint: .topLeading, endPoint: .bottomTrailing))
            Ellipse().strokeBorder(Color.white.opacity(0.23), lineWidth: 1.5)
                .frame(width: 210, height: 110).rotationEffect(.degrees(-34)).offset(x: 70, y: 30)
            Ellipse().strokeBorder(Color(hex: 0x8AD7FF).opacity(0.36), lineWidth: 2)
                .frame(width: 220, height: 100).rotationEffect(.degrees(-34)).offset(x: 66, y: 15)
            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    Label("Lumo Wallet", systemImage: "wallet.bifold.fill").font(.system(size: 16, weight: .semibold))
                    Spacer()
                    Image(systemName: "sparkle").font(.system(size: 17, weight: .medium))
                }
                Spacer(minLength: 10)
                Text("Доступно сейчас").font(.system(size: 12, weight: .medium)).foregroundColor(.white.opacity(0.75))
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(lumens.balance.formatted()).font(.system(size: 39, weight: .bold, design: .rounded))
                        .monospacedDigit().contentTransition(.numericText())
                        .animation(reduced ? nil : .spring(response: 0.38, dampingFraction: 0.8), value: lumens.balance)
                    Text(lumenWord(lumens.balance)).font(.system(size: 14, weight: .semibold))
                }.lineLimit(1).minimumScaleFactor(0.52).padding(.trailing, 82)
                Text("Внутренний баланс Lumo").font(.caption).foregroundColor(.white.opacity(0.72))
            }.foregroundColor(.white).padding(22).allowsHitTesting(false)
        }
        .frame(height: 195)
        .clipShape(RoundedRectangle(cornerRadius: 28))
        .overlay(RoundedRectangle(cornerRadius: 28).strokeBorder(.white.opacity(0.28), lineWidth: 1))
        .shadow(color: Color(hex: 0x7055E7).opacity(scheme == .dark ? 0.16 : 0.22), radius: 14, y: 7)
    }

    private func quickAction(_ icon: String, _ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 7) {
                Image(systemName: icon).font(.system(size: 21, weight: .semibold)).foregroundColor(Theme.a1)
                    .frame(width: 53, height: 53).lumoGlass(Circle(), interactive: true)
                Text(title).font(.system(size: 11, weight: .semibold)).foregroundColor(Theme.text).lineLimit(1).minimumScaleFactor(0.7)
            }.frame(maxWidth: .infinity)
        }.buttonStyle(BouncyButtonStyle(drop: true))
    }

    private func spendTile(_ icon: String, _ title: String, _ subtitle: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: icon).font(.system(size: 20, weight: .semibold)).foregroundColor(Theme.a1)
                Text(title).font(.system(size: 15, weight: .bold)).foregroundColor(Theme.text)
                Text(subtitle).font(.caption).foregroundColor(Theme.muted)
            }.frame(maxWidth: .infinity, alignment: .leading).padding(14)
                .background(Theme.panel, in: RoundedRectangle(cornerRadius: 20))
        }.buttonStyle(BouncyButtonStyle(drop: true))
    }

    private var earnCard: some View {
        VStack(spacing: 0) {
            row(icon: "calendar", color: 0xff9a3d, title: "Ежедневный бонус",
                sub: lumens.streak > 0 ? "Серия \(lumens.streak) дн. подряд — завтра +\(min(3 + lumens.streak, 10))" : "Заходите каждый день — до 10 люменов в день")
            Divider().overlay(Theme.line).padding(.leading, 62)
            row(icon: "heart.fill", color: 0xff5e8a, title: "Поддержка от читателей", sub: "Люмены за ваши сообщения и посты в каналах")
            Divider().overlay(Theme.line).padding(.leading, 62)
            row(icon: "gamecontroller.fill", color: 0x7c5cff, title: "Игры с друзьями", sub: "Ставки и выигрыши в играх Lumo")
        }
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(alignment: .topLeading) {
            Text("ЗАРАБОТАТЬ ЛЮМЕНЫ").font(.system(size: 12, weight: .bold)).foregroundColor(Theme.muted).offset(x: 14, y: -20)
        }
        .padding(.top, 18)
    }

    private var payInfo: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.shield.fill").font(.system(size: 17, weight: .semibold)).foregroundColor(.white)
                .frame(width: 34, height: 34).background(RoundedRectangle(cornerRadius: 10).fill(Color(hex: 0x2bd67b)))
            VStack(alignment: .leading, spacing: 2) {
                Text("Пополнение кошелька").font(.system(size: 15, weight: .bold)).foregroundColor(Theme.text)
                Text("Банковской картой через ЮMoney. Люмены и Premium зачисляются автоматически, обычно за минуту.")
                    .font(.system(size: 13)).foregroundColor(Theme.muted)
            }
            Spacer(minLength: 0)
        }
        .padding(14).background(Theme.panel, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func row(icon: String, color: UInt32, title: String, sub: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.system(size: 16, weight: .semibold)).foregroundColor(.white)
                .frame(width: 34, height: 34).background(RoundedRectangle(cornerRadius: 10).fill(Color(hex: color)))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 15.5, weight: .semibold)).foregroundColor(Theme.text)
                Text(sub).font(.system(size: 13)).foregroundColor(Theme.muted)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14).padding(.vertical, 11)
    }

    private var segmented: some View {
        HStack(spacing: 4) {
            ForEach(Array(["Все операции", "Зачисления", "Списания"].enumerated()), id: \.offset) { i, t in
                Button { withAnimation(reduced ? nil : .spring(response: 0.3, dampingFraction: 0.85)) { tab = i } } label: {
                    Text(t).font(.system(size: 14, weight: .semibold)).foregroundColor(tab == i ? Theme.text : Theme.muted)
                        .frame(maxWidth: .infinity).frame(height: 34)
                        .background { if tab == i { Color.clear.lumoGlass(Capsule(), tint: Theme.a1.opacity(0.15)).matchedGeometryEffect(id: "walletFilter", in: walletFilter) } }
                }
                .buttonStyle(BouncyButtonStyle())
            }
        }
        .padding(3).lumoGlass(Capsule())
    }

    @ViewBuilder private func history(_ entries: [LedgerRow]) -> some View {
        if entries.isEmpty {
            VStack(spacing: 6) {
                Image(systemName: "clock.arrow.circlepath").font(.system(size: 28)).foregroundColor(Theme.muted.opacity(0.6))
                Text(loaded ? "Операций пока нет" : "Загрузка…").font(.system(size: 15)).foregroundColor(Theme.muted)
            }.frame(maxWidth: .infinity).padding(.vertical, 28)
        } else {
            LazyVStack(spacing: 0) {
                ForEach(Array(entries.enumerated()), id: \.element.id) { i, r in
                    if i > 0 { Divider().overlay(Theme.line).padding(.leading, 70) }
                    HStack(spacing: 12) {
                        icon(r)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(title(r)).font(.system(size: 15.5, weight: .semibold)).foregroundColor(Theme.text).lineLimit(1)
                            if let s = sub(r) { Text(s).font(.system(size: 13)).foregroundColor(Theme.muted).lineLimit(1) }
                            Text(r.at.formatted(date: .abbreviated, time: .shortened)).font(.system(size: 12.5)).foregroundColor(Theme.muted)
                        }
                        Spacer(minLength: 4)
                        Text((r.delta > 0 ? "+" : "−") + "\(abs(r.delta))").font(.system(size: 16.5, weight: .bold))
                            .foregroundColor(r.delta > 0 ? Color(hex: 0x2bc46f) : Color(hex: 0xff4d6a))
                        LumenGem(size: 17)
                    }
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .transition(.opacity)
                }
            }
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    @ViewBuilder private func icon(_ r: LedgerRow) -> some View {
        if let u = r.refUser {
            AvatarView(name: model.displayName(u), url: model.profiles[u]?.avatarURL, color: model.profiles[u]?.color ?? 0, size: 44)
        } else {
            let k = kindIcon(r.kind)
            Image(systemName: k.0).font(.system(size: 18, weight: .semibold)).foregroundColor(.white)
                .frame(width: 44, height: 44).background(Circle().fill(LinearGradient(colors: [Color(hex: k.1), Color(hex: k.2)], startPoint: .topLeading, endPoint: .bottomTrailing)))
        }
    }

    private func kindIcon(_ k: String) -> (String, UInt32, UInt32) {
        switch k {
        case "buy": return ("creditcard.fill", 0x2bd67b, 0x18a957)
        case "daily": return ("calendar", 0xffb347, 0xff7a3d)
        case "gift_buy", "gift_sell": return ("gift.fill", 0xff7ab8, 0xc65cff)
        case "game_win", "game_stake", "game_refund": return ("gamecontroller.fill", 0x8a7bff, 0x5b5cff)
        default: return ("sparkles", 0x36b8ff, 0x3a7bff)
        }
    }

    private func title(_ r: LedgerRow) -> String {
        switch r.kind {
        case "tip_in", "tip_out": return r.refUser.map { model.displayName($0) } ?? "Пользователь"
        case "buy": return "Покупка люменов"
        case "daily": return "Ежедневный бонус"
        case "grant": return "Начисление от Lumo"
        case "gift_buy": return "Покупка подарка"
        case "gift_sell": return "Продажа подарка"
        case "game_win": return "Выигрыш в игре"
        case "game_stake": return "Ставка в игре"
        case "game_refund": return "Возврат ставки"
        default: return "Операция"
        }
    }

    private func sub(_ r: LedgerRow) -> String? {
        switch r.kind {
        case "tip_in": return "Отправил(а) вам люмены"
        case "tip_out": return "Вы отправили люмены"
        case "buy": return "Оплата картой"
        default: return nil
        }
    }

    private func reload() async {
        let a = await lumens.history()
        await model.loadProfiles(a.compactMap { $0.refUser })
        withAnimation(reduced ? nil : .easeInOut(duration: 0.24)) { rows = a.sorted { $0.at == $1.at ? $0.id > $1.id : $0.at > $1.at }; loaded = true }
    }

    private func claim() {
        busy = true
        Task {
            defer { busy = false }
            do { let n = try await lumens.claim(); model.say("Получено: \(n) \(lumenWord(n))"); await reload() }
            catch { model.say(error.localizedDescription) }
        }
    }
}

// MARK: - Физическая карта внутреннего кошелька
// Данные Core Motion остаются на устройстве; обновляется только эта маленькая View.
private struct LiveWalletCard<Front: View>: View {
    let motionAllowed: Bool
    let owner: String
    let accountID: String
    @Binding var dragging: Bool
    @ViewBuilder var front: () -> Front
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.colorScheme) private var scheme
    @State private var manager = CMMotionManager()
    @State private var pitch: Double = 0
    @State private var roll: Double = 0
    @State private var pose = simd_quatd(angle: 0, axis: SIMD3<Double>(0,1,0))
    @State private var previous: CGSize = .zero
    @State private var returnTask: Task<Void, Never>?
    private let rest = simd_quatd(angle: 0, axis: SIMD3<Double>(0,1,0))
    private var running: Bool { motionAllowed && !reduced && phase == .active }
    private var displayed: simd_quatd {
        simd_normalize(simd_quatd(angle: pitch * .pi / 180, axis: SIMD3<Double>(1,0,0)) *
                       simd_quatd(angle: roll * .pi / 180, axis: SIMD3<Double>(0,1,0)) * pose)
    }
    private var normal: SIMD3<Double> { displayed.act(SIMD3<Double>(0,0,1)) }
    private var backVisible: Bool { normal.z < 0 }
    private var cardNumber: String {
        guard let uuid = UUID(uuidString: accountID) else { return "—" }
        var raw = uuid.uuid
        let bytes = withUnsafeBytes(of: &raw) { Array($0) }
        var digits = [0]
        for byte in bytes {
            var carry = Int(byte)
            for i in digits.indices {
                let v = digits[i] * 256 + carry
                digits[i] = v % 36; carry = v / 36
            }
            while carry > 0 { digits.append(carry % 36); carry /= 36 }
        }
        let alphabet = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        let code = String(digits.reversed().map { alphabet[$0] })
        let chars = Array(String(repeating: "0", count: max(0,25-code.count)) + code)
        return "LM-" + stride(from: 0, to: chars.count, by: 5).map { String(chars[$0..<min($0+5,chars.count)]) }.joined(separator: "-")
    }
    var body: some View {
        let q = displayed
        let axis = abs(q.angle) < 0.00001 ? SIMD3<Double>(0,1,0) : q.axis
        ZStack {
            RoundedRectangle(cornerRadius: 28).fill(Color(hex: 0x8B7DBD))
                .frame(height: 195).opacity(abs(normal.z) < 0.12 ? 1 : 0)
            front().overlay { reflection }.opacity(backVisible ? 0 : 1).accessibilityHidden(backVisible)
            back.overlay { reflection }
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                .opacity(backVisible ? 1 : 0).accessibilityHidden(!backVisible)
        }
        .frame(height: 195)
        .contentShape(RoundedRectangle(cornerRadius: 28))
        .onTapGesture { revealBack() }
        .highPriorityGesture(DragGesture(minimumDistance: 8)
            .onChanged { value in
                guard !reduced else { return }
                if !dragging {
                    returnTask?.cancel(); dragging = true; previous = .zero
                    UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                }
                rotate(dx: Double(value.translation.width - previous.width), dy: Double(value.translation.height - previous.height))
                previous = value.translation
            }
            .onEnded { value in
                dragging = false; previous = .zero
                guard !reduced else { return }
                settle(dx: Double(value.predictedEndTranslation.width - value.translation.width),
                       dy: Double(value.predictedEndTranslation.height - value.translation.height))
            })
        .overlay(alignment: .bottomTrailing) {
            // Keep the crystal outside the card's high-priority flip gesture.
            LumenGem(size: 76, interactive: true)
                .shadow(color: .orange.opacity(0.34), radius: 11, y: 6)
                .padding(24)
                .opacity(backVisible ? 0 : 1)
                .allowsHitTesting(!backVisible && !dragging)
                .accessibilityHidden(backVisible)
        }
        .rotation3DEffect(.radians(q.angle), axis: (x: axis.x, y: axis.y, z: axis.z), perspective: 0.36)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(named: Text("Показать обратную сторону")) { revealBack() }
        .task(id: running) { await trackMotion() }
        .onDisappear { returnTask?.cancel(); manager.stopDeviceMotionUpdates(); dragging = false; pose = rest }
    }
    private func revealBack() {
        returnTask?.cancel()
        let start = pose
        let target = simd_quatd(angle: .pi, axis: SIMD3<Double>(0,1,0))
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        returnTask = Task { @MainActor in
            if !reduced {
                for i in 1...22 {
                    guard !Task.isCancelled else { return }
                    pose = simd_slerp(start, target, 1 - pow(1 - Double(i)/22,3))
                    do { try await Task.sleep(nanoseconds: 16_666_667) } catch { return }
                }
            } else { pose = target }
            guard !Task.isCancelled else { return }
            settle(dx: 0, dy: 0)
        }
    }
    private func rotate(dx: Double, dy: Double) {
        let distance = hypot(dx,dy)
        guard distance > 0.0001 else { return }
        pose = simd_normalize(simd_quatd(angle: distance * 0.014, axis: SIMD3<Double>(-dy/distance,dx/distance,0)) * pose)
    }
    private func settle(dx: Double, dy: Double) {
        returnTask?.cancel()
        returnTask = Task { @MainActor in
            if !reduced {
                var vx = max(-42,min(42,dx*0.12)), vy = max(-42,min(42,dy*0.12))
                for _ in 0..<18 {
                    guard !Task.isCancelled else { return }
                    vx *= 0.84; vy *= 0.84; rotate(dx: vx,dy: vy)
                    do { try await Task.sleep(nanoseconds: 16_666_667) } catch { return }
                }
            }
            do { try await Task.sleep(nanoseconds: 700_000_000) } catch { return }
            guard !Task.isCancelled else { return }
            if reduced { pose = rest; return }
            let start = pose
            for i in 1...33 {
                guard !Task.isCancelled else { return }
                pose = simd_slerp(start,rest,1-pow(1-Double(i)/33,3))
                do { try await Task.sleep(nanoseconds: 16_666_667) } catch { return }
            }
            pose = rest
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        }
    }
    private var reflection: some View {
        RoundedRectangle(cornerRadius: 28)
            .fill(RadialGradient(colors: [.white.opacity(0.23), .white.opacity(0.04), .clear], center: UnitPoint(x: max(0,min(1,0.5+normal.x*0.46)), y: max(0,min(1,0.4-normal.y*0.46))), startRadius: 0, endRadius: 185))
            .allowsHitTesting(false)
    }
    private var back: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Label("Lumo Wallet", systemImage: "wallet.bifold.fill").font(.system(size: 16, weight: .semibold))
                Spacer(); LumenGem(size: 29)
            }
            RoundedRectangle(cornerRadius: 5).fill(.black.opacity(0.32)).frame(height: 25)
            Text(owner.isEmpty ? "Lumo" : owner).font(.system(size: 20, weight: .semibold)).lineLimit(1)
            Text("Внутренний номер").font(.caption).foregroundColor(.white.opacity(0.75))
            Text(cardNumber).font(.system(size: 13, weight: .semibold, design: .monospaced)).lineLimit(1).minimumScaleFactor(0.55)
            Spacer(minLength: 0)
            Text("Внутренний кошелёк Lumo").font(.system(size: 10)).foregroundColor(.white.opacity(0.8))
        }.foregroundColor(.white).padding(19).frame(maxWidth: .infinity, alignment: .leading).frame(height: 195)
            .background(LinearGradient(colors: scheme == .dark ? [Color(hex: 0x171625),Color(hex: 0x4D3D87)] : [Color(hex: 0x5541BD),Color(hex: 0x927AF3)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 28))
            .overlay(RoundedRectangle(cornerRadius: 28).strokeBorder(.white.opacity(0.28), lineWidth: 1))
            .shadow(color: Color(hex: 0x7055E7).opacity(0.2), radius: 12, y: 7)
    }
    @MainActor private func trackMotion() async {
        guard running, manager.isDeviceMotionAvailable else { pitch = 0; roll = 0; return }
        manager.deviceMotionUpdateInterval = 1.0 / 30.0
        manager.startDeviceMotionUpdates(using: .xArbitraryZVertical)
        defer { manager.stopDeviceMotionUpdates() }
        var zeroPitch: Double?, zeroRoll: Double?
        while !Task.isCancelled {
            if let attitude = manager.deviceMotion?.attitude {
                if zeroPitch == nil { zeroPitch = attitude.pitch; zeroRoll = attitude.roll }
                let p = attitude.pitch - (zeroPitch ?? attitude.pitch), r = attitude.roll - (zeroRoll ?? attitude.roll)
                let tp = max(-15.0,min(15.0,atan2(sin(p),cos(p))*48)), tr = max(-15.0,min(15.0,atan2(sin(r),cos(r))*48))
                if abs(tp-pitch)>0.07 { pitch += (tp-pitch)*0.24 }
                if abs(tr-roll)>0.07 { roll += (tr-roll)*0.24 }
            }
            do { try await Task.sleep(nanoseconds: 33_333_333) } catch { break }
        }
    }
}

/// Стопка кристаллов — чем больше пакет, тем больше кристаллов
struct GemStack: View {
    let n: Int
    var body: some View {
        ZStack(alignment: .leading) {
            ForEach(0..<n, id: \.self) { i in LumenGem(size: 24).offset(x: CGFloat(i) * 7).zIndex(Double(n - i)) }
        }
        .frame(width: 24 + CGFloat(max(0, n - 1)) * 7, alignment: .leading)
    }
}

// MARK: - Покупка люменов

struct BuyLumensSheet: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject private var lumens = Lumens.shared
    @Environment(\.dismiss) private var dismiss
    @State private var more = false
    @State private var busy: Int?
    @State private var custom = ""
    @FocusState private var focus: Bool

    static let packs: [(Int, Int)] = [(50, 1), (100, 2), (250, 3), (500, 4), (1000, 5), (2500, 6)]
    static let extra: [(Int, Int)] = [(1500, 5), (5000, 7)]

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark").font(.system(size: 15, weight: .bold)).foregroundColor(Theme.text)
                            .frame(width: 36, height: 36).background(Circle().fill(Theme.panel2))
                    }.buttonStyle(BouncyButtonStyle())
                    Spacer()
                    VStack(alignment: .trailing, spacing: 0) {
                        Text("Баланс").font(.system(size: 12)).foregroundColor(Theme.muted)
                        HStack(spacing: 4) { LumenGem(size: 15); Text("\(lumens.balance)").font(.system(size: 15, weight: .bold)).foregroundColor(Theme.text) }
                    }
                }
                ZStack {
                    Circle().fill(RadialGradient(colors: [Color(hex: 0xffb347).opacity(0.3), .clear], center: .center, startRadius: 0, endRadius: 90)).frame(width: 180, height: 180)
                    LumenLive(size: 54)
                }.frame(height: 120)
                Text("Купить люмены").font(.system(size: 24, weight: .heavy)).foregroundColor(Theme.text)
                Text("Выберите нужное количество").font(.system(size: 15)).foregroundColor(Theme.muted).padding(.bottom, 6)
                VStack(spacing: 0) {
                    let list = more ? (Self.packs + Self.extra).sorted { $0.0 < $1.0 } : Self.packs
                    ForEach(Array(list.enumerated()), id: \.element.0) { i, p in
                        if i > 0 { Divider().overlay(Theme.line).padding(.leading, 16) }
                        packRow(p.0, gems: p.1)
                    }
                }
                .background(Theme.panel, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                if !more {
                    Button { withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { more = true } } label: {
                        HStack(spacing: 5) {
                            Text("Показать другие варианты").font(.system(size: 15, weight: .semibold))
                            Image(systemName: "chevron.down").font(.system(size: 12, weight: .bold))
                        }.foregroundColor(Theme.a1).padding(.vertical, 6)
                    }
                } else {
                    customRow.transition(.opacity.combined(with: .move(edge: .top)))
                }
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "lock.shield.fill").foregroundColor(Color(hex: 0x2bd67b))
                    Text("Оплата банковской картой через ЮMoney прямо в Lumo. Люмены зачисляются автоматически, обычно за минуту. 1 люмен = 1,7 ₽.")
                        .font(.system(size: 13)).foregroundColor(Theme.muted)
                }
                .padding(.horizontal, 6).padding(.top, 6)
            }
            .padding(16)
        }
        .background(Theme.bg.ignoresSafeArea())
        .presentationDetents([.large])
        .task { await lumens.load() }
    }

    private func packRow(_ n: Int, gems: Int) -> some View {
        Button { pay(n) } label: {
            HStack(spacing: 12) {
                GemStack(n: gems).frame(width: 70, alignment: .leading)
                Text("\(n.formatted()) \(lumenWord(n))").font(.system(size: 16.5, weight: .semibold)).foregroundColor(Theme.text)
                Spacer()
                if busy == n { ProgressView() } else {
                    Text(rub(Double(n) * lumenRate)).font(.system(size: 15.5, weight: .medium)).foregroundColor(Theme.muted)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 14).contentShape(Rectangle())
        }
        .buttonStyle(RowButtonStyle()).disabled(busy != nil)
    }

    private var customRow: some View {
        let n = Int(custom) ?? 0
        let ok = n >= 50 && Double(n) * lumenRate <= 10000
        return VStack(spacing: 10) {
            HStack(spacing: 10) {
                LumenGem(size: 24)
                TextField("Своё количество (от 50)", text: $custom).keyboardType(.numberPad).focused($focus)
                    .font(.system(size: 16.5, weight: .semibold))
                    .onChange(of: custom) { t in let f = String(t.filter { $0.isNumber }.prefix(4)); if f != t { custom = f } }
                if n > 0 { Text(rub(Double(n) * lumenRate)).font(.system(size: 15.5)).foregroundColor(Theme.muted) }
            }
            .padding(.horizontal, 16).frame(height: 52)
            .background(Theme.panel, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            if n > 0 {
                GradientButton(title: ok ? "Купить \(n) \(lumenWord(n)) за \(rub(Double(n) * lumenRate))" : (n < 50 ? "Минимум 50 люменов" : "Не больше 10 000 ₽ за раз"), loading: busy == n) { if ok { pay(n) } }
                    .opacity(ok ? 1 : 0.5)
            }
        }
    }

    private func pay(_ n: Int) {
        guard busy == nil else { return }
        busy = n; focus = false
        Task {
            await Pay.shared.buy(kind: "lum", qty: n)
            busy = nil
        }
    }
}

// MARK: - Оформление Premium

struct PremiumPlansSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    var to: String? = nil
    @State var sel = 12
    @State private var busy = false
    @State private var giftReview = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Namespace private var giftPlanSpace
    static let plans: [(m: Int, price: Int, title: String, badge: String?)] = [
        (12, 2490, "Год", "−58%"), (6, 1490, "Полгода", "−38%"), (1, 199, "Месяц", nil),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                HStack {
                    Button { if giftReview { giftReview = false } else { dismiss() } } label: {
                        Image(systemName: giftReview ? "chevron.left" : "xmark").font(.system(size: 16, weight: .semibold)).foregroundColor(Theme.text)
                            .frame(width: 44, height: 44).lumoGlass(Circle(), interactive: true)
                    }.buttonStyle(BouncyButtonStyle(drop: true)).disabled(busy)
                    Spacer()
                    Text(to != nil ? "Подарить Premium" : "Lumo Premium").font(.headline).foregroundColor(Theme.text)
                    Spacer(); Color.clear.frame(width: 44, height: 44)
                }
                if let id = to {
                    HStack(spacing: 12) {
                        AvatarView(name: model.displayName(id), url: model.profiles[id]?.avatarURL, color: model.profiles[id]?.color ?? 0, size: 52)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Получатель").font(.caption).foregroundColor(Theme.muted)
                            Text(model.displayName(id)).font(.headline).foregroundColor(Theme.text)
                        }
                        Spacer()
                    }.padding(15).background(Theme.panel, in: RoundedRectangle(cornerRadius: 20))
                }
                HStack {
                    VStack(alignment: .leading, spacing: 9) {
                        Text(to != nil ? "LUMO GIFT PASS" : "LUMO PREMIUM").font(.caption.weight(.semibold)).opacity(0.8)
                        Text("Premium").font(.system(size: 29, weight: .bold))
                        Text(to.map { "Для " + model.displayName($0) } ?? "Больше свободы в общении").font(.subheadline).lineLimit(1)
                    }
                    Spacer()
                    Image(systemName: "crown.fill").font(.system(size: 62)).foregroundStyle(LinearGradient(colors: [.white, Color(hex: 0xD4B5FF), Color(hex: 0x9C83FF)], startPoint: .topLeading, endPoint: .bottomTrailing))
                }.foregroundColor(.white).padding(21).frame(height: 150)
                    .background(LinearGradient(colors: [Color(hex: 0x30214F), Color(hex: 0x7955D5)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 26))
                let price = Self.plans.first { $0.m == sel }?.price ?? 0
                if giftReview {
                    Text("Проверьте данные").font(.title2.bold()).foregroundColor(Theme.text)
                    Text(rub(Double(price))).font(.system(size: 34, weight: .bold)).foregroundColor(Theme.text)
                    giftRow("Подарок", "Lumo Premium")
                    giftRow("Срок", "\(sel) мес.")
                    giftRow("Способ оплаты", "Банковская карта")
                } else {
                    Text("Выберите срок").font(.title3.bold()).foregroundColor(Theme.text).frame(maxWidth: .infinity, alignment: .leading)
                    HStack(spacing: 8) {
                        ForEach(Array(Self.plans.reversed()), id: \.m) { plan in
                            Button { withAnimation(reduced ? nil : .spring(response: 0.32, dampingFraction: 0.82)) { sel = plan.m } } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("\(plan.m) мес.").font(.subheadline.weight(.semibold))
                                    Text(rub(Double(plan.price))).font(.headline).lineLimit(1).minimumScaleFactor(0.65)
                                    Image(systemName: sel == plan.m ? "checkmark.circle.fill" : "circle").foregroundColor(sel == plan.m ? Theme.a1 : Theme.muted)
                                }.foregroundColor(Theme.text).frame(maxWidth: .infinity, alignment: .leading).padding(13)
                                    .background {
                                        RoundedRectangle(cornerRadius: 19).fill(Theme.panel)
                                        if sel == plan.m { Color.clear.lumoGlass(RoundedRectangle(cornerRadius: 19), tint: Theme.a1.opacity(0.17)).matchedGeometryEffect(id: "giftPlan", in: giftPlanSpace) }
                                    }
                                    .overlay(RoundedRectangle(cornerRadius: 19).strokeBorder(sel == plan.m ? Theme.a1 : Theme.line, lineWidth: 1))
                            }.buttonStyle(BouncyButtonStyle(drop: true))
                        }
                    }
                }
                Button {
                    if to != nil && !giftReview {
                        withAnimation(reduced ? nil : .spring(response: 0.3, dampingFraction: 0.85)) { giftReview = true }
                    } else {
                        busy = true
                        Task { await Pay.shared.buy(kind: "prem", qty: sel, to: to); busy = false }
                    }
                } label: {
                    ZStack {
                        if busy { ProgressView().tint(.white) }
                        else { Text(to != nil && !giftReview ? "Продолжить" : "Оплатить " + rub(Double(price))).font(.headline).foregroundColor(.white) }
                    }.frame(maxWidth: .infinity).frame(height: 52).lumoGlass(Capsule(), interactive: true, tint: Theme.a1)
                }.buttonStyle(BouncyButtonStyle(drop: true)).disabled(busy)
                Text(to != nil ? "Premium активируется у получателя только после подтверждения оплаты." : "Подписка активируется после подтверждения оплаты.").font(.footnote).foregroundColor(Theme.muted).multilineTextAlignment(.center)
            }.padding(18)
        }.background(Theme.bg.ignoresSafeArea()).presentationDetents([.large]).interactiveDismissDisabled(busy)
    }

    private func giftRow(_ title: String, _ value: String) -> some View {
        HStack { Text(title).foregroundColor(Theme.muted); Spacer(); Text(value).fontWeight(.semibold).foregroundColor(Theme.text) }
            .font(.subheadline).padding(15).background(Theme.panel, in: RoundedRectangle(cornerRadius: 17))
    }
}

/// Звезда Premium для заголовка окна оплаты
struct PremiumStar: View {
    var size: CGFloat = 70
    var body: some View {
        TimelineView(.animation) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            ZStack {
                Circle().fill(RadialGradient(colors: [Color(hex: 0xa48bff).opacity(0.45), .clear], center: .center, startRadius: 0, endRadius: size))
                    .frame(width: size * 2, height: size * 2).scaleEffect(1 + 0.06 * sin(t * 2.4))
                Image(systemName: "star.fill").font(.system(size: size * 0.8, weight: .bold))
                    .foregroundStyle(LinearGradient(colors: [Color(hex: 0xc59bff), Color(hex: 0x6a7bff)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .rotationEffect(.degrees(6 * sin(t * 1.8)))
                    .shadow(color: Color(hex: 0x8a7bff).opacity(0.6), radius: 12)
            }
        }
    }
}
