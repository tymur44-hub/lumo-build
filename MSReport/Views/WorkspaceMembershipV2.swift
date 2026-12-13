import SwiftUI

struct MembershipCardV2: View {
    var plan: StudioPlan?
    var title: String
    var subtitle: String = ""
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var shining = false
    private var tint: Color {
        switch plan {
        case .start: return Color(red: 0.79, green: 0.83, blue: 0.88)
        case .business: return Theme.gold
        case .pro: return Color(red: 0.78, green: 0.69, blue: 0.98)
        case nil: return Theme.gold
        }
    }
    private var symbol: String {
        switch plan { case .start: return "bolt.fill"; case .business: return "sparkles"; case .pro: return "crown.fill"; case nil: return "gift.fill" }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("M.S").font(.system(.title2, design: .rounded).weight(.heavy))
                Spacer()
                Text("MEMBERSHIP").font(.caption2.weight(.bold)).tracking(2.4)
            }
            Text(title).font(.system(size: 32, weight: .bold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.55)
            HStack {
                Text(subtitle).font(.caption.weight(.medium)).lineLimit(2)
                Spacer()
                Image(systemName: symbol).font(.title2)
            }
        }.foregroundStyle(tint).padding(20).frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 24).fill(LinearGradient(colors: [tint.opacity(0.34), Theme.card, tint.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing))
            }
            .overlay {
                GeometryReader { geo in
                    LinearGradient(colors: [.clear, tint.opacity(0.13), .clear], startPoint: .leading, endPoint: .trailing)
                        .frame(width: geo.size.width * 0.6)
                        .rotationEffect(.degrees(18))
                        .offset(x: shining ? geo.size.width : -geo.size.width)
                }.clipShape(RoundedRectangle(cornerRadius: 24)).allowsHitTesting(false)
            }
            .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(tint.opacity(0.45), lineWidth: 1))
            .task(id: title) {
                shining = false
                guard !reduced else { return }
                withAnimation(.easeInOut(duration: 1.15)) { shining = true }
            }
    }
}

struct MembershipComparisonV2: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MS2Heading(brand: "M.S • MEMBERSHIP", title: "Сравнение тарифов", subtitle: "Только доступные в этой версии возможности.")
                HStack {
                    Text("Возможности").font(.caption).frame(maxWidth: .infinity, alignment: .leading)
                    ForEach(StudioPlan.allCases) { plan in Text(plan.rawValue).font(.caption.bold()).frame(width: 56).foregroundStyle(Theme.gold) }
                }
                line("Анализ файлов", ["✓","✓","✓"])
                line("PDF и сравнение", ["✓","✓","✓"])
                line("Голосовой помощник", ["—","✓","✓"])
                line("Симулятор", ["—","✓","✓"])
                line("Объекты 3D", ["15","80","200"])
                Text("Командная работа, облачная синхронизация, промокоды и смена тарифа с перерасчётом пока не предоставляются. ЮMoney — разовая оплата на месяц. Apple — автопродлеваемая подписка.").font(.caption).foregroundStyle(.secondary)
            }.padding(18)
        }
    }
    private func line(_ title: String, _ values: [String]) -> some View {
        HStack {
            Text(title).font(.subheadline).frame(maxWidth: .infinity, alignment: .leading)
            ForEach(values.indices, id: \.self) { i in Text(values[i]).font(.subheadline.bold()).foregroundStyle(values[i] == "—" ? Color.secondary : Theme.gold).frame(width: 56) }
        }.card(radius: 14, padding: 12)
    }
}

struct WorkspacePreferencesV2: View {
    @AppStorage private var motion: Bool
    @AppStorage private var reminders: Bool
    @AppStorage private var narrationRate: String
    init() {
        _motion = AppStorage(wrappedValue: true, MS2Local.key("motion"))
        _reminders = AppStorage(wrappedValue: true, MS2Local.key("events.membership"))
        _narrationRate = AppStorage(wrappedValue: "Обычная", MS2Local.key("speech.rate"))
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MS2Heading(brand: "M.S • WORKSPACE", title: "Персонализация")
                VStack(alignment: .leading, spacing: 12) {
                    Toggle("Анимации карточек", isOn: $motion).tint(Theme.gold)
                    Text("Системная настройка «Уменьшение движения» всегда имеет приоритет.").font(.caption).foregroundStyle(.secondary)
                    Divider()
                    Toggle("Показывать срок тарифа в событиях", isOn: $reminders).tint(Theme.gold)
                    Divider()
                    Picker("Темп озвучивания", selection: $narrationRate) {
                        ForEach(["Медленная","Обычная","Быстрая"], id: \.self) { Text($0) }
                    }.pickerStyle(.menu)
                }.card()
                Text("Настройки сохраняются для вашего аккаунта на этом устройстве.").font(.caption).foregroundStyle(.secondary)
            }.padding(18)
        }
    }
}

struct WorkspaceDataV2: View {
    let count: Int
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                MS2Heading(brand: "M.S • DATA", title: "Ваши данные")
                MS2Metric(title: "Отчётов на iPhone", value: String(count), icon: "internaldrive")
                Label("Серверный профиль и подписка", systemImage: "checkmark.shield").foregroundStyle(Theme.gold).card()
                Label("Отчёты и 3D-проекты — локально", systemImage: "lock").card()
                Text("Облачная синхронизация отчётов и проектов пока не подключена. Экспортируйте важные отчёты в PDF через раздел «Отчёты».").font(.subheadline).foregroundStyle(.secondary).card()
            }.padding(18)
        }
    }
}
