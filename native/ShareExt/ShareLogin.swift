import Foundation
import Security
import CryptoKit

private struct LoginError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

struct ShareLogin: Codable {
    let access_token: String
    let refresh_token: String
    let expires_at: Double
    struct User: Codable { let id: String; let email: String? }
    let user: User

    private static let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "ru.volshebnymir.lumo.share.local",
        kSecAttrAccount as String: "extension-session"
    ]

    static func stored() -> ShareLogin? {
        var request = query
        request[kSecReturnData as String] = true
        var item: CFTypeRef?
        guard SecItemCopyMatching(request as CFDictionary, &item) == errSecSuccess, let data = item as? Data else { return nil }
        return try? JSONDecoder().decode(Self.self, from: data)
    }

    static func forget() { SecItemDelete(query as CFDictionary) }

    func logout() async {
        Self.forget()
        _ = try? await Self.call("/auth/v1/logout?scope=local", token: access_token, body: [:])
    }

    private static func call(_ path: String, token: String? = nil, body: [String:String]? = nil) async throws -> Data {
        guard let url = URL(string: LumoService.supabaseURL + path) else { throw URLError(.badURL) }
        var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 25)
        req.setValue(LumoService.anonKey, forHTTPHeaderField: "apikey")
        if let token { req.setValue("Bearer " + token, forHTTPHeaderField: "Authorization") }
        if let body {
            req.httpMethod = "POST"
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONEncoder().encode(body)
        }
        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        guard (200..<300).contains(http.statusCode) else {
            if path.hasPrefix("/auth/v1/token"), [400,401,403].contains(http.statusCode) {
                if path.contains("refresh_token") { forget() }
                throw LoginError(message: "Проверьте юзернейм и пароль Lumo и войдите снова.")
            }
            throw LoginError(message: "Сервер Lumo вернул ошибку \(http.statusCode). Попробуйте ещё раз.")
        }
        return data
    }

    static func authenticate(username: String, password: String) async throws -> ShareLogin {
        let data: Data
        if password.isEmpty {
            guard let cached = stored() else { throw URLError(.userAuthenticationRequired) }
            if cached.expires_at > Date().timeIntervalSince1970 + 90 { return cached }
            data = try await call("/auth/v1/token?grant_type=refresh_token", body: ["refresh_token": cached.refresh_token])
        } else {
            let name = username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased().replacingOccurrences(of: "@", with: "")
            data = try await call("/auth/v1/token?grant_type=password", body: ["email": name + LumoService.emailDomain, "password": password])
        }
        let session = try JSONDecoder().decode(Self.self, from: data)
        let values: [String: Any] = [kSecValueData as String: try JSONEncoder().encode(session),
                                    kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
        let status = SecItemUpdate(query as CFDictionary, values as CFDictionary)
        if status == errSecItemNotFound {
            SecItemAdd(query.merging(values) { _, value in value } as CFDictionary, nil)
        }
        return session
    }

    private typealias Row = [String:Any]
    private func rows(_ path: String, rpc: Bool = false) async throws -> [Row] {
        let data = try await Self.call("/rest/v1/" + path, token: access_token, body: rpc ? [:] : nil)
        guard let rows = try JSONSerialization.jsonObject(with: data) as? [Row] else { throw URLError(.cannotParseResponse) }
        return rows
    }

    func directory() async throws -> ShareDirectory {
        let ban = try await Self.call("/rest/v1/rpc/lm_my_ban", token: access_token, body: [:])
        if let state = try JSONSerialization.jsonObject(with: ban, options: .fragmentsAllowed) as? Row, state["banned"] as? Bool == true {
            throw LoginError(message: "Отправка для этого аккаунта ограничена.")
        }
        var targets = [ShareRecipient]()
        for row in try await rows("rpc/lm_chats_v2", rpc: true) {
            guard let id = row["chat_id"] as? String, let type = row["type"] as? String else { continue }
            if type == "channel" && !["owner","admin"].contains(row["role"] as? String ?? "") { continue }
            let direct = type == "private"
            let peer = row["peer_id"] as? String
            let saved = direct && peer == user.id
            let name = row[direct ? "peer_name" : "title"] as? String ?? row["peer_username"] as? String ?? "Чат"
            let avatar = row[direct ? "peer_avatar" : "avatar_url"] as? String
            let chat = ShareRecipient(id: id, name: saved ? "Избранное" : name, avatar: saved ? nil : avatar,
                                      saved: saved, encrypted: direct && row["peer_bot"] as? Bool != true, key: nil, peer: peer)
            if saved { targets.insert(chat, at: 0) } else { targets.append(chat) }
        }
        if targets.first?.saved != true {
            targets.insert(ShareRecipient(id: "saved", name: "Избранное", avatar: nil, saved: true, encrypted: true, key: nil, peer: user.id), at: 0)
        }
        let name = user.email?.components(separatedBy: "@").first ?? "Lumo"
        return ShareDirectory(owner: user.id, account: name, avatar: nil, token: access_token, expires: expires_at,
                              endpoint: LumoService.supabaseURL, apiKey: LumoService.anonKey, bucket: LumoService.bucket, chats: targets)
    }

    // Same automatic backup and per-chat derivation as the main target. Never replace missing keys.
    func key(chat: String, peer: String?) async throws -> SymmetricKey {
        let missing = LoginError(message: "Ключ чата недоступен. Откройте Lumo и проверьте резервную копию шифрования.")
        guard let peer, UUID(uuidString: peer) != nil else { throw missing }
        let backup = try await rows("lm_key_backup?select=iters,blob&user_id=eq." + user.id).first
        let wrap = try await Self.call("/rest/v1/rpc/lm_wrap_key", token: access_token, body: [:])
        guard backup?["iters"] as? Int == 0, let blob = backup?["blob"] as? String, let encrypted = Data(base64Encoded: blob),
              let secret = Data(base64Encoded: try JSONDecoder().decode(String.self, from: wrap)) else { throw missing }
        let plain = try AES.GCM.open(AES.GCM.SealedBox(combined: encrypted), using: SymmetricKey(data: secret))
        guard plain.count == 97 else { throw missing }
        let privateKey = try P256.KeyAgreement.PrivateKey(rawRepresentation: plain.prefix(32))
        let keys = try await rows("lm_keys?select=user_id,pub&user_id=in.(" + user.id + "," + peer + ")")
        guard keys.first(where: { $0["user_id"] as? String == user.id })?["pub"] as? String == privateKey.publicKey.x963Representation.base64EncodedString(),
              let encoded = keys.first(where: { $0["user_id"] as? String == peer })?["pub"] as? String,
              let data = Data(base64Encoded: encoded) else { throw missing }
        let shared = try privateKey.sharedSecretFromKeyAgreement(with: P256.KeyAgreement.PublicKey(x963Representation: data))
        return shared.hkdfDerivedSymmetricKey(using: SHA256.self, salt: Data(chat.lowercased().utf8),
                                              sharedInfo: Data("lumo-e2e-v1".utf8), outputByteCount: 32)
    }
}
