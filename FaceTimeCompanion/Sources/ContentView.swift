import SwiftUI

struct ContentView: View {
    @StateObject private var contacts = ContactsService()
    @StateObject private var bridge = BridgeClient()
    @State private var scannerPresented = false
    @State private var statusMessage = "Сначала подключите Windows-компьютер."
    @State private var alertMessage: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    Label(bridge.connected ? "Windows подключён" : "Windows не подключён",
                          systemImage: bridge.connected ? "checkmark.circle.fill" : "laptopcomputer")
                        .font(.headline)
                    Text(bridge.status).font(.footnote).foregroundStyle(.secondary)
                    HStack {
                        Button("Сканировать QR") { scannerPresented = true }.buttonStyle(.borderedProminent)
                        Button("Загрузить контакты") { Task { await loadAndSyncContacts() } }
                            .buttonStyle(.bordered).disabled(!bridge.connected)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))

                HStack {
                    Text("Контакты iPhone").font(.title3.bold())
                    Spacer()
                    Text("\(contacts.contacts.count)").foregroundStyle(.secondary)
                }

                if contacts.contacts.isEmpty {
                    ContentUnavailableView("Контакты пока не загружены", systemImage: "person.crop.circle",
                                           description: Text("Разрешите доступ к контактам, затем подключите приложение к Windows."))
                } else {
                    List(contacts.contacts) { contact in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(contact.name).font(.headline)
                            if let address = contact.phones.first ?? contact.emails.first {
                                Text(address).font(.caption).foregroundStyle(.secondary)
                                HStack {
                                    Button("Аудио") { _ = FaceTimeLauncher.open(address: address, kind: "audio") }
                                    Button("Видео") { _ = FaceTimeLauncher.open(address: address, kind: "video") }
                                }.buttonStyle(.bordered)
                            }
                        }.padding(.vertical, 4)
                    }.listStyle(.plain)
                }

                Text(statusMessage).font(.footnote).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding()
            .navigationTitle("FaceTime Companion")
            .sheet(isPresented: $scannerPresented) {
                QRScannerView { rawValue in
                    scannerPresented = false
                    guard let data = rawValue.data(using: .utf8),
                          let payload = try? JSONDecoder().decode(PairingPayload.self, from: data) else {
                        alertMessage = "QR-код не распознан. Откройте в Windows раздел «Подключить iPhone»."
                        return
                    }
                    Task {
                        do {
                            if contacts.contacts.isEmpty { try await contacts.loadContacts() }
                            try await bridge.connect(payload: payload, contacts: contacts.contacts)
                            statusMessage = "Контакты переданы в Windows. Не закрывайте Companion во время использования."
                        } catch { alertMessage = error.localizedDescription }
                    }
                }.ignoresSafeArea()
            }
            .onAppear {
                bridge.onCallCommand = { command in
                    let launched = FaceTimeLauncher.open(address: command.address, kind: command.kind)
                    statusMessage = launched ? "Открываем FaceTime для \(command.address)." : "Не удалось распознать номер или email для FaceTime."
                }
            }
            .alert("FaceTime Companion", isPresented: Binding(
                get: { alertMessage != nil },
                set: { if !$0 { alertMessage = nil } }
            )) {
                Button("OK", role: .cancel) { alertMessage = nil }
            } message: { Text(alertMessage ?? "") }
        }
    }

    @MainActor
    private func loadAndSyncContacts() async {
        do {
            try await contacts.loadContacts()
            try await bridge.syncContacts(contacts.contacts)
            statusMessage = "Синхронизировано контактов: \(contacts.contacts.count)"
        } catch { alertMessage = error.localizedDescription }
    }
}