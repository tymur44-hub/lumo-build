import Foundation
import Security

enum IntelligenceClient {
    static let endpointKey = "ms.intelligence.endpoint"
    static let autoReviewKey = "ms.intelligence.autoReview"
    static let liteEndpoint = "https://hkpggfhqxxqegdhrwiue.supabase.co/functions/v1/ms-intelligence"
    static func isLite(_ raw: String) -> Bool { endpoint(raw)?.absoluteString == liteEndpoint }
    private static let service = "MSReport.Intelligence"
    struct Turn: Codable {
        let role: String
        let content: String
    }
    private struct Payload: Encodable {
        let question: String
        let facts: String
        let history: [Turn]
    }
    struct Answer: Decodable {
        let answer: String
        let model: String
    }
    enum Failure: LocalizedError {
        case configuration, authentication, unavailable, invalidResponse
        var errorDescription: String? {
            switch self {
            case .configuration: return "Проверьте HTTPS-адрес сервера и ключ доступа."
            case .authentication: return "Сервер отклонил ключ доступа."
            case .unavailable: return "Собственная модель сейчас недоступна."
            case .invalidResponse: return "Не удалось получить ответ от модели."
            }
        }
    }
    static func endpoint(_ raw: String) -> URL? {
        guard var c = URLComponents(string: raw.trimmingCharacters(in: .whitespacesAndNewlines)),
              c.scheme?.lowercased() == "https", c.host != nil, c.user == nil, c.password == nil,
              c.query == nil, c.fragment == nil
        else { return nil }
        if c.host?.lowercased() == "hkpggfhqxxqegdhrwiue.supabase.co", c.path == "/functions/v1/ms-intelligence", c.port == nil { return c.url }
        guard c.path.isEmpty || c.path == "/" || c.path == "/v1/ask" else { return nil }
        c.path = "/v1/ask"
        return c.url
    }
    private static var keyQuery: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service, kSecAttrAccount as String: "gateway"]
    }
    static func token() -> String? {
        var query = keyQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
    static func saveToken(_ token: String) -> Bool {
        let data = Data(token.utf8)
        let query = keyQuery
        let update = SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if update == errSecSuccess { return true }
        guard update == errSecItemNotFound else { return false }
        var insert = query
        insert[kSecValueData as String] = data
        insert[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        return SecItemAdd(insert as CFDictionary, nil) == errSecSuccess
    }
    static func clearToken() { SecItemDelete(keyQuery as CFDictionary) }

    private final class NoRedirect: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask,
                        willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest,
                        completionHandler: @escaping (URLRequest?) -> Void) {
            completionHandler(nil)
        }
    }
    static func ask(endpoint raw: String, question: String, facts: String, history: [Turn], timeout: TimeInterval = 110) async throws -> Answer {
        guard let url = endpoint(raw), let token = token(), token.count >= 32 else { throw Failure.configuration }
        var request = URLRequest(url: url, timeoutInterval: timeout)
        request.httpMethod = "POST"
        request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(Payload(question: String(question.prefix(2000)), facts: isLite(raw) ? facts : String(facts.prefix(10000)),
            history: (isLite(raw) ? [] : Array(history.suffix(4))).map { Turn(role: $0.role, content: String($0.content.prefix(1000))) }))
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = timeout
        config.timeoutIntervalForResource = timeout + 2
        config.httpShouldSetCookies = false
        let session = URLSession(configuration: config, delegate: NoRedirect(), delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        let (data, response) = try await session.data(for: request)
        guard let status = (response as? HTTPURLResponse)?.statusCode else { throw Failure.invalidResponse }
        if status == 401 || status == 403 { throw Failure.authentication }
        guard status == 200 else { throw Failure.unavailable }
        guard data.count < 64000 else { throw Failure.invalidResponse }
        let result = try JSONDecoder().decode(Answer.self, from: data)
        guard !result.answer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw Failure.invalidResponse }
        return result
    }
}


extension IntelligenceClient {
    /// Local review is always available. Only send aggregates on explicit opt-in.
    static func enrichOnImport(_ report: SalesReport) async -> SalesReport {
        guard !report.isDemo,
              UserDefaults.standard.bool(forKey: autoReviewKey),
              let address = UserDefaults.standard.string(forKey: endpointKey),
              !address.isEmpty else { return report }
        var result = report
        var review = report.intelligenceReview ?? IntelligenceReviewBuilder.make(report)
        let revenue = "Выручка за \(report.periodTitle): \(Fmt.rub(report.revenue))."
        let profit = report.grossProfit.map { "Валовая прибыль: \(Fmt.rub($0)). Чистая прибыль неизвестна." } ?? "Валовая прибыль не рассчитана: недостаточно данных."
        let products = review.findings.first { $0.title == "Зависимость от ассортимента" }?.evidence ?? "Нет достаточных сведений для анализа концентрации ассортимента."
        let lite = isLite(address)
        let facts: String
        if lite {
            let input = ["revenue": revenue, "profit": profit, "products": products,
                         "insights": review.facts].mapValues { String($0.prefix(4000)) }
            guard let data = try? JSONEncoder().encode(input),
                  let encoded = String(data: data, encoding: .utf8) else { return report }
            facts = encoded
        } else {
            facts = revenue + "\n" + profit + "\n" + review.facts
        }
        do {
            let response = try await ask(endpoint: address,
                question: "Общий отчёт: сформулируй главные выводы, риски и конкретные действия по представленным фактам. Не выдумывай данные.",
                facts: facts, history: [], timeout: 15)
            // Do not save an answer if the user disabled or changed the connection.
            guard UserDefaults.standard.bool(forKey: autoReviewKey),
                  UserDefaults.standard.string(forKey: endpointKey) == address else { return report }
            review.serverConclusion = String(response.answer.prefix(6000))
            review.serverModel = response.model
        } catch {
            review.serverUnavailable = true
        }
        result.intelligenceReview = review
        return result
    }
}
