import SwiftUI
import Charts

/// All v2 local preferences and planning records are isolated by signed-in account.
enum MS2Local {
    static func key(_ name: String) -> String {
        let value = UserDefaults.standard.string(forKey: "ms.v2.activeAccount") ?? ""
        let id = UUID(uuidString: value)?.uuidString.lowercased() ?? "locked"
        return "ms.v2." + id + "." + name
    }
    static func decode<T: Decodable>(_ type: T.Type, _ data: Data, fallback: T) -> T {
        (try? JSONDecoder().decode(type, from: data)) ?? fallback
    }
    static func encode<T: Encodable>(_ value: T) -> Data {
        (try? JSONEncoder().encode(value)) ?? Data()
    }
    static func previous(_ r: SalesReport, in reports: [SalesReport]) -> SalesReport? {
        // Never compare overlapping periods, different known stores or demo data.
        let names = Set(r.stores.map(\.name))
        guard !names.isEmpty else { return nil }
        return reports.filter {
            !$0.isDemo && $0.id != r.id && $0.periodEnd < r.periodStart &&
            Set($0.stores.map(\.name)) == names
        }.max { $0.periodEnd < $1.periodEnd }
    }
    static func change(_ current: Double, _ previous: Double) -> Double? {
        guard current.isFinite, previous.isFinite, previous > 0 else { return nil }
        return current / previous - 1
    }
}

struct MS2Heading: View {
    let brand: String
    let title: String
    var subtitle: String = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(brand).font(.caption2.weight(.bold)).tracking(2.2).foregroundStyle(Theme.gold)
            Text(title).font(.system(size: 32, weight: .bold, design: .rounded)).fixedSize(horizontal: false, vertical: true)
            if !subtitle.isEmpty { Text(subtitle).font(.subheadline).foregroundStyle(.secondary) }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct MS2Metric: View {
    let title: String
    let value: String
    let icon: String
    var note: String = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon).foregroundStyle(Theme.gold).font(.title3)
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.system(.title3, design: .rounded).weight(.bold)).monospacedDigit().contentTransition(.numericText()).lineLimit(1).minimumScaleFactor(0.55)
            if !note.isEmpty { Text(note).font(.caption2).foregroundStyle(.secondary) }
        }.frame(maxWidth: .infinity, alignment: .leading).card(radius: 18, padding: 14)
    }
}

struct MS2Task: Codable, Identifiable {
    var id = UUID()
    var title: String
    var due: Date?
    var done = false
    var source: String? = nil
}

struct MS2TasksView: View {
    @AppStorage private var saved: Data
    @State private var draft = ""
    @State private var dated = false
    @State private var due = Date()
    @State private var showCompleted = false
    init() { _saved = AppStorage(wrappedValue: Data(), MS2Local.key("tasks")) }
    private var tasks: [MS2Task] { MS2Local.decode([MS2Task].self, saved, fallback: []) }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                MS2Heading(brand: "M.S • ACTIONS", title: "План действий", subtitle: "Задачи, закупки, платежи и цели организации.")
                let list = tasks
                Label("\(list.filter(\.done).count) из \(list.count) выполнено", systemImage: "checkmark.circle").font(.headline)
                StudioShareBar(fraction: list.isEmpty ? 0 : Double(list.filter(\.done).count) / Double(list.count))
                VStack(alignment: .leading, spacing: 12) {
                    TextField("Новая задача", text: $draft, axis: .vertical).textFieldStyle(.roundedBorder)
                    Toggle("Указать дату", isOn: $dated).tint(Theme.gold)
                    if dated { DatePicker("Срок", selection: $due, displayedComponents: .date) }
                    Button("Добавить задачу") {
                        let name = draft.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !name.isEmpty else { return }
                        saved = MS2Local.encode(list + [MS2Task(title: String(name.prefix(300)), due: dated ? due : nil)])
                        draft = ""
                    }.buttonStyle(GoldButtonStyle()).disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }.card()
                Toggle("Показывать выполненные", isOn: $showCompleted).tint(Theme.gold)
                ForEach(list.filter { showCompleted || !$0.done }.sorted { ($0.due ?? .distantFuture) < ($1.due ?? .distantFuture) }) { task in
                    HStack(alignment: .top, spacing: 12) {
                        Button {
                            var updated = tasks
                            if let i = updated.firstIndex(where: { $0.id == task.id }) { updated[i].done.toggle(); saved = MS2Local.encode(updated) }
                        } label: { Image(systemName: task.done ? "checkmark.circle.fill" : "circle").foregroundStyle(Theme.gold).font(.title2) }.buttonStyle(.plain)
                        VStack(alignment: .leading, spacing: 5) {
                            Text(task.title).strikethrough(task.done)
                            if let due = task.due { Text(due.formatted(date: .abbreviated, time: .omitted)).font(.caption).foregroundStyle(!task.done && due < Calendar.current.startOfDay(for: Date()) ? Theme.danger : .secondary) }
                            if let source = task.source { Text(source).font(.caption2).foregroundStyle(.secondary) }
                        }
                        Spacer()
                        Button(role: .destructive) { saved = MS2Local.encode(tasks.filter { $0.id != task.id }) } label: { Image(systemName: "trash").foregroundStyle(.secondary) }.buttonStyle(.plain)
                    }.card(radius: 16)
                }
                if list.isEmpty { Text("Добавьте задачу или сохраните рекомендацию из отчёта.").foregroundStyle(.secondary).font(.subheadline) }
            }.padding(18)
        }
    }
}

struct MS2SaveInsight: View {
    let insight: Insight
    let report: SalesReport
    @AppStorage private var saved: Data
    init(insight: Insight, report: SalesReport) {
        self.insight = insight; self.report = report
        _saved = AppStorage(wrappedValue: Data(), MS2Local.key("tasks"))
    }
    private var tasks: [MS2Task] { MS2Local.decode([MS2Task].self, saved, fallback: []) }
    private var exists: Bool { tasks.contains { $0.id == insight.id } }
    var body: some View {
        Button {
            guard !exists, !report.isDemo else { return }
            saved = MS2Local.encode(tasks + [MS2Task(id: insight.id, title: insight.title, due: nil, source: report.periodTitle)])
        } label: { Label(exists ? "В плане действий" : "Добавить в задачи", systemImage: exists ? "checkmark.circle" : "plus.circle") }
            .buttonStyle(GhostButtonStyle()).disabled(exists || report.isDemo)
    }
}

struct PulseView: View {
    @Binding var tab: AppTab
    @Environment(ProfileStore.self) private var profile
    @Environment(ReportStore.self) private var store
    @Environment(ImportFlow.self) private var flow
    @Environment(\.accessibilityReduceMotion) private var reduced
    @AppStorage private var orderData: Data
    @AppStorage private var hiddenData: Data
    @AppStorage private var membershipEvents: Bool
    @State private var range = 0
    @State private var point = ""
    @State private var healthOpen = false
    @State private var showEvents = false
    @State private var customize = false
    @State private var openReport: SalesReport?
    @State private var showTasks = false
    @State private var progress = 0.0
    private let access = StudioAccess.shared
    private let all = ["Здоровье продаж", "Выручка", "Показатели", "Intelligence", "Цель и прогноз"]
    init(tab: Binding<AppTab>) {
        _tab = tab
        _orderData = AppStorage(wrappedValue: Data(), MS2Local.key("pulse.order"))
        _hiddenData = AppStorage(wrappedValue: Data(), MS2Local.key("pulse.hidden"))
        _membershipEvents = AppStorage(wrappedValue: true, MS2Local.key("events.membership"))
    }
    private var report: SalesReport? { store.reports.filter { !$0.isDemo }.max { $0.periodEnd < $1.periodEnd } }
    private var order: [String] {
        let saved = MS2Local.decode([String].self, orderData, fallback: all)
        return saved.filter { all.contains($0) } + all.filter { !saved.contains($0) }
    }
    private var hidden: [String] { MS2Local.decode([String].self, hiddenData, fallback: []) }
    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        return (5..<12).contains(hour) ? "Доброе утро" : (12..<18).contains(hour) ? "Добрый день" : (18..<24).contains(hour) ? "Добрый вечер" : "Доброй ночи"
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top) {
                        MS2Heading(brand: "M.S • AI DIRECTOR", title: greeting + ", " + profile.profile.displayName + "!", subtitle: profile.profile.shopName)
                        Button { showEvents = true } label: { Image(systemName: "bell.badge").font(.title2).foregroundStyle(Theme.gold).frame(width: 44, height: 44).background(Theme.card, in: Circle()) }.buttonStyle(.plain)
                    }.studioEntrance(0, style: .focus)
                    AIWorkbenchPanel(report: report).studioEntrance(1, style: .rise)
                    if let r = report {
                        HStack {
                            Label(r.periodTitle, systemImage: "calendar").font(.caption).foregroundStyle(.secondary)
                            Spacer()
                            Button { customize = true } label: { Label("Настроить", systemImage: "slider.horizontal.3").font(.caption).foregroundStyle(Theme.gold) }
                        }
                        let previous = MS2Local.previous(r, in: store.reports)
                        ForEach(Array(order.enumerated()), id: \.element) { index, section in
                            if !hidden.contains(section) { panel(section, r, previous).studioEntrance(index + 1, style: .rise) }
                        }
                        if hidden.count >= all.count { Button("Вернуть карточки") { hiddenData = Data() }.buttonStyle(GhostButtonStyle()) }
                        Button { openReport = r } label: { Label("Открыть полный отчёт", systemImage: "arrow.up.right") }.buttonStyle(GoldButtonStyle())
                    } else {
                        VStack(alignment: .leading, spacing: 16) {
                            Image(systemName: "chart.line.uptrend.xyaxis").font(.system(size: 62, weight: .light)).foregroundStyle(Theme.gold).frame(maxWidth: .infinity)
                            Text("Ваш бизнес в цифрах").font(.title2.bold())
                            Text("Загрузите первый Excel или CSV. Показатели появятся после обработки настоящих данных.").foregroundStyle(.secondary)
                            Button("Загрузить файл") { flow.startImport() }.buttonStyle(GoldButtonStyle())
                            Button("Посмотреть учебный пример") { flow.showDemo() }.buttonStyle(GhostButtonStyle())
                        }.card(radius: 26).studioEntrance(1, style: .focus)
                    }
                }.padding(18)
            }.scrollIndicators(.hidden).toolbar(.hidden, for: .navigationBar)
        }
        .onChange(of: report?.id) { _, _ in point = ""; range = 0 }
        .sheet(item: $openReport) { r in NavigationStack { ReportView(report: r, showsClose: true) } }
        .sheet(isPresented: $showEvents) { MS2Sheet(title: "Центр событий") { events } }
        .sheet(isPresented: $showTasks) { MS2Sheet(title: "Задачи") { MS2TasksView() } }
        .sheet(isPresented: $customize) { MS2Sheet(title: "Настроить Pulse") { customization } }
    }
    @ViewBuilder private func panel(_ section: String, _ r: SalesReport, _ previous: SalesReport?) -> some View {
        switch section {
        case "Здоровье продаж":
            let h = HealthSnapshot(r, previous: previous)
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Здоровье продаж").font(.caption).foregroundStyle(.secondary)
                        Text(h.title).font(.title2.bold())
                        Text("\(h.factors.count) из 4 факторов доступны").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    HealthRing(score: h.score).frame(width: 82, height: 82)
                }
                Button(healthOpen ? "Скрыть методику" : "Почему такая оценка?") { withAnimation(reduced ? nil : .easeInOut) { healthOpen.toggle() } }.buttonStyle(GhostButtonStyle())
                if healthOpen {
                    ForEach(h.factors) { f in
                        Text(f.title).font(.subheadline.bold())
                        Text(f.detail).font(.caption).foregroundStyle(.secondary)
                        StudioShareBar(fraction: f.score / 100)
                    }
                    Text("Условный индекс продаж, не оценка финансового состояния всей организации.").font(.caption).foregroundStyle(.secondary)
                }
            }.card(radius: 24)
        case "Выручка": revenue(r, previous)
        case "Показатели":
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                MS2Metric(title: r.checksEstimated ? "Средняя строка" : "Средний чек", value: Fmt.rub(r.avgCheck), icon: "receipt", note: "Весь отчёт")
                MS2Metric(title: r.checksEstimated ? "Строки продаж" : "Чеки", value: Fmt.int(Double(r.checks)), icon: "bag", note: "Весь отчёт")
                MS2Metric(title: "Валовая прибыль", value: r.grossProfit.map { Fmt.rub($0) } ?? "—", icon: "wallet.bifold", note: r.grossProfit == nil ? "Нет себестоимости" : "Не чистая прибыль")
                MS2Metric(title: "Точки в файле", value: r.stores.isEmpty ? "—" : String(r.stores.count), icon: "storefront", note: "По данным файла")
            }
        case "Intelligence":
            VStack(alignment: .leading, spacing: 10) {
                Label("Intelligence · обзор", systemImage: "sparkles").font(.headline).foregroundStyle(Theme.gold)
                if let insight = r.insights.first {
                    Text(insight.title).font(.headline)
                    Text(insight.detail).font(.subheadline).foregroundStyle(.secondary)
                    MS2SaveInsight(insight: insight, report: r)
                } else {
                    Text("Нет подтверждённых находок в этом отчёте.").font(.subheadline).foregroundStyle(.secondary)
                }
                Button("Мои задачи") { showTasks = true }.buttonStyle(GhostButtonStyle())
            }.card(radius: 24)
        default: goal(r)
        }
    }
    private func revenue(_ r: SalesReport, _ previous: SalesReport?) -> some View {
        let days = r.daily.sorted { $0.date < $1.date }
        let count = [0,7,30,365][range]
        let end = Calendar.current.startOfDay(for: r.periodEnd)
        let start = Calendar.current.date(byAdding: .day, value: -(max(1,count)-1), to: end) ?? end
        let slice = count == 0 ? days : days.filter { Calendar.current.startOfDay(for: $0.date) >= start && Calendar.current.startOfDay(for: $0.date) <= end }
        let selected = r.stores.first { $0.name == point }
        let amount = selected?.revenue ?? (range == 0 ? r.revenue : slice.reduce(0) { $0 + $1.revenue })
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(selected == nil ? "Выручка" : "Продажи точки").font(.headline)
                Spacer()
                if !r.stores.isEmpty {
                    Menu {
                        Button("Все точки") { point = "" }
                        ForEach(r.stores) { p in Button(p.name) { point = p.name; range = 0 } }
                    } label: { Label(point.isEmpty ? "Все точки" : point, systemImage: "chevron.down").font(.caption).foregroundStyle(Theme.gold).lineLimit(1) }
                }
            }
            CountingText(value: amount).font(.system(size: 36, weight: .bold, design: .rounded)).foregroundStyle(Theme.goldGradient).lineLimit(1).minimumScaleFactor(0.5)
            if selected == nil, range == 0, let p = previous, let change = MS2Local.change(r.revenue / Double(max(1,r.dayCount)), p.revenue / Double(max(1,p.dayCount))) {
                Text(Fmt.pct(change) + " · выручка в день к предыдущему отчёту").font(.caption).foregroundStyle(change >= 0 ? Theme.success : Theme.danger)
            }
            if selected == nil {
                if !slice.isEmpty {
                    Sparkline(values: slice.map(\.revenue), animated: !reduced).frame(height: 95).id("\(r.id)-\(range)")
                } else { Text("Нет дневной детализации.").font(.caption).foregroundStyle(.secondary) }
                Picker("Период", selection: $range) {
                    Text("Весь").tag(0); Text("7 дн.").tag(1); Text("30 дн.").tag(2); Text("Год").tag(3)
                }.pickerStyle(.segmented)
                Text(range == 0 ? r.periodTitle : "Данные за последние \(count) дней файла; не календарный текущий период.").font(.caption2).foregroundStyle(.secondary)
            } else {
                Text("Для отдельной точки доступен оборот из группировки файла. Возвраты не распределены, дневной разбивки по точкам нет.").font(.caption).foregroundStyle(.secondary)
            }
        }.card(radius: 24)
    }
    private func goal(_ r: SalesReport) -> some View {
        let cal = Calendar.current
        let end = cal.startOfDay(for: r.periodEnd)
        let month = cal.dateInterval(of: .month, for: Date())
        let starts = month.map { cal.startOfDay(for: r.periodStart) == $0.start } ?? false
        let elapsed = cal.component(.day, from: end)
        let days = cal.range(of: .day, in: .month, for: end)?.count ?? 30
        let inMonth = month?.contains(end) == true && starts && elapsed >= 7 && elapsed <= days && end <= cal.startOfDay(for: Date())
        let goal = profile.profile.monthlyGoal
        return VStack(alignment: .leading, spacing: 10) {
            Label("Цель и прогноз", systemImage: "target").font(.headline).foregroundStyle(Theme.gold)
            if inMonth {
                let forecast = r.revenue / Double(elapsed) * Double(days)
                if goal > 0 { Text("Факт: \(Fmt.rub(r.revenue)) из \(Fmt.rub(goal))").font(.subheadline); StudioShareBar(fraction: r.revenue / goal) }
                Text(Fmt.rub(forecast)).font(.title2.bold())
                Text("Сценарий до конца месяца при сохранении среднего темпа. Предполагается полный охват дней файла; сезонность и будущие события не учтены.").font(.caption).foregroundStyle(.secondary)
            } else {
                Text("Для прогноза нужен отчёт с начала текущего месяца минимум за 7 дней. Последний файл: \(r.periodTitle).").font(.caption).foregroundStyle(.secondary)
            }
            Button("Настроить цель") { tab = .profile }.buttonStyle(GhostButtonStyle())
        }.card(radius: 24)
    }
    private var events: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let r = report {
                    Label("Последний отчёт: " + r.periodTitle, systemImage: "doc.text").card()
                    if let p = MS2Local.previous(r, in: store.reports), let delta = MS2Local.change(r.revenue / Double(max(1,r.dayCount)), p.revenue / Double(max(1,p.dayCount))) {
                        Label("Изменение среднего дневного оборота: " + Fmt.pct(delta), systemImage: delta >= 0 ? "arrow.up.right" : "arrow.down.right").card()
                    }
                    ForEach(r.insights.prefix(8)) { i in VStack(alignment: .leading, spacing: 8) { Text(i.title).font(.headline); Text(i.detail).font(.caption); MS2SaveInsight(insight: i, report: r) }.card() }
                } else { Text("Новые события появятся после загрузки отчётов.").foregroundStyle(.secondary) }
                if membershipEvents, let expiry = access.expiresAt, access.plan != nil { Label("Тариф действует до " + expiry.formatted(date: .abbreviated, time: .omitted), systemImage: "creditcard").card() }
                else if membershipEvents, access.ready { Label("Пробный доступ: \(access.remaining) дней", systemImage: "clock").card() }
            }.padding(18)
        }
    }
    private var customization: some View {
        List {
            ForEach(order, id: \.self) { item in
                Toggle(item, isOn: Binding(get: { !hidden.contains(item) }, set: { v in hiddenData = MS2Local.encode(v ? hidden.filter { $0 != item } : hidden + [item]) })).tint(Theme.gold)
            }.onMove { from, to in var values = order; values.move(fromOffsets: from, toOffset: to); orderData = MS2Local.encode(values) }
            Button("Восстановить порядок") { orderData = Data(); hiddenData = Data() }
        }.environment(\.editMode, .constant(.active))
    }
}

struct MS2Sheet<Content: View>: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let content: () -> Content
    init(title: String, @ViewBuilder content: @escaping () -> Content) { self.title = title; self.content = content }
    var body: some View {
        NavigationStack {
            content().background(Theme.background).navigationTitle(title).navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Готово") { dismiss() } } }
        }.preferredColorScheme(.dark)
    }
}
