import Foundation

/// A stateless service: no secret embedded in the app, no saved server configuration.
enum IntelligenceClient {
    static let privacyKey = "ms.intelligence.cloudPermission.v2"
    static var allowed: Bool { UserDefaults.standard.string(forKey: privacyKey) == "allowed" }
    private static let serviceURL = URL(string: "https://hkpggfhqxxqegdhrwiue.supabase.co/functions/v1/ms-intelligence-v3")!

    private struct Leader: Encodable {
        let name: String
        let revenue: Double
    }
    private struct SectionSummary: Encodable {
        let key: String
        let count: Int
        let leader: String
        let top: Double
        let total: Double
        let profitKnown: Bool
    }
    private struct Payload: Encodable {
        let mode: String
        let question: String?
        let revenue: Double
        let days: Int
        let refunds: Double
        let grossProfit: Double?
        let checks: Int
        let estimated: Bool
        let average: Double
        let quantity: Double?
        let sourceRows: Int?
        let parsedRows: Int?
        let leader: Leader?
        let findings: [IntelligenceFinding]
        let limitations: [String]
        let topics: [String: String]
        let sections: [SectionSummary]
    }

    private final class NoRedirect: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask,
                        willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest,
                        completionHandler: @escaping (URLRequest?) -> Void) {
            completionHandler(nil)
        }
    }

    private enum Failure: Error { case unavailable, invalidResponse, permission }

    static func analyze(_ report: SalesReport, question: String? = nil, previous: SalesReport? = nil) async throws -> IntelligencePresentation {
        guard allowed, !report.isDemo else { throw Failure.permission }
        let review = report.intelligenceReview ?? IntelligenceReviewBuilder.make(report)
        let leader = report.items.first.map { Leader(name: String($0.name.prefix(120)), revenue: $0.revenue) }
        var months: [Date: Double] = [:]
        for point in report.daily {
            if let date = Calendar.current.dateInterval(of: .month, for: point.date)?.start {
                months[date, default: 0] += point.revenue
            }
        }
        let monthly = months.keys.sorted().suffix(12).map { date in
            "\(date.formatted(.dateTime.year().month().locale(Locale(identifier: "ru_RU")))): \(Fmt.rub(months[date] ?? 0))"
        }.joined(separator: "; ")
        var topics: [String: String] = [:]
        // Send only relevant extra summaries. Raw source files and conversation history remain on device.
        if question != nil {
            topics = [
                "health": BusinessAnswers.answer("индекс здоровья", report: report, previous: previous),
                "hours": BusinessAnswers.answer("пиковые часы", report: report, previous: previous),
                "managers": BusinessAnswers.answer("менеджеры", report: report, previous: previous),
                "regions": BusinessAnswers.answer("регионы", report: report, previous: previous),
                "months": monthly.isEmpty ? "Нет данных по месяцам." : "Выручка за доступные даты: " + monthly,
                "discounts": report.discountDataComplete == true ? "Скидки по файлу: \(Fmt.rub(report.discountTotal))." : "Нет полных данных о скидках."
            ].mapValues { String($0.prefix(500)) }
            let q = question?.lowercased() ?? ""
            let relevant: [String: [String]] = [
                "health": ["здоров", "индекс"], "hours": ["час", "пик", "загруз"],
                "managers": ["менеджер", "кассир", "сотрудник", "продавец"],
                "regions": ["регион", "город"], "months": ["месяц", "месяч", "динамик", "январ", "феврал", "март", "апрел", "июн", "июл", "август", "сентябр", "октябр", "ноябр", "декабр", "май"],
                "discounts": ["скид"]
            ]
            topics = topics.filter { key, _ in relevant[key]?.contains(where: { q.contains($0) }) == true }
        }
        var sections: [SectionSummary] = []
        func append(_ key: String, _ rows: [(String, Double)], profitKnown: Bool = false, privateNames: Bool = false) {
            let valid = rows.filter { $0.1.isFinite }
            guard let best = valid.max(by: { $0.1 < $1.1 }) else { return }
            let total = valid.reduce(0.0) { $0 + $1.1 }
            guard total.isFinite else { return }
            sections.append(SectionSummary(key: key, count: valid.count,
                leader: privateNames ? "Лидер группы" : String(best.0.prefix(100)),
                top: best.1, total: total, profitKnown: profitKnown))
        }
        func grouped(_ key: String, _ groups: [GroupStat], privateNames: Bool = false) {
            append(key, groups.map { ($0.name, $0.revenue) }, profitKnown: !groups.isEmpty && groups.allSatisfy { $0.grossProfit != nil }, privateNames: privateNames)
        }
        grouped("managers", report.managers ?? [], privateNames: true)
        grouped("regions", report.regions ?? [])
        grouped("stores", report.stores)
        grouped("categories", report.categories)
        append("items", report.items.map { ($0.name, $0.revenue) }, profitKnown: !report.items.isEmpty && report.items.allSatisfy { $0.margin != nil })
        append("months", months.keys.sorted().map { ($0.formatted(.dateTime.year().month(.wide).locale(Locale(identifier: "ru_RU"))), months[$0] ?? 0) })
        append("days", report.daily.map { ($0.date.formatted(.dateTime.day().month().year().locale(Locale(identifier: "ru_RU"))), $0.revenue) })
        append("hours", report.hourly.map { ("\($0.hour):00", $0.avgRevenue) })
        append("weekdays", report.weekdays.map { ($0.name, $0.avgRevenue) })
        let payload = Payload(mode: question == nil ? "report" : "question",
                              question: question.map { String($0.prefix(1000)) },
                              revenue: report.revenue, days: report.dayCount, refunds: report.refundTotal,
                              grossProfit: report.grossProfit, checks: report.checks, estimated: report.checksEstimated,
                              average: report.avgCheck, quantity: report.quantityDataComplete == true ? report.itemsSold : nil,
                              sourceRows: report.sourceRows, parsedRows: report.parsedRows, leader: leader,
                              findings: review.findings.prefix(8).map { IntelligenceFinding(title: String($0.title.prefix(120)), evidence: String($0.evidence.prefix(400)), action: String($0.action.prefix(300))) },
                              limitations: review.limitations.prefix(6).map { String($0.prefix(250)) }, topics: topics, sections: sections)
        var request = URLRequest(url: serviceURL, timeoutInterval: 12)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let data = try JSONEncoder().encode(payload)
        guard data.count <= 24000 else { throw Failure.invalidResponse }
        request.httpBody = data
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 12
        config.timeoutIntervalForResource = 14
        config.httpShouldSetCookies = false
        let session = URLSession(configuration: config, delegate: NoRedirect(), delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        let (body, response) = try await session.data(for: request)
        guard allowed, !Task.isCancelled else { throw Failure.permission }
        guard (response as? HTTPURLResponse)?.statusCode == 200, body.count <= 128000 else { throw Failure.unavailable }
        let result = try JSONDecoder().decode(IntelligencePresentation.self, from: body)
        guard result.isValid, result.version == 3 else { throw Failure.invalidResponse }
        return result
    }

    static func enrichOnImport(_ report: SalesReport) async -> SalesReport {
        guard allowed, !report.isDemo else { return report }
        var result = report
        var review = report.intelligenceReview ?? IntelligenceReviewBuilder.make(report)
        do {
            review.presentation = try await analyze(report)
            review.serverUnavailable = nil
        } catch {
            if allowed { review.serverUnavailable = true }
        }
        result.intelligenceReview = review
        return result
    }
}
