import Combine
import CryptoKit
import Foundation
import Security

final class CertificatePinningDelegate: NSObject, URLSessionDelegate {
    private let expectedFingerprint: String
    init(expectedFingerprint: String) {
        self.expectedFingerprint = expectedFingerprint.replacingOccurrences(of: ":", with: "").lowercased()
    }

    func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge,
                    completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              let trust = challenge.protectionSpace.serverTrust,
              let certificate = SecTrustGetCertificateAtIndex(trust, 0) else {
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }
        let certificateData = SecCertificateCopyData(certificate) as Data
        let actual = SHA256.hash(data: certificateData).map { String(format: "%02x", $0) }.joined()
        guard actual == expectedFingerprint else {
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }
        SecTrustSetAnchorCertificates(trust, [certificate] as CFArray)
        SecTrustSetAnchorCertificatesOnly(trust, true)
        var trustError: CFError?
        guard SecTrustEvaluateWithError(trust, &trustError) else {
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }
        completionHandler(.useCredential, URLCredential(trust: trust))
    }
}

@MainActor
final class BridgeClient: ObservableObject {
    @Published private(set) var connected = false
    @Published private(set) var status = "iPhone не подключён."
    var onCallCommand: ((IncomingCallCommand) -> Void)?
    private var session: URLSession?
    private var webSocket: URLSessionWebSocketTask?
    private var receiveTask: Task<Void, Never>?
    private var payload: PairingPayload?

    func connect(payload: PairingPayload, contacts: [CompanionContact]) async throws {
        disconnect()
        self.payload = payload
        let delegate = CertificatePinningDelegate(expectedFingerprint: payload.fingerprint)
        let session = URLSession(configuration: .ephemeral, delegate: delegate, delegateQueue: nil)
        self.session = session
        try await syncContacts(contacts, using: session, payload: payload)

        guard var components = URLComponents(url: payload.baseURL.appendingPathComponent("api/commands"), resolvingAgainstBaseURL: false) else {
            throw NSError(domain: "FaceTimeCompanion", code: 20, userInfo: [NSLocalizedDescriptionKey: "Некорректный адрес Windows-компьютера."])
        }
        components.scheme = "wss"
        components.queryItems = [URLQueryItem(name: "token", value: payload.token)]
        guard let socketURL = components.url else {
            throw NSError(domain: "FaceTimeCompanion", code: 21, userInfo: [NSLocalizedDescriptionKey: "Не удалось создать защищённое соединение."])
        }
        let socket = session.webSocketTask(with: socketURL)
        webSocket = socket
        socket.resume()
        connected = true
        status = "Подключено к Windows. Оставьте Companion открытым для приёма команд."
        receiveTask = Task { await receiveCommands() }
    }

    func syncContacts(_ contacts: [CompanionContact]) async throws {
        guard let session, let payload else {
            throw NSError(domain: "FaceTimeCompanion", code: 22, userInfo: [NSLocalizedDescriptionKey: "Сначала подключите Windows по QR-коду."])
        }
        try await syncContacts(contacts, using: session, payload: payload)
    }

    private func syncContacts(_ contacts: [CompanionContact], using session: URLSession, payload: PairingPayload) async throws {
        var request = URLRequest(url: payload.baseURL.appendingPathComponent("api/contacts"))
        request.httpMethod = "POST"
        request.setValue("Bearer \(payload.token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(contacts)
        let (_, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw NSError(domain: "FaceTimeCompanion", code: 23, userInfo: [NSLocalizedDescriptionKey: "Windows не приняла список контактов. Проверьте, что оба устройства в одной сети Wi-Fi."])
        }
    }

    private func receiveCommands() async {
        guard let webSocket else { return }
        do {
            while !Task.isCancelled {
                let message = try await webSocket.receive()
                let data: Data
                switch message {
                case .string(let text): data = Data(text.utf8)
                case .data(let bytes): data = bytes
                @unknown default: continue
                }
                guard let command = try? JSONDecoder().decode(IncomingCallCommand.self, from: data), command.type == "call" else { continue }
                onCallCommand?(command)
            }
        } catch {
            connected = false
            status = "Соединение прервано. Откройте Companion и подключитесь снова."
        }
    }

    func disconnect() {
        receiveTask?.cancel()
        receiveTask = nil
        webSocket?.cancel(with: .goingAway, reason: nil)
        webSocket = nil
        session?.invalidateAndCancel()
        session = nil
        payload = nil
        connected = false
        status = "iPhone не подключён."
    }
}