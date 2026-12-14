import SwiftUI
import Charts

/// Interactive summary of an actual uploaded report. Never creates synthetic KPIs.
struct MSAIFileReviewPanel: View {
    let report: SalesReport
    @State private var selected: Page = .overview

    private enum Page: String, CaseIterable, Identifiable {
        case overview = "Обзор"
        case findings = "Находки"
        case items = "Товары"
        case forecast = "Прогноз"
        var id: String { rawValue }
    }

    private var leaders: [ItemStat] {
        Array(report.items.sorted { $0.revenue > $1.revenue }.prefix(8))
    }
    private var maxRevenue: Double { max(1, leaders.first?.revenue ?? 0) }

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(spacing: 10) {
                Image(systemName: "sparkles").foregroundStyle(Theme.gold)
                Text("Анализ загруженного файла").font(.headline)
                Spacer()
                Text("MS AI").font(.caption.bold()).foregroundStyle(Theme.gold)
            }
            HStack {
                Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.success)
                VStack(alignment: .leading, spacing: 3) {
                    Text(report.periodTitle).font(.subheadline.weight(.medium))
                    if let rows = report.sourceRows, let parsed = report.parsedRows {
                        Text("Обработано строк: \(parsed) из \(rows)").font(.caption).foregroundStyle(.secondary)
                    } else {
                        Text("Данные из вашего отчёта").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            Picker("Раздел анализа", selection: $selected) {
                ForEach(Page.allCases) { page in Text(page.rawValue).tag(page) }
            }
            .pickerStyle(.segmented)

            Group {
                switch selected {
                case .overview: overview
                case .findings: findings
                case .items: items
                case .forecast: forecast
                }
            }
            .animation(.easeInOut(duration: 0.22), value: selected)
        }
        .card(radius: 24)
    }

    private var overview: some View {
        VStack(alignment: .leading, spacing: 13) {
            if let conclusion = report.intelligenceReview?.serverConclusion,
               !conclusion.isEmpty {
                Label("Заключение MS AI", systemImage: "sparkles")
                    .font(.subheadline.bold()).foregroundStyle(Theme.gold)
                MSAIFormattedAnswer(answer: conclusion)
            } else {
                Text("Ключевые показатели").font(.subheadline.bold())
                Text("Показаны только значения, рассчитанные по загруженному файлу.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            HStack(spacing: 10) {
                MS2Metric(title: "Выручка", value: Fmt.rub(report.revenue), icon: "banknote")
                MS2Metric(title: report.checksEstimated ? "Строки" : "Чеки",
                          value: Fmt.int(Double(report.checks)), icon: "receipt")
            }
            HStack(spacing: 10) {
                MS2Metric(title: report.checksEstimated ? "Средняя строка" : "Средний чек",
                          value: Fmt.rub(report.avgCheck), icon: "chart.bar")
                MS2Metric(title: "Валовая прибыль",
                          value: report.grossProfit.map { Fmt.rub($0) } ?? "Нет данных",
                          icon: "wallet.bifold",
                          note: report.grossProfit == nil ? "Нужна себестоимость" : "Не чистая прибыль")
            }
            if !report.daily.isEmpty {
                Text("Динамика выручки").font(.subheadline.bold())
                Chart {
                    ForEach(report.daily.sorted { $0.date < $1.date }, id: \.date) { day in
                        BarMark(x: .value("Дата", day.date), y: .value("Выручка", day.revenue))
                            .foregroundStyle(Theme.gold.gradient)
                    }
                }
                .frame(height: 145)
                .chartYAxis { AxisMarks(position: .leading) }
            } else {
                Text("Нет разбивки по датам для построения графика.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private var findings: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Находки по реальным данным").font(.subheadline.bold())
            if report.insights.isEmpty {
                Text("Подтверждённых находок пока нет. Проверьте полноту исходных данных.")
                    .font(.subheadline).foregroundStyle(.secondary)
            } else {
                ForEach(Array(report.insights.prefix(8))) { finding in
                    VStack(alignment: .leading, spacing: 8) {
                        Label(finding.title, systemImage: "lightbulb")
                            .font(.subheadline.bold()).foregroundStyle(Theme.gold)
                        Text(finding.detail).font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                        MS2SaveInsight(insight: finding, report: report)
                    }.card(radius: 17)
                }
            }
            Text("Предложения — ориентиры для проверки, не гарантированный финансовый результат.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private var items: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Лидеры продаж по выручке").font(.subheadline.bold())
            if leaders.isEmpty {
                Text("В файле нет достоверных данных по товарам.")
                    .font(.subheadline).foregroundStyle(.secondary)
            } else {
                ForEach(Array(leaders.enumerated()), id: \.element.id) { index, item in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text("\(index+1).").foregroundStyle(Theme.gold)
                            Text(item.name).font(.subheadline.weight(.medium)).lineLimit(2)
                            Spacer(minLength: 4)
                            Text(Fmt.rub(item.revenue)).font(.caption.bold()).monospacedDigit()
                        }
                        StudioShareBar(fraction: max(0, item.revenue) / maxRevenue)
                        if report.quantityDataComplete == true {
                            Text("Количество: \(Fmt.num(item.quantity))")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    if index < leaders.count-1 { Divider().opacity(0.2) }
                }
            }
            Text("Лидеры определены по выручке до распределения возвратов.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private var forecast: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Сценарий на 30 дней").font(.headline).foregroundStyle(Theme.gold)
            if report.dayCount >= 7 {
                let scenario = report.revenue / Double(report.dayCount) * 30
                Text(Fmt.rub(scenario))
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.goldGradient)
                    .monospacedDigit()
                Text("Расчёт: средняя дневная выручка из файла × 30 дней.")
                    .font(.subheadline)
                Text("Это линейный сценарий, а не гарантированный прогноз. Будущий спрос, сезонность и изменения расходов неизвестны.")
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                Text("Для осмысленного сценария недостаточно наблюдений: в файле меньше 7 дней.")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            if report.grossProfit == nil {
                Label("Для оценки прибыльности нужны данные о себестоимости и расходах.",
                      systemImage: "info.circle")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}
