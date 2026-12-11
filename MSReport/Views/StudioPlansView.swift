import SwiftUI
import SafariServices

struct StudioPlansView: View {
    private let access = StudioAccess.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    @AppStorage("ms.billing.pendingOrder") private var pendingOrder = ""
    @State private var buying = false
    @State private var checkout: Checkout?
    @State private var success: StudioPlan?
    @State private var notice = ""
    @State private var showGuide = false
    private struct Checkout: Identifiable {
        let url: URL
        var id: String { url.absoluteString }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Label("M.S • MEMBERSHIP", systemImage: "sparkles").font(.caption.bold()).tracking(1.7).foregroundStyle(Theme.gold)
                Text("Ваш тариф").font(.largeTitle.bold())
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
                        ProgressView(value: Double(access.remaining), total: 14).tint(Theme.gold)
                    } else {
                        Text("Проверяем доступ…").font(.caption).foregroundStyle(.secondary)
                    }
                    Text("Пробный тариф: базовые отчёты и 3D-проект до 6 объектов. Голосовой помощник и симулятор доступны с Business.").font(.caption).foregroundStyle(.secondary)
                }.card(radius: 24)
                if let error = access.error {
                    Text(error).font(.footnote).foregroundStyle(Theme.danger)
                    Button("Повторить проверку") { Task { await access.refresh(); checkPayment() } }.buttonStyle(GhostButtonStyle())
                }
                if !pendingOrder.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Ожидаем подтверждения", systemImage: "clock.arrow.circlepath").font(.headline).foregroundStyle(Theme.gold)
                        Text("Если вы оплатили заказ, вернитесь сюда. Тариф активируется после получения подтверждения платежа.").font(.caption).foregroundStyle(.secondary)
                        Button("Проверить оплату") { Task { await access.refresh(); checkPayment() } }.buttonStyle(GhostButtonStyle())
                    }.card(radius: 18)
                }
                ForEach(StudioPlan.allCases) { plan in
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
                            Text("\(plan.price.formatted(.number.locale(Locale(identifier: "ru_RU")))) ₽").font(.system(size: 30, weight: .bold, design: .rounded)).foregroundStyle(Theme.gold)
                            Text("/ месяц").font(.caption).foregroundStyle(.secondary)
                        }
                        ForEach(plan.features, id: \.self) { item in
                            Label(item, systemImage: "checkmark.circle").font(.subheadline).foregroundStyle(.secondary)
                        }
                        Button {
                            Task { await buy(plan) }
                        } label: {
                            Label(access.plan == plan ? "Продлить на месяц" : "Выбрать \(plan.rawValue)", systemImage: "creditcard")
                        }.buttonStyle(GoldButtonStyle())
                            .disabled(buying || !access.checkoutAvailable || (access.plan != nil && access.plan != plan))
                        if access.plan != nil && access.plan != plan {
                            Text("Смена тарифа доступна после окончания действующего периода.").font(.caption).foregroundStyle(.secondary)
                        }
                    }.card(radius: 24)
                }
                if !access.checkoutAvailable {
                    Label("Оплата пока недоступна", systemImage: "lock").font(.headline).foregroundStyle(Theme.gold)
                    Text("Платёжный сервис ещё не настроен. Деньги не списываются, платный доступ не включается до подтверждения.").font(.caption).foregroundStyle(.secondary)
                }
                if !notice.isEmpty { Text(notice).font(.footnote).foregroundStyle(Theme.danger) }
                Text("Разовая оплата за один месяц. Автоматического продления и списаний нет. Командная работа и приоритетная поддержка пока не входят в доступные функции.").font(.caption).foregroundStyle(.secondary)
            }.padding(18)
        }
        .background(Theme.background)
        .task {
            await access.refresh()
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
        .sheet(item: $checkout, onDismiss: { Task { await access.refresh(); checkPayment() } }) { item in
            PaymentBrowser(url: item.url).ignoresSafeArea()
        }
        .sheet(item: $success) { plan in
            VStack(spacing: 22) {
                Spacer()
                Image(systemName: "checkmark.seal.fill").font(.system(size: 85, weight: .light)).foregroundStyle(Theme.goldGradient)
                    .symbolEffect(.bounce, value: showGuide)
                Text("Тариф \(plan.rawValue) включён!").font(.largeTitle.bold()).multilineTextAlignment(.center)
                Text("Оплата подтверждена. Теперь вам доступны:").foregroundStyle(.secondary).multilineTextAlignment(.center)
                ForEach(plan.features, id: \.self) { item in Label(item, systemImage: "checkmark.circle.fill").font(.subheadline).frame(maxWidth: .infinity, alignment: .leading).foregroundStyle(Theme.gold) }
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
            let (url, order) = try await access.checkout(plan)
            pendingOrder = order
            checkout = Checkout(url: url)
        } catch { notice = "Не удалось открыть платёжную форму. Повторите попытку." }
    }

    private func checkPayment() {
        guard !pendingOrder.isEmpty, pendingOrder == access.paidOrder, let plan = access.plan else { return }
        if checkout != nil { checkout = nil; return }
        pendingOrder = ""
        success = plan
    }
}

private struct PaymentBrowser: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController {
        let controller = SFSafariViewController(url: url)
        controller.preferredControlTintColor = .systemOrange
        return controller
    }
    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}
