import SwiftUI
import Charts
import UIKit

private enum AIWorkSection: String, CaseIterable, Identifiable {
    case files = "Файлы", director = "Director", predict = "Predict", radar = "Radar", studio = "Studio", planner = "Planner", model = "3D-бизнес"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .files: return "doc.badge.plus"
        case .director: return "brain.head.profile"
        case .predict: return "chart.line.uptrend.xyaxis"
        case .radar: return "scope"
        case .studio: return "doc.text.image"
        case .planner: return "calendar.badge.checkmark"
        case .model: return "cube.transparent"
        }
    }
    var subtitle: String {
        switch self {
        case .files: return "Анализ таблиц"
        case .director: return "Решения руководителю"
        case .predict: return "Сценарии выручки"
        case .radar: return "Сигналы и риски"
        case .studio: return "Документы и планы"
        case .planner: return "Задачи по отчёту"
        case .model: return "Голосовой конструктор"
        }
    }
}

struct AIWorkbenchPanel: View {
    let report: SalesReport?
    @State private var section: AIWorkSection?
    @Environment(ImportFlow.self) private var flow
    private let access = StudioAccess.shared
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("MS AI", systemImage: "sparkles").font(.title2.bold()).foregroundStyle(Theme.gold)
                Spacer()
                Text("AI Edition").font(.caption).foregroundStyle(.secondary)
            }
            Text("Ваши данные — ваши решения").font(.subheadline).foregroundStyle(.secondary)
            Text("Анализ и управление")
                .font(.headline)
                .padding(.top, 4)
            toolGrid([.files, .director, .predict, .radar])
            Text("Планирование и создание")
                .font(.headline)
                .padding(.top, 7)
            toolGrid([.studio, .planner, .model])
        }
        .sheet(item: $section) { item in
            MS2Sheet(title: "MS AI · " + item.rawValue) {
                if item == .model {
                    StudioProjectsView(report: report)
                } else if access.extended {
                    AIWorkbenchView(section: item, report: report)
                } else {
                    StudioPlansView()
                }
            }
        }
    }

    private func toolGrid(_ items: [AIWorkSection]) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            ForEach(items) { item in
                Button {
                    if item == .files { flow.startImport() }
                    else { section = item }
                    Haptics.soft()
                } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: item.icon).font(.title2).foregroundStyle(Theme.gold)
                            Spacer()
                            Image(systemName: "arrow.up.right").font(.caption).foregroundStyle(.secondary)
                        }
                        Text(item.rawValue).font(.headline)
                        Text(item.subtitle).font(.caption).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, minHeight: 82, alignment: .leading)
                    .card(radius: 18)
                }.buttonStyle(PressableStyle())
            }
        }
    }
}

private struct AIWorkbenchView: View {
    let section: AIWorkSection
    let report: SalesReport?
    @Environment(ReportStore.self) private var store
    @State private var growth = 0.0
    @State private var loading = false
    @State private var answer = ""
    @State private var status = ""
    @State private var activeTask: Task<Void,Never>?
    @State private var documentType = "Управленческий отчёт"
    @State private var shareURL: URL?
    @State private var taskDraft = ""
    @State private var showTasks = false
    @AppStorage private var savedTasks: Data
    @AppStorage private var checkedSignals: Data
    init(section: AIWorkSection, report: SalesReport?) {
        self.section = section; self.report = report
        _savedTasks = AppStorage(wrappedValue: Data(), MS2Local.key("tasks"))
        _checkedSignals = AppStorage(wrappedValue: Data(), MS2Local.key("ai.radar"))
    }
    private var previous: SalesReport? {
        guard let report else { return nil }
        return MS2Local.previous(report, in: store.reports)
    }
    private var checked: [String] { MS2Local.decode([String].self, checkedSignals, fallback: []) }
    private var base: Double { guard let r = report else { return 0 }; return r.revenue / Double(max(1,r.dayCount)) * 30 }
    private var forecast: Double { base * (1 + growth / 100) }
    private var signals: [IntelligenceFinding] {
        guard let r = report else { return [] }
        let review = r.intelligenceReview ?? IntelligenceReviewBuilder.make(r)
        return review.findings.filter { ["Качество исходных данных","Динамика последних двух недель","Нетипичные дни","Доля возвратов","Зависимость от ассортимента","Скидочная нагрузка"].contains($0.title) && ($0.title != "Качество исходных данных" || r.parsedRows != r.sourceRows) }
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MS2Heading(brand: "M.S AI • " + section.rawValue.uppercased(), title: section.subtitle, subtitle: report?.periodTitle ?? "Загрузите первый отчёт")
                if let r = report, !r.isDemo {
                    switch section {
                    case .director: director(r)
                    case .predict: predict(r)
                    case .radar: radar(r)
                    case .studio: studio(r)
                    case .planner: planner(r)
                    case .files, .model: EmptyView()
                    }
                    if section != .planner || !answer.isEmpty {
                        Button { generate() } label: {
                            Label(loading ? "MS AI анализирует…" : actionTitle, systemImage: "sparkles")
                        }.buttonStyle(GoldButtonStyle()).disabled(loading)
                    } else {
                        Button { generate() } label: {
                            Label(loading ? "Генерирую…" : "Предложить задачи с MS AI", systemImage: "sparkles")
                        }.buttonStyle(GoldButtonStyle()).disabled(loading)
                    }
                    if loading { ProgressView().tint(Theme.gold).frame(maxWidth: .infinity) }
                    if !status.isEmpty { Text(status).font(.caption).foregroundStyle(Theme.gold) }
                    if !answer.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Label("Ответ MS AI", systemImage: "sparkles").font(.headline).foregroundStyle(Theme.gold)
                            if section == .studio || section == .planner {
                                TextEditor(text: $answer).frame(minHeight: 190).scrollContentBackground(.hidden).onChange(of: answer) { _,_ in shareURL = nil }
                            } else { MSAIFormattedAnswer(answer: answer) }
                            Button { StudioNarrator.shared.speak(answer) } label: { Label("Озвучить", systemImage: "speaker.wave.2") }.buttonStyle(GhostButtonStyle())
                            if section == .studio {
                                Button("Подготовить PDF") { shareURL = AITextPDF.export(title: documentType, period: r.periodTitle, text: answer) }.buttonStyle(GhostButtonStyle())
                                if let shareURL { ShareLink(item: shareURL) { Label("Поделиться PDF", systemImage: "square.and.arrow.up") }.buttonStyle(GoldButtonStyle()) }
                            }
                            if section == .planner {
                                Text("Проверьте текст, оставьте нужные задачи по одной на строку. Ничего не добавляется без подтверждения.").font(.caption).foregroundStyle(.secondary)
                                Button("Добавить задачи из текста") { addTasks(answer, source: r.periodTitle) }.buttonStyle(GhostButtonStyle())
                            }
                        }.card(radius: 22)
                    }
                } else {
                    Text("Для этого инструмента необходим настоящий отчёт. Примерные показатели не подставляются.").foregroundStyle(.secondary).card()
                }
            }.padding(18)
        }
        .background(Theme.background)
        .sheet(isPresented: $showTasks) { MS2Sheet(title: "Задачи") { MS2TasksView() } }
        .onDisappear { activeTask?.cancel(); StudioNarrator.shared.stop() }
        .onChange(of: growth) { _,_ in activeTask?.cancel(); loading = false; answer = ""; status = ""; shareURL = nil }
        .onChange(of: documentType) { _,_ in activeTask?.cancel(); loading = false; answer = ""; shareURL = nil; status = "" }
    }
    private var actionTitle: String {
        switch section {
        case .director: return "Составить план руководителя"
        case .predict: return "Объяснить сценарий"
        case .radar: return "Разобрать сигналы"
        case .studio: return "Создать черновик"
        case .planner: return "Обновить предложения"
        case .files, .model: return "Создать"
        }
    }
    private func director(_ r: SalesReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            let health = HealthSnapshot(r, previous: previous)
            HStack(spacing: 16) {
                HealthRing(score: health.score).frame(width: 98, height: 98)
                VStack(alignment: .leading, spacing: 5) { Text(health.title).font(.headline); Text("Индекс продаж по доступным данным").font(.caption).foregroundStyle(.secondary) }
                Spacer()
            }.card(radius: 22)
            HStack { MS2Metric(title: "Выручка", value: Fmt.rub(r.revenue), icon: "banknote"); MS2Metric(title: r.checksEstimated ? "Средняя строка" : "Средний чек", value: Fmt.rub(r.avgCheck), icon: "receipt") }
            if let text = r.intelligenceReview?.serverConclusion, r.intelligenceReview?.serverModel == "MS AI 1.0" {
                VStack(alignment: .leading, spacing: 8) { Label("Вывод по файлу", systemImage: "sparkles").foregroundStyle(Theme.gold); Text(text).font(.subheadline) }.card()
            }
            ForEach(r.insights.prefix(3)) { i in
                VStack(alignment: .leading, spacing: 8) { Text(i.title).font(.headline); Text(i.detail).font(.caption).foregroundStyle(.secondary); MS2SaveInsight(insight: i, report: r) }.card()
            }
        }
    }
    private func predict(_ r: SalesReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Расчёт на следующие 30 дней").font(.caption).foregroundStyle(.secondary)
                Text(Fmt.rub(forecast)).font(.largeTitle.bold()).foregroundStyle(Theme.gold).contentTransition(.numericText())
                Chart {
                    if let p = previous { BarMark(x: .value("Период", "Предыдущий"), y: .value("Выручка", p.revenue / Double(max(1,p.dayCount)) * 30)).foregroundStyle(Theme.gold.opacity(0.35)) }
                    BarMark(x: .value("Период", "База"), y: .value("Выручка", base)).foregroundStyle(Theme.gold.opacity(0.65))
                    BarMark(x: .value("Период", "Сценарий"), y: .value("Выручка", forecast)).foregroundStyle(Theme.gold)
                }.frame(height: 175)
                HStack { Text("Изменение темпа"); Spacer(); Text(Fmt.pct(growth/100)).foregroundStyle(Theme.gold) }
                Slider(value: $growth, in: -30...50, step: 1).tint(Theme.gold)
                HStack { Button("−10%") { growth = -10 }; Spacer(); Button("Базовый") { growth = 0 }; Spacer(); Button("+15%") { growth = 15 } }.font(.caption).foregroundStyle(Theme.gold)
                Text("База = выручка файла / календарные дни × 30. Изменение задаёте вы. Сезонность, будущий спрос и вероятность не установлены; это сценарий, не достоверный прогноз.").font(.caption).foregroundStyle(.secondary)
            }.card(radius: 22)
        }
    }
    private func radar(_ r: SalesReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            let prefix = r.id.uuidString + ":"
            let pending = signals.filter { !checked.contains(prefix + $0.title) }.count
            HStack { Image(systemName: "scope").font(.system(size: 48, weight: .light)).foregroundStyle(Theme.gold); VStack(alignment: .leading) { Text("\(pending)").font(.largeTitle.bold()); Text("Сигналов требуют проверки").font(.caption).foregroundStyle(.secondary) }; Spacer() }.card(radius: 22)
            if signals.isEmpty { Text("По доступным показателям нет выделенных сигналов. Это не гарантия отсутствия проблем.").font(.caption).foregroundStyle(.secondary).card() }
            ForEach(signals) { signal in
                let key = prefix + signal.title
                VStack(alignment: .leading, spacing: 8) {
                    Label(signal.title, systemImage: checked.contains(key) ? "checkmark.circle.fill" : "exclamationmark.triangle").font(.headline).foregroundStyle(Theme.gold)
                    Text(signal.evidence).font(.subheadline)
                    Text(signal.action).font(.caption).foregroundStyle(.secondary)
                    Button(checked.contains(key) ? "Вернуть к проверке" : "Отметить проверенным") {
                        var values = checked
                        if values.contains(key) { values.removeAll { $0 == key } } else { values.append(key) }
                        checkedSignals = MS2Local.encode(Array(values.suffix(300)))
                    }.buttonStyle(GhostButtonStyle())
                }.card()
            }
        }
    }
    private func studio(_ r: SalesReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Тип документа").font(.headline)
                Picker("Тип", selection: $documentType) {
                    ForEach(["Управленческий отчёт","Презентация инвестору","План развития","Отчёт для команды"], id: \.self) { Text($0) }
                }.pickerStyle(.menu).tint(Theme.gold)
                Text("Источник: " + r.periodTitle).font(.caption).foregroundStyle(.secondary)
                Text("ИИ создаёт редактируемый текстовый черновик. Экспорт PDF, включая сценарий презентации; не PPTX.").font(.caption).foregroundStyle(.secondary)
            }.card()
        }
    }
    private func planner(_ r: SalesReport) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            let tasks = MS2Local.decode([MS2Task].self, savedTasks, fallback: [])
            VStack(alignment: .leading, spacing: 8) {
                Text("\(tasks.filter(\.done).count) из \(tasks.count)").font(.largeTitle.bold()).foregroundStyle(Theme.gold)
                Text("Задач выполнено").font(.caption).foregroundStyle(.secondary)
                StudioShareBar(fraction: tasks.isEmpty ? 0 : Double(tasks.filter(\.done).count)/Double(tasks.count))
                Button("Открыть задачи") { showTasks = true }.buttonStyle(GhostButtonStyle())
            }.card()
            ForEach(r.insights.prefix(3)) { i in
                VStack(alignment: .leading, spacing: 8) { Text(i.title).font(.headline); Text(i.detail).font(.caption).foregroundStyle(.secondary); MS2SaveInsight(insight: i, report: r) }.card()
            }
        }
    }
    private func addTasks(_ text: String, source: String) {
        var tasks = MS2Local.decode([MS2Task].self, savedTasks, fallback: [])
        let lines = text.split(whereSeparator: \.isNewline).map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }.prefix(8)
        var added = 0
        for line in lines {
            let title = String(line.prefix(300))
            guard !tasks.contains(where: { $0.title == title }) else { continue }
            tasks.append(MS2Task(title: title, due: nil, source: "MS AI · " + source)); added += 1
        }
        savedTasks = MS2Local.encode(tasks)
        status = "Добавлено задач: \(added). Проверьте задачи в планировщике."
        showTasks = true
    }
    private func generate() {
        guard let r = report, !r.isDemo, !loading, MSAIClient.reportAnalysisAllowed(owner: store.accountID) else { status = "Включите анализ в настройках MS AI."; return }
        let owner = store.accountID
        let question: String
        var context: String? = nil
        switch section {
        case .director: question = "Составь короткую сводку руководителю и три приоритетных проверяемых действия по реальным показателям."
        case .predict:
            question = "Объясни заданный сценарий, главные допущения, риски и что нужно проверить. Не выдавай сценарий за прогноз."
            context = "Сценарный расчёт: 30-дневная база \(Fmt.rub(base)), изменение \(Fmt.pct(growth/100)), итог \(Fmt.rub(forecast)); будущий спрос неизвестен."
        case .radar: question = "Разбери статистические сигналы и риски. Не утверждай, что найдено нарушение; предложи проверки."
        case .studio: question = "Создай компактный черновик документа «\(documentType)» по файлу: результат, находки, действия. Для презентации разбей на 3 коротких слайда. Не придумывай цифры."
        case .planner: question = "Предложи до четырёх конкретных проверяемых задач руководителя на неделю. Каждая задача отдельной строкой, без заголовков, не назначай людей или даты без данных."
        case .files, .model: return
        }
        loading = true; status = ""; answer = ""; shareURL = nil
        activeTask = Task { @MainActor in
            do {
                let text = try await MSAIClient.answer(question, report: r, previous: previous, history: [], reportOwner: owner, scenarioFacts: context)
                guard !Task.isCancelled else { return }
                answer = text
            } catch {
                guard !Task.isCancelled else { return }
                status = (error as? MSAIClient.Failure) == .quota ? "Дневной лимит MS AI достигнут. Расчёты и сохранённые отчёты доступны." : "MS AI временно недоступен. Расчётные показатели сохранены."
            }
            loading = false
        }
    }
}

private enum AITextPDF {
    @MainActor static func export(title: String, period: String, text: String) -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("MS-AI-" + UUID().uuidString + ".pdf")
        let bounds = CGRect(x: 0, y: 0, width: 595, height: 842)
        let renderer = UIGraphicsPDFRenderer(bounds: bounds)
        let para = NSMutableParagraphStyle(); para.lineSpacing = 5
        let body = NSAttributedString(string: text, attributes: [.font: UIFont.systemFont(ofSize: 13), .foregroundColor: UIColor.black, .paragraphStyle: para])
        let storage = NSTextStorage(attributedString: body)
        let layout = NSLayoutManager(); storage.addLayoutManager(layout)
        do {
            try renderer.writePDF(to: url) { context in
                var position = 0, page = 1
                while position < layout.numberOfGlyphs && page <= 20 {
                    let container = NSTextContainer(size: CGSize(width: 495, height: 665))
                    container.lineFragmentPadding = 0
                    layout.addTextContainer(container)
                    let range = layout.glyphRange(for: container)
                    if range.length == 0 { break }
                    context.beginPage()
                    ("M.S AI STUDIO" as NSString).draw(at: CGPoint(x: 50,y: 35), withAttributes: [.font:UIFont.boldSystemFont(ofSize: 10),.foregroundColor:UIColor(red:0.55,green:0.42,blue:0.22,alpha:1)])
                    (title as NSString).draw(in: CGRect(x:50,y:58,width:495,height:52),withAttributes:[.font:UIFont.boldSystemFont(ofSize:22),.foregroundColor:UIColor.black])
                    ((period + " · Черновик ИИ") as NSString).draw(at: CGPoint(x:50,y:114),withAttributes:[.font:UIFont.systemFont(ofSize:11),.foregroundColor:UIColor.darkGray])
                    layout.drawGlyphs(forGlyphRange: range, at: CGPoint(x:50,y:145))
                    ("M.S Report · \(page)" as NSString).draw(at: CGPoint(x:50,y:817),withAttributes:[.font:UIFont.systemFont(ofSize:9),.foregroundColor:UIColor.gray])
                    position = NSMaxRange(range); page += 1
                }
            }
            return url
        } catch { return nil }
    }
}
