import SwiftUI

struct ProfileView: View {
    @Binding var tab: AppTab
    @Environment(ProfileStore.self) private var profileStore
    @Environment(ReportStore.self) private var store
    @Environment(ImportFlow.self) private var flow
    @State private var editing = false
    @State private var showPlans = false
    private let access = StudioAccess.shared
    @State private var confirmDeleteAll = false
    @State private var confirmReset = false
    @State private var tutorial = false
    @State private var voiceSettings = false
    @State private var biometric = false
    @State private var saveError = ""
    @State private var preferencesV2 = false
    @State private var dataV2 = false
    private let account = WorkspaceAccount.shared

    private var profile: UserProfile { profileStore.profile }

    var body: some View {
        @Bindable var profileStore = profileStore

        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    MS2Heading(brand: "M.S • WORKSPACE 2.0", title: "Личный кабинет", subtitle: "Ваш аккаунт и организация")
                    header.studioEntrance(0, style: .focus)
                    stats.appear(1)
                    goal.appear(2)

                    settingsGroup("Организация") {
                        row("Моя организация", icon: "building.2", value: profile.shopName) { editing = true }
                        divider
                        row("Расположение", icon: "mappin.circle", value: [profile.city, profile.country ?? ""].filter { !$0.isEmpty }.joined(separator: ", ")) { editing = true }
                        divider
                        row("Мои точки", icon: "storefront", value: profile.points == 0 ? "Онлайн" : String(profile.points)) { editing = true }
                    }.studioEntrance(2, style: .slide)
                    Button { showPlans = true } label: {
                        MembershipCardV2(plan: access.plan, title: access.title, subtitle: access.plan != nil ? (access.expiresAt.map { "До " + $0.formatted(date: .abbreviated, time: .omitted) } ?? "Проверка доступа") : (access.ready ? "Осталось \(access.remaining) дней" : "Проверяем доступ"))
                    }.buttonStyle(PressableStyle()).studioEntrance(2, style: .focus)
                    Button("Управлять подпиской") { showPlans = true }.buttonStyle(GhostButtonStyle())
                    settingsGroup("Отчёты") {
                        row("Новый отчёт", icon: "plus.viewfinder") { flow.startImport() }
                        divider
                        row("Пример отчёта", icon: "play.rectangle") { flow.showDemo() }
                        divider
                        row("Все отчёты", icon: "tray.full", value: "\(store.reports.count)") {
                            withAnimation(Theme.snappy) { tab = .reports }
                        }
                    }
                    .appear(3)

                    settingsGroup("Настройки") {
                        HStack(spacing: 12) {
                            icon("hand.tap")
                            Toggle("Тактильный отклик", isOn: $profileStore.haptics)
                                .tint(Theme.gold)
                        }
                        .padding(.vertical, 10)
                        divider
                        row("Изменить профиль", icon: "pencil") { editing = true }
                        divider
                        row("Голос Intelligence", icon: "waveform") { voiceSettings = true }
                        divider
                        row("Персонализация", icon: "slider.horizontal.3") { preferencesV2 = true }
                        divider
                        HStack(spacing: 12) {
                            icon("faceid")
                            Toggle("Вход с Face ID", isOn: Binding(get: { biometric }, set: { value in
                                Task { if await account.enableFaceID(value) { biometric = value } }
                            })).tint(Theme.gold)
                        }.padding(.vertical, 10)
                        if !account.error.isEmpty { Text(account.error).font(.caption).foregroundStyle(Theme.danger) }
                    }
                    .appear(4)

                    settingsGroup("Помощь") {
                        row("Повторить знакомство", icon: "play.circle") { tutorial = true }
                        divider
                        row("Полный разбор от M.S", icon: "paperplane") {
                            open("https://t.me/ms_sales_report_bot")
                        }
                        divider
                        row("Какие кассы подходят", icon: "questionmark.circle") {
                            withAnimation(Theme.snappy) { tab = .tips }
                        }
                    }
                    .appear(5)

                    settingsGroup("Данные и безопасность") {
                        row("Хранение отчётов и проектов", icon: "externaldrive") { dataV2 = true }
                        divider
                        row("Удалить все отчёты", icon: "trash", destructive: true) { confirmDeleteAll = true }
                        divider
                        row("Выйти из аккаунта", icon: "rectangle.portrait.and.arrow.right", destructive: true) { confirmReset = true }
                    }
                    .appear(6)

                    VStack(spacing: 4) {
                        Text("M.S Отчёт \(Bundle.main.appVersion)")
                        Label("Отчёты и 3D-проект хранятся на iPhone", systemImage: "lock.fill")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showPlans) {
                NavigationStack {
                    StudioPlansView().navigationTitle("Тарифы").navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Готово") { showPlans = false } } }
                }.preferredColorScheme(.dark)
            }
            .onAppear { biometric = account.faceIDEnabled }
            .sheet(isPresented: $preferencesV2) { MS2Sheet(title: "Персонализация") { WorkspacePreferencesV2() } }
            .sheet(isPresented: $dataV2) { MS2Sheet(title: "Данные") { WorkspaceDataV2(count: store.reports.count) } }
            .sheet(isPresented: $voiceSettings) {
                NavigationStack { ScrollView { WorkspaceVoiceSettings().padding(24) }.background(Theme.background).navigationTitle("Голос Intelligence").toolbar { ToolbarItem(placement: .cancellationAction) { Button("Готово") { voiceSettings = false } } } }.preferredColorScheme(.dark)
            }
            .fullScreenCover(isPresented: $tutorial) {
                WorkspaceTutorial(name: profile.name, industry: profile.industry ?? "Другое") { tutorial = false; Task { _ = await account.save(tutorial: true) } }
            }
            .sheet(isPresented: $editing) {
                EditProfileView(profile: profile) { updated in
                    Task {
                        if await account.save(updated) {
                            withAnimation(Theme.spring) { profileStore.profile = updated }
                            Haptics.success()
                        } else { saveError = account.error }
                    }
                }
            }
            .confirmationDialog("Удалить все отчёты?", isPresented: $confirmDeleteAll, titleVisibility: .visible) {
                Button("Удалить \(store.reports.count)", role: .destructive) {
                    withAnimation(Theme.spring) { store.deleteAll() }
                    Haptics.warning()
                }
            } message: {
                Text("Это действие нельзя отменить.")
            }
            .alert("Не удалось сохранить", isPresented: Binding(get: { !saveError.isEmpty }, set: { if !$0 { saveError = "" } })) { Button("OK") { saveError = "" } } message: { Text(saveError) }
            .confirmationDialog("Выйти из аккаунта?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Выйти", role: .destructive) {
                    Haptics.warning()
                    StudioNarrator.shared.stop(immediate: true)
                    account.signOut()
                }
            } message: {
                Text("Ваши отчёты останутся в этом аккаунте на iPhone. Для доступа войдите снова.")
            }
        }
    }

    // MARK: Шапка

    private var header: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .stroke(Theme.goldGradient, lineWidth: 2)
                    .frame(width: 104, height: 104)
                    .opacity(0.6)
                AvatarView(initials: profile.initials, size: 88)
            }
            VStack(spacing: 4) {
                Text(profile.displayName)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                let line = [profile.shopName, profile.city].filter { !$0.isEmpty }.joined(separator: " · ")
                if !line.isEmpty {
                    Text(line).font(.subheadline).foregroundStyle(.secondary)
                }
                Text(profile.role ?? "Пользователь").font(.caption).foregroundStyle(.secondary)
                Text(account.email).font(.caption).foregroundStyle(.secondary)
                Text("В M.S \(Fmt.ago(profile.createdAt).replacingOccurrences(of: " назад", with: ""))")
                    .font(.caption)
                    .foregroundStyle(Theme.gold)
            }
            Button {
                Haptics.tap()
                editing = true
            } label: {
                Label("Редактировать", systemImage: "pencil")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Theme.cardRaised, in: Capsule())
                    .overlay(Capsule().stroke(Theme.stroke))
            }
            .buttonStyle(PressableStyle())
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .background {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(LinearGradient(colors: [Theme.gold.opacity(0.18), Theme.card], startPoint: .top, endPoint: .bottom))
        }
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(Theme.gold.opacity(0.22)))
    }

    private var stats: some View {
        HStack(spacing: 10) {
            statTile("Отчётов", value: Double(store.reports.count), format: Fmt.int, icon: "doc.on.doc")
            statTile("Найдено", value: store.totalFoundPerMonth, format: { Fmt.compact($0) + " ₽" }, icon: "rublesign.circle", caption: "в месяц")
            statTile("Точек", value: Double(profile.points), format: Fmt.int, icon: "building.2")
        }
    }

    private func statTile(_ title: String, value: Double, format: @escaping (Double) -> String, icon: String, caption: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.gold)
            CountingText(value: value, format: format)
                .font(.system(.title3, design: .rounded).weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(caption.map { "\(title) \($0)" } ?? title)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .card(radius: 18, padding: 12)
    }

    private var goal: some View {
        let goal = profile.monthlyGoal
        let monthRevenue = store.latest.map { $0.revenue * $0.monthFactor } ?? 0
        let progress = goal > 0 ? monthRevenue / goal : 0
        return HStack(spacing: 16) {
            ZStack {
                ProgressRing(progress: progress, lineWidth: 8)
                Image(systemName: "target")
                    .font(.title3)
                    .foregroundStyle(Theme.gold)
            }
            .frame(width: 62, height: 62)
            VStack(alignment: .leading, spacing: 4) {
                Text("Цель по выручке").font(.caption).foregroundStyle(.secondary)
                if goal > 0 {
                    Text(Fmt.rub(goal) + " в месяц").font(.system(.headline, design: .rounded))
                    Text(store.latest == nil ? "Загрузите отчёт, чтобы увидеть прогресс" : "Темп по последнему отчёту: \(Fmt.pct(progress))")
                        .font(.caption)
                        .foregroundStyle(progress >= 1 ? Theme.success : Color.secondary)
                } else {
                    Text("Не задана").font(.headline)
                    Text("Задайте цель, чтобы следить за темпом").font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
            Button {
                Haptics.tap()
                editing = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .foregroundStyle(Theme.gold)
                    .frame(width: 36, height: 36)
                    .background(Theme.gold.opacity(0.12), in: Circle())
            }
            .buttonStyle(PressableStyle(scale: 0.9))
        }
        .card(radius: 22, padding: 16)
    }

    // MARK: Группы настроек

    private func settingsGroup<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.leading, 6)
            VStack(spacing: 0) { content() }
                .padding(.horizontal, 14)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Theme.stroke))
        }
    }

    private var divider: some View {
        Rectangle().fill(Theme.stroke).frame(height: 1).padding(.leading, 44)
    }

    private func icon(_ name: String, destructive: Bool = false) -> some View {
        Image(systemName: name)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(destructive ? Theme.danger : Theme.gold)
            .frame(width: 32, height: 32)
            .background((destructive ? Theme.danger : Theme.gold).opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    private func row(_ title: String, icon name: String, value: String? = nil, destructive: Bool = false, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            HStack(spacing: 12) {
                icon(name, destructive: destructive)
                Text(title)
                    .foregroundStyle(destructive ? Theme.danger : .white)
                Spacer()
                if let value {
                    Text(value).foregroundStyle(.secondary)
                }
                if !destructive {
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.98))
    }

    private func open(_ s: String) {
        if let url = URL(string: s) { UIApplication.shared.open(url) }
    }
}

extension Bundle {
    var appVersion: String {
        let v = infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(v) (\(b))"
    }
}

// MARK: - Редактирование профиля

struct EditProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft: UserProfile
    let onSave: (UserProfile) -> Void

    init(profile: UserProfile, onSave: @escaping (UserProfile) -> Void) {
        _draft = State(initialValue: profile)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        AvatarView(initials: draft.initials, size: 76)
                            .animation(Theme.snappy, value: draft.initials)
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }
                Section("О вас") {
                    TextField("Имя", text: $draft.name)
                    TextField("Название организации", text: $draft.shopName)
                    TextField("Сфера деятельности", text: Binding(get: { draft.industry ?? "Другое" }, set: { draft.industry = $0 }))
                    TextField("Должность", text: Binding(get: { draft.role ?? "Владелец бизнеса" }, set: { draft.role = $0 }))
                    TextField("Страна", text: Binding(get: { draft.country ?? "Россия" }, set: { draft.country = $0 }))
                    TextField("Город", text: $draft.city)
                }
                Section {
                    Stepper("Точек: \(draft.points)", value: $draft.points, in: 0...100000)
                    HStack {
                        Text("Цель в месяц")
                        Spacer()
                        TextField("0", value: $draft.monthlyGoal, format: .number)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                        Text("₽").foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Бизнес")
                } footer: {
                    Text("Цель сравнивается с темпом выручки из последнего отчёта.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .navigationTitle("Профиль")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") {
                        onSave(draft)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.large])
    }
}
