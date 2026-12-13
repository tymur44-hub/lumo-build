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
        case validating
        case analyzing
        case enriching
        case saving
    }

    var phase: Phase = .idle
    var showPicker = false
    var mergeSelection = false
    var pending: PendingImport?
    /// Готовый отчёт, открывается поверх всего.
    var presented: SalesReport?
    var error: String?

    func startImport(merge: Bool = false) {
        StudioAccess.shared.tick()
        guard StudioAccess.shared.canImport else { error = "Для нового анализа нужен действующий тариф или пробный период. Проверьте подключение и откройте тарифы."; return }
        guard phase == .idle, !showPicker, pending == nil, presented == nil else { return }
        Haptics.tap()
        mergeSelection = merge
        showPicker = true
    }

    func showDemo() {
        guard phase == .idle, pending == nil, !showPicker, presented == nil else { return }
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
                    await MainActor.run { self.phase = .validating }
                    if let mapping = ColumnDetector.automaticMapping(for: table) {
                        await MainActor.run { self.phase = .analyzing }
                        let base = try ReportBuilder.makeReport(table: table, mapping: mapping, fileName: url.lastPathComponent)
                        await MainActor.run { self.phase = .enriching }
                        let enriched = await IntelligenceClient.enrichOnImport(base)
                let report = await MSAIClient.enrichReport(enriched, owner: store.accountID)
                        await MainActor.run { self.phase = .saving }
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
        Task.detached(priority: .userInitiated) {
            do {
                let base = try ReportBuilder.makeReport(table: pending.table, mapping: pending.mapping, fileName: pending.fileName)
                await MainActor.run { self.phase = .enriching }
                let enriched = await IntelligenceClient.enrichOnImport(base)
                let report = await MSAIClient.enrichReport(enriched, owner: store.accountID)
                await MainActor.run { self.phase = .saving }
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


    /// Fusion refuses ambiguous mappings, different headers, and overlapping day ranges.
    /// Identical sales within a single file are preserved; they may be legitimate transactions.
    func handleMerged(_ urls: [URL], into store: ReportStore) {
        StudioAccess.shared.tick()
        guard StudioAccess.shared.canImport else { error = "Проверьте доступ к тарифу."; return }
        guard phase == .idle, urls.count >= 2, urls.count <= 12 else { error = "Выберите от 2 до 12 таблиц."; return }
        phase = .reading
        Task.detached(priority: .userInitiated) {
            do {
                var tables: [RawTable] = []
                for url in urls { tables.append(try FileLoader.load(url: url)) }
                await MainActor.run { self.phase = .validating }
                let normalized: ([String]) -> [String] = { $0.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() } }
                guard let first = tables.first, let mapping = ColumnDetector.automaticMapping(for: first) else {
                    throw ImportError.message("Fusion: структура первой таблицы неоднозначна. Сначала проверьте файлы по отдельности.")
                }
                var ranges: [(Date, Date)] = []
                var rows: [[String]] = []
                let calendar = Calendar(identifier: .gregorian)
                for table in tables {
                    guard normalized(table.headers) == normalized(first.headers), ColumnDetector.automaticMapping(for: table) == mapping else {
                        throw ImportError.message("Fusion: столбцы таблиц должны совпадать, включая их порядок и смысл.")
                    }
                    let lines = ReportBuilder.parse(table: table, mapping: mapping)
                    guard lines.count == table.rows.count,
                          let low = lines.map({ calendar.startOfDay(for: $0.date) }).min(),
                          let high = lines.map({ calendar.startOfDay(for: $0.date) }).max() else {
                        throw ImportError.message("Fusion: есть непрочитанные строки.")
                    }
                    guard !ranges.contains(where: { low <= $0.1 && high >= $0.0 }) else {
                        throw ImportError.message("Fusion: периоды пересекаются. Чтобы не удвоить продажи, объединение отменено. Выберите файлы за разные дни.")
                    }
                    ranges.append((low,high))
                    guard rows.count + table.rows.count <= 250000 else { throw ImportError.message("Fusion: максимум 250 000 строк за один импорт.") }
                    rows.append(contentsOf: table.rows)
                }
                await MainActor.run { self.phase = .analyzing }
                let base = try ReportBuilder.makeReport(table: RawTable(headers: first.headers, rows: rows), mapping: mapping, fileName: "Fusion • \(urls.count) файлов")
                guard base.parsedRows == rows.count else { throw ImportError.message("Fusion: часть строк не была рассчитана.") }
                await MainActor.run { self.phase = .enriching }
                let enriched = await IntelligenceClient.enrichOnImport(base)
                let report = await MSAIClient.enrichReport(enriched, owner: store.accountID)
                await MainActor.run {
                    self.phase = .saving
                    store.add(report)
                    self.phase = .idle
                    self.presented = report
                    Haptics.success()
                }
            } catch {
                await MainActor.run { self.phase = .idle; self.error = error.localizedDescription; Haptics.warning() }
            }
        }
    }

    /// Чтобы анимация анализа успела показаться целиком.
    private static func waitAtLeast(_ seconds: Double, since start: Date) async {
        let left = seconds - Date().timeIntervalSince(start)
        if left > 0 { try? await Task.sleep(nanoseconds: UInt64(left * 1_000_000_000)) }
    }
}
