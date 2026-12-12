import Foundation
import Security

struct ShareRecipient: Codable, Identifiable {
    let id: String
    let name: String
    let avatar: String?
    let saved: Bool
    let encrypted: Bool
    let key: Data?
    var peer: String? = nil
}

struct ShareDirectory: Codable {
    let owner: String
    let account: String
    let avatar: String?
    let token: String
    let expires: Double
    let endpoint: String
    let apiKey: String
    let bucket: String
    let chats: [ShareRecipient]

    // Resolve the prefix after signing, including installations with a different team ID.
    private static let group: String? = {
        let query: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "lumo.share.prefix", kSecReturnAttributes as String: true]
        var result: CFTypeRef?
        if SecItemCopyMatching(query as CFDictionary, &result) == errSecItemNotFound {
            var add = query
            add[kSecValueData as String] = Data([1])
            add[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            SecItemAdd(add as CFDictionary, &result)
        }
        guard let attrs = result as? [String: Any], let access = attrs[kSecAttrAccessGroup as String] as? String,
              let prefix = access.split(separator: ".").first else { return nil }
        return String(prefix) + ".ru.volshebnymir.lumo.share-access"
    }()

    private static var query: [String: Any]? {
        guard let group else { return nil }
        return [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "lumo.share.directory",
                kSecAttrAccessGroup as String: group, kSecAttrAccount as String: "current"]
    }

    static func clear() {
        if let query { SecItemDelete(query as CFDictionary) }
    }

    func save() {
        guard var query = Self.query, let data = try? JSONEncoder().encode(self) else { return }
        let values: [String: Any] = [kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
        let status = SecItemUpdate(query as CFDictionary, values as CFDictionary)
        if status == errSecItemNotFound {
            query.merge(values) { _, value in value }
            SecItemAdd(query as CFDictionary, nil)
        }
    }

    static func load() -> ShareDirectory? {
        guard var query else { return nil }
        query[kSecReturnData as String] = true
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return try? JSONDecoder().decode(Self.self, from: data)
    }
}
