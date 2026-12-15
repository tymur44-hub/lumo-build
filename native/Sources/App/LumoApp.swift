import SwiftUI
import UIKit
import UserNotifications
import AVFoundation

@main
struct LumoApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var model = AppModel.shared
    @StateObject private var calls = CallManager.shared
    @StateObject private var look = Appearance.shared
    @Environment(\.scenePhase) private var phase
    @AppStorage("lm_lang") private var lang = "ru"

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .environmentObject(calls)
                .environmentObject(look)
                .preferredColorScheme(look.scheme)
                .environment(\.locale, Locale(identifier: lang))
                .tint(Theme.a1)
                .id("\(look.version)-\(lang)")
                .fullScreenCover(item: $model.miniApp) { MiniAppView(req: $0).environmentObject(model).environmentObject(look) }
                .onOpenURL { url in handle(url) }
                .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { KeyboardDismiss.shared.install() } }
                .overlay(alignment: .top) {
                    if let b = model.banner {
                        IncomingBannerView(banner: b).environmentObject(model)
                            .padding(.top, 6)
                            .id(b.id)
                    }
                }
                .animation(.spring(response: 0.35, dampingFraction: 0.85), value: model.banner)
                .overlay { LumoPeekHost().environmentObject(model).environmentObject(calls).environmentObject(look) }
                .overlay { LockOverlayView() }
                .overlay {
                    if let b = model.myBan, model.loggedIn {
                        BannedScreen(ban: b).environmentObject(model).environmentObject(look)
                            .transition(.opacity.combined(with: .scale(scale: 1.04)))
                    }
                }
                .buttonStyle(BouncyButtonStyle())
        }
        .onChange(of: phase) { p in
            if p == .active { model.scenePhase(true); ExtraStore.shared.scene(active: true); Task { await RemoteConfig.shared.refresh() } }
            if p == .active { _ = NetType.shared; _ = NetStats.shared; DispatchQueue.global(qos: .background).async { DeviceStorage.trim() } }
            if p == .active, model.loggedIn { Task { await PhoneStore.shared.syncIfAllowed(minGap: 600) } }
            else if p == .background { model.scenePhase(false); ExtraStore.shared.scene(active: false) }
        }
    }

    private func handle(_ url: URL) {
        let s = url.absoluteString
        if let r = s.range(of: #"#@([a-zA-Z0-9_]{3,32})"#, options: .regularExpression) {
            let u = String(s[r].dropFirst(2))
            Task { await model.openByUsername(u) }
        }
        if let r = s.range(of: #"#\+([a-zA-Z0-9]{12,24})"#, options: .regularExpression) {
            let code = String(s[r].dropFirst(2))
            Task { await model.joinByCode(code) }
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        CrashReporter.shared.start()
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
        _ = CallManager.shared
        let nav = UINavigationBarAppearance()
        nav.configureWithOpaqueBackground()
        nav.backgroundColor = UIColor { t in t.userInterfaceStyle == .dark ? UIColor(hex: 0x13142a) : UIColor(hex: 0xffffff) }
        nav.shadowColor = .clear
        nav.titleTextAttributes = [.foregroundColor: UIColor { t in t.userInterfaceStyle == .dark ? UIColor(hex: 0xeef0ff) : UIColor(hex: 0x14163a) }]
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav
        return true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        Task { @MainActor in APNsDiagnostics.shared.registered(deviceToken) }
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        let detail = (error as NSError).localizedDescription
        let code = (error as NSError).code
        Task { @MainActor in APNsDiagnostics.shared.failed(detail: detail, code: code) }
    }

    // приложение открыто: в открытом чате уведомление не показываем, в остальных — баннер
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        Task { @MainActor in
            // приложение открыто: системное уведомление не показываем совсем —
            // о новом сообщении сообщает собственный баннер Lumo, о звонке — экран звонка
            if UIApplication.shared.applicationState == .active { completionHandler([]); return }
            let isCall = notification.request.identifier.hasPrefix("call-")
            completionHandler(isCall ? [.banner, .sound, .list] : [.banner, .list])
        }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let chat = response.notification.request.content.userInfo["chat"] as? String
        let msg = response.notification.request.content.userInfo["msg"] as? Int
        Task { @MainActor in
            // напоминание «Ответить позже» — открыть чат на этом сообщении и сразу ответить
            if let c = chat, let m = msg { AppModel.shared.pendingReply = PendingReply(chat: c, msg: m) }
            if let c = chat { AppModel.shared.open(c) }
            completionHandler()
        }
    }
}

struct RootView: View {
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var calls: CallManager
    @ObservedObject private var phones = PhoneStore.shared
    @AppStorage("lm_perms_done") private var permsDone = false
    @ObservedObject private var savedAccounts = Accounts.shared
    @ObservedObject private var rc = RemoteConfig.shared
    @Environment(\.scenePhase) private var themePhase

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            if model.loggedIn { MainView() } else {
                LoginGate()
                if let a = savedAccounts.list.first {
                    VStack { HStack { Button { Task { await model.switchAccount(a.id) } } label: { Text("‹ Вернуться в аккаунт").font(.system(size: 16, weight: .semibold)).foregroundColor(Theme.a1) }.padding(14); Spacer() }; Spacer() }
                }
            }
            Color.clear.frame(width: 0, height: 0).fullScreenCover(item: Binding(get: { model.storyOpen.map { IdentifiedString(value: $0) } }, set: { model.storyOpen = $0?.value })) { s in StoryViewer(startUser: s.value).environmentObject(model) }
            if model.loggedIn && phones.loaded && phones.status == "required" {
                PhoneAuthView(mode: .bind, required: true).transition(.opacity)
            }
            AccountFlipOverlay()
            PlaqueOverlay()
            if !permsDone { PermissionsView { withAnimation(Motion.snappy) { permsDone = true } }.transition(.opacity) }
            MiniNoteOverlay()
            if rc.needsUpdate { UpdateRequiredScreen().transition(.opacity).zIndex(10) }
            if let t = model.toast {
                VStack {
                    Spacer()
                    Text(t)
                        .font(.subheadline.weight(.semibold))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16).padding(.vertical, 11)
                        .background(Theme.panel, in: Capsule())
                        .padding(.horizontal, 24)
                        .padding(.bottom, 100)
                }
                .transition(.opacity)
                .allowsHitTesting(false)
            }
        }
        .task(id: themePhase) {
            guard themePhase == .active else { return }
            while !Task.isCancelled { await rc.refresh(); try? await Task.sleep(nanoseconds: 60_000_000_000) }
        }
        .animation(.easeInOut(duration: 0.2), value: model.toast)
        .fullScreenCover(isPresented: $calls.showUI) { CallView().environmentObject(calls) }
        .overlay { MiniCallOverlay().environmentObject(calls) }
        .modifier(E2ESheets())
        .modifier(DNDSummaryModifier())
        .modifier(StreakCelebrationModifier())
        .modifier(GroupCallHostModifier())
        .modifier(GameHostModifier())
        .sheet(isPresented: Binding(get: { model.loggedIn && phones.loaded && permsDone && !phones.reminderShown && (phones.status == "remind" || phones.status == "skipped") },
                                    set: { if !$0 { phones.reminderShown = true } })) { PhoneReminderSheet() }
        .task {
            if let d = ProcessInfo.processInfo.environment["LUMO_SNAPSHOT"] { model.loadDemo(d); return }
            await model.start()
        }
    }
}

/// iPad: правая часть — открытый чат или заглушка
struct ChatDetail: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        NavigationStack {
            if let id = model.path.last {
                ChatView(chatId: id, pushed: false).id(id)
                    .background(SwipeBackInstaller().frame(width: 0, height: 0))
            } else {
                ZStack {
                    Theme.chatBg.ignoresSafeArea()
                    VStack(spacing: 12) {
                        Image(systemName: "bubble.left.and.bubble.right").font(.system(size: 54)).foregroundColor(Theme.muted)
                        Text("Выберите чат, чтобы начать общение").font(.headline).foregroundColor(Theme.muted)
                    }
                }
                .toolbar(.hidden, for: .navigationBar)
            }
        }
    }
}

struct BrowserURL: Identifiable { let url: URL; var id: String { url.absoluteString } }

struct MainView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.horizontalSizeClass) private var hsc
    @ObservedObject private var browser = InAppBrowser.shared

    private var split: Bool { hsc == .regular && model.tab == .chats }

    private var tabBarVisible: Bool {
        switch model.tab {
        case .chats: return model.path.isEmpty && !model.chatSearchActive
        case .contacts: return model.contactsPath.isEmpty
        case .calls: return true
        case .settings: return model.settingsPath.isEmpty || model.settingsPath.last == .wallet || model.settingsPath.last == .premium
        }
    }

    var body: some View {
        rootBody
            .fullScreenCover(item: Binding(get: { browser.url.map { BrowserURL(url: $0) } }, set: { browser.url = $0?.url })) { b in
                WebBrowserView(initial: b.url) { browser.url = nil }
            }
    }

    @ViewBuilder private var rootBody: some View {
        if split {
            HStack(spacing: 0) {
                ZStack(alignment: .bottom) {
                    ChatListView(sidebar: true)
                    FloatingTabBar(tab: $model.tab,
                                   chatsBadge: model.chats.filter { !$0.muted }.reduce(0) { $0 + $1.unread },
                                   settingsBadge: 0)
                        .padding(.bottom, 4)
                }
                .frame(width: 370)
                Rectangle().fill(Theme.line).frame(width: 1).ignoresSafeArea()
                ChatDetail()
            }
        } else {
            phoneBody
        }
    }

    private var phoneBody: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                if model.tab != .chats { VoicePlaybackBar() }
                // The chat list owns its decoration inside its NavigationStack.
                // Do not resize the navigation host during a push or interactive pop.
                if model.tab != .chats && tabBarVisible && (model.tab != .settings || model.settingsPath.isEmpty) { SeasonalHeader() }
                Group {
                    switch model.tab {
                    case .chats: ChatListView()
                    case .contacts: ContactsView(path: $model.contactsPath)
                    case .calls: NavigationStack { CallsView().navigationBarTitleDisplayMode(.inline) }
                    case .settings: SettingsView(path: $model.settingsPath)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .id(model.tab)
            .transition(.opacity)
            .animation(.easeInOut(duration: 0.16), value: model.tab)
            if tabBarVisible {
                FloatingTabBar(tab: $model.tab,
                               chatsBadge: model.chats.filter { !$0.muted }.reduce(0) { $0 + $1.unread },
                               settingsBadge: 0)
                    .padding(.bottom, 4)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.16), value: model.tab)
        .animation(.easeInOut(duration: 0.2), value: tabBarVisible)
    }
}
