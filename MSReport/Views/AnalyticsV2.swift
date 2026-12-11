import SwiftUI
import Charts

struct AnalyticsV2: View {
    @Environment(ReportStore.self) private var store
    @Environment(ImportFlow.self) private var flow
    @AppStorage private var metadata: Data
    @State private var query = ""
    @State private var filter = "Все"
    @State private var sort = "Новые"
    @State private var open: SalesReport?
    @State private var rename: SalesReport?
    @State private var newName = ""
    @State private var newFolder = ""
    @State private var remove: SalesReport?
    @State private var compare = false
    @State private var slides: SalesReport?
    @State private var constructor: SalesReport?
    private struct Meta: Codable {
        var title = ""
        var folder = ""
        var favorite = false
        var archived = false
    }
    init() { _metadata = AppStorage(wrappedValue: Data(), MS2Local.key("reports.metadata")) }
    private var values: [String: Meta] { MS2Local.decode([String:Meta].self, metadata, fallback: [:]) }
    private func meta(_ r: SalesReport) -> Meta { values[r.id.uuidString] ?? Meta() }
    private func edit(_ r: SalesReport, _ action: (inout Meta) -> Void) {
        var all = values
        var m = meta(r); action(&m); all[r.id.uuidString] = m
        metadata = MS2Local.encode(all)
    }
    private func title(_ r: SalesReport) -> String { meta(r).title.isEmpty ? r.fileName : meta(r).title }
    private var folders: [String] { Array(Set(store.reports.map { meta($0).folder }.filter { !$0.isEmpty })).sorted() }
    private var filtered: [SalesReport] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let rows = store.reports.filter { r in
            let m = meta(r)
            guard (filter == "Архив") == m.archived else { return false }
            if filter == "Избранное", !m.favorite { return false }
            if !["Все","Избранное","Архив"].contains(filter), m.folder != filter { return false }
            return q.isEmpty || [title(r),r.fileName,r.periodTitle,m.folder].contains { $0.lowercased().contains(q) }
        }
        switch sort {
        case "Выручка": return rows.sorted { $0.revenue > $1.revenue }
        case "Период": return rows.sorted { $0.periodEnd > $1.periodEnd }
        default: return rows.sorted { $0.createdAt > $1.createdAt }
        }
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        MS2Heading(brand: "M.S • ANALYTICS 2.0", title: "Отчёты", subtitle: "Ваше аналитическое пространство")
                        Button { flow.startImport() } label: { Image(systemName: "plus").font(.title2.bold()).foregroundStyle(.black).frame(width: 46, height: 46).background(Theme.goldGradient, in: RoundedRectangle(cornerRadius: 15)) }.buttonStyle(PressableStyle())
                    }.studioEntrance(0, style: .focus)
                    HStack(spacing: 10) {
                        MS2Metric(title: "Отчётов", value: String(store.reports.count), icon: "doc.on.doc")
                        MS2Metric(title: "Избранное", value: String(store.reports.filter { meta($0).favorite }.count), icon: "star")
                    }
                    Button { flow.startImport(merge: true) } label: { Label("M.S Fusion · объединить файлы", systemImage: "square.stack.3d.up") }.buttonStyle(GhostButtonStyle())
                    Text("Fusion: одинаковые столбцы, непересекающиеся периоды.").font(.caption2).foregroundStyle(.secondary)
                    Button { compare = true } label: { Label("Сравнить отчёты", systemImage: "chart.bar.xaxis") }.buttonStyle(GoldButtonStyle()).disabled(store.reports.filter { !$0.isDemo }.count < 2)
                    HStack {
                        Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                        TextField("Название, файл или период", text: $query)
                        if !query.isEmpty { Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) } }
                    }.card(radius: 16)
                    ScrollView(.horizontal) {
                        HStack(spacing: 8) {
                            ForEach(["Все","Избранное","Архив"] + folders.filter { !["Все","Избранное","Архив"].contains($0) }, id: \.self) { f in
                                Button { withAnimation(.easeInOut(duration: 0.2)) { filter = f } } label: { Text(f).font(.subheadline.bold()).padding(.horizontal, 12).padding(.vertical, 8).background(filter == f ? Theme.gold.opacity(0.25) : Theme.cardRaised, in: Capsule()) }.buttonStyle(.plain)
                            }
                        }
                    }.scrollIndicators(.hidden)
                    HStack {
                        Text("Мои отчёты").font(.headline)
                        Spacer()
                        Menu { ForEach(["Новые","Выручка","Период"], id: \.self) { s in Button(s) { sort = s } } } label: { Label(sort, systemImage: "arrow.up.arrow.down").font(.caption).foregroundStyle(Theme.gold) }
                    }
                    if filtered.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(store.reports.isEmpty ? "Загрузите первый отчёт" : "Нет отчётов в этом разделе").font(.title3.bold())
                            Text("Фильтры и избранное не изменяют исходные данные.").foregroundStyle(.secondary).font(.caption)
                            Button("Загрузить файл") { flow.startImport() }.buttonStyle(GhostButtonStyle())
                        }.card()
                    }
                    LazyVStack(spacing: 12) {
                        ForEach(filtered) { r in
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(alignment: .top) {
                                    Button { open = r } label: {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(title(r)).font(.headline).lineLimit(2)
                                            Text(r.periodTitle).font(.caption).foregroundStyle(.secondary)
                                            if !meta(r).folder.isEmpty { Label(meta(r).folder, systemImage: "folder").font(.caption2).foregroundStyle(Theme.gold) }
                                        }.frame(maxWidth: .infinity, alignment: .leading)
                                    }.buttonStyle(.plain)
                                    Button { edit(r) { $0.favorite.toggle() } } label: { Image(systemName: meta(r).favorite ? "star.fill" : "star").foregroundStyle(Theme.gold).font(.title3) }.buttonStyle(.plain)
                                    Menu {
                                        Button("Переименовать / папка") { newName = meta(r).title; newFolder = meta(r).folder; rename = r }
                                        Button(meta(r).archived ? "Вернуть из архива" : "В архив") { edit(r) { $0.archived.toggle() } }
                                        Button("Конструктор отчёта") { constructor = r }
                                        Button("Режим презентации") { slides = r }
                                        Button("Удалить", role: .destructive) { remove = r }
                                    } label: { Image(systemName: "ellipsis.circle").foregroundStyle(Theme.gold).font(.title3) }
                                }
                                Button { open = r } label: {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text(r.isDemo ? "Учебная выручка" : "Выручка").font(.caption).foregroundStyle(.secondary)
                                        Text(Fmt.rub(r.revenue)).font(.title2.bold()).foregroundStyle(Theme.gold)
                                        Sparkline(values: r.daily.map(\.revenue), animated: false).frame(height: 48)
                                        HStack {
                                            Text(r.checksEstimated ? "Средняя строка" : "Средний чек").font(.caption).foregroundStyle(.secondary)
                                            Spacer(); Text(Fmt.rub(r.avgCheck)).font(.caption.bold())
                                            Image(systemName: "chevron.right").foregroundStyle(Theme.gold).font(.caption)
                                        }
                                    }.frame(maxWidth: .infinity, alignment: .leading)
                                }.buttonStyle(.plain)
                            }.card(radius: 22)
                        }
                    }
                }.padding(18)
            }.scrollIndicators(.hidden).toolbar(.hidden, for: .navigationBar)
        }
        .sheet(item: $open) { r in NavigationStack { ReportView(report: r, showsClose: true) } }
        .sheet(isPresented: $compare) { MS2Sheet(title: "M.S Compare") { MS2CompareView(reports: store.reports.filter { !$0.isDemo }) } }
        .sheet(item: $rename) { r in
            MS2Sheet(title: "Название и папка") {
                Form {
                    TextField("Название отчёта", text: $newName)
                    TextField("Папка", text: $newFolder)
                    Button("Сохранить") {
                        edit(r) { $0.title = String(newName.trimmingCharacters(in: .whitespacesAndNewlines).prefix(120)); $0.folder = String(newFolder.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80)) }
                        rename = nil
                    }
                }
            }
        }
        .sheet(item: $constructor) { r in MS2Sheet(title: "Конструктор") { MS2ReportConstructor(report: r) } }
        .fullScreenCover(item: $slides) { r in MS2Presentation(report: r) }
        .confirmationDialog("Удалить отчёт?", isPresented: Binding(get: { remove != nil }, set: { if !$0 { remove = nil } }), titleVisibility: .visible) {
            Button("Удалить", role: .destructive) { if let r = remove { store.delete(r.id); var all = values; all.removeValue(forKey: r.id.uuidString); metadata = MS2Local.encode(all) }; remove = nil }
        } message: { Text("Это действие нельзя отменить.") }
    }
}

struct MS2CompareView: View {
    let reports: [SalesReport]
    @State private var first: UUID?
    @State private var second: UUID?
    private var a: SalesReport? { reports.first { $0.id == first } }
    private var b: SalesReport? { reports.first { $0.id == second } }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                MS2Heading(brand: "M.S • COMPARE", title: "Сравнение периодов", subtitle: "Выберите базовый и новый отчёт.")
                picker("Базовый", selection: $first)
                picker("Новый", selection: $second)
                if let a, let b, a.id != b.id {
                    let sameStores = Set(a.stores.map(\.name)) == Set(b.stores.map(\.name))
                    let nonoverlap = a.periodEnd < b.periodStart
                    let verified = sameStores && nonoverlap && !a.stores.isEmpty
                    if !nonoverlap { Label("Периоды пересекаются или расположены в обратном порядке.", systemImage: "exclamationmark.triangle").font(.caption).foregroundStyle(Theme.gold) }
                    if !sameStores || a.stores.isEmpty { Text("Состав точек различается или не указан. Сопоставимость не подтверждена.").font(.caption).foregroundStyle(Theme.gold) }
                    comparison("Выручка за файл", a.revenue, b.revenue, comparable: verified && a.dayCount == b.dayCount)
                    comparison("Выручка в день", a.revenue / Double(max(1,a.dayCount)), b.revenue / Double(max(1,b.dayCount)), comparable: verified)
                    if a.checksEstimated == b.checksEstimated { comparison(a.checksEstimated ? "Средняя сумма строки" : "Средний чек", a.avgCheck, b.avgCheck, comparable: verified) }
                    if let p1 = a.grossProfit, let p2 = b.grossProfit { comparison("Валовая прибыль в день", p1 / Double(max(1,a.dayCount)), p2 / Double(max(1,b.dayCount)), comparable: verified) }
                    if verified {
                        groups("Точки", a.stores, b.stores)
                        groups("Менеджеры", a.managers ?? [], b.managers ?? [])
                        let old = Dictionary(a.items.map { ($0.name,$0.revenue / Double(max(1,a.dayCount))) }, uniquingKeysWith: +)
                        let shared = b.items.filter { old[$0.name] != nil }.prefix(15)
                        if !shared.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Товары · оборот в день").font(.headline)
                                ForEach(Array(shared)) { item in
                                    let newer = item.revenue / Double(max(1,b.dayCount))
                                    HStack { Text(item.name).font(.subheadline); Spacer(); Text(MS2Local.change(newer, old[item.name] ?? 0).map { Fmt.pct($0) } ?? "—").foregroundStyle(Theme.gold) }
                                }
                            }.card()
                        }
                    }
                    Text("Сравнение не складывает отчёты. Разница не доказывает причину изменения.").font(.caption).foregroundStyle(.secondary)
                } else { Text("Выберите два разных отчёта.").foregroundStyle(.secondary) }
            }.padding(18)
        }.onAppear {
            let sorted = reports.sorted { $0.periodEnd < $1.periodEnd }
            if sorted.count >= 2 { first = sorted[sorted.count - 2].id; second = sorted.last?.id }
        }
    }
    private func picker(_ label: String, selection: Binding<UUID?>) -> some View {
        Picker(label, selection: selection) {
            Text("Выберите отчёт").tag(UUID?.none)
            ForEach(reports) { r in Text(r.periodTitle + " · " + r.fileName).tag(Optional(r.id)) }
        }.pickerStyle(.menu).frame(maxWidth: .infinity, alignment: .leading).card(radius: 14)
    }
    private func comparison(_ title: String, _ a: Double, _ b: Double, comparable: Bool) -> some View {
        let maxValue = max(1,abs(a),abs(b))
        return VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline)
            HStack { Text("Базовый").font(.caption); Spacer(); Text(Fmt.rub(a)).font(.subheadline) }
            StudioShareBar(fraction: abs(a) / maxValue, tint: .gray)
            HStack { Text("Новый").font(.caption); Spacer(); Text(Fmt.rub(b)).font(.subheadline.bold()) }
            StudioShareBar(fraction: abs(b) / maxValue)
            if comparable, let delta = MS2Local.change(b,a) { Text(Fmt.pct(delta)).font(.title3.bold()).foregroundStyle(delta >= 0 ? Theme.success : Theme.danger) }
            else { Text("Процент изменения не рассчитан: недостаточная сопоставимость или нулевая база.").font(.caption).foregroundStyle(.secondary) }
        }.card(radius: 20)
    }
    @ViewBuilder private func groups(_ title: String, _ old: [GroupStat], _ new: [GroupStat]) -> some View {
        let map = Dictionary(old.map { ($0.name,$0.perDay) }, uniquingKeysWith: +)
        let shared = new.filter { map[$0.name] != nil }.prefix(15)
        if !shared.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text(title + " · оборот в день").font(.headline)
                ForEach(Array(shared)) { r in HStack { Text(r.name).font(.subheadline); Spacer(); Text(MS2Local.change(r.perDay,map[r.name] ?? 0).map { Fmt.pct($0) } ?? "—").foregroundStyle(Theme.gold) } }
            }.card()
        }
    }
}

struct MS2Presentation: View {
    let report: SalesReport
    @Environment(\.dismiss) private var dismiss
    @AppStorage(StudioNarrator.enabledKey) private var aloud = true
    @State private var page = 0
    private let titles = ["Главное","Динамика","Ассортимент","Выводы"]
    var body: some View {
        VStack(spacing: 18) {
            HStack {
                Text("M.S • PRESENTATION").font(.caption.bold()).foregroundStyle(Theme.gold)
                Spacer()
                Button { aloud.toggle(); if !aloud { StudioNarrator.shared.stop() } } label: { Image(systemName: aloud ? "speaker.wave.2" : "speaker.slash").foregroundStyle(Theme.gold) }
                Button("Готово") { dismiss() }
            }
            StudioShareBar(fraction: Double(page + 1) / Double(titles.count))
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(report.periodTitle).font(.caption).foregroundStyle(.secondary)
                    Text(titles[page]).font(.largeTitle.bold())
                    switch page {
                    case 0:
                        MS2Metric(title: "Выручка", value: Fmt.rub(report.revenue), icon: "banknote")
                        MS2Metric(title: report.checksEstimated ? "Строки" : "Чеки", value: String(report.checks), icon: "receipt")
                        MS2Metric(title: "Валовая прибыль", value: report.grossProfit.map { Fmt.rub($0) } ?? "Нет данных", icon: "wallet.bifold")
                    case 1:
                        Sparkline(values: report.daily.map(\.revenue)).frame(height: 200)
                        Text("Динамика по дням из файла").foregroundStyle(.secondary)
                    case 2:
                        ForEach(report.items.prefix(8)) { i in HStack { Text(i.name); Spacer(); Text(Fmt.rub(i.revenue)).foregroundStyle(Theme.gold) }; StudioShareBar(fraction: i.share) }
                    default:
                        ForEach(report.insights.prefix(8)) { i in VStack(alignment: .leading, spacing: 8) { Text(i.title).font(.headline); Text(i.detail).font(.subheadline).foregroundStyle(.secondary) }.card() }
                        if report.insights.isEmpty { Text("В отчёте нет дополнительных выводов.") }
                    }
                }.id(page).studioEntrance(0, style: .slide)
            }
            HStack {
                Button("Назад") { page = max(0,page-1) }.buttonStyle(GhostButtonStyle()).disabled(page == 0)
                Button(page == titles.count-1 ? "Завершить" : "Далее") { if page == titles.count-1 { dismiss() } else { page += 1 } }.buttonStyle(GoldButtonStyle())
            }
            Text("\(page+1) из \(titles.count)").font(.caption).foregroundStyle(.secondary)
        }.padding(22).background(Theme.background)
            .task(id: page) {
                if aloud {
                    let text = page == 0 ? "Выручка за период: " + Fmt.rub(report.revenue) : page == 1 ? "Динамика выручки по дням." : page == 2 ? "Лидеры продаж: " + report.items.prefix(3).map(\.name).joined(separator: ", ") : report.insights.prefix(3).map(\.title).joined(separator: ". ")
                    StudioNarrator.shared.speak(text)
                }
            }.onDisappear { StudioNarrator.shared.stop() }
    }
}
