import SwiftUI
import UIKit
import UserNotifications

/// Local-only diagnostic. No raw device token or signing secrets leave the phone.
@MainActor
final class APNsDiagnostics: ObservableObject {
    static let shared = APNsDiagnostics()
    @Published private(set) var status = "Не проверено"
    @Published private(set) var detail = "Проверьте регистрацию после подписи IPA."
    @Published private(set) var permission = "Не проверено"
    @Published private(set) var running = false
    private var attempt = UUID()

    var bundleID: String { Bundle.main.bundleIdentifier ?? "Неизвестен" }

    func start() {
        guard !running else { return }
        let id = UUID()
        attempt = id
        running = true
        status = "Регистрация в APNs…"
        detail = "Ожидаем ответ iOS."
        Task {
            let center = UNUserNotificationCenter.current()
            let old = await center.notificationSettings()
            if old.authorizationStatus == .notDetermined {
                _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
            }
            let settings = await center.notificationSettings()
            switch settings.authorizationStatus {
            case .authorized: permission = "Разрешены"
            case .provisional: permission = "Предварительно разрешены"
            case .ephemeral: permission = "Временно разрешены"
            case .denied: permission = "Запрещены"
            default: permission = "Не определено"
            }
            UIApplication.shared.registerForRemoteNotifications()
            try? await Task.sleep(nanoseconds: 20_000_000_000)
            guard attempt == id, running else { return }
            running = false
            status = "Ответ пока не получен"
            detail = "Проверьте сеть и повторите тест. Это не доказывает отсутствие поддержки APNs."
        }
    }

    func registered(_ token: Data) {
        running = false
        status = "Device Token получен"
        detail = "iOS вернула токен (\(token.count) байт). Для тестовой отправки ещё нужны разрешённые серверные учётные данные APNs."
    }

    func failed(detail: String, code: Int) {
        running = false
        status = "Регистрация не удалась"
        self.detail = "Код \(code): \(detail)"
    }
}

struct APNsDiagnosticsView: View {
    @ObservedObject private var diagnostic = APNsDiagnostics.shared

    var body: some View {
        SettingsGroup {
            VStack(alignment: .leading, spacing: 8) {
                Text("Apple Push (APNs)").font(.headline)
                Text(diagnostic.status).font(.subheadline.weight(.semibold))
                Text(diagnostic.detail).font(.footnote).foregroundColor(Theme.muted)
                Text("Разрешение: " + diagnostic.permission).font(.footnote).foregroundColor(Theme.muted)
                Text("Bundle ID: " + diagnostic.bundleID).font(.caption.monospaced()).foregroundColor(Theme.muted).textSelection(.enabled)
                Text("Проверка локальная. Токен не отправляется на сервер; текущие уведомления продолжают работать.")
                    .font(.caption).foregroundColor(Theme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            Divider().overlay(Theme.line)
            Button { diagnostic.start() } label: {
                SettingsRow(icon: "bell.badge", color: Theme.a1, title: diagnostic.running ? "Проверка…" : "Проверить APNs", chevron: false)
            }
            .disabled(diagnostic.running)
        }
    }
}
