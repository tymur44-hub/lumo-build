import SwiftUI
import StoreKit
import WebKit
import UIKit

struct StudioPlansView: View {
    private let access = StudioAccess.shared
    private let apple = ApplePurchases.shared
    // Public App Store build has no external checkout; sideload build can use existing YooMoney.
    private var externalCheckoutAllowed: Bool { Bundle.main.object(forInfoDictionaryKey: "MSAllowExternalCheckout") as? Bool == true }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    @AppStorage private var pendingOrder: String
    init() { _pendingOrder = AppStorage(wrappedValue: "", "ms.billing.pendingOrder." + (WorkspaceAccount.shared.userID ?? "locked")) }
    @State private var buying = false
    @State private var checkout: Checkout?
    @State private var success: StudioPlan?
    @State private var notice = ""
    @State private var showGuide = false
    @State private var selectedPlan = StudioPlan.business
    @State private var comparePlans = false
    private struct Checkout: Identifiable {
        let form: StudioAccess.CheckoutForm
        let order: String
        var id: String { order }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Label("M.S • MEMBERSHIP", systemImage: "sparkles").font(.caption.bold()).tracking(1.7).foregroundStyle(Theme.gold)
                MS2Heading(brand: "M.S MEMBERSHIP", title: "Раскройте потенциал бизнеса", subtitle: "Выберите доступные возможности для вашей организации.")
                MembershipCardV2(plan: access.plan, title: access.title, subtitle: "Ваш текущий доступ").studioEntrance(0, style: .focus)
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: access.plan == nil ? "clock" : "checkmark.seal.fill").foregroundStyle(Theme.gold).font(.title2)
                        Text(access.title).font(.title2.bold())
                        Spacer()
                    }
                    if let date = access.expiresAt, access.plan != nil {
                        Text("Активен до \(date.formatted(date: .abbreviated, time: .omitted))").font(.subheadline)
                    } else if access.ready {
                        Text(access.remaining > 0 ? "Осталось \(access.remaining) из 14 дней" : "Пробный период завершён. История отчётов сохранена.").font(.subheadline)
                        StudioShareBar(fraction: Double(access.remaining) / 14)
                    } else {
                        Text("Проверяем доступ…").font(.caption).foregroundStyle(.secondary)
                    }
                    Text("Пробный тариф: базовые отчёты и 3D-проект до 6 объектов. Голосовой помощник и симулятор доступны с Business.").font(.caption).foregroundStyle(.secondary)
                }.card(radius: 24).studioEntrance(1, style: .rise)
                if let error = access.error {
                    Text(error).font(.footnote).foregroundStyle(Theme.danger)
                    Button("Повторить проверку") { Task { await access.refresh(); checkPayment() } }.buttonStyle(GhostButtonStyle())
                }
                if externalCheckoutAllowed && !pendingOrder.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Ожидаем подтверждения", systemImage: "clock.arrow.circlepath").font(.headline).foregroundStyle(Theme.gold)
                        Text("Если вы оплатили заказ, вернитесь сюда. Тариф активируется после получения подтверждения платежа.").font(.caption).foregroundStyle(.secondary)
                        Button("Проверить оплату") { Task { await access.refresh(); checkPayment() } }.buttonStyle(GhostButtonStyle())
                    }.card(radius: 18)
                }
                Picker("Тариф", selection: $selectedPlan) {
                    ForEach(StudioPlan.allCases) { plan in Text(plan.rawValue).tag(plan) }
                }.pickerStyle(.segmented)
                MembershipCardV2(plan: selectedPlan, title: selectedPlan.rawValue, subtitle: externalCheckoutAllowed ? "\(selectedPlan.price) ₽ · один месяц" : (apple.product(selectedPlan).map { "\($0.displayPrice) · месяц" } ?? "Цена App Store"))
                ForEach(Array([selectedPlan].enumerated()), id: \.element.id) { index, plan in
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(plan.rawValue).font(.title2.bold())
                            Spacer()
                            if access.plan == plan {
                                Label("Активен", systemImage: "checkmark.seal.fill").font(.caption.bold()).foregroundStyle(Theme.success)
                            } else if plan == .business {
                                Text("Больше возможностей").font(.caption2.weight(.semibold)).foregroundStyle(Theme.gold)
                            }
                        }
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(externalCheckoutAllowed ? "\(plan.price.formatted(.number.locale(Locale(identifier: "ru_RU")))) ₽" : (apple.product(plan)?.displayPrice ?? "—")).font(.system(size: 30, weight: .bold, design: .rounded)).foregroundStyle(Theme.gold)
                            Text("/ месяц").font(.caption).foregroundStyle(.secondary)
                        }
                        ForEach(plan.features, id: \.self) { item in
                            Label(item, systemImage: "checkmark.circle").font(.subheadline).foregroundStyle(.secondary)
                        }
                        Button { Task { await apple.buy(plan) } } label: {
                            Label(apple.product(plan).map { "App Store · \($0.displayPrice)" } ?? "Подписка App Store", systemImage:"apple.logo")
                        }.buttonStyle(GoldButtonStyle()).disabled(apple.busy || !access.appleAvailable || apple.product(plan)==nil)
                        if externalCheckoutAllowed {
                        Button {
                            Task { await buy(plan) }
                        } label: {
                            Label(access.plan == plan ? "Продлить на месяц" : "Выбрать \(plan.rawValue)", systemImage: "creditcard")
                        }.buttonStyle(GoldButtonStyle())
                            .disabled(buying || !access.checkoutAvailable || (access.plan != nil && access.plan != plan))
                        if access.plan != nil && access.plan != plan {
                            Text("Смена тарифа доступна после окончания действующего периода.").font(.caption).foregroundStyle(.secondary)
                        }
                        }
                    }.card(radius: 24)
                    .studioEntrance(index + 2, style: .rise)
                }
                Button("Сравнить все тарифы") { comparePlans = true }.buttonStyle(GhostButtonStyle())
                VStack(alignment: .leading, spacing: 9) {
                    Label("Центр использования", systemImage: "gauge.with.dots.needle.67percent").font(.headline).foregroundStyle(Theme.gold)
                    Text("Доступный лимит 3D-объектов: \(access.modelLimit)").font(.subheadline)
                    Text(access.extended ? "Голосовой помощник и симулятор доступны" : "Голосовой помощник и симулятор — с Business").font(.caption).foregroundStyle(.secondary)
                }.card(radius: 18)
                Button("Восстановить покупки Apple") { Task { await apple.restore() } }.buttonStyle(GhostButtonStyle()).disabled(apple.busy)
                if !apple.notice.isEmpty { Text(apple.notice).font(.footnote) }
                if !access.appleAvailable { Text("Покупки Apple пока недоступны для этого аккаунта или не настроены.").font(.caption).foregroundStyle(.secondary) }
                if externalCheckoutAllowed && !access.checkoutAvailable {
                    Label("Оплата пока недоступна", systemImage: "lock").font(.headline).foregroundStyle(Theme.gold)
                    Text("Платёжный сервис ещё не настроен. Деньги не списываются, платный доступ не включается до подтверждения.").font(.caption).foregroundStyle(.secondary)
                }
                if !notice.isEmpty { Text(notice).font(.footnote).foregroundStyle(Theme.danger) }
                Text(externalCheckoutAllowed ? "ЮMoney: разовая оплата за месяц. Подписка Apple продлевается автоматически, если не отменить её в Apple ID." : "Подписка Apple продлевается автоматически, если не отменить её в Apple ID. Цена и условия подтверждаются системным окном.").font(.caption).foregroundStyle(.secondary)
            }.padding(18)
        }
        .background(Theme.background)
        .task {
            await access.refresh()
            await apple.load()
            await apple.reconcile()
            checkPayment()
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 5_000_000_000)
                if Task.isCancelled { break }
                if !pendingOrder.isEmpty, phase == .active { await access.refresh(); checkPayment() }
            }
        }
        .onChange(of: phase) { _, value in
            if value == .active { Task { await access.refresh(); checkPayment() } }
        }
        .onChange(of: access.paidOrder) { _, _ in checkPayment() }
        .sheet(isPresented: $comparePlans) { MS2Sheet(title: "Сравнение тарифов") { MembershipComparisonV2() } }
        .sheet(item: $checkout, onDismiss: { Task { await access.refresh(); checkPayment() } }) { item in
            PaymentScreen(form: item.form) { checkout = nil }
        }
        .sheet(item: $success) { plan in
            VStack(spacing: 22) {
                Spacer()
                Image(systemName: "checkmark.seal.fill").font(.system(size: 85, weight: .light)).foregroundStyle(Theme.goldGradient)
                    .symbolEffect(.bounce, value: showGuide)
                MembershipCardV2(plan: plan, title: plan.rawValue, subtitle: "Подписка активирована")
                Text("Тариф \(plan.rawValue) включён!").font(.largeTitle.bold()).multilineTextAlignment(.center).studioEntrance(1, style: .focus)
                Text("Оплата подтверждена. Теперь вам доступны:").foregroundStyle(.secondary).multilineTextAlignment(.center)
                ForEach(Array(plan.features.enumerated()), id: \.offset) { index, item in Label(item, systemImage: "checkmark.circle.fill").font(.subheadline).frame(maxWidth: .infinity, alignment: .leading).foregroundStyle(Theme.gold).studioEntrance(index + 2, style: .slide) }
                Spacer()
                Button("Начать пользоваться") { success = nil }.buttonStyle(GoldButtonStyle())
            }.padding(28).background(Theme.background)
                .onAppear { if !reduceMotion { showGuide.toggle() }; Haptics.success() }
                .presentationDetents([.large]).preferredColorScheme(.dark)
        }
    }

    @MainActor private func buy(_ plan: StudioPlan) async {
        guard !buying, access.checkoutAvailable else { return }
        buying = true; notice = ""
        defer { buying = false }
        do {
            let (form, order) = try await access.checkout(plan)
            pendingOrder = order
            checkout = Checkout(form: form, order: order)
        } catch { notice = "Не удалось открыть платёжную форму. Повторите попытку." }
    }

    private func checkPayment() {
        guard !pendingOrder.isEmpty, pendingOrder == access.paidOrder, let plan = access.plan else { return }
        if checkout != nil { checkout = nil; return }
        pendingOrder = ""
        success = plan
    }
}

/// Send the official payment form directly to YooMoney. No bank-card input is handled by M.S.
private struct PaymentScreen: View {
    let form: StudioAccess.CheckoutForm
    let close: () -> Void
    @State private var method: String?
    @State private var failed = false

    var body: some View {
        NavigationStack {
            Group {
                if let method {
                    PaymentBrowser(form: form, method: method, finish: close, fail: { failed = true })
                        .overlay(alignment: .bottom) {
                            if failed {
                                Text("Не удалось открыть страницу оплаты. Закройте её и проверьте статус заказа перед повторной попыткой.")
                                    .font(.footnote).padding().background(.ultraThinMaterial)
                            }
                        }
                } else {
                    VStack(alignment: .leading, spacing: 18) {
                        Label("Безопасная оплата", systemImage: "lock.shield").font(.caption.bold()).foregroundStyle(Theme.gold)
                        Text("Оплата тарифа").font(.largeTitle.bold())
                        Text(form.sum.replacingOccurrences(of: ".00", with: "") + " ₽").font(.system(size: 38, weight: .bold, design: .rounded)).foregroundStyle(Theme.gold)
                        Text("Разовый платёж за один месяц. Далее откроется официальная страница ЮMoney для подтверждения перевода.").font(.subheadline).foregroundStyle(.secondary)
                        Button { method = "AC" } label: { Label("Банковская карта", systemImage: "creditcard.fill") }.buttonStyle(GoldButtonStyle())
                        Button { method = "PC" } label: { Label("Кошелёк ЮMoney", systemImage: "wallet.bifold") }.buttonStyle(GhostButtonStyle())
                        Text("Данные карты вводятся только на странице платёжного сервиса. Тариф активируется после получения подтверждения от ЮMoney.").font(.caption).foregroundStyle(.secondary)
                        Spacer()
                    }.padding(24)
                }
            }
            .background(Theme.background)
            .navigationTitle("ЮMoney")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Закрыть", action: close).foregroundStyle(Theme.gold) } }
        }.preferredColorScheme(.dark)
    }
}

private struct PaymentBrowser: UIViewRepresentable {
    let form: StudioAccess.CheckoutForm
    let method: String
    let finish: () -> Void
    let fail: () -> Void
    func makeCoordinator() -> Coordinator { Coordinator(finish: finish, fail: fail) }
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        let view = WKWebView(frame: .zero, configuration: config)
        view.navigationDelegate = context.coordinator
        view.uiDelegate = context.coordinator
        // No scripts, message handlers or access to payment fields.
        var request = URLRequest(url: URL(string: "https://yoomoney.ru/quickpay/confirm")!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded; charset=UTF-8", forHTTPHeaderField: "Content-Type")
        let fields = ["receiver": form.receiver, "quickpay-form": "button", "paymentType": method, "sum": form.sum, "label": form.label,
                      "successURL": StudioAccess.endpoint.absoluteString + "?complete=1"]
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))
        request.httpBody = fields.sorted { $0.key < $1.key }.map {
            ($0.key.addingPercentEncoding(withAllowedCharacters: allowed) ?? "") + "=" + ($0.value.addingPercentEncoding(withAllowedCharacters: allowed) ?? "")
        }.joined(separator: "&").data(using: .utf8)
        view.load(request)
        return view
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {
        context.coordinator.finish = finish
        context.coordinator.fail = fail
    }
    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        var finish: () -> Void
        var fail: () -> Void
        init(finish: @escaping () -> Void, fail: @escaping () -> Void) { self.finish = finish; self.fail = fail }
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = action.request.url else { decisionHandler(.cancel); return }
            if url.scheme == "https", url.host == StudioAccess.endpoint.host, url.path == StudioAccess.endpoint.path,
               URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.contains(where: { $0.name == "complete" && $0.value == "1" }) == true {
                decisionHandler(.cancel)
                finish() // Redirect alone never grants access; the plan is checked against the server.
                return
            }
            guard url.scheme == "https" || url.absoluteString == "about:blank" else { decisionHandler(.cancel); return }
            decisionHandler(.allow)
        }
        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if navigationAction.targetFrame == nil, navigationAction.request.url?.scheme == "https" { webView.load(navigationAction.request) }
            return nil
        }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            if (error as NSError).code != NSURLErrorCancelled { fail() }
        }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            if (error as NSError).code != NSURLErrorCancelled { fail() }
        }
    }
}
