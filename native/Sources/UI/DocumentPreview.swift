import SwiftUI
import QuickLook

/// Собственный временный путь для предпросмотра: сохраняет настоящее имя и расширение,
/// не перезаписывает одноимённые вложения и не изменяет файл в кеше.
struct DocumentPreviewItem: Identifiable {
    let id = UUID()
    let url: URL
    let name: String
    let temporaryFolder: URL?
}

enum DocumentPreview {
    @MainActor static func prepare(_ message: Message, cached: URL? = nil) async -> DocumentPreviewItem? {
        let local: URL?
        if !message.parts.isEmpty {
            local = await BigFiles.shared.fetch(message)
        } else if let cached, FileManager.default.fileExists(atPath: cached.path) {
            local = cached
        } else if let remote = message.mediaURL.flatMap(URL.init(string:)) {
            local = await FileStore.shared.fetch(remote, .file)
        } else {
            local = nil
        }
        guard let local, local.isFileURL, FileManager.default.fileExists(atPath: local.path) else { return nil }
        return await prepareLocal(local, filename: message.fileName)
    }

    @MainActor static func prepareLocal(_ local: URL, filename: String) async -> DocumentPreviewItem? {
        await Task.detached(priority: .userInitiated) { () -> DocumentPreviewItem? in
            let fm = FileManager.default
            guard local.isFileURL, fm.fileExists(atPath: local.path) else { return nil }
            let clean = (filename.replacingOccurrences(of: "\\", with: "/") as NSString).lastPathComponent
            var name = clean.trimmingCharacters(in: .whitespacesAndNewlines)
            if name.isEmpty || name == "." || name == ".." { name = "Файл" }
            if (name as NSString).pathExtension.isEmpty, !local.pathExtension.isEmpty, local.pathExtension != "bin" {
                name += "." + local.pathExtension
            }
            let folder = fm.temporaryDirectory.appendingPathComponent("lumo-preview-" + UUID().uuidString, isDirectory: true)
            let target = folder.appendingPathComponent(name, isDirectory: false)
            do {
                try fm.createDirectory(at: folder, withIntermediateDirectories: true)
                do { try fm.linkItem(at: local, to: target) }
                catch { try fm.copyItem(at: local, to: target) }
                return DocumentPreviewItem(url: target, name: name, temporaryFolder: folder)
            } catch {
                try? fm.removeItem(at: folder)
                // Если создать отдельную ссылку не удалось, не теряем скачанный оригинал.
                return DocumentPreviewItem(url: local, name: name, temporaryFolder: nil)
            }
        }.value
    }
}

/// Один и тот же просмотрщик для обычных и больших вложений, в чате и профиле.
struct DocumentPreviewScreen: View {
    let item: DocumentPreviewItem
    @Environment(\.dismiss) private var dismiss
    @State private var share = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 16, weight: .semibold)).frame(width: 44, height: 44).lumoGlass(Circle(), interactive: true)
                }.buttonStyle(BouncyButtonStyle(drop: true)).accessibilityLabel("Закрыть документ")
                Spacer(minLength: 4)
                VStack(spacing: 3) {
                    Text(item.name).font(.system(size: 16, weight: .semibold)).foregroundColor(Theme.text)
                        .lineLimit(1).truncationMode(.middle).accessibilityAddTraits(.isHeader)
                    Text(item.url.pathExtension.uppercased().isEmpty ? "Документ" : item.url.pathExtension.uppercased())
                        .font(.caption2.weight(.semibold)).foregroundColor(Theme.muted)
                }
                Spacer(minLength: 4)
                Button { share = true } label: {
                    Image(systemName: "square.and.arrow.up").font(.system(size: 20)).frame(width: 44, height: 44).lumoGlass(Circle(), interactive: true)
                }
                .buttonStyle(BouncyButtonStyle(drop: true)).accessibilityLabel("Поделиться файлом")
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .foregroundColor(Theme.a1)
            .background(Theme.panel)
            Divider()
            if QLPreviewController.canPreview(item.url as NSURL) {
                DocumentQuickLook(url: item.url)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if DocumentTextFallback.supports(item.url) {
                DocumentTextFallback(url: item.url)
            } else {
                VStack(spacing: 14) {
                    Image(systemName: "doc.fill")
                        .font(.system(size: 56)).foregroundColor(Theme.a1)
                    Text("Предпросмотр недоступен").font(.headline)
                    Text(item.name).font(.subheadline).multilineTextAlignment(.center)
                    Text("Этот формат нельзя просмотреть на данном устройстве. Файл можно сохранить или отправить через меню «Поделиться».")
                        .font(.footnote).foregroundColor(Theme.muted).multilineTextAlignment(.center)
                    Button("Поделиться файлом") { share = true }.buttonStyle(.borderedProminent)
                }
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(Theme.bg)
        .sheet(isPresented: $share) { ShareSheet(items: [item.url]) }
        .onDisappear {
            if let folder = item.temporaryFolder {
                try? FileManager.default.removeItem(at: folder)
            }
        }
    }
}

private struct DocumentQuickLook: UIViewControllerRepresentable {
    let url: URL
    func makeCoordinator() -> Source { Source(url) }
    func makeUIViewController(context: Context) -> QLPreviewController {
        let controller = QLPreviewController()
        controller.dataSource = context.coordinator
        return controller
    }
    func updateUIViewController(_ controller: QLPreviewController, context: Context) {
        if context.coordinator.url != url {
            context.coordinator.url = url
            controller.reloadData()
        }
    }
    final class Source: NSObject, QLPreviewControllerDataSource {
        var url: URL
        init(_ url: URL) { self.url = url }
        func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }
        func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem { url as NSURL }
    }
}

/// Резервный режим для текста и исходного кода, когда Quick Look не поддерживает расширение.
/// Читаем не более 2 МиБ, не исполняем HTML/скрипты и не блокируем интерфейс.
private struct DocumentTextFallback: View {
    let url: URL
    @State private var text: String?
    @State private var failed = false
    @State private var truncated = false

    static func supports(_ url: URL) -> Bool {
        ["txt", "md", "markdown", "csv", "tsv", "json", "xml", "yaml", "yml", "log", "ini", "conf", "swift", "kt", "java", "js", "ts", "py", "cs", "cpp", "c", "h", "css", "html", "sql", "sh"].contains(url.pathExtension.lowercased())
    }

    var body: some View {
        Group {
            if let text {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        if truncated { Text("Показано начало большого файла.").font(.caption).foregroundColor(Theme.muted) }
                        Text(text).font(.system(.body, design: .monospaced))
                            .textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
                    }.padding(16)
                }
            } else if failed {
                Text("Не удалось прочитать текст. Файл можно сохранить через меню «Поделиться».")
                    .foregroundColor(Theme.muted).multilineTextAlignment(.center).padding(20)
            } else {
                ProgressView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: url) {
            let result = await Task.detached(priority: .utility) { () -> (String?, Bool) in
                guard let handle = try? FileHandle(forReadingFrom: url) else { return (nil, false) }
                defer { try? handle.close() }
                let limit = 2 * 1024 * 1024
                guard let data = try? handle.read(upToCount: limit + 1) else { return (nil, false) }
                let bytes = Data(data.prefix(limit))
                let value = String(data: bytes, encoding: .utf8)
                    ?? (bytes.starts(with: [0xff, 0xfe]) || bytes.starts(with: [0xfe, 0xff]) ? String(data: bytes, encoding: .utf16) : nil)
                    ?? String(data: bytes, encoding: .windowsCP1251)
                return (value, data.count > limit)
            }.value
            guard !Task.isCancelled else { return }
            text = result.0
            truncated = result.1
            failed = result.0 == nil
        }
    }
}
