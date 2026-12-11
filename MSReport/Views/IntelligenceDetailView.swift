import SwiftUI
import Charts

/// Drill-down opens the actual data behind an Intelligence finding, without inventing missing metrics.
struct IntelligenceDetailView: View {
    let card: IntelligenceCard
    let report: SalesReport?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    @State private var chartProgress = 0.0
    @State private var sortByProfit = false
    private var growth: Double { reducedMotion ? 1 : chartProgress }
    @State private var search = ""
    @State private var selectedGroup: GroupStat?
    @State private var selectedItem: ItemStat?

    private var section: String? {
        if let key = card.section { return key }
        let t = card.title.lowercased()
        if t.contains("менеджер") { return "managers" }
        if t.contains("регион") { return "regions" }
        if t.contains("категори") { return "categories" }
        if t.contains("точк") { return "stores" }
        if t.contains("месяц") { return "months" }
        if t.contains("прибыл") || t.contains("марж") { return "profit" }
        if t.contains("товар") || t.contains("ассортимент") || t.contains("лидер") { return "items" }
        if t.contains("час") { return "hours" }
        if t.contains("недел") { return "weekdays" }
        if t.contains("динамик") || t.contains("дн") { return "days" }
        if t.contains("возврат") { return "refunds" }
        if t.contains("скид") { return "discounts" }
        if card.kind == "missing" { return "quality" }
        return "overview"
    }

    private struct Point: Identifiable {
        let label: String
        let amount: Double
        var id: String { label }
    }

    private var group: [GroupStat] {
        guard let r = report else { return [] }
        switch section {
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
        switch section {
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
                        .studioEntrance(0, style: .focus)
                    if let report {
                        Text(report.periodTitle).font(.caption).foregroundStyle(.secondary)
                        if !group.isEmpty {
                            groupSection.studioEntrance(1, style: .slide)
                        } else if section == "items", !report.items.isEmpty {
                            itemSection(report).studioEntrance(1, style: .slide)
                        } else if !points.isEmpty {
                            if section == "overview" { overviewMetrics(report).studioEntrance(1, style: .rise) }
                            trendSection.studioEntrance(2, style: .focus)
                        } else if section == "profit" {
                            overviewMetrics(report)
                            if report.grossProfit == nil {
                                Text("Для валовой прибыли нужны полные данные о себестоимости и корректном учёте возвратов. Для чистой прибыли также нужны операционные расходы и налоги.")
                                    .font(.subheadline).card(radius: 18)
                            }
                        } else if section == "quality" {
                            if let parsed = report.parsedRows, let total = report.sourceRows {
                                Label("Обработано \(parsed) из \(total) строк", systemImage: "doc.text.magnifyingglass").card(radius: 18)
                            }
                            let review = report.intelligenceReview ?? IntelligenceReviewBuilder.make(report)
                            ForEach(review.limitations, id: \.self) { text in
                                Label(text, systemImage: "info.circle").font(.subheadline).card(radius: 14)
                            }
                        } else if section == "refunds" {
                            Label(Fmt.rub(report.refundTotal), systemImage: "arrow.uturn.backward").font(.title2.bold()).card(radius: 18)
                        } else if section == "discounts" {
                            Text(report.discountDataComplete == true ? Fmt.rub(report.discountTotal) : "Недостаточно данных о скидках").card(radius: 18)
                        } else {
                            Text("В файле нет подробных данных для этого разреза.").font(.caption).foregroundStyle(.secondary)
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
            .task {
                guard !reducedMotion else { chartProgress = 1; return }
                chartProgress = 0
                do { try await Task.sleep(nanoseconds: 120_000_000) } catch { return }
                withAnimation(.easeOut(duration: 0.8)) { chartProgress = 1 }
            }
            .navigationTitle("Подробный анализ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Готово") { dismiss() }.foregroundStyle(Theme.gold) } }
        }
        .preferredColorScheme(.dark)
        .sheet(item: $selectedGroup) { row in
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(row.name).font(.largeTitle.bold())
                        VStack(spacing: 14) {
                            metric("Продажи до возвратов", Fmt.rub(row.revenue))
                            metric("Доля продаж", Fmt.pct(row.share))
                            metric("За дату с продажами", Fmt.rub(row.perDay))
                            metric(report?.checksEstimated == true ? "Строки продаж" : "Чеки группы", String(row.checks))
                            metric("Средняя сумма", Fmt.rub(row.avgCheck))
                            metric("Валовая прибыль", row.grossProfit.map { Fmt.rub($0) } ?? "Нет данных")
                            if let gp = row.grossProfit, row.revenue > 0 {
                                metric("Валовая маржа", Fmt.pct(gp / row.revenue))
                            }
                        }.card(radius: 20)
                        explanation("Как читать показатели", icon: "info.circle", text: "Сравнение основано на отражённых продажах. Валовая прибыль не включает операционные расходы. Смена, ассортимент и число рабочих дней влияют на сравнение.")
                    }.padding(18)
                }.background(Theme.background)
                .navigationTitle("Подробности")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Готово") { selectedGroup = nil }.foregroundStyle(Theme.gold) } }
            }.preferredColorScheme(.dark)
        }
        .sheet(item: $selectedItem) { item in
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(item.name).font(.largeTitle.bold())
                        VStack(spacing: 14) {
                            metric("Продажи до возвратов", Fmt.rub(item.revenue))
                            metric("Доля продаж", Fmt.pct(item.share))
                            metric("ABC-группа", item.abc)
                            if report?.quantityDataComplete == true { metric("Количество", Fmt.num(item.quantity)) }
                            if let margin = item.margin {
                                metric("Валовая прибыль", Fmt.rub(item.revenue * margin))
                                metric("Валовая маржа", Fmt.pct(margin))
                            } else { metric("Валовая прибыль", "Нет данных") }
                        }.card(radius: 20)
                        explanation("Как читать показатели", icon: "info.circle", text: "Высокая доля продаж не означает высокую прибыль. Для решений учитывайте остатки, себестоимость и спрос.")
                    }.padding(18)
                }.background(Theme.background)
                .navigationTitle("Подробности товара")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Готово") { selectedItem = nil }.foregroundStyle(Theme.gold) } }
            }.preferredColorScheme(.dark)
        }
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
                BarMark(x: .value("Сумма", (sortByProfit && groupProfitAvailable ? row.grossProfit ?? 0 : row.revenue) * growth),
                        y: .value("Группа", row.name))
                    .foregroundStyle(Theme.gold)
            }
            .chartXScale(domain: StudioChartDomain.range(top.map { sortByProfit && groupProfitAvailable ? ($0.grossProfit ?? 0) : $0.revenue }))
            .chartYAxis { AxisMarks(position: .leading) }
            .frame(height: CGFloat(max(140, top.count * 36)))
            .animation(reducedMotion ? nil : .easeInOut(duration: 0.4), value: sortByProfit)
            Text("На графике до 10 групп; ниже — все группы. Продажи положительные, до возвратов. \(groupProfitAvailable ? "Валовая прибыль не учитывает операционные расходы." : "Валовая прибыль по группам не подтверждена; для старых отчётов может потребоваться повторный импорт.")")
                .font(.caption).foregroundStyle(.secondary)
            TextField("Поиск по названию", text: $search).textFieldStyle(.roundedBorder)
            LazyVStack(spacing: 10) {
            ForEach(orderedGroups.filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) }) { row in
                Button { Haptics.soft(); selectedGroup = row } label: {
                VStack(alignment: .leading, spacing: 7) {
                    HStack(alignment: .top) {
                        Text(row.name).font(.subheadline.bold())
                        Spacer()
                        Text(Fmt.rub(sortByProfit && groupProfitAvailable ? (row.grossProfit ?? 0) : row.revenue)).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.gold)
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                    }
                    StudioShareBar(fraction: row.share)
                    Text("Доля продаж: \(Fmt.pct(row.share)) · в день с данными: \(Fmt.rub(row.perDay))")
                        .font(.caption).foregroundStyle(.secondary)
                    Text("\(report?.checksEstimated == true ? "Строки" : "Чеки группы"): \(row.checks) · средняя сумма: \(Fmt.rub(row.avgCheck))")
                        .font(.caption).foregroundStyle(.secondary)
                    if let gp = row.grossProfit {
                        Text("Валовая прибыль: \(Fmt.rub(gp))" + (row.revenue > 0 ? " · маржа \(Fmt.pct(gp / row.revenue))" : ""))
                            .font(.caption.weight(.medium))
                    }
                }.card(radius: 16, padding: 12)
                }.buttonStyle(PressableStyle(scale: 0.98))
                .studioEntrance(1, style: .slide)
            }
            }
        }
    }

    private func itemSection(_ report: SalesReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ассортимент · \(report.items.count)").font(.headline)
            Chart(Array(report.items.prefix(10))) { item in
                BarMark(x: .value("Продажи", item.revenue * growth), y: .value("Товар", item.name)).foregroundStyle(Theme.goldGradient).cornerRadius(3)
            }.chartXScale(domain: StudioChartDomain.range(report.items.prefix(10).map(\.revenue)))
            .chartYAxis { AxisMarks(position: .leading) }
                .frame(height: CGFloat(max(140, min(10, report.items.count) * 36)))
            Text("График: до 10 лидеров. Ниже — все товары, положительные продажи до возвратов.").font(.caption).foregroundStyle(.secondary)
            TextField("Поиск товара", text: $search).textFieldStyle(.roundedBorder)
            LazyVStack(spacing: 10) {
            ForEach(report.items.filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) }) { item in
                Button { Haptics.soft(); selectedItem = item } label: {
                VStack(alignment: .leading, spacing: 7) {
                    HStack(alignment: .top) {
                        Text(item.name).font(.subheadline.bold())
                        Spacer()
                        Text(Fmt.rub(item.revenue)).foregroundStyle(Theme.gold).font(.subheadline.weight(.semibold))
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                    }
                    StudioShareBar(fraction: item.share)
                    Text("Доля: \(Fmt.pct(item.share)) · ABC: \(item.abc)" + (report.quantityDataComplete == true ? " · ед.: \(Fmt.num(item.quantity))" : ""))
                        .font(.caption).foregroundStyle(.secondary)
                    if let margin = item.margin {
                        Text("Валовая прибыль: \(Fmt.rub(item.revenue * margin)) · маржа \(Fmt.pct(margin))").font(.caption)
                    }
                }.card(radius: 16, padding: 12)
                }.buttonStyle(PressableStyle(scale: 0.98))
                .studioEntrance(1, style: .slide)
            }
            }
        }
    }

    private var trendSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Динамика · \(points.count) интервалов").font(.headline)
            let shown = Array(points.suffix(31))
            Chart(shown) { p in
                BarMark(x: .value("Период", p.label), y: .value("Сумма", p.amount * growth))
                    .foregroundStyle(Theme.goldGradient).cornerRadius(4)
            }
            .chartYScale(domain: StudioChartDomain.range(shown.map(\.amount)))
            .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) }
            .frame(height: 200)
            Text("Последние \(shown.count) интервалов на графике. Ниже — все доступные интервалы. Даты без записей не заполняются нулями; неполные периоды могут быть несопоставимы.")
                .font(.caption).foregroundStyle(.secondary)
            if let best = points.max(by: { $0.amount < $1.amount }) {
                Label("Максимум: \(best.label) · \(Fmt.rub(best.amount))", systemImage: "arrow.up.right").font(.subheadline).foregroundStyle(Theme.gold)
            }
            LazyVStack(spacing: 8) {
            ForEach(points) { p in
                HStack {
                    Text(p.label).font(.subheadline)
                    Spacer()
                    Text(Fmt.rub(p.amount)).font(.subheadline.weight(.semibold))
                }.card(radius: 12, padding: 10)
                .studioEntrance(0, style: .calm)
            }
            }
        }.card(radius: 20)
    }

    private func overviewMetrics(_ r: SalesReport) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            animatedMetric("Выручка", value: r.revenue, format: { Fmt.rub($0) })
            animatedMetric(r.checksEstimated ? "Строки продаж" : "Чеки", value: Double(r.checks), format: { Fmt.int($0) })
            animatedMetric(r.checksEstimated ? "Средняя сумма строки" : "Средний чек", value: r.avgCheck, format: { Fmt.rub($0) })
            if let profit = r.grossProfit {
                animatedMetric("Валовая прибыль", value: profit, format: { Fmt.rub($0) })
            } else { metric("Валовая прибыль", "Нет данных") }
            if r.quantityDataComplete == true {
                animatedMetric("Количество", value: r.itemsSold, format: { Fmt.num($0) })
            }
        }.card(radius: 18)
    }

    private func animatedMetric(_ title: String, value: Double, format: @escaping (Double) -> String) -> some View {
        HStack {
            Text(title).font(.subheadline).foregroundStyle(.secondary)
            Spacer()
            CountingText(value: value, animated: !reducedMotion, format: format)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .accessibilityLabel(format(value))
        }
    }

    private func metric(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).font(.subheadline).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.subheadline.weight(.semibold)).contentTransition(.numericText())
        }
    }

    private func explanation(_ title: String, icon: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon).foregroundStyle(Theme.gold).font(.headline)
            Text(text).font(.subheadline).fixedSize(horizontal: false, vertical: true)
        }.frame(maxWidth: .infinity, alignment: .leading).card(radius: 20)
            .studioEntrance(3, style: .rise)
    }
}
