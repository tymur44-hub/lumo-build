import SwiftUI
import CryptoKit
import LocalAuthentication
import Security

/// Each signed-in workspace has a separate local lock. No PIN is written to UserDefaults.
enum MSAppPIN {
    private static let service = "ru.mscompany.salesreport.local-pin.v1"

    struct Record: Codable {
        let salt: String
        let hash: String
        var biometrics: Bool
    }

    private static func digest(_ pin: String, salt: String) -> String {
        SHA256.hash(data: Data((salt + ":" + pin).utf8)).map { String(format: "%02x", $0) }.joined()
    }

    static func record(for account: String) -> Record? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var value: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &value) == errSecSuccess,
              let data = value as? Data else { return nil }
        return try? JSONDecoder().decode(Record.self, from: data)
    }

    @discardableResult
    private static func write(_ value: Record, for account: String) -> Bool {
        guard let data = try? JSONEncoder().encode(value) else { return false }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        if SecItemCopyMatching(query.merging([kSecReturnAttributes as String: true]) { _, new in new } as CFDictionary, nil) == errSecSuccess {
            return SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary) == errSecSuccess
        }
        var insert = query
        insert[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        insert[kSecValueData as String] = data
        return SecItemAdd(insert as CFDictionary, nil) == errSecSuccess
    }

    static func create(_ pin: String, for account: String) -> Bool {
        guard pin.count == 6, pin.allSatisfy(\.isNumber), record(for: account) == nil else { return false }
        let salt = UUID().uuidString + UUID().uuidString
        return write(Record(salt: salt, hash: digest(pin, salt: salt), biometrics: false), for: account)
    }

    static func verify(_ pin: String, for account: String) -> Bool {
        guard let saved = record(for: account), pin.count == 6 else { return false }
        return saved.hash == digest(pin, salt: saved.salt)
    }

    static func clear(for account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }

    static func enableBiometrics(for account: String) -> Bool {
        guard var saved = record(for: account) else { return false }
        saved.biometrics = true
        return write(saved, for: account)
    }
}

/// Required passcode enrollment and subsequent Face ID / passcode unlock.
struct MSAppLockView: View {
    let accountID: String
    let onUnlock: () -> Void
    @State private var entered = ""
    @State private var initial = ""
    @State private var stage = 0 // 0 unlock, 1 create, 2 confirm, 3 offer Face ID
    @State private var message = ""
    @State private var attempts = 0
    @State private var lockedUntil: Date?
    @State private var checkingFace = false

    private var title: String {
        switch stage {
        case 1: return "Создайте код-пароль"
        case 2: return "Повторите код-пароль"
        case 3: return "Защитить с Face ID?"
        default: return "Разблокировать M.S"
        }
    }

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            Image(systemName: stage == 3 ? "faceid" : "lock.shield")
                .font(.system(size: 50, weight: .light))
                .foregroundStyle(Theme.gold)
                .frame(width: 100, height: 100)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 28))
            Text("M.S • SECURITY").font(.caption.bold()).tracking(2.4).foregroundStyle(Theme.gold)
            Text(title).font(.system(.title2, design: .rounded).bold())
            Text(stage == 1 ? "Код из шести цифр потребуется при каждом новом входе." :
                 stage == 2 ? "Введите тот же код ещё раз." :
                 stage == 3 ? "Биометрия ускорит вход. Код-пароль всегда останется доступен." :
                 "Введите ваш код-пароль или используйте Face ID.")
                .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)

            if stage != 3 {
                HStack(spacing: 15) {
                    ForEach(0..<6, id: \.self) { i in
                        Circle().fill(i < entered.count ? Theme.gold : .clear)
                            .frame(width: 12, height: 12)
                            .overlay(Circle().strokeBorder(Theme.gold.opacity(0.9), lineWidth: 1.5))
                    }
                }.padding(.vertical, 12)
                if !message.isEmpty { Text(message).font(.caption).foregroundStyle(Theme.gold).multilineTextAlignment(.center) }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: 3), spacing: 17) {
                    ForEach(["1","2","3","4","5","6","7","8","9","face","0","delete"], id: \.self) { key in
                        Button {
                            if key == "delete" {
                                if !entered.isEmpty { entered.removeLast() }
                            } else if key == "face" {
                                authenticateFaceID()
                            } else {
                                addDigit(key)
                            }
                        } label: {
                            Group {
                                if key == "face" { Image(systemName: "faceid") }
                                else if key == "delete" { Image(systemName: "delete.left") }
                                else { Text(key) }
                            }
                            .font(.title2.weight(.medium))
                            .foregroundStyle(key == "face" ? Theme.gold : .white)
                            .frame(maxWidth: .infinity).frame(height: 60)
                            .background(key == "face" || key == "delete" ? Theme.background : Theme.card, in: Circle())
                        }
                        .buttonStyle(PressableStyle())
                        .disabled(key == "face" && (stage != 0 || MSAppPIN.record(for: accountID)?.biometrics != true))
                    }
                }
                if stage == 0 {
                    Button("Забыли код? Войти в аккаунт заново") {
                        MSAppPIN.clear(for: accountID)
                        WorkspaceAccount.shared.signOut()
                    }
                    .font(.caption)
                    .foregroundStyle(Theme.gold)
                }
            } else {
                Button("Включить Face ID") { enrollFaceID() }.buttonStyle(GoldButtonStyle())
                Button("Продолжить только с кодом") { onUnlock() }.buttonStyle(GhostButtonStyle())
                if !message.isEmpty { Text(message).font(.caption).foregroundStyle(Theme.gold) }
            }
            Spacer()
        }
        .padding(26).frame(maxWidth: 440).frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background)
        .onAppear {
            stage = MSAppPIN.record(for: accountID) == nil ? 1 : 0
            if stage == 0, MSAppPIN.record(for: accountID)?.biometrics == true { authenticateFaceID() }
        }
        .accessibilityElement(children: .contain)
    }

    private func addDigit(_ digit: String) {
        guard entered.count < 6, lockedUntil.map({ Date() >= $0 }) ?? true else {
            message = "Слишком много попыток. Попробуйте позже."
            return
        }
        entered += digit
        guard entered.count == 6 else { return }
        let pin = entered
        entered = ""
        switch stage {
        case 1:
            initial = pin
            stage = 2
            message = ""
        case 2:
            guard pin == initial else { initial = ""; stage = 1; message = "Коды не совпали. Создайте код заново."; return }
            if MSAppPIN.create(pin, for: accountID) {
                stage = 3
                message = ""
            } else {
                stage = 1
                message = "Не удалось безопасно сохранить код. Повторите попытку."
            }
        default:
            if MSAppPIN.verify(pin, for: accountID) {
                attempts = 0
                onUnlock()
            } else {
                attempts += 1
                if attempts >= 5 {
                    lockedUntil = Date().addingTimeInterval(60)
                    attempts = 0
                    message = "Пять неверных попыток. Повторите через минуту."
                } else {
                    message = "Неверный код-пароль."
                }
            }
        }
    }

    private func enrollFaceID() {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            message = "Face ID недоступен. Используйте код-пароль."
            return
        }
        context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "Включить Face ID для M.S Report") { success, _ in
            Task { @MainActor in
                if success && MSAppPIN.enableBiometrics(for: accountID) { onUnlock() }
                else { message = "Не удалось включить Face ID. Можно продолжить с кодом." }
            }
        }
    }

    private func authenticateFaceID() {
        guard stage == 0, !checkingFace, MSAppPIN.record(for: accountID)?.biometrics == true else { return }
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else { return }
        checkingFace = true
        context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: "Разблокировать M.S Report") { success, _ in
            Task { @MainActor in
                checkingFace = false
                if success { onUnlock() }
            }
        }
    }
}
