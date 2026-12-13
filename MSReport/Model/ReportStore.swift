import Foundation
import Observation

/// Хранит отчёты в файле на телефоне. Никуда не отправляет.
@Observable
final class ReportStore {
    private(set) var reports: [SalesReport] = []

    let accountID: String?
    private let fileURL: URL

    init(accountID: String? = nil) {
        self.accountID = accountID
        let root = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        if let accountID, let uuid = UUID(uuidString: accountID) {
            fileURL = root.appendingPathComponent("reports-" + uuid.uuidString.lowercased() + ".json")
        } else {
            fileURL = root.appendingPathComponent("reports.json")
        }
        load()
    }

    /// Keep a backup of the legacy file and offer it to one verified account only.
    static func adoptLegacy(accountID: String) {
        guard UUID(uuidString: accountID) != nil else { return }
        let defaults = UserDefaults.standard
        if let owner = defaults.string(forKey: "ms.workspace.legacyOwner"), owner != accountID { return }
        let previous = ReportStore()
        let current = ReportStore(accountID: accountID)
        let existing = Set(current.reports.map(\.id))
        current.reports.append(contentsOf: previous.reports.filter { !existing.contains($0.id) })
        current.save()
        defaults.set(accountID, forKey: "ms.workspace.legacyOwner")
        if let old = defaults.data(forKey: "ms.studio.layout.v1"),
           defaults.data(forKey: "ms.studio.layout."+accountID) == nil {
            defaults.set(old, forKey: "ms.studio.layout."+accountID)
        }
    }

    func add(_ report: SalesReport) {
        reports.insert(report, at: 0)
        save()
    }

    func replace(_ report: SalesReport) {
        guard let index = reports.firstIndex(where: { $0.id == report.id }) else { return }
        reports[index] = report
        save()
    }

    func delete(_ id: UUID) {
        reports.removeAll { $0.id == id }
        save()
    }

    func deleteAll() {
        reports.removeAll()
        save()
    }

    var latest: SalesReport? { reports.first }
    var previous: SalesReport? { reports.count > 1 ? reports[1] : nil }
    var totalFoundPerMonth: Double { reports.first?.foundPerMonth ?? 0 }
    var totalFoundAllTime: Double { reports.reduce(0) { $0 + $1.foundInPeriod } }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        reports = (try? JSONDecoder().decode([SalesReport].self, from: data)) ?? []
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(reports) else { return }
        try? data.write(to: fileURL, options: [.atomic, .completeFileProtection])
    }
}
