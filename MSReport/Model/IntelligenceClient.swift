import Foundation

/// A stateless service: no secret embedded in the app, no saved server configuration.
enum IntelligenceClient {
    static let privacyKey = "ms.intelligence.cloudPermission.v2"
    static var allowed: Bool { UserDefaults.standard.string(forKey: privacyKey) == "allowed" }
    private static let serviceURL = URL(string: "https://suopocomuouoqegimzwu.supabase.co/functions/v1/ms-intelligence-v3")!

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


/// MS AI is accessed only through our authenticated backend. Provider keys never enter the app.
enum MSAIClient {
    static let consentKey = "ms.ai.providerConsent.v1"
    private static let endpoint = URL(string: "https://suopocomuouoqegimzwu.supabase.co/functions/v1/ms-ai")!
    private static func reportConsentKey(_ owner: String) -> String {
        "ms.ai.reportConsent.v1." + owner.lowercased()
    }
    @MainActor static func reportAnalysisAllowed(owner: String?) -> Bool {
        guard let owner, let current = WorkspaceAccount.shared.userID,
              owner.caseInsensitiveCompare(current) == .orderedSame else { return false }
        return UserDefaults.standard.bool(forKey: reportConsentKey(owner))
    }
    @MainActor static func setReportAnalysisAllowed(_ allowed: Bool, owner: String?) {
        guard let owner, let current = WorkspaceAccount.shared.userID,
              owner.caseInsensitiveCompare(current) == .orderedSame else { return }
        UserDefaults.standard.set(allowed, forKey: reportConsentKey(owner))
    }
    @MainActor static func enrichReport(_ report: SalesReport, owner: String?, previous: SalesReport? = nil, force: Bool = false) async -> SalesReport {
        guard !report.isDemo, let owner, reportAnalysisAllowed(owner: owner), StudioAccess.shared.extended else { return report }
        var result = report
        var review = report.intelligenceReview ?? IntelligenceReviewBuilder.make(report)
        guard force || review.serverConclusion == nil || review.serverModel != "MS AI 1.0" else { return report }
        do {
            let question = "Проанализируй этот отчёт по данным загруженного файла. Дай руководителю короткое резюме: главный результат, самая существенная подтверждённая находка или риск, и 1–2 конкретных действия. Отделяй факт от гипотезы; при недостатке данных укажи, что нужно проверить."
            let conclusion = try await answer(question, report: report, previous: previous, history: [], reportOwner: owner)
            guard !Task.isCancelled, reportAnalysisAllowed(owner: owner) else { return report }
            review.serverConclusion = conclusion
            review.serverModel = "MS AI 1.0"
            review.aiReviewStatus = "ready"
        } catch {
            guard !Task.isCancelled, reportAnalysisAllowed(owner: owner) else { return report }
            review.aiReviewStatus = (error as? Failure) == .quota ? "quota" : "unavailable"
        }
        result.intelligenceReview = review
        return result
    }
    struct LayoutDraft: Codable {
        struct Piece: Codable {
            let kind: String
            let name: String
            let x: Double
            let z: Double
            let angle: Double
            let scale: Double
            let tint: Int
        }
        let name: String
        let width: Double
        let depth: Double
        let assumptions: String
        let pieces: [Piece]
        func valid(limit: Int) -> Bool {
            let allowed = Set(["table","chair","counter","shelf","plant","partition","zone","sofa","desk","cabinet","door","window"])
            return !name.isEmpty && (4...24).contains(width) && (4...24).contains(depth) &&
                !pieces.isEmpty && pieces.count <= limit && pieces.allSatisfy {
                    allowed.contains($0.kind) && ((-width/2+0.3)...(width/2-0.3)).contains($0.x) &&
                    ((-depth/2+0.3)...(depth/2-0.3)).contains($0.z) && (0...360).contains($0.angle) &&
                    (0.5...2).contains($0.scale) && (0...5).contains($0.tint)
                }
        }
    }
    private struct LayoutRequest: Encodable {
        let mode = "layout"
        let question: String
        let facts = ""
        let consent = true
        let limit: Int
    }
    private struct LayoutReply: Decodable {
        let mode: String?
        let version: Int?
        let layout: LayoutDraft?
        let error: String?
    }
    @MainActor static func generateLayout(_ description: String, limit: Int) async throws -> LayoutDraft {
        guard let owner = WorkspaceAccount.shared.userID, StudioAccess.shared.extended, limit > 0, reportAnalysisAllowed(owner: WorkspaceAccount.shared.userID) else { throw Failure.plan }
        let count = min(limit, 24)
        let token = try await WorkspaceAccount.shared.accessToken()
        guard WorkspaceAccount.shared.userID == owner, !Task.isCancelled else { throw Failure.invalid }
        var request = URLRequest(url: endpoint, timeoutInterval: 60)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(LayoutRequest(question: String(description.prefix(2000)), limit: count))
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForResource = 65
        config.httpShouldSetCookies = false
        let network = URLSession(configuration: config, delegate: NoRedirect(), delegateQueue: nil)
        defer { network.finishTasksAndInvalidate() }
        let (data, response) = try await network.data(for: request)
        guard !Task.isCancelled, WorkspaceAccount.shared.userID == owner else { throw Failure.invalid }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 429 { throw Failure.quota }
        let result = try? JSONDecoder().decode(LayoutReply.self, from: data)
        if result?.error == "plan" { throw Failure.plan }
        guard status == 200, result?.mode == "layout", result?.version == 1, let draft = result?.layout, draft.valid(limit: count) else { throw Failure.unavailable }
        return draft
    }
    struct Turn: Codable {
        let question: String
        let answer: String
    }
    private struct RequestBody: Encodable {
        let question: String
        let facts: String
        let history: [Turn]
        let consent: Bool
    }
    private struct Reply: Decodable {
        let answer: String?
        let mode: String?
        let version: Int?
        let error: String?
    }
    enum Failure: Error { case unavailable, quota, plan, invalid }
    private final class NoRedirect: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) { completionHandler(nil) }
    }
    static func facts(_ r: SalesReport, question: String, previous: SalesReport?, history: [Turn]) -> String {
        let quantityKnown = r.quantityDataComplete == true
        let q = (question + " " + history.suffix(2).map { $0.question }.joined(separator: " ")).lowercased()
        func rub(_ n: Double) -> String { Fmt.rub(n) }
        var rows = [
            "Период: \(r.periodTitle); календарных дней: \(r.dayCount).",
            "Выручка с учётом возвратов: \(rub(r.revenue)); возвраты в файле: \(rub(abs(r.refundTotal))).",
            "\(r.checksEstimated ? "Строки положительных продаж" : "Чеки положительных продаж"): \(r.checks); средняя сумма: \(rub(r.avgCheck)).",
            "Количество проданных единиц до вычета возвратов: " + (quantityKnown ? String(r.itemsSold) : "нет полных данных"),
            "Валовая прибыль: " + (r.grossProfit.map { rub($0) } ?? "неизвестна") + "; чистая прибыль неизвестна.",
            "Скидки: " + (r.discountDataComplete == true ? rub(r.discountTotal) : "нет полных данных")
        ]
        if let p = previous {
            rows.append("Предыдущий доступный отчёт: \(p.periodTitle), дней \(p.dayCount), выручка \(rub(p.revenue)), валовая прибыль " + (p.grossProfit.map { rub($0) } ?? "неизвестна") + ". Сопоставимость периодов не подтверждена.")
        }
        let byRevenue = r.items.sorted { $0.revenue > $1.revenue }
        let byUnits = quantityKnown ? r.items.sorted { $0.quantity > $1.quantity } : []
        let byLowRevenue = r.items.sorted { $0.revenue < $1.revenue }
        let byLowUnits = quantityKnown ? r.items.sorted { $0.quantity < $1.quantity } : []
        let named = r.items.filter { $0.name.count >= 2 && q.contains($0.name.lowercased()) }
        var seen = Set<String>()
        let candidates = Array(named.prefix(4)) + Array(byRevenue.prefix(5)) + Array(byUnits.prefix(5)) + Array(byLowRevenue.prefix(2)) + Array(byLowUnits.prefix(2))
        rows.append("Товарные показатели (положительные продажи до вычета возвратов, выборка лидеров/аутсайдеров, не весь ассортимент):")
        for item in candidates where seen.insert(item.name).inserted {
            rows.append(String(item.name.prefix(100)) + ": сумма " + rub(item.revenue) + "; количество " + (quantityKnown ? String(item.quantity) : "неизвестно"))
        }
        for (label, groups) in [("Категории", r.categories), ("Точки", r.stores), ("Регионы", r.regions ?? [])] {
            let top = groups.sorted { $0.revenue > $1.revenue }.prefix(3)
            if !top.isEmpty { rows.append(label + " (лидеры по положительным продажам): " + top.map { String($0.name.prefix(70)) + " " + rub($0.revenue) }.joined(separator: "; ")) }
        }
        if let peak = r.hourly.max(by: { $0.avgRevenue < $1.avgRevenue }) {
            rows.append("Пиковый час по средней выручке: \(peak.hour):00, \(rub(peak.avgRevenue)); число посетителей неизвестно.")
        }
        if let best = r.weekdays.max(by: { $0.avgRevenue < $1.avgRevenue }) {
            rows.append("Лучший день недели по средней выручке: \(best.name), \(rub(best.avgRevenue)).")
        }
        // Keep employee names, raw rows, organization details, and source files on device.
        if !(r.managers ?? []).isEmpty { rows.append("Есть данные по сотрудникам; персональные имена в облако не передаются.") }
        let review = r.intelligenceReview ?? IntelligenceReviewBuilder.make(r)
        let findings = review.findings.map { String(($0.title + ": " + $0.evidence).prefix(300)) }
        let limits = review.limitations.map { String($0.prefix(180)) }
        // Give key statistical signals and limitations priority over the sample of items.
        rows.insert(contentsOf: findings.prefix(5), at: min(6, rows.count))
        rows.insert(contentsOf: limits.prefix(5), at: min(6, rows.count))
        return String(rows.joined(separator: "\n").prefix(5500))
    }
    @MainActor static func answer(_ question: String, report: SalesReport?, previous: SalesReport?, history: [Turn], reportOwner: String? = nil, scenarioFacts: String? = nil) async throws -> String {
        let owner = WorkspaceAccount.shared.userID
        func consentAllowed() -> Bool {
            guard let owner = WorkspaceAccount.shared.userID,
                  reportAnalysisAllowed(owner: owner) else { return false }
            if let reportOwner { return reportAnalysisAllowed(owner: reportOwner) }
            return true
        }
        guard let owner, consentAllowed(), report?.isDemo != true, report != nil || scenarioFacts != nil else { throw Failure.invalid }
        if let reportOwner, reportOwner.caseInsensitiveCompare(owner) != .orderedSame { throw Failure.invalid }
        let token = try await WorkspaceAccount.shared.accessToken()
        guard WorkspaceAccount.shared.userID == owner, consentAllowed(), !Task.isCancelled else { throw Failure.invalid }
        let payload = RequestBody(question: String(question.prefix(1000)), facts: String(((scenarioFacts.map { $0 + "\n" } ?? "") + (report.map { facts($0, question: question, previous: previous, history: history) } ?? "")).prefix(5500)), history: Array(history.suffix(4)).map { Turn(question: String($0.question.prefix(400)), answer: String($0.answer.prefix(600))) }, consent: true)
        var r = URLRequest(url: endpoint, timeoutInterval: 40)
        r.httpMethod = "POST"
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
        r.httpBody = try JSONEncoder().encode(payload)
        guard (r.httpBody?.count ?? 0) <= 18000 else { throw Failure.invalid }
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForResource = 45
        config.httpShouldSetCookies = false
        let network = URLSession(configuration: config, delegate: NoRedirect(), delegateQueue: nil)
        defer { network.finishTasksAndInvalidate() }
        let (data, response) = try await network.data(for: r)
        guard !Task.isCancelled, WorkspaceAccount.shared.userID == owner, consentAllowed() else { throw Failure.invalid }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        let reply = try? JSONDecoder().decode(Reply.self, from: data)
        if status == 429 { throw Failure.quota }
        if reply?.error == "plan" { throw Failure.plan }
        guard status == 200, reply?.mode == "llm", reply?.version == 1, let text = reply?.answer, !text.isEmpty, text.count <= 1800 else { throw Failure.unavailable }
        return text
    }
}
