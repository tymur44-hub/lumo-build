import SwiftUI
import UIKit
import UniformTypeIdentifiers

enum AppTab: Hashable, CaseIterable {
    case home, reports, ai, tips, profile

    var title: String {
        switch self {
        case .home: return "Главная"
        case .reports: return "Отчёты"
        case .ai: return "MS AI"
        case .tips: return "Бизнес"
        case .profile: return "Кабинет"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house"
        case .reports: return "chart.bar.doc.horizontal"
        case .ai: return "sparkles"
        case .tips: return "chart.line.uptrend.xyaxis"
        case .profile: return "person.crop.circle"
        }
    }

    var activeIcon: String {
        switch self {
        case .home: return "house.fill"
        case .reports: return "chart.bar.doc.horizontal.fill"
        case .ai: return "sparkles"
        case .tips: return "chart.line.uptrend.xyaxis"
        case .profile: return "person.crop.circle.fill"
        }
    }
}

struct RootView: View {
    var body: some View { WorkspaceGate() }
}

struct MainView: View {
    @Environment(ReportStore.self) private var store
    @Environment(ImportFlow.self) private var flow
    @State private var tab: AppTab = .home
    @State private var pickedDocuments: [URL] = []
    @State private var showIntelligence = false
    @State private var showPlans = false
    @Environment(\.scenePhase) private var scenePhase
    private let access = StudioAccess.shared
    @AppStorage(IntelligenceClient.privacyKey) private var intelligencePermission = "unset"
    @State private var showIntelligencePermission = false
    @State private var openLatestAfterAssistant = false
    @State private var uploadAfterAssistant = false

    private var latestReal: SalesReport? { store.reports.first { !$0.isDemo } }
    private var previousReal: SalesReport? {
        guard let r = latestReal else { return nil }
        return store.reports.filter { !$0.isDemo && $0.id != r.id && $0.periodEnd < r.periodStart && Set($0.stores.map(\.name)) == Set(r.stores.map(\.name)) }.max { $0.periodEnd < $1.periodEnd }
    }

    var body: some View {
        @Bindable var flow = flow

        ZStack {
            AmbientBackground()

            VStack(spacing: 0) {
                ZStack {
                    PulseView(tab: $tab).tabContent(active: tab == .home)
                    AnalyticsV2().tabContent(active: tab == .reports)
                    MSAIHubView().tabContent(active: tab == .ai)
                    TipsView().tabContent(active: tab == .tips)
                    ProfileView(tab: $tab).tabContent(active: tab == .profile)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()

                HStack(spacing: 14) {
                    Button {
                        if access.canImport { flow.startImport() } else { showPlans = true }
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "plus").foregroundStyle(Theme.gold)
                            Text(access.canImport ? "Загрузить файл" : "Доступ и тарифы").font(.subheadline.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22))
                        .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Theme.stroke, lineWidth: 0.7))
                    }
                    .buttonStyle(PressableStyle())
                    IntelligenceOrb {
                        Haptics.soft()
                        if access.extended { showIntelligence = true } else { showPlans = true }
                    }
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 6)

                TabBar(tab: $tab) { if access.canImport { flow.startImport() } else { showPlans = true } }
                    .padding(.top, 6)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 4)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if flow.phase != .idle {
                AnalyzingView(phase: flow.phase)
                    .transition(.opacity.combined(with: .scale(scale: 1.05)))
                    .zIndex(10)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: flow.phase)
        .task {
            await access.refresh()
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 60_000_000_000)
                if Task.isCancelled { break }
                if scenePhase == .active { await access.refresh() }
            }
        }
        .onChange(of: scenePhase) { _, value in
            if value == .active { access.tick(); Task { await access.refresh() } }
        }
        .sheet(isPresented: $showPlans) {
            NavigationStack {
                StudioPlansView()
                    .navigationTitle("Тарифы")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Готово") { showPlans = false } } }
            }.preferredColorScheme(.dark)
        }

        .sheet(isPresented: $flow.showPicker, onDismiss: finishDocumentSelection) {
            NativeReportPicker(multiple: flow.mergeSelection) { urls in
                // Keep copied documents until the picker is completely dismissed.
                pickedDocuments = urls
                flow.showPicker = false
            }
            .ignoresSafeArea()
            .interactiveDismissDisabled()
        }
        .sheet(item: $flow.pending) { p in
            MappingView(pending: p) { confirmed in
                flow.build(confirmed, into: store)
            }
        }
        .sheet(isPresented: $showIntelligence, onDismiss: finishAssistant) {
            NavigationStack {
                Group {
                if access.extended {
                VoiceAnalystView(report: latestReal, previous: previousReal,
                    onOpenReport: {
                        openLatestAfterAssistant = true
                        showIntelligence = false
                    },
                    onUpload: {
                        uploadAfterAssistant = true
                        showIntelligence = false
                    })
                .background(Theme.background)
                } else { StudioPlansView() }
                }
                .navigationTitle("MS AI")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Готово") { showIntelligence = false }.foregroundStyle(Theme.gold)
                    }
                }
            }
            .preferredColorScheme(.dark)
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(30)
        }
        .fullScreenCover(item: $flow.presented) { report in
            NavigationStack {
                ReportView(report: report, showsClose: true)
            }
        }
        .alert("Не получилось открыть файл",
               isPresented: Binding(get: { flow.error != nil }, set: { if !$0 { flow.error = nil } })) {
            Button("Понятно", role: .cancel) {}
        } message: {
            Text(flow.error ?? "")
        }
    }
    
    private func finishAssistant() {
        if uploadAfterAssistant {
            uploadAfterAssistant = false
            flow.startImport()
        } else if openLatestAfterAssistant {
            openLatestAfterAssistant = false
            if let report = latestReal { flow.presented = report }
        }
    }

    private func finishDocumentSelection() {
        let urls = pickedDocuments
        pickedDocuments = []
        let merge = flow.mergeSelection
        flow.mergeSelection = false
        guard let first = urls.first else { return }
        if merge { flow.handleMerged(urls, into: store) } else { flow.handlePicked(.success(first), into: store) }
    }

}


// UIKit document picker, in import/copy mode rather than open-in-place mode.
private struct NativeReportPicker: UIViewControllerRepresentable {
    let multiple: Bool
    let onSelection: ([URL]) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onSelection: onSelection)
    }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.data, .spreadsheet, .commaSeparatedText, .tabSeparatedText, .plainText, .xml, .html], asCopy: true)
        picker.allowsMultipleSelection = multiple
        picker.shouldShowFileExtensions = true
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIDocumentPickerViewController, context: Context) {
        context.coordinator.onSelection = onSelection
    }

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        var onSelection: ([URL]) -> Void
        private var finished = false

        init(onSelection: @escaping ([URL]) -> Void) {
            self.onSelection = onSelection
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            finish(urls)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            finish([])
        }

        private func finish(_ urls: [URL]) {
            guard !finished else { return }
            finished = true
            onSelection(urls)
        }
    }
}

private extension View {
    func tabContent(active: Bool) -> some View {
        modifier(StudioTabContent(active: active))
    }
}


private struct StudioTabContent: ViewModifier {
    let active: Bool
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    func body(content: Content) -> some View {
        content.opacity(active ? 1 : 0)
            .scaleEffect(active || reducedMotion ? 1 : 0.99)
            .offset(y: active || reducedMotion ? 0 : 7)
            .allowsHitTesting(active)
            .accessibilityHidden(!active)
            .animation(reducedMotion ? nil : .easeInOut(duration: 0.28), value: active)
    }
}

private struct IntelligenceOrb: View {
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var glowing = false

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(Theme.gold.opacity(glowing ? 0.30 : 0.12))
                    .blur(radius: 9)
                    .scaleEffect(glowing ? 1.16 : 1)
                Circle()
                    .fill(LinearGradient(colors: [Color(red: 1, green: 0.94, blue: 0.76), Theme.gold, Theme.goldDeep, Theme.goldLight],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                Circle()
                    .strokeBorder(LinearGradient(colors: [.white.opacity(0.85), .white.opacity(0.12)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
                Circle().trim(from: 0.54, to: 0.90)
                    .stroke(.white.opacity(0.50), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                    .padding(4)
                Image(systemName: "waveform")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(Color.black.opacity(0.85))
            }
            .frame(width: 56, height: 56)
        }
        .buttonStyle(PressableStyle(scale: 0.93))
        .accessibilityLabel("MS AI")
        .accessibilityHint("Открыть голосового помощника")
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) { glowing = true }
        }
    }
}

// MARK: - Нижняя панель

private struct TabBar: View {
    @Binding var tab: AppTab
    let onUpload: () -> Void
    @Namespace private var ns
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    @State private var iconTriggers: [AppTab: Int] = [:]

    var body: some View {
        glassPanel
    }

    private var controls: some View {
        HStack(spacing: 3) {
            item(.home)
            item(.reports)
            item(.ai)
            item(.tips)
            item(.profile)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 5)
    }

    @ViewBuilder private var glassPanel: some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            controls
                .glassEffect(.regular, in: Capsule())
        } else {
            legacyGlass
        }
        #else
        legacyGlass
        #endif
    }

    private var legacyGlass: some View {
        controls
            .background {
                Capsule()
                    .fill(.ultraThinMaterial)
                    .overlay {
                        Capsule().fill(LinearGradient(
                            colors: [.white.opacity(0.10), .clear, Theme.gold.opacity(0.035)],
                            startPoint: .topLeading, endPoint: .bottomTrailing))
                    }
                    .overlay {
                        Capsule().strokeBorder(LinearGradient(
                            colors: [.white.opacity(0.32), .white.opacity(0.06)],
                            startPoint: .top, endPoint: .bottom), lineWidth: 0.8)
                    }
            }
            .shadow(color: .black.opacity(0.22), radius: 8, y: 3)
    }

    private func item(_ t: AppTab) -> some View {
        let active = tab == t
        return Button {
            Haptics.soft()
            if !reducedMotion { iconTriggers[t, default: 0] += 1 }
            guard tab != t else { return }
            withAnimation(reducedMotion ? nil : Theme.snappy) { tab = t }
        } label: {
            VStack(spacing: 4) {
                StudioTabIcon(tab: t, active: active, trigger: iconTriggers[t, default: 0])
                Text(t.title).font(.system(size: 10, weight: .semibold))
                    .lineLimit(1).minimumScaleFactor(0.75)
            }
            .foregroundStyle(active ? Theme.goldLight : Color.white.opacity(0.75))
            .frame(maxWidth: .infinity)
            .frame(minHeight: 44)
            .padding(.vertical, 2)
            .background {
                if active {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Theme.gold.opacity(0.14))
                        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.white.opacity(0.14), lineWidth: 0.6))
                        .matchedGeometryEffect(id: "tab", in: ns)
                }
            }
        }
        .buttonStyle(PressableStyle(scale: 0.95))
        .accessibilityAddTraits(active ? .isSelected : [])
    }

    private var uploadButton: some View {
        Button(action: onUpload) {
            Image(systemName: "plus")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(.black)
                .frame(width: 46, height: 46)
                .background(Theme.goldGradient, in: Circle())
                .overlay(Circle().strokeBorder(.white.opacity(0.35), lineWidth: 0.8))
                .shadow(color: Theme.gold.opacity(0.2), radius: 5, y: 2)
        }
        .buttonStyle(PressableStyle(scale: 0.9))
        .padding(.horizontal, 3)
        .accessibilityLabel("Загрузить выгрузку")
    }
}

// MARK: - Экран анализа

struct AnalyzingView: View {
    let phase: ImportFlow.Phase
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var spin = false
    private let steps = ["Чтение файлов","Распознавание и проверка данных","Расчёт бизнес-показателей","Подготовка выводов Intelligence","Сохранение отчёта"]
    private var active: Int {
        switch phase {
        case .idle: return 5
        case .reading: return 0
        case .validating: return 1
        case .analyzing: return 2
        case .enriching: return 3
        case .saving: return 4
        }
    }
    var body: some View {
        ZStack {
            Color.black.opacity(0.82).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 16) {
                Text("M.S • ANALYSIS ENGINE").font(.caption2.bold()).tracking(2).foregroundStyle(Theme.gold)
                ZStack {
                    Circle().stroke(Theme.gold.opacity(0.14), lineWidth: 1).frame(width: 132, height: 132)
                    Circle().trim(from: 0, to: 0.3).stroke(Theme.goldGradient, style: StrokeStyle(lineWidth: 3, lineCap: .round)).frame(width: 112, height: 112)
                        .rotationEffect(.degrees(spin ? 360 : 0)).animation(reduced ? nil : .linear(duration: 1.8).repeatForever(autoreverses: false), value: spin)
                    Circle().fill(Theme.goldGradient).frame(width: 74,height: 74)
                    Text("M.S").font(.title2.bold()).foregroundStyle(.black)
                }.frame(maxWidth: .infinity).padding(.vertical, 8)
                Text(active < steps.count ? steps[active] : "Отчёт готов").font(.title2.bold()).contentTransition(.opacity)
                Text("Этап \(min(active+1,steps.count)) из \(steps.count) · фактическое состояние обработки").font(.caption).foregroundStyle(.secondary)
                StudioShareBar(fraction: Double(active) / Double(steps.count))
                ForEach(steps.indices, id: \.self) { i in
                    HStack(spacing: 10) {
                        if i < active { Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.success) }
                        else if i == active { ProgressView().tint(Theme.gold) }
                        else { Image(systemName: "circle").foregroundStyle(.secondary) }
                        Text(steps[i]).font(.subheadline).foregroundStyle(i <= active ? Color.primary : Color.secondary)
                    }.padding(.vertical, 3)
                }
                Text("Продолжительность зависит от размера таблиц.").font(.caption2).foregroundStyle(.secondary)
            }.padding(24).frame(maxWidth: 350).background(Theme.card, in: RoundedRectangle(cornerRadius: 28))
                .overlay(RoundedRectangle(cornerRadius: 28).stroke(Theme.gold.opacity(0.3))).padding(18)
        }.onAppear { spin = !reduced }.animation(reduced ? nil : .easeInOut(duration: 0.2), value: active)
    }
}
