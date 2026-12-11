import Foundation
import Observation

struct PendingImport: Identifiable {
    let id = UUID()
    let fileName: String
    let table: RawTable
    var mapping: [ColumnRole: Int]
}

/// Весь путь от выбора файла до готового отчёта.
@Observable
final class ImportFlow {
    enum Phase: Equatable {
        case idle
        case reading
        case analyzing
    }

    var phase: Phase = .idle
    var showPicker = false
    var pending: PendingImport?
    /// Готовый отчёт, открывается поверх всего.
    var presented: SalesReport?
    var error: String?

    func startImport() {
        StudioAccess.shared.tick()
        guard StudioAccess.shared.canImport else { error = "Для нового анализа нужен действующий тариф или пробный период. Проверьте подключение и откройте тарифы."; return }
        guard phase == .idle, !showPicker, pending == nil, presented == nil else { return }
        Haptics.tap()
        showPicker = true
    }

    func showDemo() {
        Haptics.tap()
        phase = .analyzing
        let started = Date()
        Task.detached(priority: .userInitiated) {
            let report = DemoData.report()
            await ImportFlow.waitAtLeast(2.6, since: started)
            await MainActor.run {
                self.phase = .idle
                self.presented = report
                Haptics.success()
            }
        }
    }

    func handlePicked(_ result: Result<URL, Error>, into store: ReportStore) {
        StudioAccess.shared.tick()
        guard StudioAccess.shared.canImport else { error = "Проверьте доступ к тарифу."; return }
        guard phase == .idle else { return }
        switch result {
        case .failure(let e):
            error = e.localizedDescription
        case .success(let url):
            phase = .reading
            Task.detached(priority: .userInitiated) {
                do {
                    let table = try FileLoader.load(url: url)
                    if let mapping = ColumnDetector.automaticMapping(for: table) {
                        await MainActor.run { self.phase = .analyzing }
                        let base = try ReportBuilder.makeReport(table: table, mapping: mapping, fileName: url.lastPathComponent)
                        let report = await IntelligenceClient.enrichOnImport(base)
                        await MainActor.run {
                            store.add(report)
                            self.phase = .idle
                            self.presented = report
                            Haptics.success()
                        }
                    } else {
                        let mapping = ColumnDetector.detect(headers: table.headers)
                        await MainActor.run {
                            self.phase = .idle
                            self.pending = PendingImport(fileName: url.lastPathComponent, table: table, mapping: mapping)
                        }
                    }
                } catch {
                    await MainActor.run {
                        self.phase = .idle
                        self.error = error.localizedDescription
                        Haptics.warning()
                    }
                }
            }
        }
    }

    func build(_ pending: PendingImport, into store: ReportStore) {
        self.pending = nil
        StudioAccess.shared.tick()
        guard StudioAccess.shared.canImport else { error = "Проверьте доступ к тарифу."; return }
        phase = .analyzing
        let started = Date()
        Task.detached(priority: .userInitiated) {
            do {
                let base = try ReportBuilder.makeReport(table: pending.table, mapping: pending.mapping, fileName: pending.fileName)
                let report = await IntelligenceClient.enrichOnImport(base)
                await ImportFlow.waitAtLeast(2.6, since: started)
                await MainActor.run {
                    store.add(report)
                    self.phase = .idle
                    self.presented = report
                    Haptics.success()
                }
            } catch {
                await MainActor.run {
                    self.phase = .idle
                    self.error = error.localizedDescription
                    Haptics.warning()
                }
            }
        }
    }

    /// Чтобы анимация анализа успела показаться целиком.
    private static func waitAtLeast(_ seconds: Double, since start: Date) async {
        let left = seconds - Date().timeIntervalSince(start)
        if left > 0 { try? await Task.sleep(nanoseconds: UInt64(left * 1_000_000_000)) }
    }
}
