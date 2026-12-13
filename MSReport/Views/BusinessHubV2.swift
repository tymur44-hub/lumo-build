import SwiftUI

struct BusinessHubPanels: View {
    let report: SalesReport?
    @Environment(ProfileStore.self) private var profile
    @State private var section: String? = nil
    private let tiles: [(String,String,String)] = [
        ("Точки","storefront","Сравнение сети"),("Команда","person.2","Продажи менеджеров"),
        ("Финансы","wallet.bifold","Доход и себестоимость"),("Ассортимент","shippingbox","Товары"),
        ("Цели","target","Месячный план"),("Задачи","checklist","Бизнес-календарь"),
        ("Конкуренты","chart.bar.xaxis","Ручное сравнение"),("Стратегия","sparkles","Находки из отчёта")
    ]
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let report {
                VStack(alignment: .leading, spacing: 10) {
                    Label("M.S Strategy", systemImage: "sparkles").font(.headline).foregroundStyle(Theme.gold)
                    Text("Возможности развития").font(.title2.bold())
                    if let i = report.insights.first {
                        Text(i.title).font(.headline)
                        Text(i.detail).font(.caption).foregroundStyle(.secondary)
                        MS2SaveInsight(insight: i, report: report)
                    } else { Text("Для этого файла нет готовых находок.").font(.caption).foregroundStyle(.secondary) }
                    Button("Посмотреть стратегию") { section = "Стратегия" }.buttonStyle(GhostButtonStyle())
                }.card(radius: 24).studioEntrance(1, style: .focus)
            }
            Text("Инструменты управления").font(.title3.bold())
            LazyVGrid(columns: [GridItem(.flexible()),GridItem(.flexible())], spacing: 10) {
                ForEach(tiles.indices, id: \.self) { index in
                    let tile = tiles[index]
                    Button { section = tile.0; Haptics.soft() } label: {
                        VStack(alignment: .leading, spacing: 9) {
                            HStack {
                                Image(systemName: tile.1).font(.title2).foregroundStyle(Theme.gold)
                                Spacer(); Image(systemName: "arrow.up.right").font(.caption).foregroundStyle(.secondary)
                            }
                            Text(tile.0).font(.headline)
                            Text(tile.2).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        }.frame(maxWidth: .infinity, alignment: .leading).card(radius: 18)
                    }.buttonStyle(PressableStyle()).studioEntrance(2, style: .slide)
                }
            }
        }
        .sheet(isPresented: Binding(get: { section != nil }, set: { if !$0 { section = nil } })) {
            MS2Sheet(title: section ?? "Бизнес") {
                if section == "Задачи" { MS2TasksView() }
                else if section == "Конкуренты" { MS2Competitors() }
                else { details(section ?? "") }
            }
        }
    }
    private func details(_ name: String) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                MS2Heading(brand: "M.S • BUSINESS HUB", title: name, subtitle: report?.periodTitle ?? "Нет отчёта")
                if name == "Цели" { goal }
                else if let r = report {
                    switch name {
                    case "Точки": groups(r.stores, note: "В файле нет столбца с торговыми точками.")
                    case "Команда":
                        Text("Это аналитика продаж по именам в таблице, не список пользователей с правами доступа.").font(.caption).foregroundStyle(.secondary)
                        groups(r.managers ?? [], note: "В файле нет сведений о менеджерах.")
                    case "Финансы":
                        MS2Metric(title: "Выручка", value: Fmt.rub(r.revenue), icon: "banknote")
                        if let profit = r.grossProfit {
                            MS2Metric(title: "Расчётная себестоимость", value: Fmt.rub(r.revenue - profit), icon: "tray")
                            MS2Metric(title: "Валовая прибыль", value: Fmt.rub(profit), icon: "wallet.bifold")
                        } else { Text("Себестоимость не полностью известна. Прибыль не рассчитывается.").foregroundStyle(.secondary).card() }
                        Text("Аренда, зарплаты, налоги и чистая прибыль не выводятся из таблицы продаж.").font(.caption).foregroundStyle(.secondary)
                    case "Ассортимент":
                        ForEach(r.items.prefix(100)) { item in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack { Text(item.name).font(.headline); Spacer(); Text(Fmt.rub(item.revenue)).foregroundStyle(Theme.gold) }
                                StudioShareBar(fraction: item.share)
                                Text("ABC: \(item.abc)").font(.caption).foregroundStyle(.secondary)
                            }.card(radius: 16)
                        }
                        if r.items.isEmpty { Text("Нет сведений о товарах.").foregroundStyle(.secondary) }
                    default:
                        Text("Рекомендации рассчитаны по выбранному файлу. Возможные эффекты не являются гарантией роста.").font(.caption).foregroundStyle(.secondary)
                        ForEach(r.insights) { i in
                            VStack(alignment: .leading, spacing: 10) { Text(i.title).font(.headline); Text(i.detail).font(.subheadline).foregroundStyle(.secondary); MS2SaveInsight(insight: i, report: r) }.card()
                        }
                        if r.insights.isEmpty { Text("Недостаточно данных для рекомендаций.") }
                    }
                } else { Text("Сначала загрузите реальную таблицу продаж.").foregroundStyle(.secondary).card() }
            }.padding(18)
        }
    }
    @ViewBuilder private func groups(_ values: [GroupStat], note: String) -> some View {
        if values.isEmpty { Text(note).foregroundStyle(.secondary).card() }
        ForEach(values.sorted { $0.revenue > $1.revenue }.prefix(100)) { g in
            VStack(alignment: .leading, spacing: 8) {
                Text(g.name).font(.headline)
                HStack { Text("Оборот").font(.caption); Spacer(); Text(Fmt.rub(g.revenue)).foregroundStyle(Theme.gold) }
                StudioShareBar(fraction: g.share)
                Text("В среднем за день: " + Fmt.rub(g.perDay)).font(.caption).foregroundStyle(.secondary)
                if let p = g.grossProfit { Text("Валовая прибыль: " + Fmt.rub(p)).font(.caption) }
            }.card(radius: 18)
        }
    }
    private var goal: some View {
        VStack(alignment: .leading, spacing: 12) {
            let monthly = profile.profile.monthlyGoal
            Text(monthly > 0 ? Fmt.rub(monthly) : "Цель не задана").font(.largeTitle.bold()).foregroundStyle(Theme.gold)
            if let r = report, monthly > 0 {
                let pace = r.revenue * r.monthFactor
                Text("Оценка 30-дневного темпа: " + Fmt.rub(pace)).font(.headline)
                StudioShareBar(fraction: pace / monthly)
                Text("Это оценка темпа по файлу, а не фактический результат текущего месяца.").font(.caption).foregroundStyle(.secondary)
            }
            Text("Изменить сумму цели можно в кабинете → Редактировать.").font(.caption).foregroundStyle(.secondary)
        }.card()
    }
}

private struct CompetitorRecord: Codable, Identifiable {
    var id = UUID()
    var name: String
    var item: String
    var price: Double
    var source: String
    var date: Date = Date()
}
private struct MS2Competitors: View {
    @AppStorage private var saved: Data
    @State private var name = ""
    @State private var item = ""
    @State private var price = ""
    @State private var source = ""
    init() { _saved = AppStorage(wrappedValue: Data(), MS2Local.key("competitors")) }
    private var entries: [CompetitorRecord] { MS2Local.decode([CompetitorRecord].self, saved, fallback: []) }
    private var amount: Double? { Double(price.replacingOccurrences(of: ",", with: ".")) }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                MS2Heading(brand: "M.S • MARKET", title: "Конкуренты", subtitle: "Ручной сбор сопоставимых цен. Автоматический поиск не выполняется.")
                VStack(alignment: .leading, spacing: 10) {
                    TextField("Название конкурента / своего бизнеса", text: $name).textFieldStyle(.roundedBorder)
                    TextField("Одинаковый товар и объём", text: $item).textFieldStyle(.roundedBorder)
                    TextField("Цена, ₽", text: $price).keyboardType(.decimalPad).textFieldStyle(.roundedBorder)
                    TextField("Источник цены", text: $source).textFieldStyle(.roundedBorder)
                    Button("Сохранить цену") {
                        guard let amount, amount.isFinite, amount > 0 else { return }
                        saved = MS2Local.encode(entries + [CompetitorRecord(name: String(name.prefix(120)),item: String(item.prefix(120)),price: amount,source: String(source.prefix(250)))])
                        name = ""; item = ""; price = ""; source = ""
                    }.buttonStyle(GoldButtonStyle()).disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || item.trimmingCharacters(in: .whitespaces).isEmpty || source.trimmingCharacters(in: .whitespaces).isEmpty || !(amount.map { $0.isFinite && $0 > 0 } ?? false))
                }.card()
                ForEach(Array(Set(entries.map(\.item))).sorted(), id: \.self) { product in
                    VStack(alignment: .leading, spacing: 10) {
                        Text(product).font(.headline)
                        let rows = entries.filter { $0.item == product }.sorted { $0.price < $1.price }
                        let high = max(1, rows.map(\.price).max() ?? 1)
                        ForEach(rows) { r in
                            HStack { Text(r.name).font(.subheadline); Spacer(); Text(Fmt.rub(r.price)).foregroundStyle(Theme.gold); Button(role: .destructive) { saved = MS2Local.encode(entries.filter { $0.id != r.id }) } label: { Image(systemName: "trash").font(.caption) } }
                            StudioShareBar(fraction: r.price / high)
                            Text(r.source + " · " + r.date.formatted(date: .abbreviated, time: .omitted)).font(.caption2).foregroundStyle(.secondary)
                        }
                    }.card()
                }
            }.padding(18)
        }
    }
}

private struct MS2Project: Codable, Identifiable {
    var id: String
    var name: String
}
struct StudioProjectsView: View {
    let report: SalesReport?
    @AppStorage private var saved: Data
    @State private var draft = ""
    @State private var opened: MS2Project?
    @State private var startWithAI = false
    private let access = StudioAccess.shared
    init(report: SalesReport?) {
        self.report = report
        _saved = AppStorage(wrappedValue: Data(), MS2Local.key("studio.projects"))
    }
    private var projects: [MS2Project] { MS2Local.decode([MS2Project].self, saved, fallback: [MS2Project(id: "original", name: "Моё помещение")]) }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                MS2Heading(brand: "M.S • STUDIO 2.0", title: "Ваши 3D-проекты", subtitle: "Независимые планировки, сохранённые на iPhone.")
                Button {
                    guard access.extended, projects.count < 20 else { return }
                    let project = MS2Project(id: UUID().uuidString, name: "Новый проект MS AI")
                    saved = MS2Local.encode(projects + [project]); startWithAI = true; opened = project
                } label: {
                    Label("Создать 3D по голосу", systemImage: "mic.circle.fill")
                }.buttonStyle(GoldButtonStyle()).disabled(!access.extended || projects.count >= 20)
                ForEach(projects) { project in
                    Button { startWithAI = false; opened = project } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "cube.transparent").font(.system(size: 38)).foregroundStyle(Theme.gold)
                            VStack(alignment: .leading, spacing: 6) { Text(project.name).font(.headline); Text("Открыть планировку").font(.caption).foregroundStyle(.secondary) }
                            Spacer(); Image(systemName: "chevron.right").foregroundStyle(Theme.gold)
                        }.card(radius: 22)
                    }.buttonStyle(PressableStyle())
                }
                VStack(alignment: .leading, spacing: 10) {
                    TextField("Название новой точки или проекта", text: $draft).textFieldStyle(.roundedBorder)
                    Button("Создать проект") {
                        let name = draft.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard access.canImport, !name.isEmpty else { return }
                        let project = MS2Project(id: UUID().uuidString, name: String(name.prefix(100)))
                        saved = MS2Local.encode(projects + [project]); draft = ""; startWithAI = false; opened = project
                    }.buttonStyle(GoldButtonStyle()).disabled(!access.canImport || draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || projects.count >= 20)
                    Text("До 20 локальных проектов. Лимит объектов в каждом проекте — по текущему тарифу.").font(.caption).foregroundStyle(.secondary)
                }.card()
            }.padding(18)
        }
        .fullScreenCover(item: $opened) { p in MS2Sheet(title: p.name) { StudioModelEditor(report: report, projectID: p.id, startWithAI: startWithAI).id(p.id) } }
    }
}
