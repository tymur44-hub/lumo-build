import Foundation
import Security
import Observation

enum StudioPlan: String, CaseIterable, Identifiable {
    case start = "Start", business = "Business", pro = "Pro"
    var id: String { rawValue }
    var productID: String { "msreport." + rawValue.lowercased() + ".monthly" }
    var price: Int { switch self { case .start: return 1500; case .business: return 2500; case .pro: return 3500 } }
    var features: [String] {
        switch self {
        case .start: return ["Загрузка таблиц и история отчётов", "Детальная аналитика и PDF", "3D-редактор до 15 объектов"]
        case .business: return ["Всё из Start", "Голосовой и облачный Intelligence", "Симулятор бизнеса", "3D-редактор до 80 объектов"]
        case .pro: return ["Всё из Business", "3D-редактор до 200 объектов"]
        }
    }
}

/// Installation identity is a random bearer credential, never a wallet secret.
/// No locally selected plan is treated as paid. Entitlements arrive from the HTTPS service.
@Observable
final class StudioAccess {
    static let shared = StudioAccess()
    static let endpoint = URL(string: "https://hkpggfhqxxqegdhrwiue.supabase.co/functions/v1/ms-billing")!
    private static let service = "MSReport.Billing.v1"
    private(set) var plan: StudioPlan?
    private(set) var remaining = 14
    private(set) var ready = false
    private(set) var checkoutAvailable = false
    private(set) var appleAvailable = false
    private(set) var expiresAt: Date?
    private(set) var error: String?
    private(set) var paidOrder: String?
    private var trialUntil: Date?
    private var serverAt: Date?
    private var receivedUptime: TimeInterval = 0
    private var token: String?
    private var refreshing = false
    private var accountGeneration = UUID()
    var canImport: Bool { ready && (plan != nil || remaining > 0) }
    var extended: Bool { ready && (plan == .business || plan == .pro) }
    var modelLimit: Int { guard canImport else { return 0 }; switch plan { case .start: return 15; case .business: return 80; case .pro: return 200; case nil: return 6 } }
    var title: String { plan?.rawValue ?? (ready ? (remaining > 0 ? "Пробный" : "Период завершён") : "Проверка доступа") }

    private final class NoRedirect: NSObject, URLSessionTaskDelegate {
        func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) { completionHandler(nil) }
    }
    struct CheckoutForm: Decodable {
        let receiver: String
        let label: String
        let sum: String
    }
    private struct Reply: Decodable {
        let plan: String?
        let trialUntil: Double
        let expiresAt: Double?
        let serverTime: Double
        let checkoutAvailable: Bool
        let appleAvailable: Bool?
        let paidOrder: String?
        let checkoutURL: String?
        let order: String?
        let checkoutForm: CheckoutForm?
    }

    private func credential() -> String? {
        if let token { return token }
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: Self.service, kSecAttrAccount as String: "device", kSecReturnData as String: true]
        var raw: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &raw)
        if status == errSecSuccess, let d = raw as? Data, let key = String(data: d, encoding: .utf8), key.count == 64 {
            token = key; return key
        }
        guard status == errSecItemNotFound else { return nil }
        var bytes = [UInt8](repeating: 0, count: 32)
        guard SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) == errSecSuccess else { return nil }
        let key = bytes.map { String(format: "%02x", $0) }.joined()
        let add: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: Self.service, kSecAttrAccount as String: "device", kSecValueData as String: Data(key.utf8), kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly]
        guard SecItemAdd(add as CFDictionary, nil) == errSecSuccess else { return nil }
        token = key
        return key
    }

    func legacyCredential() -> String? { credential() }
    func clearAccount() {
        accountGeneration = UUID()
        refreshing = false
        plan = nil; ready = false; checkoutAvailable = false; appleAvailable = false
        expiresAt = nil; paidOrder = nil; trialUntil = nil; serverAt = nil; remaining = 14; error = nil
    }
    @MainActor private func request(_ body: [String: String]) async throws -> Reply {
        let key = try await WorkspaceAccount.shared.accessToken()
        var r = URLRequest(url: Self.endpoint, timeoutInterval: 12)
        r.httpMethod = "POST"
        r.setValue("Bearer " + key, forHTTPHeaderField: "Authorization")
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = try JSONEncoder().encode(body)
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForResource = 15
        let session = URLSession(configuration: cfg, delegate: NoRedirect(), delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        let (data, response) = try await session.data(for: r)
        guard (response as? HTTPURLResponse)?.statusCode == 200, data.count < 32000 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(Reply.self, from: data)
    }

    private func accept(_ result: Reply) {
        serverAt = Date(timeIntervalSince1970: result.serverTime)
        receivedUptime = ProcessInfo.processInfo.systemUptime
        trialUntil = Date(timeIntervalSince1970: result.trialUntil)
        expiresAt = result.expiresAt.map { Date(timeIntervalSince1970: $0) }
        plan = result.plan.flatMap(StudioPlan.init(rawValue:))
        paidOrder = result.paidOrder
        checkoutAvailable = result.checkoutAvailable
        appleAvailable = result.appleAvailable ?? false
        ready = true
        error = nil
        tick()
    }

    func tick() {
        guard let serverAt, let trialUntil else { return }
        let elapsed = max(0, ProcessInfo.processInfo.systemUptime - receivedUptime)
        let now = serverAt.addingTimeInterval(elapsed)
        remaining = max(0, min(14, Int(ceil(trialUntil.timeIntervalSince(now)/86400))))
        if let expiresAt, expiresAt <= now { plan = nil }
        // An online status lease bounds stale paid access; read-only history remains available.
        if elapsed > 900 { ready = false }
    }

    @MainActor func refresh() async {
        guard !refreshing else { return }
        refreshing = true
        let generation = accountGeneration
        defer { if generation == accountGeneration { refreshing = false } }
        do {
            let reply = try await request(["action":"status"])
            if generation == accountGeneration { accept(reply) }
        } catch {
            if generation == accountGeneration {
                tick(); self.error = "Не удалось проверить доступ. Подключитесь к интернету и повторите."; checkoutAvailable = false; appleAvailable = false
            }
        }
    }

    @MainActor func syncApple(_ transactionID: UInt64) async throws {
        let generation = accountGeneration
        let reply = try await request(["action":"apple_sync", "transactionID":String(transactionID)])
        guard generation == accountGeneration else { throw URLError(.userAuthenticationRequired) }
        accept(reply)
    }

    @MainActor func checkout(_ desired: StudioPlan) async throws -> (CheckoutForm, String) {
        let generation = accountGeneration
        let reply = try await request(["action":"checkout", "plan":desired.rawValue])
        guard generation == accountGeneration else { throw URLError(.userAuthenticationRequired) }
        accept(reply)
        guard let form = reply.checkoutForm, let order = reply.order,
              UUID(uuidString: order) != nil, form.label == "ms_" + order,
              form.receiver.range(of: "^[0-9]{11,20}$", options: .regularExpression) != nil,
              form.sum == "\(desired.price).00" else { throw URLError(.badServerResponse) }
        return (form, order)
    }
}
