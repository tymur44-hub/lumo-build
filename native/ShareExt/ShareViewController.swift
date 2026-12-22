import SwiftUI
import Intents
import UniformTypeIdentifiers
import CryptoKit

final class ShareViewController: UIViewController {
    private let model = ShareModel()

    override func viewDidLoad() {
        super.viewDidLoad()
        let host = UIHostingController(rootView: ShareMenu(model: model) { [weak self] in
            self?.extensionContext?.completeRequest(returningItems: nil)
        })
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
        model.suggestion = (extensionContext?.intent as? INSendMessageIntent)?.conversationIdentifier
        let items = extensionContext?.inputItems as? [NSExtensionItem] ?? []
        Task { await model.prepare(items.flatMap { $0.attachments ?? [] }) }
    }
}

private struct Attachment {
    let url: URL
    let type: UTType
    let name: String
    let size: Int
    var media: String?
    var parts: [String] = []

    static func copy(_ provider: NSItemProvider, type: UTType) async throws -> Attachment {
        try await withCheckedThrowingContinuation { continuation in
            provider.loadFileRepresentation(forTypeIdentifier: type.identifier) { source, error in
                do {
                    guard let source else { throw error ?? URLError(.cannotOpenFile) }
                    let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
                    let size = try source.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                    guard size > 0 else { throw URLError(.zeroByteResource) }
                    try FileManager.default.copyItem(at: source, to: file)
                    let format = UTType(filenameExtension: source.pathExtension) ?? type
                    continuation.resume(returning: Attachment(url: file, type: format, name: source.lastPathComponent, size: size))
                } catch { continuation.resume(throwing: error) }
            }
        }
    }
}

private final class ByteProgress: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    let update: @Sendable (Int) -> Void
    init(_ update: @escaping @Sendable (Int) -> Void) { self.update = update }
    func urlSession(_ session: URLSession, task: URLSessionTask, didSendBodyData bytesSent: Int64,
                    totalBytesSent: Int64, totalBytesExpectedToSend: Int64) {
        update(Int(totalBytesSent))
    }
}

@MainActor
private final class ShareModel: ObservableObject {
    @Published var account: ShareDirectory?
    @Published var busy = true
    private(set) var login: ShareLogin?
    var suggestion: String?
    private var sources: [NSItemProvider] = []

    func connect(name: String = "", password: String = "") async {
        busy = true
        failure = ""
        defer { busy = false }
        do {
            if password.isEmpty, ShareLogin.stored() == nil {
                guard let shared = ShareDirectory.load(), shared.expires > Date().timeIntervalSince1970 + 60 else { return }
                account = shared
            } else {
                let session = try await ShareLogin.authenticate(username: name, password: password)
                login = session
                account = try await session.directory()
            }
        } catch { failure = error.localizedDescription; return }
        if let account, let suggestion {
            if let target = account.chats.first(where: { ("lumo:" + account.owner + ":" + $0.id).lowercased() == suggestion.lowercased() }) {
                picked = [target.id]
            }
            self.suggestion = nil
        }
        if !ready { await collect() }
    }

    func signOut() async {
        busy = true
        let old = login
        login = nil
        account = nil
        picked = []
        caption = ""
        completed = []
        for i in files.indices { files[i].media = nil; files[i].parts = [] }
        failure = ""
        await old?.logout()
        busy = false
    }
    @Published var picked: Set<String> = []
    @Published var caption = ""
    @Published var ready = false
    @Published var sending = false
    @Published var done = false
    @Published var progress = 0.0
    @Published var status = "Подготовка…"
    @Published var failure = ""
    private var files: [Attachment] = []
    private var text = ""
    private var completed: Set<String> = []
    var partial: Bool { !completed.isEmpty }
    var recipients: [ShareRecipient] {
        account?.chats ?? []
    }

    deinit { for file in files { try? FileManager.default.removeItem(at: file.url) } }

    func prepare(_ providers: [NSItemProvider]) async {
        sources = providers
        await connect()
    }

    private func collect() async {
        let providers = sources
        do {
            for provider in providers {
                if provider.hasItemConformingToTypeIdentifier(UTType.url.identifier),
                   !provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier),
                   let url = try await provider.loadItem(forTypeIdentifier: UTType.url.identifier) as? URL, !url.isFileURL {
                    text += (text.isEmpty ? "" : "\n") + url.absoluteString
                } else if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier),
                          !provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier),
                          let value = try await provider.loadItem(forTypeIdentifier: UTType.plainText.identifier) as? String {
                    text += (text.isEmpty ? "" : "\n") + value
                } else {
                    let types = provider.registeredTypeIdentifiers.compactMap { UTType($0) }
                    guard let type = types.first(where: { $0.conforms(to: .data) && !$0.conforms(to: .url) }) else {
                        throw URLError(.unsupportedURL)
                    }
                    files.append(try await Attachment.copy(provider, type: type))
                }
            }
            guard !files.isEmpty || !text.isEmpty else { throw URLError(.zeroByteResource) }
            ready = true
            status = ""
        } catch { failure = "Не удалось получить вложение. \(error.localizedDescription)" }
    }

    private func request(_ path: String, _ account: ShareDirectory) throws -> URLRequest {
        guard let current = login == nil ? ShareDirectory.load() : self.account, current.owner == account.owner,
              current.expires > Date().timeIntervalSince1970, let url = URL(string: account.endpoint + path)
        else { throw URLError(.userAuthenticationRequired) }
        var request = URLRequest(url: url, timeoutInterval: 300)
        request.httpMethod = "POST"
        request.setValue(account.apiKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer " + current.token, forHTTPHeaderField: "Authorization")
        return request
    }

    private func verify(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
    }

    private func upload(_ index: Int, account: ShareDirectory, before: Int, total: Int) async throws {
        let file = files[index]
        status = file.name
        let chunk = 45 * 1024 * 1024
        let handle = try FileHandle(forReadingFrom: file.url)
        defer { try? handle.close() }
        var offset = 0
        var parts: [String] = []
        while offset < file.size {
            let count = min(chunk, file.size - offset)
            let suffix = file.type.preferredFilenameExtension ?? "bin"
            let path = account.bucket + "/" + account.owner + "/" + UUID().uuidString + "." + suffix +
                (file.size > chunk ? ".p\(parts.count)" : "")
            var req = try request("/storage/v1/object/" + path, account)
            req.setValue(file.size > chunk ? "application/octet-stream" : file.type.preferredMIMEType ?? "application/octet-stream",
                         forHTTPHeaderField: "Content-Type")
            let base = before + offset
            let delegate = ByteProgress { [weak self] bytes in
                Task { @MainActor in
                    guard let self, self.sending else { return }
                    self.progress = max(self.progress, Double(base + bytes) / Double(total))
                }
            }
            let part = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: part) }
            if file.size > chunk {
                try Data().write(to: part)
                let output = try FileHandle(forWritingTo: part)
                defer { try? output.close() }
                var left = count
                while left > 0 {
                    guard let bytes = try handle.read(upToCount: min(left, 524288)), !bytes.isEmpty else { throw URLError(.cannotDecodeRawData) }
                    try output.write(contentsOf: bytes)
                    left -= bytes.count
                }
            }
            let (_, response) = try await URLSession.shared.upload(for: req, fromFile: file.size > chunk ? part : file.url, delegate: delegate)
            try verify(response)
            parts.append(account.endpoint + "/storage/v1/object/public/" + path)
            offset += count
        }
        files[index].media = parts.first
        if parts.count > 1 { files[index].parts = parts }
    }

    func send() async {
        guard let account, ready, !sending, !picked.isEmpty else { return }
        sending = true
        failure = ""
        progress = 0
        do {
            let targets = recipients.filter { picked.contains($0.id) }
            let total = files.reduce(0) { $0 + $1.size }
            var before = 0
            for index in files.indices {
                if files[index].media == nil { try await upload(index, account: account, before: before, total: total) }
                before += files[index].size
            }
            let message = [text, caption].filter { !$0.isEmpty }.joined(separator: "\n")
            status = "Отправка…"
            for target in targets {
                var chat = target.id
                if chat == "saved" {
                    var req = try request("/rest/v1/rpc/lm_open_dm", account)
                    req.setValue("application/json", forHTTPHeaderField: "Content-Type")
                    req.httpBody = try JSONSerialization.data(withJSONObject: ["p_other": account.owner])
                    let (data, response) = try await URLSession.shared.data(for: req)
                    try verify(response)
                    chat = try JSONDecoder().decode(String.self, from: data)
                }
                for index in 0..<max(1, files.count) {
                    let delivery = chat + "/\(index)"
                    if completed.contains(delivery) { continue }
                    var row: [String: Any] = ["chat_id": chat, "sender_id": account.owner, "kind": "text"]
                    if !files.isEmpty {
                        let file = files[index]
                        row["media_url"] = file.media
                        row["kind"] = file.type.conforms(to: .image) ? "image" : file.type.conforms(to: .movie) ? "video" : "file"
                        var meta: [String: Any] = ["name": file.name, "size": file.size]
                        if !file.parts.isEmpty { meta["parts"] = file.parts }
                        row["meta"] = meta
                        if index == 0 && !message.isEmpty { row["body"] = message }
                    } else if target.encrypted {
                        var key: SymmetricKey
                        if let login {
                            key = try await login.key(chat: chat, peer: target.peer)
                        } else if let raw = target.key {
                            key = SymmetricKey(data: raw)
                        } else { throw URLError(.userAuthenticationRequired) }
                        if login == nil && target.id == "saved" {
                            key = HKDF<SHA256>.deriveKey(inputKeyMaterial: key, salt: Data(chat.lowercased().utf8),
                                                         info: Data("lumo-e2e-v1".utf8), outputByteCount: 32)
                        }
                        guard let box = try AES.GCM.seal(Data(message.utf8), using: key).combined else {
                            throw URLError(.userAuthenticationRequired)
                        }
                        row["body"] = "e2e1:" + box.base64EncodedString()
                    } else { row["body"] = message }
                    var req = try request("/rest/v1/lm_messages", account)
                    req.setValue("application/json", forHTTPHeaderField: "Content-Type")
                    req.setValue("return=representation", forHTTPHeaderField: "Prefer")
                    req.httpBody = try JSONSerialization.data(withJSONObject: row)
                    let (data, response) = try await URLSession.shared.data(for: req)
                    try verify(response)
                    guard let rows = try JSONSerialization.jsonObject(with: data) as? [[String: Any]], rows.first?["id"] != nil else {
                        throw URLError(.cannotParseResponse)
                    }
                    completed.insert(delivery)
                }
            }
            withAnimation(.spring(response: 0.32, dampingFraction: 0.73)) { done = true }
        } catch {
            failure = (partial ? "Часть сообщений отправлена. " : "") + error.localizedDescription
            sending = false
        }
    }
}

private struct ShareMenu: View {
    @ObservedObject var model: ShareModel
    let close: () -> Void
    @State private var username = ""
    @State private var password = ""
    @State private var query = ""
    @State private var showEmoji = false
    @State private var selectedOnly = false
    @FocusState private var searchFocused: Bool

    private var filtered: [ShareRecipient] {
        model.recipients.filter {
            (!selectedOnly || model.picked.contains($0.id)) && (query.isEmpty || $0.name.localizedCaseInsensitiveContains(query))
        }
    }

    private var subtitle: String {
        if model.picked.isEmpty { return "Выберите чаты" }
        return model.recipients.filter { model.picked.contains($0.id) }.map(\.name).joined(separator: ", ")
    }

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                VStack(spacing: 2) {
                    Text("Поделиться").font(.headline)
                    Text(subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }.padding(.horizontal, 82)
                HStack {
                    Button(action: close) {
                        Image(systemName: "xmark").font(.title3).frame(width: 44, height: 44).contentShape(Circle())
                    }.outline().accessibilityLabel("Закрыть").disabled(model.sending)
                    Spacer()
                    if model.login != nil {
                        Menu {
                            Text(model.account?.account ?? "Lumo")
                            Button("Выйти из расширения", role: .destructive) {
                                query = ""
                                selectedOnly = false
                                Task { await model.signOut() }
                            }
                        } label: { Image(systemName: "person.crop.circle").font(.title).frame(width: 44, height: 44) }
                        .disabled(model.busy || model.sending)
                    } else if let user = model.account {
                        avatar(user.avatar, name: user.account, saved: false, size: 36)
                            .padding(4).outline().accessibilityLabel(user.account)
                    }
                }
            }
            if model.account == nil {
                if model.busy { ProgressView("Загрузка чатов…") }
                else { signIn }
                Spacer()
            } else {
            HStack {
                HStack {
                    Image(systemName: "magnifyingglass")
                    TextField("Поиск", text: $query).focused($searchFocused)
                    if !query.isEmpty { Button { query = "" } label: { Image(systemName: "xmark.circle.fill") } }
                }.padding(.horizontal, 14).frame(height: 44).outline()
                Button { selectedOnly.toggle() } label: {
                    Image(systemName: selectedOnly ? "person.2.fill" : "person.2.badge.plus")
                        .foregroundColor(selectedOnly ? .blue : .primary).frame(width: 44, height: 44)
                }.outline().accessibilityLabel("Показать выбранных").disabled(model.picked.isEmpty)
            }
            if !model.failure.isEmpty {
                Text(model.failure).font(.footnote).foregroundStyle(.red)
            }
            if !model.ready && model.failure.isEmpty { ProgressView(model.status) }
            GeometryReader { geo in
                let side = min(66, geo.size.width / 5 - 10)
                ScrollView {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2, alignment: .top), count: 5), spacing: 12) {
                        ForEach(filtered) { chat in
                            cell(chat, side: side)
                        }
                    }.padding(.top, 4)
                }.scrollDismissesKeyboard(.immediately)
            }
            .disabled(model.sending || model.partial)
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 14).padding(.top, 14)
        .safeAreaInset(edge: .bottom) {
            if model.sending {
                VStack(spacing: 10) {
                    if model.done {
                        Image(systemName: "checkmark.circle.fill").font(.largeTitle).foregroundColor(.green).transition(.scale)
                        Text("Отправлено").font(.headline)
                    } else {
                        Text(model.status).lineLimit(1)
                        if model.progress > 0 {
                            ProgressView(value: min(1, model.progress))
                            Text("\(Int(min(1, model.progress) * 100)) %").monospacedDigit()
                        } else { ProgressView() }
                    }
                }.padding().frame(maxWidth: .infinity).background(.regularMaterial)
            } else if !model.picked.isEmpty {
                composer.transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .interactiveDismissDisabled(model.sending)
    }

    private var signIn: some View {
        VStack(spacing: 16) {
            Text("Вход в Lumo").font(.title2.bold())
            Text("Отдельный вход для меню «Поделиться». Выйти можно через значок профиля в этом меню.")
                .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            TextField("Юзернейм Lumo", text: $username).textContentType(.username)
                .textInputAutocapitalization(.never).autocorrectionDisabled().textFieldStyle(.roundedBorder)
            SecureField("Пароль Lumo", text: $password).textContentType(.password).textFieldStyle(.roundedBorder)
            if !model.failure.isEmpty { Text(model.failure).font(.footnote).foregroundColor(.red) }
            Button {
                let value = password
                password = ""
                Task { await model.connect(name: username, password: value) }
            } label: {
                Text("Войти").bold().frame(maxWidth: .infinity, minHeight: 46).foregroundColor(.white).background(.blue, in: Capsule())
            }.disabled(username.isEmpty || password.isEmpty)
            Button("Обновить доступ") { Task { await model.connect() } }.foregroundColor(.blue)
        }.padding()
    }

    private func cell(_ chat: ShareRecipient, side: CGFloat) -> some View {
        let chosen = model.picked.contains(chat.id)
        return Button {
            searchFocused = false
            withAnimation(.spring(response: 0.26, dampingFraction: 0.85)) {
                if chosen { model.picked.remove(chat.id) } else { model.picked.insert(chat.id) }
                if model.picked.isEmpty { selectedOnly = false }
            }
        } label: {
            VStack(spacing: 4) {
                avatar(chat.avatar, name: chat.name, saved: chat.saved, size: side)
                    .scaleEffect(chosen ? 0.87 : 1)
                    .overlay(Circle().stroke(Color.blue, lineWidth: chosen ? 2 : 0))
                    .overlay(alignment: .bottomTrailing) {
                        if chosen {
                            Image(systemName: "checkmark.circle.fill").font(.title3)
                                .foregroundStyle(.blue, .white).background(.white, in: Circle()).transition(.scale)
                        }
                    }
                Text(chat.name).font(.system(size: 12, weight: .medium)).lineLimit(2)
                    .multilineTextAlignment(.center).foregroundColor(chosen ? .blue : .primary)
            }.frame(maxWidth: .infinity).contentShape(Rectangle())
        }
    }

    private func avatar(_ url: String?, name: String, saved: Bool, size: CGFloat) -> some View {
        ZStack {
            LinearGradient(colors: [.cyan, .blue], startPoint: .top, endPoint: .bottom)
            if saved { Image(systemName: "bookmark.fill").font(.system(size: size * 0.45)) }
            else {
                Text(String(name.prefix(1))).font(.headline)
                if let url, let link = URL(string: url), link.scheme == "https" {
                    AsyncImage(url: link) { image in image.resizable().scaledToFill() } placeholder: { Color.clear }
                }
            }
        }.foregroundColor(.white).frame(width: size, height: size).clipShape(Circle())
    }

    private var composer: some View {
        VStack(spacing: 12) {
            HStack {
                TextField("Подпись…", text: $model.caption, axis: .vertical).lineLimit(1...3)
                Button { showEmoji.toggle() } label: { Image(systemName: "face.smiling").font(.title3) }
            }.disabled(model.partial).padding(.horizontal, 15).frame(minHeight: 44)
                .background(.thinMaterial, in: Capsule()).outline()
            if showEmoji {
                HStack {
                    ForEach(["😀","🥰","🤝","🔥","😍","👏","❤️","👍"], id: \.self) { emoji in
                        Button(emoji) { model.caption += emoji }.font(.title2)
                    }
                }.disabled(model.partial)
            }
            Button {
                Task {
                    await model.send()
                    if model.done {
                        try? await Task.sleep(nanoseconds: 850_000_000)
                        close()
                    }
                }
            } label: {
                HStack {
                    Text(model.partial ? "Повторить оставшиеся" : "Отправить")
                    Text("\(model.picked.count)").font(.caption.bold()).foregroundColor(.blue)
                        .padding(5).background(.white, in: Circle())
                }.font(.headline).foregroundColor(.white).frame(maxWidth: .infinity, minHeight: 48)
                    .background(Color.blue, in: Capsule())
            }.disabled(!model.ready).padding(.horizontal, 14)
        }.padding(14).background(.ultraThinMaterial)
    }
}

private extension View {
    func outline() -> some View {
        overlay(Capsule().stroke(Color.primary.opacity(0.13), lineWidth: 0.75).allowsHitTesting(false))
    }
}
