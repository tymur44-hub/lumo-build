import SwiftUI
import UIKit
import UniformTypeIdentifiers

enum AppTab: Hashable, CaseIterable {
    case home, reports, tips, profile

    var title: String {
        switch self {
        case .home: return "Главная"
        case .reports: return "Отчёты"
        case .tips: return "Бизнес"
        case .profile: return "Кабинет"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house"
        case .reports: return "chart.bar.doc.horizontal"
        case .tips: return "chart.line.uptrend.xyaxis"
        case .profile: return "person.crop.circle"
        }
    }

    var activeIcon: String {
        switch self {
        case .home: return "house.fill"
        case .reports: return "chart.bar.doc.horizontal.fill"
        case .tips: return "chart.line.uptrend.xyaxis"
        case .profile: return "person.crop.circle.fill"
        }
    }
}

struct RootView: View {
    @Environment(ProfileStore.self) private var profile

    var body: some View {
        ZStack {
            if profile.onboarded {
                MainView()
                    .transition(.asymmetric(insertion: .opacity.combined(with: .scale(scale: 1.04)), removal: .opacity))
            } else {
                OnboardingView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.5), value: profile.onboarded)
    }
}

struct MainView: View {
    @Environment(ReportStore.self) private var store
    @Environment(ImportFlow.self) private var flow
    @State private var tab: AppTab = .home
    @State private var pickedDocument: URL?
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
                    DashboardView(tab: $tab).tabContent(active: tab == .home)
                    ReportsListView().tabContent(active: tab == .reports)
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
        .onAppear {
            if intelligencePermission == "unset" { showIntelligencePermission = true }
        }
        .alert("Включить M.S Intelligence?", isPresented: $showIntelligencePermission) {
            Button("Включить") { intelligencePermission = "allowed" }
            Button("Только на устройстве", role: .cancel) { intelligencePermission = "denied" }
        } message: {
            Text("Для расширенного анализа на обработку отправляются рассчитанные показатели, названия товаров, необходимые сведения о продажах и заданные вопросы. Исходные файлы остаются на iPhone. Разрешение можно изменить в Intelligence.")
        }
        .sheet(isPresented: $flow.showPicker, onDismiss: finishDocumentSelection) {
            NativeReportPicker { url in
                // Keep the copied URL until the picker is completely dismissed.
                pickedDocument = url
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
                .navigationTitle("M.S Intelligence")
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
        guard let url = pickedDocument else { return }
        pickedDocument = nil
        flow.handlePicked(.success(url), into: store)
    }

}


// UIKit document picker, in import/copy mode rather than open-in-place mode.
private struct NativeReportPicker: UIViewControllerRepresentable {
    let onSelection: (URL?) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onSelection: onSelection)
    }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.data, .spreadsheet, .commaSeparatedText, .tabSeparatedText, .plainText, .xml, .html], asCopy: true)
        picker.allowsMultipleSelection = false
        picker.shouldShowFileExtensions = true
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIDocumentPickerViewController, context: Context) {
        context.coordinator.onSelection = onSelection
    }

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        var onSelection: (URL?) -> Void
        private var finished = false

        init(onSelection: @escaping (URL?) -> Void) {
            self.onSelection = onSelection
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            finish(urls.first)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            finish(nil)
        }

        private func finish(_ url: URL?) {
            guard !finished else { return }
            finished = true
            onSelection(url)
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
        .accessibilityLabel("M.S Intelligence")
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

    private var steps: [String] {
        phase == .reading
            ? ["Открываем файл", "Ищем строку заголовков", "Определяем столбцы"]
            : ["Считаем выручку и чеки", "Разбираем часы и дни недели", "Сравниваем точки и позиции", "Формируем аналитические выводы"]
    }

    @State private var done = 0
    @State private var spin = false
    @Environment(\.accessibilityReduceMotion) private var reducedMotion

    var body: some View {
        ZStack {
            Color.black.opacity(0.72).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 14) {
                    ZStack {
                        Circle().stroke(Theme.stroke, lineWidth: 4)
                        Circle()
                            .trim(from: 0, to: 0.28)
                            .stroke(Theme.goldGradient, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                            .rotationEffect(.degrees(spin ? 360 : 0))
                            .animation(reducedMotion ? nil : .linear(duration: 1).repeatForever(autoreverses: false), value: spin)
                        Image(systemName: phase == .reading ? "doc.text" : "chart.bar.xaxis")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(Theme.gold)
                    }
                    .frame(width: 48, height: 48)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(phase == .reading ? "Читаем файл" : "Анализируем продажи")
                            .font(.system(.headline, design: .rounded))
                        Text("M.S Intelligence готовит отчёт")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    ForEach(steps.indices, id: \.self) { i in
                        HStack(spacing: 10) {
                            ZStack {
                                if i < done {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(Theme.success)
                                        .transition(.scale.combined(with: .opacity))
                                } else if i == done {
                                    ProgressView().controlSize(.mini).tint(Theme.gold)
                                } else {
                                    Circle().stroke(Theme.stroke, lineWidth: 1.5).frame(width: 14, height: 14)
                                }
                            }
                            .frame(width: 18)
                            Text("> " + steps[i])
                                .font(.system(.footnote, design: .monospaced))
                                .foregroundStyle(i <= done ? Color.white : Color.white.opacity(0.35))
                        }
                    }
                }
                .padding(14)
                .background(Color.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .padding(22)
            .frame(maxWidth: 340)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(Theme.gold.opacity(0.25)))
            .shadow(color: Theme.gold.opacity(0.15), radius: 30)
            .padding(24)
        }
        .onAppear { spin = !reducedMotion }
        .task(id: phase) {
            done = 0
            for i in 1...steps.count {
                do { try await Task.sleep(nanoseconds: 550_000_000) } catch { return }
                guard !Task.isCancelled else { return }
                withAnimation(reducedMotion ? nil : Theme.snappy) { done = i }
                Haptics.soft()
            }
        }
    }
}
