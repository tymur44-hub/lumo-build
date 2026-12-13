import Foundation

struct IntelligenceFinding: Codable, Identifiable {
    let title: String
    let evidence: String
    let action: String
    var id: String { title }
}

struct IntelligenceReview: Codable {
    let findings: [IntelligenceFinding]
    let limitations: [String]
    var serverConclusion: String? = nil
    var serverModel: String? = nil
    var serverUnavailable: Bool? = nil
    var aiReviewStatus: String? = nil
    var presentation: IntelligencePresentation? = nil

    var facts: String {
        (findings.map { "\($0.title): \($0.evidence) Действие: \($0.action)" } +
         limitations.map { "Ограничение: \($0)" }).joined(separator: "\n")
    }
}

/// Additional metrics from actual report data, not a model's invented estimates.
/// No network access, and no dependency on UI or an external language model.
enum IntelligenceReviewBuilder {
    static func make(_ r: SalesReport) -> IntelligenceReview {
        var findings: [IntelligenceFinding] = []
        var limitations: [String] = []
        let days = r.daily.filter { $0.revenue.isFinite }.sorted { $0.date < $1.date }
        let cal = Calendar.current
        func money(_ x: Double) -> String { Fmt.rub(x) }
        func pct(_ x: Double) -> String { Fmt.pct(x) }
        func add(_ title: String, _ evidence: String, _ action: String) {
            findings.append(IntelligenceFinding(title: title, evidence: evidence, action: action))
        }
        let grossSales = r.revenue + r.refundTotal
        if let n = r.sourceRows, let m = r.parsedRows, n > 0 {
            add("Качество исходных данных", "Обработано \(m) из \(n) строк (\(pct(Double(m)/Double(n)))).", m == n ? "Все строки вошли в расчёт; проверьте, что файл охватывает нужный период." : "Проверьте пропущенные строки и итоги перед принятием решений.")
        }
        if !days.isEmpty {
            let avg = days.reduce(0.0) { $0 + $1.revenue } / Double(days.count)
            add("Выручка за день с данными", "\(money(avg)) в среднем по \(days.count) датам с записями из \(r.dayCount) календарных дней.", "Сравнивайте с сопоставимыми датами и режимом работы. Дни без записей не считаются нулевыми.")
        }
        // Compare equal 14-day calendar windows, not incomplete calendar months.
        if r.dayCount >= 28,
           let latest = days.last,
           let boundary = cal.date(byAdding: .day, value: -13, to: latest.date),
           let earlier = cal.date(byAdding: .day, value: -14, to: boundary) {
            let recent = days.filter { $0.date >= boundary }
            let prior = days.filter { $0.date >= earlier && $0.date < boundary }
            if recent.count >= 10, prior.count >= 10 {
                let a = recent.reduce(0.0) { $0 + $1.revenue } / Double(recent.count)
                let b = prior.reduce(0.0) { $0 + $1.revenue } / Double(prior.count)
                if b > 0, a.isFinite, b.isFinite {
                    let change = a/b - 1
                    add("Динамика последних двух недель", "Средняя выручка по датам с записями: \(money(a)) против \(money(b)) за предыдущие две недели; изменение \(pct(change)). Дат в выборках: \(recent.count) и \(prior.count).",
                        change < -0.10 ? "Проверьте изменения ассортимента, цен, потока и графика работы; падение само по себе не доказывает причину." : "Сравните число продаж и среднюю сумму; закрепляйте только подтверждённые результаты.")
                }
            } else {
                limitations.append("Мало дат в соседних 14-дневных окнах для уверенного сравнения динамики.")
            }
        }
        // Distribution and outliers: require a meaningful sample; no normality assumption.
        if days.count >= 12 {
            let sorted = days.map(\.revenue).sorted()
            func quantile(_ p: Double) -> Double {
                let position = Double(sorted.count-1)*p
                let low = Int(position.rounded(.down)), high = min(low+1, sorted.count-1)
                return sorted[low] + (sorted[high]-sorted[low])*(position-Double(low))
            }
            let q1 = quantile(0.25), q3 = quantile(0.75), iqr = q3-q1
            if iqr > 0, iqr.isFinite {
                let low = days.filter { $0.revenue < q1-1.5*iqr }
                let high = days.filter { $0.revenue > q3+1.5*iqr }
                if !low.isEmpty || !high.isEmpty {
                    let sample = (low + high).prefix(4).map { "\($0.date.formatted(.dateTime.day().month().locale(Locale(identifier: "ru_RU")))): \(money($0.revenue))" }.joined(separator: "; ")
                    add("Нетипичные дни", "По межквартильному размаху: \(low.count) дней ниже и \(high.count) выше обычного диапазона. Примеры: \(sample).", "Сверьте эти даты с возвратами, акциями, закрытиями и полнотой выгрузки. Это сигнал к проверке, а не доказанная ошибка.")
                }
            }
        }
        if grossSales > 0, grossSales.isFinite {
            let items = r.items.filter { $0.revenue > 0 && $0.revenue.isFinite }.sorted { $0.revenue > $1.revenue }
            if let leader = items.first, items.count >= 2 {
                let leaders = items.prefix(3)
                let share = leaders.reduce(0.0) { $0 + $1.revenue } / grossSales
                let leaderShare = leader.revenue/grossSales
                add("Зависимость от ассортимента", "Товар-лидер: \(leader.name), \(pct(leaderShare)) положительных продаж. Первые \(leaders.count) позиции дают \(pct(share)) положительных продаж до возвратов.",
                    leaderShare >= 0.4 ? "Проверьте наличие лидера и риск зависимости от него; тестируйте альтернативы." : "Сопоставьте доли с маржой и наличием, прежде чем менять ассортимент.")
            }
            if r.refundTotal > 0 {
                add("Доля возвратов", "\(pct(r.refundTotal/grossSales)) положительных продаж (\(money(r.refundTotal))) — возвраты, отражённые в файле.", "Сверьте причины возвратов и товары с повторяющимися случаями по исходным операциям.")
            }
            if r.discountDataComplete == true, r.discountTotal >= 0, r.discountTotal.isFinite {
                let base = grossSales+r.discountTotal
                if base > 0, base.isFinite {
                    add("Скидочная нагрузка", "Скидки \(money(r.discountTotal)); отношение к положительным продажам плюс скидкам — \(pct(r.discountTotal/base)).", "Проверяйте эффективность скидок по сопоставимым периодам и марже.")
                }
            }
        }
        if let profit = r.grossProfit, r.revenue > 0, profit.isFinite {
            add("Валовая маржа", "\(pct(profit/r.revenue)) от выручки по данным о себестоимости.", "Учитывайте аренду, зарплаты, налоги и другие расходы отдельно для чистой прибыли.")
        } else {
            limitations.append("Валовая прибыль не рассчитана: нет полных данных себестоимости или учёта возвратов.")
        }
        if r.checksEstimated { limitations.append("Номера чеков отсутствуют или неполны; количество продаж и средняя сумма относятся к строкам, а не клиентам или чекам.") }
        if r.discountDataComplete != true { limitations.append("Скидки неизвестны или заполнены не полностью.") }
        if r.quantityDataComplete != true { limitations.append("Количество товаров неизвестно или заполнено не полностью.") }
        if r.hourly.isEmpty { limitations.append("Нет почасовых данных: нельзя определить часы максимального спроса.") }
        limitations.append("Чистая прибыль, причины изменения спроса и будущая выручка без дополнительных сведений не подтверждаются.")
        return IntelligenceReview(findings: findings, limitations: limitations)
    }
}


/// Typed result returned by Intelligence. Values are display strings, not source data mutations.
struct IntelligenceCard: Codable, Identifiable {
    let kind: String
    let title: String
    let detail: String
    let value: String?
    let fraction: Double?
    var section: String? = nil
    var explanation: String? = nil
    var nextStep: String? = nil
    var id: String { kind + ":" + title }

    var icon: String {
        switch kind {
        case "summary": return "sparkles"
        case "risk": return "exclamationmark.triangle.fill"
        case "action": return "arrow.up.right.circle.fill"
        case "missing": return "doc.badge.ellipsis"
        case "metric": return "chart.bar.xaxis"
        default: return "lightbulb.fill"
        }
    }
}

struct IntelligencePresentation: Codable {
    let version: Int
    let mode: String
    let cards: [IntelligenceCard]

    var isValid: Bool {
        [2, 3].contains(version) && mode == "rules" && !cards.isEmpty && cards.count <= 30 &&
        Set(cards.map(\.id)).count == cards.count &&
        cards.allSatisfy {
            ["summary", "finding", "risk", "action", "missing", "metric"].contains($0.kind) &&
            !$0.title.isEmpty && $0.title.count <= 160 &&
            !$0.detail.isEmpty && $0.detail.count <= 2500 &&
            ($0.value?.count ?? 0) <= 120 &&
            ($0.explanation?.count ?? 0) <= 2500 &&
            ($0.nextStep?.count ?? 0) <= 1000 &&
            ($0.section.map { ["overview", "months", "days", "hours", "weekdays", "managers", "regions", "items", "categories", "stores", "profit", "quality", "refunds", "discounts"].contains($0) } ?? true) &&
            ($0.fraction.map { $0.isFinite && $0 >= 0 && $0 <= 1 } ?? true)
        }
    }

    var spoken: String {
        cards.map { [$0.title, $0.value, $0.detail].compactMap { $0 }.joined(separator: ". ") }.joined(separator: "\n")
    }
}
