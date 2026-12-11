import SwiftUI
import Charts

/// A saved set of sections is a template, not a copy of the user's business numbers.
struct MS2ReportConstructor: View {
    let report: SalesReport
    @Environment(ProfileStore.self) private var profile
    @AppStorage private var saved: Data
    @State private var selected: [String] = []
    @State private var shareURL: URL?
    @State private var error = ""
    private let sections = ["Выручка","Чеки","Средний чек","Валовая прибыль","Динамика","Товары","Менеджеры","Точки","Рекомендации"]
    init(report: SalesReport) {
        self.report = report
        _saved = AppStorage(wrappedValue: Data(), MS2Local.key("report.template"))
    }
    private var chosen: [String] { selected.filter { sections.contains($0) } }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MS2Heading(brand: "M.S • REPORT BUILDER", title: "Конструктор отчётов", subtitle: "Выберите блоки и сохраните собственный шаблон.")
                ForEach(sections, id: \.self) { section in
                    Toggle(section, isOn: Binding(get: { chosen.contains(section) }, set: { v in if v { selected.append(section) } else { selected.removeAll { $0 == section } }; shareURL = nil })).tint(Theme.gold)
                }
                Button("Сохранить шаблон") { saved = MS2Local.encode(chosen) }.buttonStyle(GhostButtonStyle())
                Text("Предпросмотр").font(.title2.bold())
                exportContent
                Button("Создать PDF") { shareURL = pdf(); if shareURL == nil { error = "Не удалось создать PDF." } }.buttonStyle(GoldButtonStyle()).disabled(chosen.isEmpty)
                Button("Создать CSV для Excel") { shareURL = csv(); if shareURL == nil { error = "Не удалось создать CSV." } }.buttonStyle(GhostButtonStyle()).disabled(chosen.isEmpty)
                if let shareURL { ShareLink(item: shareURL) { Label("Поделиться файлом", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity) }.buttonStyle(GoldButtonStyle()) }
                if !error.isEmpty { Text(error).font(.caption).foregroundStyle(Theme.danger) }
            }.padding(18)
        }.onAppear { selected = MS2Local.decode([String].self, saved, fallback: sections) }
    }
    private var exportContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(profile.profile.shopName).font(.title2.bold())
            Text("M.S Analytics · " + report.periodTitle).font(.caption)
            if report.isDemo { Text("УЧЕБНЫЕ ДАННЫЕ").font(.caption.bold()) }
            ForEach(chosen, id: \.self) { name in
                VStack(alignment: .leading, spacing: 8) {
                    Text(name).font(.headline)
                    switch name {
                    case "Выручка": Text(Fmt.rub(report.revenue)).font(.title2.bold())
                    case "Чеки": Text("\(report.checks)" + (report.checksEstimated ? " строк продаж" : " чеков"))
                    case "Средний чек": Text(Fmt.rub(report.avgCheck) + (report.checksEstimated ? " · средняя сумма строки" : ""))
                    case "Валовая прибыль": Text(report.grossProfit.map { Fmt.rub($0) } ?? "Недостаточно данных")
                    case "Динамика":
                        if report.daily.isEmpty { Text("Нет дневных данных") }
                        else {
                            Chart(report.daily) { point in LineMark(x: .value("Дата", point.date), y: .value("Выручка", point.revenue)).foregroundStyle(Color.orange) }.frame(height: 130)
                        }
                    case "Товары":
                        ForEach(report.items.prefix(20)) { item in HStack { Text(item.name); Spacer(); Text(Fmt.rub(item.revenue)) }.font(.caption) }
                        if report.items.isEmpty { Text("Нет данных") }
                    case "Менеджеры": groupRows(report.managers ?? [])
                    case "Точки": groupRows(report.stores)
                    default:
                        ForEach(report.insights.prefix(15)) { insight in Text(insight.title).font(.subheadline.bold()); Text(insight.detail).font(.caption) }
                        if report.insights.isEmpty { Text("Нет рекомендаций") }
                    }
                }.padding(.vertical, 6)
                Divider()
            }
        }.frame(maxWidth: .infinity, alignment: .leading).padding(18).background(Color.white, in: RoundedRectangle(cornerRadius: 16)).foregroundStyle(.black).environment(\.colorScheme, .light)
    }
    @ViewBuilder private func groupRows(_ groups: [GroupStat]) -> some View {
        ForEach(groups.prefix(20)) { group in HStack { Text(group.name); Spacer(); Text(Fmt.rub(group.revenue)) }.font(.caption) }
        if groups.isEmpty { Text("Нет данных") }
    }
    @MainActor private func pdf() -> URL? {
        let renderer = ImageRenderer(content: exportContent.frame(width: 595).background(.white))
        renderer.proposedSize = ProposedViewSize(width: 595, height: nil)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("MS-Report-\(UUID().uuidString).pdf")
        var result = false
        renderer.render { size, draw in
            var bounds = CGRect(origin: .zero, size: size)
            guard let context = CGContext(url as CFURL, mediaBox: &bounds, nil) else { return }
            context.beginPDFPage(nil); draw(context); context.endPDFPage(); context.closePDF()
            result = true
        }
        return result ? url : nil
    }
    private func csv() -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("MS-Report-\(UUID().uuidString).csv")
        var rows: [[String]] = [["Организация",profile.profile.shopName],["Период",report.periodTitle],["Данные",report.isDemo ? "Учебные" : "Из отчёта"],["Раздел","Показатель","Значение"]]
        for name in chosen {
            switch name {
            case "Выручка": rows.append([name,"За период",String(report.revenue)])
            case "Чеки": rows.append([name,report.checksEstimated ? "Строки" : "Чеки",String(report.checks)])
            case "Средний чек": rows.append([name,report.checksEstimated ? "Средняя строка" : "Средний чек",String(report.avgCheck)])
            case "Валовая прибыль": rows.append([name,"За период",report.grossProfit.map { String($0) } ?? "Нет данных"])
            case "Динамика": rows += report.daily.map { [name,$0.date.formatted(.iso8601.year().month().day()),String($0.revenue)] }
            case "Товары": rows += report.items.map { [name,$0.name,String($0.revenue)] }
            case "Менеджеры": rows += (report.managers ?? []).map { [name,$0.name,String($0.revenue)] }
            case "Точки": rows += report.stores.map { [name,$0.name,String($0.revenue)] }
            default: rows += report.insights.map { [name,$0.title,$0.detail] }
            }
        }
        // Neutralize spreadsheet formulas in untrusted textual cells.
        let escape: (String) -> String = { value in
            var s = value
            let first = s.trimmingCharacters(in: .whitespacesAndNewlines).first
            if let first, "=+-@".contains(first), Double(s) == nil { s = "'" + s }
            return "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        let text = "\u{FEFF}" + rows.map { $0.map(escape).joined(separator: ";") }.joined(separator: "\r\n")
        do { try text.write(to: url, atomically: true, encoding: .utf8); return url } catch { return nil }
    }
}
