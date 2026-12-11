import SwiftUI
import Charts

/// Drill-down opens the actual data behind an Intelligence finding, without inventing missing metrics.
struct IntelligenceDetailView: View {
    let card: IntelligenceCard
    let report: SalesReport?
    @Environment(\.dismiss) private var dismiss
    @State private var sortByProfit = false

    private struct Point: Identifiable {
        let label: String
        let amount: Double
        var id: String { label }
    }

    private var group: [GroupStat] {
        guard let r = report else { return [] }
        switch card.section {
        case "managers": return r.managers ?? []
        case "regions": return r.regions ?? []
        case "stores": return r.stores
        case "categories": return r.categories
        default: return []
        }
    }

    private var groupProfitAvailable: Bool {
        !group.isEmpty && group.allSatisfy { $0.grossProfit != nil }
    }

    private var orderedGroups: [GroupStat] {
        group.sorted { a,b in
            sortByProfit && groupProfitAvailable ? (a.grossProfit ?? 0) > (b.grossProfit ?? 0) : a.revenue > b.revenue
        }
    }

    private var points: [Point] {
        guard let r = report else { return [] }
        let cal = Calendar.current
        switch card.section {
        case "months":
            var totals: [Date: Double] = [:]
            for p in r.daily {
                if let month = cal.dateInterval(of: .month, for: p.date)?.start {
                    totals[month, default: 0] += p.revenue
                }
            }
            return totals.keys.sorted().map { Point(label: $0.formatted(.dateTime.month(.abbreviated).year().locale(Locale(identifier: "ru_RU"))), amount: totals[$0] ?? 0) }
        case "days", "overview":
            return r.daily.sorted { $0.date < $1.date }.map { Point(label: $0.date.formatted(.dateTime.day().month(.abbreviated).year().locale(Locale(identifier: "ru_RU"))), amount: $0.revenue) }
        case "hours": return r.hourly.map { Point(label: "\($0.hour):00", amount: $0.avgRevenue) }
        case "weekdays": return r.weekdays.map { Point(label: $0.name, amount: $0.avgRevenue) }
        default: return []
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    IntelligenceResultCard(card: card, palette: .app)
                    if let report {
                        Text(report.periodTitle).font(.caption).foregroundStyle(.secondary)
                        if !group.isEmpty {
                            groupSection
                        } else if card.section == "items", !report.items.isEmpty {
                            itemSection(report)
                        } else if !points.isEmpty {
                            if card.section == "overview" { overviewMetrics(report) }
                            trendSection
                        } else if card.section == "profit" {
                            overviewMetrics(report)
                            if report.grossProfit == nil {
                                Text("Для валовой прибыли нужны полные данные о себестоимости и корректном учёте возвратов. Для чистой прибыли также нужны операционные расходы и налоги.")
                                    .font(.subheadline).card(radius: 18)
                            }
                        } else if card.section == "quality" {
                            if let parsed = report.parsedRows, let total = report.sourceRows {
                                Label("Обработано \(parsed) из \(total) строк", systemImage: "doc.text.magnifyingglass").card(radius: 18)
                            }
                        } else if card.section == "refunds" {
                            Label(Fmt.rub(report.refundTotal), systemImage: "arrow.uturn.backward").font(.title2.bold()).card(radius: 18)
                        } else if card.section == "discounts" {
                            Text(report.discountDataComplete == true ? Fmt.rub(report.discountTotal) : "Недостаточно данных о скидках").card(radius: 18)
                        }
                    }
                    explanation("Что это означает", icon: "sparkles", text: card.explanation ?? "Вывод основан на данных загруженного отчёта. Причины изменений требуют дополнительной проверки.")
                    explanation("Следующий шаг", icon: "arrow.up.right.circle", text: card.nextStep ?? "Сверьте вывод с доступными показателями, затем сравните сопоставимые периоды.")
                    if let report, let matching = report.intelligenceReview?.findings.first(where: { $0.title == card.title }) {
                        explanation("Основание и рекомендации", icon: "doc.text.magnifyingglass", text: matching.evidence + "\n\n" + matching.action)
                    }
                }
                .padding(18)
            }
            .background(Theme.background)
            .navigationTitle("Подробный анализ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Готово") { dismiss() }.foregroundStyle(Theme.gold) } }
        }
        .preferredColorScheme(.dark)
    }

    private var groupSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Сравнение · \(group.count)").font(.headline)
            if groupProfitAvailable {
                Picker("Показатель", selection: $sortByProfit) {
                    Text("Продажи").tag(false)
                    Text("Валовая прибыль").tag(true)
                }.pickerStyle(.segmented)
            }
            let top = Array(orderedGroups.prefix(10))
            Chart(top) { row in
                BarMark(x: .value("Сумма", sortByProfit && groupProfitAvailable ? row.grossProfit ?? 0 : row.revenue),
                        y: .value("Группа", row.name))
                    .foregroundStyle(Theme.gold)
            }
            .chartYAxis { AxisMarks(position: .leading) }
            .frame(height: CGFloat(max(140, top.count * 36)))
            Text("На графике до 10 групп; ниже — все группы. Продажи положительные, до возвратов. \(groupProfitAvailable ? "Валовая прибыль не учитывает операционные расходы." : "Валовая прибыль по группам не подтверждена; для старых отчётов может потребоваться повторный импорт.")")
                .font(.caption).foregroundStyle(.secondary)
            ForEach(orderedGroups) { row in
                VStack(alignment: .leading, spacing: 7) {
                    HStack(alignment: .top) {
                        Text(row.name).font(.subheadline.bold())
                        Spacer()
                        Text(Fmt.rub(row.revenue)).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.gold)
                    }
                    ProgressView(value: max(0, min(1, row.share))).tint(Theme.gold)
                    Text("Доля продаж: \(Fmt.pct(row.share)) · в день с данными: \(Fmt.rub(row.perDay))")
                        .font(.caption).foregroundStyle(.secondary)
                    Text("\(report?.checksEstimated == true ? "Строки" : "Чеки группы"): \(row.checks) · средняя сумма: \(Fmt.rub(row.avgCheck))")
                        .font(.caption).foregroundStyle(.secondary)
                    if let gp = row.grossProfit {
                        Text("Валовая прибыль: \(Fmt.rub(gp))" + (row.revenue > 0 ? " · маржа \(Fmt.pct(gp / row.revenue))" : ""))
                            .font(.caption.weight(.medium))
                    }
                }.card(radius: 16, padding: 12)
            }
        }
    }

    private func itemSection(_ report: SalesReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ассортимент · \(report.items.count)").font(.headline)
            Chart(Array(report.items.prefix(10))) { item in
                BarMark(x: .value("Продажи", item.revenue), y: .value("Товар", item.name)).foregroundStyle(Theme.gold)
            }.chartYAxis { AxisMarks(position: .leading) }
                .frame(height: CGFloat(max(140, min(10, report.items.count) * 36)))
            Text("График: до 10 лидеров. Ниже — все товары, положительные продажи до возвратов.").font(.caption).foregroundStyle(.secondary)
            ForEach(report.items) { item in
                VStack(alignment: .leading, spacing: 7) {
                    HStack(alignment: .top) {
                        Text(item.name).font(.subheadline.bold())
                        Spacer()
                        Text(Fmt.rub(item.revenue)).foregroundStyle(Theme.gold).font(.subheadline.weight(.semibold))
                    }
                    ProgressView(value: max(0, min(1, item.share))).tint(Theme.gold)
                    Text("Доля: \(Fmt.pct(item.share)) · ABC: \(item.abc)" + (report.quantityDataComplete == true ? " · ед.: \(Fmt.num(item.quantity))" : ""))
                        .font(.caption).foregroundStyle(.secondary)
                    if let margin = item.margin {
                        Text("Валовая прибыль: \(Fmt.rub(item.revenue * margin)) · маржа \(Fmt.pct(margin))").font(.caption)
                    }
                }.card(radius: 16, padding: 12)
            }
        }
    }

    private var trendSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Динамика · \(points.count) интервалов").font(.headline)
            let shown = Array(points.suffix(31))
            Chart(shown) { p in
                BarMark(x: .value("Период", p.label), y: .value("Сумма", p.amount))
                    .foregroundStyle(Theme.gold)
            }
            .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) }
            .frame(height: 200)
            Text("Последние \(shown.count) интервалов на графике. Ниже — все доступные интервалы. Даты без записей не заполняются нулями; неполные периоды могут быть несопоставимы.")
                .font(.caption).foregroundStyle(.secondary)
            if let best = points.max(by: { $0.amount < $1.amount }) {
                Label("Максимум: \(best.label) · \(Fmt.rub(best.amount))", systemImage: "arrow.up.right").font(.subheadline).foregroundStyle(Theme.gold)
            }
            ForEach(points) { p in
                HStack {
                    Text(p.label).font(.subheadline)
                    Spacer()
                    Text(Fmt.rub(p.amount)).font(.subheadline.weight(.semibold))
                }.card(radius: 12, padding: 10)
            }
        }.card(radius: 20)
    }

    private func overviewMetrics(_ r: SalesReport) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            metric("Выручка", Fmt.rub(r.revenue))
            metric(r.checksEstimated ? "Строки продаж" : "Чеки", String(r.checks))
            metric(r.checksEstimated ? "Средняя сумма строки" : "Средний чек", Fmt.rub(r.avgCheck))
            metric("Валовая прибыль", r.grossProfit.map { Fmt.rub($0) } ?? "Нет данных")
            if r.quantityDataComplete == true { metric("Количество", Fmt.num(r.itemsSold)) }
        }.card(radius: 18)
    }

    private func metric(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).font(.subheadline).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.subheadline.weight(.semibold))
        }
    }

    private func explanation(_ title: String, icon: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon).foregroundStyle(Theme.gold).font(.headline)
            Text(text).font(.subheadline).fixedSize(horizontal: false, vertical: true)
        }.frame(maxWidth: .infinity, alignment: .leading).card(radius: 20)
    }
}
