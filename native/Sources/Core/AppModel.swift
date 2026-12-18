import SwiftUI
import Combine
import Contacts
import UIKit
import AudioToolbox

enum AppTab: Hashable { case contacts, chats, calls, settings }

/// Состояние приложения: вход, чаты, сообщения, живые обновления, уведомления
@MainActor
final class AppModel: ObservableObject {
    /// прогресс загрузки истории 0…1, nil — ничего не грузится
    @Published var storyUpload: Double?
    @Published var uploadProgress: [Int: Double] = [:]
    @Published var uploadBytes: [Int: Int] = [:]
    static let shared = AppModel()

    @Published var loggedIn: Bool
    @Published var me: Profile?
    /// мой аккаунт заблокирован администрацией — показываем окно блокировки
    @Published var myBan: BanInfo?
    private var banLoop: Task<Void, Never>?
    @Published var chats: [ChatItem] = []
    /// непросмотренные реакции на мои сообщения, по чатам (как в Telegram: «Реакция ... на Ваше сообщение» и сердечко в списке)
    @Published var unseenReact: [String: UnseenReaction] = [:]
    @Published var chatsLoaded = false
    private(set) var messageFeedRevision: UInt64 = 0
    @Published var messages: [String: [Message]] = [:] {
        didSet { messageFeedRevision &+= 1 }
    }
    @Published var hasMore: [String: Bool] = [:]
    @Published var profiles: [String: Profile] = [:]
    @Published var chatSearchActive = false
    @Published var path: [String] = []
    /// открыть чат на сообщении и сразу ответить на него («Ответить позже»)
    @Published var pendingReply: PendingReply?
    /// перейти к сообщению после открытия чата (шкатулка капсул)
    @Published var pendingJump: Int?
    /// Строка сверху, как в Telegram: «Соединение…» / «Обновление…»; nil — всё в порядке
    @Published var netStatus: String?
    private var netTask: Task<Void, Never>?
    @Published var contactsPath: [String] = []
    @Published var settingsPath: [SettingsPage] = []
    @Published var callsPath: [String] = []
    @Published var tab: AppTab = .chats
    @Published var toast: String?
    /// Баннер нового сообщения внутри приложения (как в Telegram): показывается, даже если
    /// системные уведомления не разрешены — не зависит от разрешения на Notification
    @Published var banner: IncomingBanner?
    @Published var peekRequest: PeekRequest?
    func showPeek(_ chatId: String, folder: String? = nil, fromBanner: Bool = false) {
        guard loggedIn, chat(chatId) != nil, peekRequest == nil else { return }
        guard !(ExtraStore.shared.hasLock && ExtraStore.shared.locked) else { return }
        bannerTask?.cancel(); banner = nil
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        peekRequest = PeekRequest(chatId: chatId, folder: folder, fromBanner: fromBanner)
    }
    func holdBanner() { bannerTask?.cancel() }
    private var bannerTask: Task<Void, Never>?
    func showBanner(_ b: IncomingBanner) {
        bannerTask?.cancel()
        banner = b
        bannerTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            if !Task.isCancelled { self.banner = nil }
        }
    }
    /// Открытое мини-приложение бота
    @Published var miniApp: MiniAppReq?
    /// Кнопка мини-приложения у бота: id бота → [текст, адрес] (пустой массив — нет кнопки)
    @Published var botMenus: [String: [String]] = [:]

    func loadBotMenu(_ botId: String) async {
        if botMenus[botId] != nil { return }
        let j = (try? await API.shared.rpc("lm_bot_info", ["p_id": botId])) as? [String: Any]
        if let u = j?["web_app_url"] as? String, !u.isEmpty { botMenus[botId] = [(j?["menu_text"] as? String) ?? "Открыть", u] }
        else { botMenus[botId] = [] }
    }

    /// «Создать бота»: открывает конструктор в BotFather
    func openBotFather() async {
        let r = await search("botfather").first { $0.username == "botfather" }
        guard let r else { say("Конструктор ботов пока недоступен"); return }
        miniApp = MiniAppReq(botId: r.id, url: nil)
    }

    @Published var contacts: [String] = []
    @Published var aliases: [String: String] = [:]
    @Published var contactNotes: [String: String] = [:]
    @Published var contactPhotos: [String: String] = [:]
    @Published var blockedByMe: Set<String> = []
    @Published var blockedMe: Set<String> = []
    private(set) var reactions: [Int: [Reaction]] = [:]
    let reactionChanges = PassthroughSubject<Int, Never>()
    private var reactionRevision: [Int: UUID] = [:]
    private var pendingReactions: [Int: Int] = [:]

    private func sameReactions(_ lhs: [Reaction], _ rhs: [Reaction]) -> Bool {
        guard lhs.count == rhs.count else { return false }
        // Server ordering is unspecified. Compare without reordering the current UI.
        func key(_ r: Reaction) -> String { r.userId + "|" + r.emoji + (r.extra ? "|1" : "|0") }
        return lhs.map(key).sorted() == rhs.map(key).sorted()
    }

    private func updateReactionList(_ id: Int, _ list: [Reaction]) {
        guard !sameReactions(reactions[id] ?? [], list) else { return }
        reactionRevision[id] = UUID()
        reactions[id] = list
        reactionChanges.send(id)
    }

    private func replaceReactions(_ next: [Int: [Reaction]]) {
        let changed = Set(reactions.keys).union(next.keys).filter { !sameReactions(reactions[$0] ?? [], next[$0] ?? []) }
        reactions = next
        for id in changed { reactionChanges.send(id) }
    }
    /// Удалённые только у меня
    var hidden = Set<Int>()
    @Published var typing: [String: [String: String]] = [:]
    @Published var online: Set<String> = []
    private var departures: [String: Date] = [:]
    @Published var stories: [StoryGroup] = []
    @Published var storyOpen: String?
    private var storyTask: Task<Void, Never>?
    @Published var calls: [Message] = []
    @Published var botName: String?
    @Published var tgLinked = false
    @Published var staffRole: String?

    var openChatId: String? {
        didSet { if oldValue != openChatId { syncTypingChannels() } }
    }
    private(set) var isActive = true
    private var backgroundSince: Date?
    private var recoveringBackgroundMessages = false
    private var started = false
    private var reloadTask: Task<Void, Never>?
    private var presenceTimer: Timer?
    private var storiesTimer: Timer?
    private var notified = Set<Int>()
    private var otherAccountsTask: Task<Void, Never>?

    private func watchOtherAccounts() {
        otherAccountsTask?.cancel()
        otherAccountsTask = Task { @MainActor [weak self] in
            while !Task.isCancelled, let model = self, model.loggedIn, let active = model.myId {
                for account in Accounts.shared.list where account.id != active {
                    guard !Task.isCancelled, active == model.myId else { return }
                    await model.pollInbox(account)
                }
                try? await Task.sleep(nanoseconds: 12_000_000_000)
            }
        }
    }

    private func pollInbox(_ account: SavedAccount) async {
        let owner = account.id
        func valid() -> Bool {
            !Task.isCancelled && myId != owner && Accounts.shared.list.contains { $0.id == owner }
        }
        guard valid(), account.session.userId == owner else { return }
        var session = account.session
        let key = "lm_inbox_" + owner
        let defaults = UserDefaults.standard
        if defaults.object(forKey: key) == nil { defaults.set(Date().timeIntervalSince1970, forKey: key) }
        let since = defaults.double(forKey: key)
        if session.expiresAt < Date().timeIntervalSince1970 + 60 {
            guard let json = try? await API.shared.raw("POST", "/auth/v1/token",
                query: [URLQueryItem(name: "grant_type", value: "refresh_token")],
                body: ["refresh_token": session.refreshToken], auth: false) as? JSON,
                valid(), json.dict("user").str("id") == owner,
                Accounts.shared.list.first(where: { $0.id == owner })?.session.refreshToken == session.refreshToken,
                let token = json.str("access_token"), let refresh = json.str("refresh_token") else { return }
            session = AuthSession(accessToken: token, refreshToken: refresh,
                                  expiresAt: Date().timeIntervalSince1970 + (json.double("expires_in") ?? 3600), userId: owner)
            Accounts.shared.saveTokens(session)
        }
        let headers = ["Authorization": "Bearer " + session.accessToken]
        guard let rows = try? await API.shared.raw("POST", "/rest/v1/rpc/lm_chats_v2", body: JSON(), headers: headers, auth: false) as? [JSON],
              valid() else { return }
        var newest = since
        for row in rows {
            let c = ChatItem(json: row)
            guard let date = c.lastAt?.timeIntervalSince1970, date > since else { continue }
            newest = max(newest, date)
            guard !c.muted, !c.lastDeleted, c.unread > 0, c.lastSender != owner, let mid = c.lastId,
                  !DNDStore.shared.active, c.lastKind != "call" else { continue }
            var image: String?
            if c.lastKind == "image", let media = try? await API.shared.raw("GET", "/rest/v1/lm_messages",
                query: [URLQueryItem(name: "id", value: "eq." + String(mid)), URLQueryItem(name: "select", value: "media_url")],
                headers: headers, auth: false) as? [JSON] { image = media.first?.str("media_url") }
            guard valid() else { return }
            let title = Notifier.addressed(c.isChannel ? c.displayName : c.lastSenderName ?? c.displayName, account.username, account.name)
            let summary = c.lastKind == "image" ? "Фото" : "Новое сообщение"
            if isActive {
                playIncomingSound()
                showBanner(IncomingBanner(id: owner + "-" + String(mid), chatId: c.id, title: title,
                                           body: summary, avatarURL: c.displayAvatar, color: c.displayColor, account: owner))
            } else {
                Notifier.show(id: "m" + String(mid), title: title, body: summary,
                              chatId: c.id, account: owner, canReply: c.canPost, image: image)
            }
        }
        defaults.set(newest, forKey: key)
    }
    private var cleared: [String: Date] = [:]
    private var replyCache: [Int: Message] = [:]
    private var onlineChannel: Realtime.Channel?
    private var typingChannels: [String: Realtime.Channel] = [:]
    private var typingClear: [String: Task<Void, Never>] = [:]
    private var typingAct: [String: String] = [:]
    private var lastTypingAct = ""
    private var lastTypingSent = Date.distantPast

    private init() {
        loggedIn = API.shared.session != nil
        Task.detached { await Fast.refreshNodes() }
        API.shared.onSessionChange = { [weak self] s in
            guard let self = self else { return }
            if let s {
                if self.me?.id == s.userId && self.chatsLoaded { self.publishShareDirectory() }
                else { ShareDirectory.clear() }
                Realtime.shared.updateToken(s.accessToken)
            } else {
                ShareDirectory.clear()
                if self.loggedIn { self.resetAfterLogout() }
            }
        }
    }

    var myId: String? { API.shared.userId ?? demoUser }
    private var demoUser: String?
    /// Режим показа экранов с примерными данными (только для скриншотов сборки)
    @Published var demo: String?

    func chat(_ id: String) -> ChatItem? { chats.first { $0.id == id } }

    /// Нажатие кнопки под сообщением бота
    func botPress(_ m: Message, _ b: BotButton) {
        if let w = b.webApp, !w.isEmpty, let sid = m.senderId { miniApp = MiniAppReq(botId: sid, url: w); return }
        if let u = b.url, let url = URL(string: u), url.scheme == "https" || url.scheme == "http" {
            // оплата — в окне оплаты внутри Lumo, остальные ссылки — во встроенном браузере
            if (url.host ?? "").hasSuffix("yoomoney.ru") { Pay.shared.open(url, order: URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "label" }?.value) }
            else { InAppBrowser.shared.open(url) }
            return
        }
        guard let d = b.data else { return }
        Task {
            do {
                var body: JSON = ["message_id": m.id, "data": d]
                if d.hasPrefix("pay_") { body["inline"] = true }
                let r = try await API.shared.botFunction("/cb", body: body) as? [String: Any]
                if let s = r?["pay_url"] as? String, let u = URL(string: s) { Pay.shared.open(u, order: r?["order_id"] as? String); return }
                if let t = r?["toast"] as? String { say(t) }
            } catch { say("Не удалось выполнить действие") }
        }
    }

    func say(_ raw: String) {
        let text = Lang.tr(raw)
        toast = text
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            if self?.toast == text { self?.toast = nil }
        }
    }

    /// Имя человека, как его видит пользователь (своё имя для контакта — если задано)
    func displayName(_ uid: String?) -> String {
        guard let uid = uid else { return "Пользователь" }
        if profiles[uid]?.isBot != true, let a = aliases[uid], !a.isEmpty { return a }
        return profiles[uid]?.name ?? "Пользователь"
    }

    /// В сети — если человек разрешил мне видеть время захода
    func isOnline(_ uid: String?) -> Bool { uid.map { !blockedMe.contains($0) && profiles[$0]?.isBot != true && online.contains($0) && ($0 == myId || profiles[$0]?.showSeen != false) } ?? false }

    func lastSeenText(_ uid: String?, fallback: Date? = nil) -> String {
        guard let uid = uid else { return "" }
        if blockedMe.contains(uid) { return "был очень давно" }
        let p = profiles[uid]
        if p?.isBot == true { return "бот" }
        if p?.showSeen == false && uid != myId { return "был(а) недавно" }
        if online.contains(uid) { return "в сети" }
        // берём самое свежее время из профиля и из списка чатов
        let d = [p?.lastSeen, fallback, departures[uid]].compactMap { $0 }.max()
        return Fmt.lastSeen(d, show: true)
    }

    // MARK: - запуск и вход

    func start() async {
        guard loggedIn, !started else { return }
        started = true
        // свой профиль из кэша — сразу, ещё до сети
        if me == nil, let id = myId, let r = LocalCache.loadMe(id) { let p = Profile(json: r); me = p; profiles[id] = p }
        // ключ шифрования с устройства — сразу, до сети: сохранённые сообщения расшифровываются и без интернета
        if let id = myId { E2E.shared.installLocal(id) }
        // свои имена для контактов — с устройства, ещё до сети (иначе мелькают имена, которые люди дали себе сами)
        if aliases.isEmpty { aliases = localAliases() }
        // всё остальное, что было сохранено на устройстве для этого аккаунта, — сразу, до сети
        LocalCache.uid = myId ?? ""
        restoreFromDevice()
        // список чатов из кэша — сразу, до сети (потом обновится с сервера)
        if chats.isEmpty, let cached = LocalCache.loadChats() { await applyChats(cached, prefetch: false) }
        netStatus = "Соединение…"
        Net.watch()
        await Net.pickQuick()
        Realtime.shared.onState = { [weak self] ok in self?.netChanged(ok) }
        await loadMe()
        if let id = myId { await E2E.shared.setup(id) }
        CrashReporter.shared.flush()
        Task { await Reminders.shared.load(); await DNDStore.shared.load(); await Streaks.shared.load() }
        netStatus = "Обновление…"
        await loadContacts()
        await loadChats()
        await loadChatWalls()
        Realtime.shared.connect()
        netStatus = nil
        if !Realtime.shared.isOpen { netChanged(false) }
        let ch = Realtime.shared.channel("lm-db", changes: [
            ["event": "INSERT", "schema": "public", "table": "lm_messages"],
            ["event": "UPDATE", "schema": "public", "table": "lm_messages"],
            ["event": "*", "schema": "public", "table": "lm_members"],
            ["event": "*", "schema": "public", "table": "lm_reactions"],
            ["event": "*", "schema": "public", "table": "lm_reactions_extra"],
            ["event": "*", "schema": "public", "table": "lm_chat_wall"],
        ])
        ch.onChange = { [weak self] d in self?.onDB(d) }
        let sch = Realtime.shared.channel("lm-stories")
        sch.onBroadcast = { [weak self] _, _ in
            guard let self = self else { return }
            self.storyTask?.cancel()
            self.storyTask = Task { @MainActor in
                try? await Task.sleep(nanoseconds: 350_000_000)
                if !Task.isCancelled { await self.loadStories() }
            }
        }
        Realtime.shared.onReconnect = { [weak self] in
            guard let self = self else { return }
            Task {
                await self.refreshing {
                    await self.loadChats()
                    await self.loadStories()
                    if let c = self.openChatId { await self.loadMessages(c) }
                }
                if !self.isActive { await self.recoverBackgroundMessages() }
            }
        }
        if let id = myId {
            CallManager.shared.attach(myId: id)
            GroupCalls.shared.attach(id)
            banLoop?.cancel()
            banLoop = Task { [weak self] in
                while !Task.isCancelled {
                    await self?.checkBan()
                    try? await Task.sleep(nanoseconds: 45_000_000_000)
                }
            }
            let oc = Realtime.shared.channel("lm-online", presenceKey: id)
            oc.onPresenceState = { [weak self] st in self?.online = Set(st.keys) }
            oc.onPresenceDiff = { [weak self] joins, leaves in
                guard let self = self else { return }
                var s = self.online
                for k in joins.keys { s.insert(k) }
                for k in leaves.keys where joins[k] == nil {
                    s.remove(k)
                    self.departures[k] = Date()
                    if var p = self.profiles[k] { p.lastSeen = Date(); self.profiles[k] = p }
                }
                self.online = s
            }
            Realtime.shared.track(oc, ["at": Int(Date().timeIntervalSince1970 * 1000)])
            onlineChannel = oc
        }
        Notifier.askPermission()
        watchOtherAccounts()
        presence(true)
        Task { await touchSession() }
        Task { await PhoneStore.shared.load(); await PhoneStore.shared.syncIfAllowed() }
        Task { await Lumens.shared.load(); await Lumens.shared.loadCfg() }
        presenceTimer?.invalidate()
        presenceTimer = Timer.scheduledTimer(withTimeInterval: 45, repeats: true) { [weak self] _ in
            Task { @MainActor in if let self = self, self.isActive { self.presence(true); await self.touchSession(); await self.loadBlocks() } }
        }
        storiesTimer?.invalidate()
        storiesTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor in if let self = self, self.isActive { await self.loadStories() } }
        }
        Task {
            await loadBlocks()
            await loadStories()
            await loadExtras()
        }
    }

    func login(username: String, password: String) async throws {
        try await API.shared.signIn(username: username.lowercased(), password: password)
        loggedIn = true
        await start()
    }

    func register(username: String, password: String, name: String) async throws {
        try await API.shared.register(username: username.lowercased(), password: password, name: name)
        loggedIn = true
        await start()
    }

    /// Вход/регистрация через Telegram: ждём, пока в боте нажмут кнопку
    func telegramBot() async -> String? {
        if let b = botName { return b }
        if let j = (try? await API.shared.publicFunction("/config")) as? JSON { botName = j.str("bot") }
        return botName
    }

    /// Проверить ключ входа. true — вошли; nil — ещё ждём; бросает ошибку, если ключ устарел
    func telegramCheck(key: String) async throws -> Bool {
        let j = (try await API.shared.publicFunction("/tglogin", body: ["key": key])) as? JSON ?? [:]
        if let th = j.str("th"), !th.isEmpty {
            try await API.shared.verifyMagic(th)
            loggedIn = true
            await start()
            if j.bool("new") {
                let u = j.str("username") ?? ""
                Task {
                    try? await Task.sleep(nanoseconds: 1_500_000_000)
                    say("Аккаунт создан: @" + u + " — имя и юзернейм можно поменять в настройках")
                }
            }
            return true
        }
        if j.str("error") == "expired" { throw APIError(message: "Ссылка устарела — нажмите кнопку ещё раз", status: 0) }
        return false
    }

    @Published var msgViews: [Int: Int] = [:]

    /// Просмотры постов канала (по числу подписчиков, прочитавших пост)
    func loadViews(_ chatId: String) async {
        guard let c = chat(chatId), c.isChannel else { return }
        let ids = (messages[chatId] ?? []).suffix(80).filter { $0.id > 0 }.map { $0.id }
        guard !ids.isEmpty else { return }
        guard let r = try? await API.shared.rpc("lm_msg_views", ["p_chat": chatId, "p_ids": ids]) as? [[String: Any]] else { return }
        for j in r { if let i = j.int("id"), let n = j.int("n") { msgViews[i] = n } }
    }

    func logout() async {
        await LumoLiveLocation.shared.stopAll()
        presence(false)
        AudioManager.shared.stop()
        if let u = API.shared.userId { Accounts.shared.remove(u) }
        await API.shared.signOut()
        resetAfterLogout()
        // есть другой сохранённый аккаунт — входим в него
        if let a = Accounts.shared.list.first { await switchAccount(a.id) }
    }

    /// Добавить аккаунт: текущий остаётся сохранённым, открывается экран входа
    @discardableResult
    func addAccount() -> Bool {
        if Accounts.shared.list.count >= Accounts.shared.limit() { return false }
        LumoLiveLocation.shared.halt()
        presence(false)
        resetAfterLogout()
        API.shared.forgetSession()
        return true
    }

    /// Переключиться на сохранённый аккаунт
    func switchAccount(_ id: String) async {
        guard let acc = Accounts.shared.list.first(where: { $0.id == id }) else { return }
        // снимок старого аккаунта — потом он «перелистнётся», как страница книги
        guard id != myId, !AccountFlip.shared.switching else { return }
        AccountFlip.shared.begin(name: acc.name, avatar: acc.avatar)
        if loggedIn {
            if let current = myId { UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "lm_inbox_" + current) }
            await LumoLiveLocation.shared.stopAll(); presence(false); resetAfterLogout()
        }
        API.shared.restore(acc.session)
        loggedIn = true
        let started = Task { @MainActor in await self.start() }
        // ждём, пока новый аккаунт подгрузится (из памяти телефона это быстро), но не дольше 0.7 секунды
        let deadline = Date().addingTimeInterval(0.7)
        while chats.isEmpty && Date() < deadline { try? await Task.sleep(nanoseconds: 50_000_000) }
        AccountFlip.shared.turn()
        await started.value
    }

    /// Соединение пропало/появилось. «Соединение…» показываем, только если связи нет дольше секунды
    func netChanged(_ ok: Bool) {
        netTask?.cancel()
        if ok { if netStatus == "Соединение…" { netStatus = nil }; return }
        netTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 900_000_000)
            if Task.isCancelled { return }
            if self.loggedIn && !Realtime.shared.isOpen { self.netStatus = "Соединение…" }
        }
    }

    /// Пока подгружаем свежие данные — «Обновление…»
    func refreshing(_ work: () async -> Void) async {
        if Realtime.shared.isOpen { netStatus = "Обновление…" }
        await work()
        if Realtime.shared.isOpen { netStatus = nil }
    }

    // MARK: - устройства (сеансы)

    static var deviceId: String {
        let d = UserDefaults.standard
        if let s = d.string(forKey: "lm_device_id") { return s }
        let s = UUID().uuidString
        d.set(s, forKey: "lm_device_id")
        return s
    }

    static var deviceName: String {
        let m = UIDevice.current.userInterfaceIdiom == .pad ? "iPad" : "iPhone"
        return m + " · iOS " + UIDevice.current.systemVersion
    }

    /// Отметить это устройство в списке сеансов; если сеанс завершили на другом устройстве — выйти
    func touchSession() async {
        guard loggedIn else { return }
        let d = UserDefaults.standard
        let fresh = !d.bool(forKey: "lm_sess_active")
        let p: JSON = ["p_device": Self.deviceId, "p_name": Self.deviceName, "p_platform": "ios",
                       "p_version": Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "", "p_fresh": fresh]
        guard let r = try? await API.shared.rpc("lm_session_touch", p) as? JSON else { return }
        if r.bool("revoked") {
            d.set(false, forKey: "lm_sess_active")
            await logout()
            say("Сеанс завершён на другом устройстве")
        } else { d.set(true, forKey: "lm_sess_active") }
    }

    func loadSessions() async -> [DeviceSession] {
        let rows = (try? await API.shared.select("lm_sessions", ["select": "id,device_id,name,platform,app_version,created_at,last_active,revoked", "order": "last_active.desc"])) ?? []
        return rows.filter { !$0.bool("revoked") }.map { DeviceSession(json: $0) }
    }

    func endSession(_ id: String) async {
        _ = try? await API.shared.rpc("lm_session_kill", ["p_id": id])
    }

    func resetAfterLogout() {
        departures.removeAll()
        otherAccountsTask?.cancel(); otherAccountsTask = nil
        notified.removeAll()
        backgroundSince = nil
        AudioPlayer.shared.stop()
        MiniNotePlayer.shared.stop()
        AudioManager.shared.stop()
        peekRequest = nil; bannerTask?.cancel(); banner = nil
        banLoop?.cancel(); banLoop = nil; myBan = nil
        cachedProfiles = [:]; freshProfiles = []; profilesSaveTask?.cancel(); LocalCache.uid = ""
        UserDefaults.standard.set(false, forKey: "lm_sess_active")
        PhoneStore.shared.reset()
        Lumens.shared.reset()
        if ProcessInfo.processInfo.environment["LUMO_SNAPSHOT"] != nil { NSLog("LUMODBG resetAfterLogout %@", Thread.callStackSymbols.prefix(14).joined(separator: " | ")) }
        netTask?.cancel()
        netStatus = nil
        Realtime.shared.disconnect()
        CallManager.shared.detach()
        presenceTimer?.invalidate()
        storiesTimer?.invalidate()
        onlineChannel = nil
        typingChannels = [:]
        started = false
        loggedIn = false
        E2E.shared.forget()
        me = nil
        chats = []
        chatsLoaded = false
        messages = [:]
        replaceReactions([:]); reactionRevision = [:]; pendingReactions = [:]
        path = []
        contacts = []
        aliases = [:]
        contactNotes = [:]
        contactPhotos = [:]
        stories = []; chatWalls = [:]; unseenReact = [:]
        calls = []
        tab = .chats
        Notifier.setBadge(0)
    }

    func scenePhase(_ active: Bool) {
        if active { Task { await Net.pick() } }
        if active && loggedIn && demo == nil { Task { await checkBan() } }
        if active && loggedIn && demo == nil { Task { await DNDStore.shared.checkEnded(); await Reminders.shared.load(); await Streaks.shared.load() } }
        if active { backgroundSince = nil }
        else if isActive { backgroundSince = Date() }
        isActive = active
        if !loggedIn || demo != nil { return }
        if active {
            BackgroundKeeper.shared.stop()
            Realtime.shared.ensureConnected()
            if let oc = onlineChannel { Realtime.shared.track(oc, ["at": Int(Date().timeIntervalSince1970 * 1000)]) }
            presence(true)
            Task { await loadBlocks() }
            Task {
                if E2E.shared.status == .needRestore || (E2E.shared.status == .ready && !E2E.shared.backedUp), let uid = myId { await E2E.shared.setup(uid) }
                await refreshing {
                    await loadChats()
                    if let c = openChatId { await loadMessages(c); markRead(c) }
                }
                await loadStories()
            }
        } else {
            if let oc = onlineChannel { Realtime.shared.untrack(oc) }
            presence(false)
            BackgroundKeeper.shared.start()
        }
    }

    // Realtime does not replay INSERT events lost while the socket was disconnected.
    // Reconcile unread messages after a background reconnect, using the same deduplication
    // and notification settings as the live path.
    private func recoverBackgroundMessages() async {
        guard !isActive, !recoveringBackgroundMessages, let owner = myId, let since = backgroundSince else { return }
        recoveringBackgroundMessages = true
        defer { recoveringBackgroundMessages = false }
        let candidates = chats.filter { !$0.muted && !$0.isSystemLumo && $0.unread > 0 && ($0.lastAt ?? .distantPast) >= since }
        for c in candidates {
            guard owner == myId, !isActive, backgroundSince == since else { return }
            let cutoff = max(since, c.lastReadAt ?? .distantPast)
            var cursor: Int?
            while !isActive, owner == myId, backgroundSince == since {
                var query = ["select": "*", "chat_id": "eq." + c.id, "deleted": "eq.false",
                             "created_at": "gt." + DateParser.string(cutoff), "order": "id.asc", "limit": "100"]
                if let cursor { query["id"] = "gt.\(cursor)" }
                guard let rows = try? await API.shared.select("lm_messages", query), owner == myId,
                      !isActive, backgroundSince == since else { break }
                if c.isPrivate { await E2E.shared.prepare(c.id, peer: c.peerId) }
                guard owner == myId, !isActive, backgroundSince == since else { return }
                for row in rows {
                    let message = dec(Message(json: row))
                    guard message.senderId != owner, !hidden.contains(message.id), !notified.contains(message.id),
                          !message.meta.bool("silent"), !message.deleted else { continue }
                    incoming(message)
                }
                guard rows.count == 100, let last = rows.last?.int("id"), last != cursor else { break }
                cursor = last
            }
        }
    }

    private func presence(_ on: Bool) {
        Task { _ = try? await API.shared.rpc("lm_presence", ["p_active": on]) }
    }

    // MARK: - профиль

    /// Профили с учётом конфиденциальности (сервер скрывает то, что мне видеть нельзя)
    // MARK: - данные с устройства (показываются сразу, сервер присылает только изменения)

    private var cachedProfiles: [String: JSON] = [:]
    private var profilesSaveTask: Task<Void, Never>?

    func restoreFromDevice() {
        if contacts.isEmpty, let r = LocalCache.loadRows("contacts") { contacts = r.compactMap { $0.str("contact_id") } }
        if chatWalls.isEmpty, let r = LocalCache.loadRows("walls") { applyWalls(r) }
        if stories.isEmpty, let r = LocalCache.loadRows("stories") { applyStories(r) }
        if unseenReact.isEmpty, let r = LocalCache.loadRows("unseen_react") { applyUnseen(r) }
        if let r = LocalCache.loadRows("profiles") {
            for row in r {
                guard let id = row.str("id") else { continue }
                cachedProfiles[id] = row
                if profiles[id] == nil { var p = Profile(json: row); if let ph = contactPhotos[id] { p.avatarURL = ph }; profiles[id] = p }
            }
        }
    }

    /// запомнить профили собеседников на устройстве (не чаще раза в 2 секунды)
    private func rememberProfiles(_ rows: [JSON]) {
        for r in rows { if let id = r.str("id") { cachedProfiles[id] = r } }
        profilesSaveTask?.cancel()
        profilesSaveTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            guard let self = self, !Task.isCancelled else { return }
            LocalCache.saveRows("profiles", Array(self.cachedProfiles.values.prefix(800)))
        }
    }

    func fetchProfiles(_ ids: [String]) async -> [Profile] {
        let list = Array(Set(ids.filter { !$0.isEmpty }))
        guard !list.isEmpty else { return [] }
        let rows = (try? await API.shared.rpc("lm_profiles_get", ["p_ids": list])) as? [JSON] ?? []
        if !rows.isEmpty { rememberProfiles(rows) }
        return rows.map { row in
            var prof = Profile(json: row)
            if blockedMe.contains(prof.id) { prof.avatarURL = nil } else if let ph = contactPhotos[prof.id] { prof.avatarURL = ph }   // личное фото контакта видите только вы
            return prof
        }
    }

    func loadMe() async {
        guard let id = myId else { return }
        let rows = (try? await API.shared.rpc("lm_profiles_get", ["p_ids": [id]])) as? [JSON]
        if let r = rows?.first {
            LocalCache.saveMe(id, r)
            let p = Profile(json: r)
            me = p
            profiles[id] = p
            Accounts.shared.info(id, name: p.name, username: p.username, avatar: p.avatarURL)
        }
    }

    func profile(_ id: String) async -> Profile? {
        if let p = profiles[id] { return p }
        if let p = await fetchProfiles([id]).first {
            profiles[id] = p
            return p
        }
        return nil
    }

    func refreshProfile(_ id: String) async {
        if let p = await fetchProfiles([id]).first { profiles[id] = p }
    }

    func setUsername(_ username: String) async throws {
        let un = username.lowercased().replacingOccurrences(of: "@", with: "").trimmingCharacters(in: .whitespaces)
        guard un != me?.username else { return }
        guard un.range(of: "^[a-z0-9_]{3,32}$", options: .regularExpression) != nil else {
            throw APIError(message: "Юзернейм: 3–32 символа, латиница, цифры и _", status: 0)
        }
        _ = try await API.shared.rpc("lm_set_username", ["p_username": un])
        await loadMe()
    }

    /// Имя, фамилия, «о себе», день рождения (yyyy-MM-dd или nil)
    func saveProfileFull(first: String, last: String, bio: String, birthday: String?) async throws {
        guard let id = myId else { return }
        let f = first.trimmingCharacters(in: .whitespaces), l = last.trimmingCharacters(in: .whitespaces)
        let full = [f, l].filter { !$0.isEmpty }.joined(separator: " ")
        guard !f.isEmpty else { throw APIError(message: "Укажите имя", status: 0) }
        try await API.shared.update("lm_profiles", match: ["id": id], ["name": full, "last_name": l, "bio": String(bio.trimmingCharacters(in: .whitespacesAndNewlines).prefix(70)),
                                                                       "birthday": birthday as Any? ?? NSNull()])
        await loadMe()
    }

    func setProfileStyle(bg: Int?, pattern: String?) async -> Bool {
        do {
            _ = try await API.shared.rpc("lm_set_profile_style", ["p_bg": bg as Any? ?? NSNull(), "p_pattern": pattern as Any? ?? NSNull()])
            await loadMe()
            return true
        } catch { say(error.localizedDescription); return false }
    }

    /// оформление канала или группы (цвет шапки, узор, эмодзи-статус) и обсуждение
    func chatStyle(_ chatId: String) async -> ChatStyle? {
        guard let r = try? await API.shared.select("lm_chats", ["select": "profile_bg,profile_pattern,emoji_status,linked_chat_id,verified", "id": "eq." + chatId]).first else { return nil }
        return ChatStyle(bg: r.int("profile_bg"), pattern: r.str("profile_pattern"), status: r.str("emoji_status"),
                         linked: r.str("linked_chat_id"), verified: r.bool("verified"))
    }

    func setChatStyle(_ chatId: String, bg: Int?, pattern: String?, status: String?) async -> Bool {
        do {
            _ = try await API.shared.rpc("lm_set_chat_style", ["p_chat": chatId, "p_bg": bg as Any? ?? NSNull(),
                                                               "p_pattern": pattern as Any? ?? NSNull(), "p_status": status as Any? ?? NSNull()])
            return true
        } catch { say((error as? APIError)?.message ?? error.localizedDescription); return false }
    }

    func setColor(_ c: Int) async {
        guard let id = myId else { return }
        try? await API.shared.update("lm_profiles", match: ["id": id], ["color": c])
        await loadMe()
    }

    func setChannel(_ chatId: String?) async {
        guard let id = myId else { return }
        try? await API.shared.update("lm_profiles", match: ["id": id], ["channel_id": chatId as Any? ?? NSNull()])
        await loadMe()
    }

    func setPrivacyKey(_ key: String, _ value: String) async {
        do { _ = try await API.shared.rpc("lm_set_privacy", ["p_key": key, "p_value": value]); await loadMe() }
        catch { say(error.localizedDescription) }
    }

    private var freshProfiles = Set<String>()
    func loadProfiles(_ ids: [String]) async {
        // профили с устройства показываются сразу, но один раз за запуск сверяются с сервером
        let need = Array(Set(ids.filter { (profiles[$0] == nil || !freshProfiles.contains($0)) && !$0.isEmpty }))
        need.forEach { freshProfiles.insert($0) }
        guard !need.isEmpty else { return }
        for p in await fetchProfiles(need) { profiles[p.id] = p }
        Task { await VideoAvatars.shared.load(need) }
    }


    func saveProfile(name: String, username: String, bio: String) async throws {
        guard let id = myId else { return }
        let un = username.lowercased().replacingOccurrences(of: "@", with: "")
        if un != me?.username {
            guard un.range(of: "^[a-z0-9_]{3,32}$", options: .regularExpression) != nil else {
                throw APIError(message: "Юзернейм: 3–32 символа, латиница, цифры и _", status: 0)
            }
            _ = try await API.shared.rpc("lm_set_username", ["p_username": un])
        }
        try await API.shared.update("lm_profiles", match: ["id": id], ["name": name, "bio": bio])
        await loadMe()
    }

    func setPassword(_ pw: String) async throws {
        try await API.shared.raw("PUT", "/auth/v1/user", body: ["password": pw])
    }

    func setPrivacy(showSeen: Bool? = nil, callsFrom: String? = nil) async {
        guard let id = myId else { return }
        var v: JSON = [:]
        if let s = showSeen { v["show_seen"] = s }
        if let c = callsFrom { v["calls_from"] = c }
        do { try await API.shared.update("lm_profiles", match: ["id": id], v); await loadMe() }
        catch { say(error.localizedDescription) }
    }

    func setAvatar(_ image: UIImage?) async throws {
        guard let id = myId else { return }
        var url: Any = NSNull()
        if let img = image, let data = Media.squareJPEG(img, side: 640) {
            url = try await API.shared.upload(data, ext: "jpg", contentType: "image/jpeg")
        }
        try await API.shared.update("lm_profiles", match: ["id": id], ["avatar_url": url])
        await loadMe()
    }

    func deleteAccount() async throws {
        let r = try await API.shared.function("/account", body: ["action": "delete"]) as? JSON
        if let e = r?.str("error") { throw APIError(message: e, status: 0) }
        API.shared.forgetSession()
        resetAfterLogout()
    }

    /// Профиль по @юзернейму (для QR-кодов и ссылок)
    func openByUsername(_ username: String) async {
        let u = username.lowercased()
        guard let r = try? await API.shared.select("lm_profiles", ["select": "id", "username": "eq." + u]).first,
              let p = await fetchProfiles([r.str("id") ?? ""]).first else {
            say("Пользователь @\(u) не найден")
            return
        }
        profiles[p.id] = p
        if p.id == myId { say("Это ваш профиль"); return }
        await openMentionChat(p)
    }

    private func openMentionChat(_ person: Profile) async {
        let owner = myId
        do {
            guard let cid = try await API.shared.rpc("lm_open_dm", ["p_other": person.id]) as? String else {
                say("Не удалось открыть переписку"); return
            }
            if chat(cid) == nil {
                await loadChats()
                if chat(cid) == nil, owner == myId {
                    try? await Task.sleep(nanoseconds: 250_000_000)
                    await loadChats()
                }
            }
            guard owner == myId else { return }
            guard chat(cid) != nil else { say("Переписка не загрузилась. Попробуйте ещё раз"); return }
            await loadMessages(cid)
            guard owner == myId else { return }
            withAnimation(.easeInOut(duration: 0.24)) {
                if tab == .chats {
                    if path.last == cid { return }
                    if let i = path.firstIndex(of: cid) { path = Array(path.prefix(i + 1)) }
                    else { path.append(cid) }
                } else {
                    path = [cid]
                    tab = .chats
                }
            }
        } catch { say(error.localizedDescription) }
    }

    private func loadExtras() async {
        if let j = (try? await API.shared.function("/config")) as? JSON { botName = j.str("bot") }
        if let r = try? await API.shared.select("lm_tg_links", ["select": "enabled"]).first { tgLinked = r.bool("enabled") } else { tgLinked = false }
        staffRole = (try? await API.shared.rpc("lm_staff_role")) as? String
    }

    func telegramLink() async -> URL? {
        guard let bot = botName else { return nil }
        let code = (try? await API.shared.rpc("lm_tg_code")) as? String
        return URL(string: "https://t.me/\(bot)" + (code.map { "?start=" + $0 } ?? ""))
    }

    func telegramOff() async {
        try? await API.shared.update("lm_tg_links", match: ["user_id": myId ?? ""], ["enabled": false])
        await loadExtras()
    }

    var profileLink: String {
        "https://lumomess.ru/#@" + (me?.username ?? "")
    }

    // MARK: - контакты и блокировки

    // имена, которые я дал контактам, хранятся на устройстве (и дублируются на сервер для других устройств)
    private var aliasKey: String? { myId.map { "lm_aliases_" + $0 } }
    /// всё, что записано на устройстве; пустая строка — имя сброшено на этом устройстве
    private func localAliasesRaw() -> [String: String] { aliasKey.flatMap { UserDefaults.standard.dictionary(forKey: $0) as? [String: String] } ?? [:] }
    func localAliases() -> [String: String] { localAliasesRaw().filter { !$0.value.isEmpty } }
    private func saveAliases(cleared: String? = nil) {
        guard let k = aliasKey else { return }
        var d = localAliasesRaw().filter { $0.value.isEmpty }   // отметки «сброшено» сохраняем
        for (id, a) in aliases { d[id] = a }
        if let c = cleared { d[c] = "" }
        UserDefaults.standard.set(d, forKey: k)
    }

    func loadContacts() async {
        // нет сети или ошибка — оставляем то, что уже есть на устройстве
        guard let rows = try? await API.shared.select("lm_contacts", ["select": "contact_id,alias,note,photo,created_at", "order": "created_at.desc"]) else {
            if aliases.isEmpty { aliases = localAliases() }
            return
        }
        contacts = rows.compactMap { $0.str("contact_id") }
        LocalCache.saveRows("contacts", rows.map { ["contact_id": $0.str("contact_id") ?? ""] })
        var a: [String: String] = [:]
        for r in rows { if let id = r.str("contact_id"), let al = r.str("alias"), !al.isEmpty { a[id] = al } }
        // главное — то, что записано на этом устройстве: оно важнее сервера, а сервер догоняем
        var resync: [(String, String)] = []
        for (id, al) in localAliasesRaw() where contacts.contains(id) {
            if al.isEmpty { if a[id] != nil { a.removeValue(forKey: id); resync.append((id, "")) } }
            else if a[id] != al { a[id] = al; resync.append((id, al)) }
        }
        aliases = a
        saveAliases()
        for (id, al) in resync { Task { _ = try? await API.shared.rpc("lm_set_alias", ["p_user": id, "p_alias": al]) } }
        var notes: [String: String] = [:], photos: [String: String] = [:]
        for r in rows {
            guard let id = r.str("contact_id") else { continue }
            if let n = r.str("note"), !n.isEmpty { notes[id] = n }
            if let p = r.str("photo"), !p.isEmpty { photos[id] = p }
        }
        contactNotes = notes
        contactPhotos = photos
        if !contacts.isEmpty {
            for p in await fetchProfiles(contacts) { profiles[p.id] = p }
        }
    }

    func isContact(_ id: String) -> Bool { contacts.contains(id) }

    /// Сохранить человека в записную книжку телефона (если номер известен и его там ещё нет)
    func savePhonebook(_ id: String) async -> Bool {
        guard let raw = (try? await API.shared.rpc("lm_phone_of", ["p_user": id])) as? String else { return false }
        let digits = raw.filter { $0.isNumber }
        guard digits.count >= 10 else { return false }
        let store = CNContactStore()
        var ok = CNContactStore.authorizationStatus(for: .contacts) == .authorized
        if !ok { ok = (try? await store.requestAccess(for: .contacts)) ?? false }
        guard ok else { return false }
        let number = CNPhoneNumber(stringValue: "+" + digits)
        let pred = CNContact.predicateForContacts(matching: number)
        if let ex = try? store.unifiedContacts(matching: pred, keysToFetch: [CNContactGivenNameKey as CNKeyDescriptor]), !ex.isEmpty { return true }
        let c = CNMutableContact()
        c.givenName = displayName(id)
        c.phoneNumbers = [CNLabeledValue(label: CNLabelPhoneNumberMobile, value: number)]
        let req = CNSaveRequest()
        req.add(c, toContainerWithIdentifier: nil)
        return (try? store.execute(req)) != nil
    }

    func addContact(_ id: String) async {
        guard id != myId, !isContact(id) else { return }
        if isBotUser(id) { say("Ботов нельзя добавить в контакты"); return }
        do {
            _ = try await API.shared.insert("lm_contacts", ["contact_id": id])
            contacts.insert(id, at: 0)
            if let me = myId {
                let k = "lm_contact_removed_" + me
                UserDefaults.standard.set((UserDefaults.standard.stringArray(forKey: k) ?? []).filter { $0 != id }, forKey: k)
            }
            _ = await profile(id)
            let saved = await savePhonebook(id)
            say(saved ? "Добавлено в контакты и в телефон" : "Добавлено в контакты")
        } catch { say(error.localizedDescription) }
    }

    /// Люди из записной книжки телефона, которые есть в Lumo, добавляются в контакты сами,
    /// с именем как в телефоне. Кого удалили из контактов вручную — обратно не добавляем.
    func autoAddPhoneContacts(_ list: [(id: String, name: String)]) async {
        guard !list.isEmpty, let me = myId else { return }
        if contacts.isEmpty { await loadContacts() }
        let removed = Set(UserDefaults.standard.stringArray(forKey: "lm_contact_removed_" + me) ?? [])
        var added: [String] = []
        for c in list where c.id != me && !isContact(c.id) && !removed.contains(c.id) && !isBotUser(c.id) && !added.contains(c.id) {
            do { _ = try await API.shared.insert("lm_contacts", ["contact_id": c.id]) } catch { continue }
            contacts.insert(c.id, at: 0)
            added.append(c.id)
            let n = c.name.trimmingCharacters(in: .whitespaces)
            if !n.isEmpty, !n.hasPrefix("+"), aliases[c.id] == nil { await setAlias(c.id, n) }
        }
        if !added.isEmpty { for p in await fetchProfiles(added) { profiles[p.id] = p } }
    }

    func removeContact(_ id: String) async {
        do {
            try await API.shared.raw("DELETE", "/rest/v1/lm_contacts", query: [URLQueryItem(name: "contact_id", value: "eq." + id)])
            contacts.removeAll { $0 == id }
            if let me = myId {
                let k = "lm_contact_removed_" + me
                var r = UserDefaults.standard.stringArray(forKey: k) ?? []
                if !r.contains(id) { r.append(id); UserDefaults.standard.set(r, forKey: k) }
            }
            say("Удалено из контактов")
        } catch { say(error.localizedDescription) }
    }

    private var pendingAliases = Set<String>()
    func setAlias(_ id: String, _ alias: String) async {
        // сразу на устройстве — имя меняется мгновенно и не зависит от сети
        let v = alias.trimmingCharacters(in: .whitespaces)
        if v.isEmpty { aliases.removeValue(forKey: id) } else { aliases[id] = v }
        saveAliases(cleared: v.isEmpty ? id : nil)
        for i in chats.indices where chats[i].peerId == id { chats[i].peerName = v.isEmpty ? (profiles[id]?.name ?? chats[i].peerName) : v }
        pendingAliases.insert(id)
        do {
            _ = try await API.shared.rpc("lm_set_alias", ["p_user": id, "p_alias": alias])
            pendingAliases.remove(id)
            await loadContacts()
            await loadChats()
            say(alias.trimmingCharacters(in: .whitespaces).isEmpty ? "Имя сброшено" : "Имя сохранено — его видите только вы")
        } catch { say(error.localizedDescription) }
    }

    /// Заметка и личное фото контакта (видны только владельцу)
    func setContactExtra(_ id: String, note: String, photo: String?) async -> Bool {
        do {
            _ = try await API.shared.rpc("lm_set_contact_extra", ["p_user": id, "p_note": note, "p_photo": photo ?? ""])
            return true
        } catch { say(error.localizedDescription); return false }
    }

    func uploadContactPhoto(_ image: UIImage) async -> String? {
        guard let data = Media.squareJPEG(image, side: 640) else { return nil }
        do { return try await API.shared.upload(data, ext: "jpg", contentType: "image/jpeg") }
        catch { say(error.localizedDescription); return nil }
    }

    func loadBlocks() async {
        guard let j = (try? await API.shared.rpc("lm_my_blocks")) as? JSON else { return }
        blockedByMe = Set((j["mine"] as? [Any] ?? []).compactMap { $0 as? String })
        let hidden = Set((j["me"] as? [Any] ?? []).compactMap { $0 as? String })
        let restored = blockedMe.subtracting(hidden)
        guard hidden != blockedMe else { return }
        blockedMe = hidden
        for id in hidden {
            profiles[id]?.avatarURL = nil
            profiles[id]?.lastSeen = nil
        }
        for i in chats.indices {
            if let id = chats[i].peerId, hidden.contains(id) {
                chats[i].peerAvatar = nil
            }
        }
        for id in restored { await refreshProfile(id) }
        if !restored.isEmpty { await loadChats() }
    }

    func isBotUser(_ uid: String?) -> Bool {
        guard let uid = uid else { return false }
        if profiles[uid]?.isBot == true { return true }
        return chats.contains { $0.isPrivate && $0.peerId == uid && $0.peerBot }
    }

    /// Бота не блокируют, а останавливают: он перестаёт писать. Перезапуск снова отправляет /start
    func setBotStopped(_ id: String, chatId: String, _ stop: Bool) async {
        do {
            _ = try await API.shared.rpc("lm_block", ["p_user": id, "p_on": stop])
            await loadBlocks()
            if !stop, !chatId.isEmpty { _ = await send(chatId: chatId, kind: "text", body: "/start") }
            say(stop ? "Бот остановлен" : "Бот перезапущен")
        } catch { say(error.localizedDescription) }
    }

    func setBlocked(_ id: String, _ on: Bool) async {
        do {
            _ = try await API.shared.rpc("lm_block", ["p_user": id, "p_on": on])
            await loadBlocks()
            say(on ? "Пользователь заблокирован" : "Пользователь разблокирован")
        } catch { say(error.localizedDescription) }
    }

    func report(user: String?, chat: String?, message: Int?, reason: ReportReason, comment: String) async -> Bool {
        do {
            if let cid = chat, let mid = message, let em = findMessage(mid, in: cid), em.enc {
                // сообщение зашифровано: сервер его прочитать не может, поэтому прикладываем текст, который видит пожаловавшийся
                _ = try await API.shared.rpc("lm_report_e2e", ["p_user": user.map { $0 as Any } ?? NSNull(), "p_chat": cid, "p_message": mid,
                                                                "p_reason": reason.rawValue, "p_comment": comment, "p_plain": em.body ?? ""])
                say("Жалоба отправлена. Спасибо!")
                return true
            }
            _ = try await API.shared.rpc("lm_report", ["p_user": user.map { $0 as Any } ?? NSNull(), "p_chat": chat.map { $0 as Any } ?? NSNull(),
                                                        "p_message": message.map { $0 as Any } ?? NSNull(),
                                                        "p_reason": reason.rawValue, "p_comment": comment])
            say("Жалоба отправлена. Спасибо!")
            return true
        } catch { say(error.localizedDescription); return false }
    }

    /// Почему нельзя писать или звонить человеку (блокировка или бан)
    func peerBlockText(_ uid: String?) -> String? {
        guard let uid = uid else { return nil }
        if let p = profiles[uid], p.banned { return "Аккаунт заблокирован" + ((p.banReason ?? "").isEmpty ? "" : ": " + (p.banReason ?? "")) }
        if blockedByMe.contains(uid) { return isBotUser(uid) ? "Бот остановлен" : "Вы заблокировали этого пользователя" }
        if blockedMe.contains(uid) { return "Пользователь ограничил сообщения" }
        return nil
    }

    // MARK: - чаты

    private var crashFlushed = false
    func loadChats() async {
        if !crashFlushed, loggedIn { crashFlushed = true; Outbox.shared.restore() }
        guard loggedIn else { return }
        do {
            let owner = myId
            let rows = try await API.shared.rpc("lm_chats_v2") as? [JSON] ?? []
            guard owner == myId else { return }
            LocalCache.saveChats(rows)
            await applyChats(rows)
            Task { await self.loadUnseenReactions() }
            Task { await VideoAvatars.shared.load(self.chats.compactMap { $0.isPrivate ? $0.peerId : nil } + [self.myId ?? ""]) }
        } catch {
            if (error as? APIError)?.status == 401 { API.shared.forgetSession() }
            // нет сети и список чатов ещё не загружен — показываем последний сохранённый
            if chats.isEmpty, let cached = LocalCache.loadChats() {
                await applyChats(cached)
            }
        }
    }

    private func applyChats(_ rows: [JSON], prefetch: Bool = true) async {
        let owner = myId
        var list = rows.map { ChatItem(json: $0) }
        if prefetch { await E2E.shared.prefetch(list.filter { $0.isPrivate }.compactMap { $0.peerId }) }
        for i in list.indices {
            if let p = list[i].peerId, let a = aliases[p], !a.isEmpty { list[i].peerName = a }
            if let p = list[i].peerId, blockedMe.contains(p) { list[i].peerAvatar = nil } else if let p = list[i].peerId, let ph = contactPhotos[p] { list[i].peerAvatar = ph }
            if list[i].isPrivate, E2E.isEnc(list[i].lastBody) {
                await E2E.shared.prepare(list[i].id, peer: list[i].peerId)
                list[i].lastBody = E2E.shared.decrypt(list[i].id, list[i].lastBody)
            }
        }
        guard owner == myId else { return }
        list.sort { a, b in
            if a.pinned != b.pinned { return a.pinned }
            return (a.lastAt ?? .distantPast) > (b.lastAt ?? .distantPast)
        }
        let reads = Dictionary(chats.compactMap { c in c.othersReadAt.map { (c.id, $0) } }, uniquingKeysWith: max)
        for i in list.indices where list[i].isPrivate {
            if let date = reads[list[i].id], date > (list[i].othersReadAt ?? .distantPast) { list[i].othersReadAt = date }
        }
        chats = list
        if prefetch { publishShareDirectory() }
        syncTypingChannels()
        Task { await self.loadProfiles(self.chats.compactMap { $0.peerId }) }
        chatsLoaded = true
        if list.contains(where: { $0.isChannel }) { Task { await Lumens.shared.loadCfg() } }
        Notifier.setBadge(list.filter { !$0.muted }.reduce(0) { $0 + $1.unread })
    }

    func scheduleReload() {
        reloadTask?.cancel()
        reloadTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 400_000_000)
            if Task.isCancelled { return }
            await self?.loadChats()
        }
    }

    func open(_ chatId: String) {
        tab = .chats
        path = [chatId]
    }

    func openDM(_ userId: String) async {
        do {
            guard let cid = try await API.shared.rpc("lm_open_dm", ["p_other": userId]) as? String else { return }
            await loadChats()
            open(cid)
        } catch { say(error.localizedDescription) }
    }

    /// открыть профиль человека (его личный чат и сразу страницу «Информация»)
    @Published var openInfoFor: String?
    func openProfile(_ userId: String) async {
        do {
            guard let cid = try await API.shared.rpc("lm_open_dm", ["p_other": userId]) as? String else { return }
            await loadChats()
            openInfoFor = cid
            open(cid)
        } catch { say(error.localizedDescription) }
    }

    func openSaved() async {
        if let id = myId { await openDM(id) }
    }

    func join(_ chatId: String) async {
        do {
            _ = try await API.shared.rpc("lm_join", ["p_chat": chatId])
            await loadChats()
            open(chatId)
        } catch { say(error.localizedDescription) }
    }

    func search(_ q: String) async -> [SearchResult] {
        let rows = (try? await API.shared.rpc("lm_search", ["q": q])) as? [JSON] ?? []
        return rows.map { SearchResult(json: $0) }
    }

    func setMuted(_ chatId: String, _ on: Bool) async {
        guard let id = myId else { return }
        try? await API.shared.update("lm_members", match: ["chat_id": chatId, "user_id": id], ["muted": on])
        await loadChats()
    }

    func setPinned(_ chatId: String, _ on: Bool) async {
        guard let id = myId else { return }
        try? await API.shared.update("lm_members", match: ["chat_id": chatId, "user_id": id], ["pinned": on])
        await loadChats()
    }

    func clearChat(_ chatId: String) async {
        do {
            let t = try await API.shared.rpc("lm_clear_chat", ["p_chat": chatId]) as? String
            cleared[chatId] = DateParser.parse(t) ?? Date()
            messages[chatId] = []
            hasMore[chatId] = false
            await loadChats()
            say("История очищена — только у вас")
        } catch { say(error.localizedDescription) }
    }

    func leave(_ chatId: String) async {
        guard let id = myId else { return }
        do {
            try await API.shared.raw("DELETE", "/rest/v1/lm_members", query: [URLQueryItem(name: "chat_id", value: "eq." + chatId),
                                                                            URLQueryItem(name: "user_id", value: "eq." + id)])
            path = []
            await loadChats()
        } catch { say(error.localizedDescription) }
    }

    /// Удалить чат. «У себя» — выйти (в личных ещё и очистить историю), «у всех» — стереть чат целиком
    /// (в группе и канале — только владелец, в личном — у обоих собеседников).
    func deleteChat(_ chatId: String, everyone: Bool) async {
        guard let id = myId else { return }
        do {
            if everyone {
                _ = try await API.shared.rpc("lm_delete_chat", ["p_chat": chatId, "p_all": true])
            } else {
                if chat(chatId)?.isPrivate == true { _ = try? await API.shared.rpc("lm_clear_chat", ["p_chat": chatId]) }
                try await API.shared.raw("DELETE", "/rest/v1/lm_members", query: [URLQueryItem(name: "chat_id", value: "eq." + chatId),
                                                                                URLQueryItem(name: "user_id", value: "eq." + id)])
            }
            messages[chatId] = nil
            path = []
            await loadChats()
        } catch { say(error.localizedDescription) }
    }

    /// Вступить по ссылке-приглашению
    func joinByCode(_ code: String) async {
        do {
            guard let r = try await API.shared.rpc("lm_join_code", ["p_code": code]) as? JSON else { return }
            if r.str("status") == "requested" { say("Заявка отправлена — дождитесь одобрения администратора"); return }
            await loadChats()
            if let c = r.str("chat") { open(c) }
        } catch { say(error.localizedDescription) }
    }

    func inviteCode(_ chatId: String, reset: Bool = false) async -> String? {
        (try? await API.shared.rpc("lm_chat_invite", ["p_chat": chatId, "p_reset": reset])) as? String
    }

    struct AlbumPart {
        let kind: String
        let data: Data
        let ext: String
        let mime: String
        let meta: JSON
    }

    /// Несколько фото/видео одним альбомом: у всех частей общий `album` в meta, подпись — у последней
    func sendAlbum(chatId: String, parts: [AlbumPart], caption: String?, replyTo: Int?) {
        guard let me = myId, !parts.isEmpty else { return }
        let album: String? = parts.count > 1 ? UUID().uuidString : nil
        let base = -Int(Date().timeIntervalSince1970 * 1000) - 5000
        var temps: [Message] = []
        for (i, p) in parts.enumerated() {
            var meta = p.meta
            if let a = album { meta["album"] = a }
            let last = i == parts.count - 1
            var t = Message(pendingIn: chatId, sender: me, kind: p.kind, body: last ? caption : nil, meta: meta, replyTo: i == 0 ? replyTo : nil)
            t.id = base + i
            temps.append(t)
        }
        withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) { messages[chatId, default: []].append(contentsOf: temps) }
        for (i, p) in parts.enumerated() { uploadProgress[temps[i].id] = 0; uploadBytes[temps[i].id] = p.data.count }
        Task {
            var urls = [String?](repeating: nil, count: parts.count)
            await withTaskGroup(of: (Int, String?).self) { g in
                for (i, p) in parts.enumerated() {
                    let d = p.data, e = p.ext, m = p.mime, tid = temps[i].id
                    g.addTask {
                        let u = try? await API.shared.upload(d, ext: e, contentType: m) { frac in
                            Task { @MainActor in AppModel.shared.uploadProgress[tid] = frac }
                        }
                        return (i, u)
                    }
                }
                for await (i, u) in g { urls[i] = u }
            }
            for t in temps { uploadProgress[t.id] = nil; uploadBytes[t.id] = nil }
            for (i, t) in temps.enumerated() {
                guard let u = urls[i] else {
                    messages[chatId]?.removeAll { $0.id == t.id }
                    say("Ошибка загрузки")
                    continue
                }
                await send(chatId: chatId, kind: t.kind, body: t.body, media: u, meta: t.meta, replyTo: t.replyTo, pendingId: t.id)
            }
        }
    }

    func createChat(type: String, title: String, description: String, members: [String], username: String?,
                    protected: Bool = false, requests: Bool = false, invite: String? = nil, avatar: UIImage? = nil) async -> String? {
        do {
            var p: JSON = ["p_type": type, "p_title": title, "p_members": members, "p_description": description,
                           "p_protected": protected, "p_requests": requests]
            if let u = username, !u.isEmpty { p["p_username"] = u.lowercased() }
            if let i = invite, !i.isEmpty { p["p_invite"] = i }
            guard let cid = try await API.shared.rpc("lm_create_chat_v3", p) as? String else { return nil }
            if let img = avatar { await setChatAvatar(cid, img) }
            await loadChats()
            open(cid)
            return cid
        } catch { say(error.localizedDescription); return nil }
    }

    func members(_ chatId: String) async -> [Member] {
        let rows = (try? await API.shared.select("lm_members", ["select": "user_id,role", "chat_id": "eq." + chatId])) ?? []
        let list = rows.map { Member(userId: $0.str("user_id") ?? "", role: $0.str("role") ?? "member") }
        await loadProfiles(list.map { $0.userId })
        let order = ["owner": 0, "admin": 1]
        return list.sorted { (order[$0.role] ?? 2, displayName($0.userId)) < (order[$1.role] ?? 2, displayName($1.userId)) }
    }

    func addMembers(_ chatId: String, _ ids: [String]) async {
        do { _ = try await API.shared.rpc("lm_add_members", ["p_chat": chatId, "p_members": ids]); await loadChats() }
        catch { say(error.localizedDescription) }
    }

    func removeMember(_ chatId: String, _ uid: String) async {
        do {
            try await API.shared.raw("DELETE", "/rest/v1/lm_members", query: [URLQueryItem(name: "chat_id", value: "eq." + chatId),
                                                                            URLQueryItem(name: "user_id", value: "eq." + uid)])
            await loadChats()
        } catch { say(error.localizedDescription) }
    }

    func setRole(_ chatId: String, _ uid: String, _ role: String) async {
        do { _ = try await API.shared.rpc("lm_set_role", ["p_chat": chatId, "p_user": uid, "p_role": role]) }
        catch { say(error.localizedDescription) }
    }

    func saveChat(_ chatId: String, title: String, description: String) async {
        do { try await API.shared.update("lm_chats", match: ["id": chatId], ["title": title, "description": description]); await loadChats() }
        catch { say(error.localizedDescription) }
    }

    func saveChatFull(_ chatId: String, title: String, description: String, isPublic: Bool, username: String?) async -> Bool {
        do {
            var vals: JSON = ["title": title, "description": description, "is_public": isPublic]
            vals["username"] = username ?? NSNull()
            try await API.shared.update("lm_chats", match: ["id": chatId], vals)
            await loadChats(); return true
        } catch { return false }
    }

    func setChatAvatar(_ chatId: String, _ image: UIImage) async {
        guard let data = Media.squareJPEG(image, side: 640) else { return }
        do {
            let url = try await API.shared.upload(data, ext: "jpg", contentType: "image/jpeg")
            try await API.shared.update("lm_chats", match: ["id": chatId], ["avatar_url": url])
            await loadChats()
        } catch { say(error.localizedDescription) }
    }

    func removeChatAvatar(_ chatId: String) async {
        do {
            try await API.shared.update("lm_chats", match: ["id": chatId], ["avatar_url": NSNull()])
            await loadChats()
            say("Фото удалено")
        } catch { say(error.localizedDescription) }
    }

    func chatDetails(_ chatId: String) async -> JSON? {
        try? await API.shared.select("lm_chats", ["select": "*", "id": "eq." + chatId]).first
    }

    // MARK: - звонки (история)

    func loadCalls() async {
        let rows = (try? await API.shared.select("lm_messages", ["select": "*", "kind": "eq.call", "order": "id.desc", "limit": "100"])) ?? []
        calls = rows.map { Message(json: $0) }
    }

    // MARK: - истории

    func loadStories() async {
        guard let rows = (try? await API.shared.rpc("lm_stories_feed")) as? [JSON] else { return }
        LocalCache.saveRows("stories", rows)
        applyStories(rows)
    }

    private func applyStories(_ rows: [JSON]) {
        var by: [String: StoryGroup] = [:]
        for r in rows {
            let s = StoryItem(json: r)
            if by[s.userId] == nil {
                by[s.userId] = StoryGroup(userId: s.userId, name: s.name, avatarURL: s.avatarURL, color: s.color, items: [], unseen: false, last: s.createdAt)
            }
            by[s.userId]?.items.append(s)
        }
        var groups: [StoryGroup] = by.values.map { g in
            var g = g
            g.items.sort { $0.createdAt < $1.createdAt }
            g.unseen = g.userId != myId && g.items.contains { !$0.seen }
            g.last = g.items.last?.createdAt ?? g.last
            if let a = aliases[g.userId], !a.isEmpty { g.name = a }
            return g
        }
        groups.sort { a, b in
            if a.userId == myId { return true }
            if b.userId == myId { return false }
            if a.unseen != b.unseen { return a.unseen }
            return a.last > b.last
        }
        stories = groups
    }

    func addStory(kind: String, data: Data, ext: String, contentType: String, caption: String, meta: JSON, hours: Int = 24, aud: String = "all", allow: [String] = [], pinned: Bool = false, thumb: Data? = nil) async -> Bool {
        storyUpload = 0
        defer { storyUpload = nil }
        var data = data, ext = ext, contentType = contentType
        if kind == "video", let c = await VideoCompress.compress(data, ext: ext) { data = c; ext = "mp4"; contentType = "video/mp4" }
        do {
            let url = try await API.shared.upload(data, ext: ext, contentType: contentType) { p in
                Task { @MainActor in if let cur = AppModel.shared.storyUpload, p * 0.95 > cur { AppModel.shared.storyUpload = p * 0.95 } }
            }
            var meta = meta
            if let t = thumb, let tu = try? await API.shared.upload(t, ext: "jpg", contentType: "image/jpeg") { meta["thumb"] = tu }
            _ = try await API.shared.rpc("lm_story_add3", ["p_kind": kind, "p_url": url, "p_caption": caption, "p_meta": meta, "p_hours": hours, "p_aud": aud, "p_allow": allow, "p_pinned": pinned])
            await loadMe()
            await loadStories()
            say("История опубликована")
            return true
        } catch { say("Ошибка: " + error.localizedDescription); return false }
    }

    // MARK: публикации в профиле, архив, близкие друзья, музыка профиля

    func profilePosts(_ uid: String) async -> [ProfilePost] {
        guard let r = try? await API.shared.rpc("lm_profile_posts", ["p_user": uid]) as? [JSON] else { return [] }
        return r.map(ProfilePost.init(json:))
    }

    func storyArchive() async -> [ProfilePost] {
        guard let r = try? await API.shared.rpc("lm_story_archive", [:]) as? [JSON] else { return [] }
        return r.map(ProfilePost.init(json:))
    }

    func setStoryPinned(_ id: Int, _ on: Bool) async {
        _ = try? await API.shared.rpc("lm_story_set_pinned", ["p_id": id, "p_on": on])
        await loadMe()
    }

    func closeFriends() async -> Set<String> {
        guard let r = try? await API.shared.rpc("lm_close_friends_get", [:]) else { return [] }
        if let a = r as? [String] { return Set(a) }
        if let a = r as? [JSON] { return Set(a.compactMap { $0.str("lm_close_friends_get") }) }
        return []
    }

    func setCloseFriends(_ ids: Set<String>) async {
        _ = try? await API.shared.rpc("lm_close_friends_set", ["p_ids": Array(ids)])
    }

    func setProfileMusic(data: Data?, ext: String = "mp3", title: String = "", artist: String = "", dur: Double = 0) async -> Bool {
        do {
            if let d = data {
                let ct = ext == "m4a" ? "audio/mp4" : (ext == "wav" ? "audio/wav" : "audio/mpeg")
                let url = try await API.shared.upload(d, ext: ext, contentType: ct)
                _ = try await API.shared.rpc("lm_set_profile_music", ["p": ["url": url, "title": title, "artist": artist, "dur": dur]])
            } else {
                _ = try await API.shared.rpc("lm_set_profile_music", ["p": NSNull()])
            }
            await loadMe()
            return true
        } catch { say(error.localizedDescription); return false }
    }

    func viewStory(_ s: StoryItem) {
        guard s.userId != myId, !s.seen else { return }
        Task { _ = try? await API.shared.rpc("lm_story_view", ["p_id": s.id]) }
        for gi in stories.indices {
            if let ii = stories[gi].items.firstIndex(where: { $0.id == s.id }) {
                stories[gi].items[ii].seen = true
                stories[gi].unseen = stories[gi].items.contains { !$0.seen }
            }
        }
    }

    /// сердечко на истории: повторное нажатие снимает
    func reactStory(_ s: StoryItem) async {
        let want = !s.liked
        setStoryLiked(s.id, want)
        guard let r = try? await API.shared.rpc("lm_story_react", ["p_id": s.id, "p_emoji": "❤️"]) else { setStoryLiked(s.id, !want); return }
        if let b = r as? Bool { setStoryLiked(s.id, b) }
    }

    private func setStoryLiked(_ id: Int, _ v: Bool) {
        for gi in stories.indices {
            if let ii = stories[gi].items.firstIndex(where: { $0.id == id }) { stories[gi].items[ii].liked = v }
        }
    }

    func deleteStory(_ s: StoryItem) async {
        do { _ = try await API.shared.rpc("lm_story_delete", ["p_id": s.id]); await loadStories(); say("История удалена") }
        catch { say(error.localizedDescription) }
    }

    func storyViewers(_ s: StoryItem) async -> [JSON] {
        (try? await API.shared.rpc("lm_story_viewers", ["p_id": s.id])) as? [JSON] ?? []
    }

    func resolveStory(_ id: Int) async -> StoryItem? {
        guard let rows = (try? await API.shared.rpc("lm_stories_feed")) as? [JSON] else { return nil }
        applyStories(rows)
        return stories.flatMap(\.items).first { $0.id == id }
    }

    func replyStory(_ s: StoryItem, text: String) async -> Bool {
        do {
            guard await resolveStory(s.id) != nil else { say("История больше недоступна"); return false }
            guard let cid = try await API.shared.rpc("lm_open_dm", ["p_other": s.userId]) as? String else { return false }
            await prep(cid)
            guard chat(cid) != nil else { say("Не удалось открыть личный чат"); return false }
            let ok = await send(chatId: cid, kind: "text", body: text,
                meta: ["story": ["id": s.id, "kind": s.kind, "owner": s.userId, "mode": "reply"]])
            if ok { say("Ответ отправлен") }
            return ok
        } catch { say(error.localizedDescription); return false }
    }

    func shareStory(_ s: StoryItem, to cid: String, comment:String = "") async -> Bool {
        guard let fresh = await resolveStory(s.id), !fresh.noShot, chat(cid)?.canPost == true else {
            say("История недоступна для пересылки"); return false
        }
        // A reference, not a media copy: the recipient must independently have access to the story.
        return await send(chatId: cid, kind: "text", body: comment.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty ? "История" : String(comment.prefix(1000)),
            meta: ["story": ["id": s.id, "kind": s.kind, "owner": s.userId, "mode": "share"]])
    }

    // MARK: - вход на компьютере по QR-коду

    func approveQR(key: String) async {
        let ch = Realtime.shared.channel("lm-qr-" + key)
        var result: String?
        ch.onBroadcast = { ev, p in
            if ev == "qr", let t = p.str("t"), t == "ok" || t == "fail" { result = t }
        }
        await Realtime.shared.waitJoined(ch)
        Realtime.shared.broadcast(ch, event: "qr", payload: ["t": "scan"])
        do {
            let j = try await API.shared.function("/qr", body: [:]) as? JSON
            guard let th = j?.str("th") else { throw APIError(message: "Не удалось подтвердить вход", status: 0) }
            Realtime.shared.broadcast(ch, event: "qr", payload: ["t": "login", "th": th])
            for _ in 0..<30 where result == nil { try? await Task.sleep(nanoseconds: 500_000_000) }
            say(result == "ok" ? "Готово! Вы вошли на компьютере" : result == "fail" ? "Не получилось — обновите QR-код на компьютере" : "Компьютер не ответил — отсканируйте код заново")
        } catch {
            say(error.localizedDescription)
        }
        Realtime.shared.leave("lm-qr-" + key)
    }

    func cancelQR(key: String) async {
        let ch = Realtime.shared.channel("lm-qr-" + key)
        await Realtime.shared.waitJoined(ch)
        Realtime.shared.broadcast(ch, event: "qr", payload: ["t": "cancel"])
        Realtime.shared.leave("lm-qr-" + key)
    }

    // MARK: - сообщения

    /// Расшифровать сообщение личного чата (ключ чата уже подготовлен через prep)
    func dec(_ m: Message) -> Message {
        guard E2E.isEnc(m.body) else { return m }
        var x = m
        x.body = E2E.shared.decrypt(m.chatId, m.body)
        x.enc = true
        return x
    }

    func prep(_ chatId: String) async {
        if chat(chatId) == nil { await loadChats() }
        guard let c = chat(chatId), c.isPrivate else { return }
        // сначала ключ из сохранённого на устройстве (работает без сети), потом сверка с сервером
        await E2E.shared.prepare(chatId, peer: c.peerId)
        await E2E.shared.refresh(chatId, peer: c.peerId)
    }

    func loadMessages(_ chatId: String, older: Bool = false, preserveHistory: Bool = false) async {
        guard let me = myId else { return }
        // сразу показываем сохранённую переписку (без ожидания сети), потом обновляем с сервера
        if !older, (messages[chatId] ?? []).isEmpty, let cached = LocalCache.loadMessages(chatId) {
            if let c = chat(chatId), c.isPrivate { await E2E.shared.prepare(chatId, peer: c.peerId) }
            if (messages[chatId] ?? []).isEmpty {
                messages[chatId] = Array(cached.map { dec(Message(json: $0)) }.reversed()).filter { !hidden.contains($0.id) }
                if let rr = LocalCache.loadRows("react_" + chatId) {
                    var map = reactions
                    for r in rr { var x = Reaction(json: r); x.extra = r.bool("extra"); if map[x.messageId]?.contains(x) != true { map[x.messageId, default: []].append(x) } }
                    replaceReactions(map)
                }
            }
        }
        await prep(chatId)
        if cleared[chatId] == nil {
            let r = try? await API.shared.select("lm_members", ["select": "cleared_at", "chat_id": "eq." + chatId, "user_id": "eq." + me]).first
            cleared[chatId] = r?.date("cleared_at") ?? .distantPast
        }
        var q = ["select": "*", "chat_id": "eq." + chatId, "deleted": "eq.false", "order": "id.desc", "limit": "50"]
        if let c = cleared[chatId], c != .distantPast { q["created_at"] = "gt." + DateParser.string(c) }
        let current = messages[chatId] ?? []
        if older, let first = current.first(where: { $0.id > 0 }) { q["id"] = "lt.\(first.id)" }
        let rows: [JSON]
        // сообщения и «удалённые у себя» — параллельно
        async let hiddenRows = try? API.shared.select("lm_hidden", ["select": "message_id", "chat_id": "eq." + chatId])
        do { rows = try await API.shared.select("lm_messages", q) }
        catch {
            // нет сети — показываем последнюю сохранённую переписку этого чата
            if !older, (messages[chatId] ?? []).isEmpty, let cached = LocalCache.loadMessages(chatId) {
                let arr = Array(cached.map { dec(Message(json: $0)) }.reversed()).filter { !hidden.contains($0.id) }
                messages[chatId] = arr
                hasMore[chatId] = false
            }
            return
        }
        if !older { LocalCache.saveMessages(chatId, rows) }
        // сообщения, которые я удалил только у себя
        if let hr = await hiddenRows {
            for r in hr { if let id = r.int("message_id") { hidden.insert(id) } }
        }
        let arr = Array(rows.map { dec(Message(json: $0)) }.reversed()).filter { !hidden.contains($0.id) }
        guard myId == me else { return }
        var retainedOlder = false
        if older {
            let have = Set(current.map { $0.id })
            messages[chatId] = arr.filter { !have.contains($0.id) } + current
        } else {
            let latest = messages[chatId] ?? current
            let pending = latest.filter { $0.pending }
            let boundary = rows.last?.int("id")
            let cutoff = cleared[chatId] ?? .distantPast
            let retained = preserveHistory && boundary != nil && rows.count == 50 ? latest.filter { !$0.pending && !$0.deleted && !hidden.contains($0.id) && $0.id > 0 && $0.id < (boundary ?? 0) && $0.createdAt > cutoff } : []
            retainedOlder = !retained.isEmpty
            messages[chatId] = retained + arr + pending
        }
        if !retainedOlder { hasMore[chatId] = rows.count == 50 }
        await loadProfiles(arr.compactMap { $0.senderId })
        let ids = arr.map { $0.id }
        if !ids.isEmpty {
            let inIds = "in.(" + ids.map(String.init).joined(separator: ",") + ")"
            let revisions = reactionRevision
            let pendingAtStart = Set(ids.filter { (pendingReactions[$0] ?? 0) > 0 })
            async let rrT = try? API.shared.select("lm_reactions", ["select": "message_id,user_id,emoji", "message_id": inIds])
            async let rxT = try? API.shared.select("lm_reactions_extra", ["select": "message_id,user_id,emoji", "message_id": inIds])
            let (rrResult, rxResult) = await (rrT, rxT)
            guard myId == me else { return }
            if let rr = rrResult, let rx = rxResult {
                var fetched: [Int: [Reaction]] = [:]
                for r in rr { let x = Reaction(json: r); fetched[x.messageId, default: []].append(x) }
                for r in rx { var x = Reaction(json: r); x.extra = true; fetched[x.messageId, default: []].append(x) }
                var map = reactions
                var changed = false
                for id in ids where !pendingAtStart.contains(id) && (pendingReactions[id] ?? 0) == 0 && reactionRevision[id] == revisions[id] {
                    let next = fetched[id] ?? []
                    if !sameReactions(map[id] ?? [], next) { map[id] = next; reactionRevision[id] = UUID(); changed = true }
                }
                if changed { replaceReactions(map) }
                if !older && ids.allSatisfy({ !pendingAtStart.contains($0) && (pendingReactions[$0] ?? 0) == 0 }) {
                    let cached: [JSON] = ids.flatMap { id in
                        (map[id] ?? []).map { r in ["message_id": r.messageId, "user_id": r.userId, "emoji": r.emoji, "extra": r.extra] as JSON }
                    }
                    LocalCache.saveRows("react_" + chatId, cached)
                }
            }
        }
        var need = arr.compactMap { $0.replyTo }
        if let pm = chat(chatId)?.pinnedMessageId { need.append(pm) }
        let missing = need.filter { rid in findMessage(rid, in: chatId) == nil }
        if !missing.isEmpty {
            let rr = (try? await API.shared.select("lm_messages", ["select": "*", "id": "in.(" + missing.map(String.init).joined(separator: ",") + ")"])) ?? []
            for r in rr { let m = dec(Message(json: r)); replyCache[m.id] = m }
            await loadProfiles(rr.compactMap { $0.str("sender_id") })
        }
    }

    func findMessage(_ id: Int, in chatId: String) -> Message? {
        (messages[chatId] ?? []).first { $0.id == id } ?? replyCache[id]
    }

    func searchMessages(_ chatId: String, _ q: String) async -> [Message] {
        guard let owner = myId else { return [] }
        let needle = q.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !needle.isEmpty else { return [] }
        await prep(chatId)
        if cleared[chatId] == nil {
            let r = try? await API.shared.select("lm_members", ["select": "cleared_at", "chat_id": "eq." + chatId, "user_id": "eq." + owner]).first
            cleared[chatId] = r?.date("cleared_at") ?? .distantPast
        }
        let hiddenRows = (try? await API.shared.select("lm_hidden", ["select": "message_id", "chat_id": "eq." + chatId])) ?? []
        guard owner == myId, !Task.isCancelled else { return [] }
        let excluded = Set(hiddenRows.compactMap { $0.int("message_id") }).union(hidden)
        var found: [Message] = []
        var cursor: Int?
        // Search all message types locally, never transmit a private-chat query.
        while !Task.isCancelled, owner == myId, found.count < 60 {
            var params = ["select": "*", "chat_id": "eq." + chatId, "deleted": "eq.false", "order": "id.desc", "limit": "150"]
            if let cursor = cursor { params["id"] = "lt.\(cursor)" }
            if let since = cleared[chatId], since != .distantPast { params["created_at"] = "gt." + DateParser.string(since) }
            guard let rows = try? await API.shared.select("lm_messages", params), owner == myId, !Task.isCancelled else { break }
            let page = rows.map { dec(Message(json: $0)) }
            found += page.filter { !excluded.contains($0.id) && $0.kind != "system" && $0.kind != "call" && ($0.body ?? "").localizedCaseInsensitiveContains(needle) }
            guard rows.count == 150, let last = page.last?.id, last != cursor else { break }
            cursor = last
        }
        guard !Task.isCancelled, owner == myId else { return [] }
        if found.isEmpty {
            found = (messages[chatId] ?? []).reversed().filter { !$0.deleted && !excluded.contains($0.id) && ($0.body ?? "").localizedCaseInsensitiveContains(needle) }
        }
        let result = Array(found.prefix(60))
        for item in result { replyCache[item.id] = item }
        return result
    }

    /// «Прочитать все»: сразу на экране, на сервер — по каждому чату
    func markAllRead() {
        guard let me = myId else { return }
        let now = Date()
        for i in chats.indices where chats[i].unread > 0 {
            chats[i].unread = 0
            chats[i].lastReadAt = now
            let id = chats[i].id
            Notifier.clear(chat: id)
            UnreadMarks.shared.set(id, false)
            Task { try? await API.shared.update("lm_members", match: ["chat_id": id, "user_id": me], ["last_read_at": DateParser.string(now)]) }
        }
        Notifier.setBadge(0)
    }

    func loadUnseenReactions() async {
        guard loggedIn, let rows = (try? await API.shared.rpc("lm_unseen_reactions")) as? [JSON] else { return }
        LocalCache.saveRows("unseen_react", rows)
        applyUnseen(rows)
    }

    private func applyUnseen(_ rows: [JSON]) {
        var m: [String: UnseenReaction] = [:]
        for r in rows {
            guard let c = r.str("chat_id"), let e = r.str("emoji") else { continue }
            if c == openChatId { Task { await self.seenReactions(c) }; continue }
            m[c] = UnseenReaction(emoji: e, count: r.int("cnt") ?? 1, at: DateParser.parse(r.str("at")) ?? Date())
        }
        unseenReact = m
    }

    /// открыл чат — реакции просмотрены
    func seenReactions(_ chatId: String) async {
        unseenReact[chatId] = nil
        _ = try? await API.shared.rpc("lm_seen_reactions", ["p_chat": chatId])
    }

    private var unseenReloadTask: Task<Void, Never>?
    private func reactionArrived(chatId: String) {
        if chatId == openChatId { Task { await seenReactions(chatId) }; return }
        unseenReloadTask?.cancel()
        unseenReloadTask = Task { try? await Task.sleep(nanoseconds: 600_000_000); if !Task.isCancelled { await self.loadUnseenReactions() } }
    }

    func markRead(_ chatId: String) {
        guard peekRequest?.chatId != chatId else { return }
        if unseenReact[chatId] != nil { Task { await seenReactions(chatId) } }
        UnreadMarks.shared.set(chatId, false)   // ручная отметка «не прочитан» снимается, как только чат открыт
        guard let me = myId, isActive, let list = messages[chatId], let last = list.last(where: { $0.id > 0 }) else { return }
        if let c = chat(chatId), c.unread == 0, let lr = c.lastReadAt, lr >= last.createdAt { return }
        let ts = DateParser.string(last.createdAt.addingTimeInterval(0.001))
        if let i = chats.firstIndex(where: { $0.id == chatId }) {
            chats[i].unread = 0
            chats[i].lastReadAt = last.createdAt.addingTimeInterval(0.001)
        }
        Notifier.setBadge(chats.filter { !$0.muted }.reduce(0) { $0 + $1.unread })
        Notifier.clear(chat: chatId)
        Task { try? await API.shared.update("lm_members", match: ["chat_id": chatId, "user_id": me], ["last_read_at": ts]) }
    }

    @discardableResult
    func send(chatId: String, kind: String, body: String? = nil, media: String? = nil, meta: JSON = [:],
              replyTo: Int? = nil, forwardedFrom: String? = nil, pendingId: Int? = nil) async -> Bool {
        guard let me = myId else { return false }
        let pid: Int
        if let p = pendingId { pid = p } else {
            let temp = Message(pendingIn: chatId, sender: me, kind: kind, body: body, meta: meta, replyTo: replyTo)
            pid = temp.id
            withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) { messages[chatId, default: []].append(temp) }
        }
        func insertRow() async throws -> JSON? {
            var wire = body
            if kind == "text", let b = body {
                await prep(chatId)
                guard myId == me, chat(chatId) != nil else { throw CancellationError() }
                if let e = E2E.shared.encrypt(chatId, b) { wire = e }
                else if let c = chat(chatId), c.isPrivate && !c.peerBot && !isBotUser(c.peerId) { throw APIError(message: "Ключ шифрования пока недоступен. Сообщение не отправлено", status: 409) }
            }
            // Only the message category is exposed for notifications, never coordinates or a live-session ID.
            var noticeMeta = meta
            if kind == "text", let special = SpecialMsg.parse(body) {
                switch special {
                case .location: noticeMeta["notice_type"] = "location"
                case .live: noticeMeta["notice_type"] = "live_location"
                case .contact: noticeMeta["notice_type"] = "contact"
                }
            }
            var row: JSON = ["chat_id": chatId, "sender_id": me, "kind": kind, "meta": noticeMeta]
            if let b = wire { row["body"] = b }
            if let u = media { row["media_url"] = u }
            if let r = replyTo { row["reply_to"] = r }
            if let f = forwardedFrom { row["forwarded_from"] = f }
            return try await API.shared.insert("lm_messages", row)
        }
        do {
            var savedRow: JSON?
            do { savedRow = try await insertRow() }
            catch let e as APIError where e.message.contains("зашифровано") {
                // у собеседника только что появился ключ — обновляем и пробуем ещё раз
                E2E.shared.dropCaches()
                savedRow = try await insertRow()
            }
            guard let saved = savedRow else { throw APIError(message: "Не отправлено", status: 500) }
            Outbox.shared.remove(pid)
            let m = dec(Message(json: saved))
            var list = messages[chatId] ?? []
            list.removeAll { $0.id == pid }
            if !list.contains(where: { $0.id == m.id }) { list.append(m) }
            messages[chatId] = sorted(list)
            scheduleReload()
            Reminders.shared.repliedIn(chatId)   // ответили — напоминания по этому чату сервер уже снял
            if chat(chatId)?.isPrivate == true { Task { try? await Task.sleep(nanoseconds: 600_000_000); await Streaks.shared.load() } }
            return true
        } catch {
            // нет связи — сообщение остаётся с часиками и уйдёт само, когда сеть вернётся
            if Self.isOffline(error) {
                Outbox.shared.add(.init(pid: pid, chatId: chatId, kind: kind, body: body, media: media,
                                        meta: (try? JSONSerialization.data(withJSONObject: meta)) ?? Data(), replyTo: replyTo, forwardedFrom: forwardedFrom))
                return false
            }
            messages[chatId]?.removeAll { $0.id == pid }
            Outbox.shared.remove(pid)
            say("Не отправлено: " + error.localizedDescription)
            return false
        }
    }

    nonisolated static func isOffline(_ e: Error) -> Bool {
        if let u = e as? URLError { return u.code != .cancelled }
        if let a = e as? APIError { return a.status == 0 || a.status == 502 || a.status == 503 || a.status == 504 }
        return false
    }

    /// Отправка файла: сначала в списке появляется заглушка, потом файл загружается и сообщение уходит
    func sendMedia(chatId: String, kind: String, data: Data, ext: String, contentType: String, meta: JSON,
                   body: String? = nil, replyTo: Int? = nil, local: URL? = nil) {
        guard let me = myId else { return }
        let temp = Message(pendingIn: chatId, sender: me, kind: kind, body: body, meta: meta, replyTo: replyTo, local: local)
        withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) { messages[chatId, default: []].append(temp) }
        Task {
            var data = data, ext = ext, contentType = contentType, meta = meta
            // видео с камеры сжимаем до 720p — меньше ждать отправки и меньше трафика у получателей
            if kind == "video", let c = await VideoCompress.compress(data, ext: ext) {
                data = c; ext = "mp4"; contentType = "video/mp4"; meta["size"] = c.count
                if meta["name"] != nil { meta["name"] = "video.mp4" }
            }
            do {
                if data.count > BigFile.chunk {
                    // хранилище принимает до 50 МБ за раз — грузим частями, получатель склеит
                    var parts: [String] = []
                    var off = 0
                    var i = 0
                    while off < data.count {
                        let end = min(data.count, off + BigFile.chunk)
                        let u = try await API.shared.upload(data.subdata(in: off..<end), ext: "\(ext).p\(i)", contentType: "application/octet-stream")
                        parts.append(u); off = end; i += 1
                    }
                    var meta = meta
                    meta["parts"] = parts
                    meta["size"] = data.count
                    if meta["name"] == nil { meta["name"] = "\(kind == "video" ? "video" : "file").\(ext)" }
                    await send(chatId: chatId, kind: kind, body: body, media: parts[0], meta: meta, replyTo: replyTo, pendingId: temp.id)
                    return
                }
                let url = try await API.shared.upload(data, ext: ext, contentType: contentType)
                await send(chatId: chatId, kind: kind, body: body, media: url, meta: meta, replyTo: replyTo, pendingId: temp.id)
            } catch {
                messages[chatId]?.removeAll { $0.id == temp.id }
                say("Ошибка загрузки: " + error.localizedDescription)
            }
        }
    }

    func forward(_ m: Message, to chatId: String, quiet: Bool = false, hideAuthor: Bool = false) async {
        var forwardMeta = m.meta
        forwardMeta.removeValue(forKey: "forward_author_id")
        if hideAuthor {
            // Анонимная пересылка не переносит идентификатор автора.
            let ok = await send(chatId: chatId, kind: m.kind, body: m.body, media: m.mediaURL, meta: forwardMeta)
            if ok && !quiet { say("Сообщение переслано") }
            return
        }
        let from: String
        if let f = m.forwardedFrom, !f.isEmpty { from = f }
        else if let c = chat(m.chatId), c.isChannel { from = c.displayName }
        else { from = displayName(m.senderId) }
        if let f = m.forwardedFrom, !f.isEmpty {
            if let uid = m.meta.str("forward_author_id"), !uid.isEmpty { forwardMeta["forward_author_id"] = uid }
        } else if chat(m.chatId)?.isChannel != true, let uid = m.senderId, !uid.isEmpty {
            forwardMeta["forward_author_id"] = uid
        }
        let ok = await send(chatId: chatId, kind: m.kind, body: m.body, media: m.mediaURL, meta: forwardMeta, forwardedFrom: from)
        if ok && !quiet { say("Сообщение переслано") }
    }

    func delete(_ m: Message) async { await delete([m], everyone: true) }

    /// Удалить сообщения: у всех (исчезают у всех) или только у себя
    func delete(_ list: [Message], everyone: Bool) async {
        var ids = Set(list.map { $0.id }.filter { $0 > 0 })
        guard !ids.isEmpty, let chatId = list.first?.chatId else { return }
        // удаляем альбом целиком, а не одну картинку из него
        let albums = Set(list.compactMap { $0.meta["album"] as? String })
        if !albums.isEmpty {
            for m in messages[chatId] ?? [] where m.id > 0 && albums.contains((m.meta["album"] as? String) ?? "") { ids.insert(m.id) }
        }
        withAnimation(.easeOut(duration: 0.25)) {
            messages[chatId] = (messages[chatId] ?? []).filter { !ids.contains($0.id) }
        }
        do {
            for id in ids {
                if everyone {
                    try await API.shared.update("lm_messages", match: ["id": String(id)], ["deleted": true])
                } else {
                    hidden.insert(id)
                    try await API.shared.raw("POST", "/rest/v1/lm_hidden", body: ["message_id": id, "chat_id": chatId],
                                             headers: ["Prefer": "resolution=ignore-duplicates,return=minimal"])
                }
            }
            if chat(chatId)?.pinnedMessageId.map({ ids.contains($0) }) == true && everyone { try? await API.shared.update("lm_chats", match: ["id": chatId], ["pinned_message_id": NSNull()]) }
            scheduleReload()
        } catch { say(error.localizedDescription); await loadMessages(chatId) }
    }

    func edit(_ m: Message, text: String) async {
        await prep(m.chatId)
        let encrypted = m.kind == "text" ? E2E.shared.encrypt(m.chatId, text) : nil
        if m.kind == "text", let c = chat(m.chatId), c.isPrivate && !c.peerBot && !isBotUser(c.peerId), encrypted == nil { say("Ключ шифрования пока недоступен"); return }
        let wire = encrypted ?? text
        do { try await API.shared.update("lm_messages", match: ["id": String(m.id)], ["body": wire, "edited_at": DateParser.string(Date())]) }
        catch { say(error.localizedDescription) }
    }

    func pin(_ m: Message?, in chatId: String) async {
        do {
            try await API.shared.update("lm_chats", match: ["id": chatId], ["pinned_message_id": m.map { $0.id as Any } ?? NSNull()])
            if let m = m { replyCache[m.id] = m }
            await loadChats()
            say(m == nil ? "Сообщение откреплено" : "Сообщение закреплено")
        } catch { say(error.localizedDescription) }
    }

    func react(_ m: Message, _ emoji: String) async {
        guard let me = myId, m.id > 0 else { return }
        pendingReactions[m.id, default: 0] += 1
        defer {
            if myId == me {
                let left = (pendingReactions[m.id] ?? 1) - 1
                if left > 0 { pendingReactions[m.id] = left } else { pendingReactions[m.id] = nil }
            }
        }
        let list = reactions[m.id] ?? []
        let mine = list.filter { $0.userId == me }
        let others = list.filter { $0.userId != me }
        func delRow(_ table: String, _ e: String?) async {
            var q = [URLQueryItem(name: "message_id", value: "eq.\(m.id)"), URLQueryItem(name: "user_id", value: "eq." + me)]
            if let e = e { q.append(URLQueryItem(name: "emoji", value: "eq." + e)) }
            try? await API.shared.raw("DELETE", "/rest/v1/" + table, query: q)
        }
        if let had = mine.first(where: { $0.emoji == emoji }) {
            updateReactionList(m.id, others + mine.filter { $0.emoji != emoji })
            await delRow(had.extra ? "lm_reactions_extra" : "lm_reactions", emoji)
            return
        }
        let row: JSON = ["message_id": m.id, "user_id": me, "chat_id": m.chatId, "emoji": emoji]
        if isPremium && mine.count >= 3 { say("Можно поставить не больше 3 реакций"); return }
        ReactionFX.shared.mark(m.id, emoji)
        var sentRevision: UUID?
        do {
            if !isPremium {
                // бесплатно: одна реакция, новая заменяет прежнюю
                updateReactionList(m.id, others + [Reaction(messageId: m.id, userId: me, emoji: emoji)])
                sentRevision = reactionRevision[m.id]
                try await API.shared.raw("POST", "/rest/v1/lm_reactions", query: [URLQueryItem(name: "on_conflict", value: "message_id,user_id")],
                                         body: row, headers: ["Prefer": "resolution=merge-duplicates,return=minimal"])
                return
            }
            if !mine.contains(where: { !$0.extra }) {
                updateReactionList(m.id, others + mine + [Reaction(messageId: m.id, userId: me, emoji: emoji)])
                sentRevision = reactionRevision[m.id]
                try await API.shared.raw("POST", "/rest/v1/lm_reactions", query: [URLQueryItem(name: "on_conflict", value: "message_id,user_id")],
                                         body: row, headers: ["Prefer": "resolution=merge-duplicates,return=minimal"])
            } else {
                updateReactionList(m.id, others + mine + [Reaction(messageId: m.id, userId: me, emoji: emoji, extra: true)])
                sentRevision = reactionRevision[m.id]
                try await API.shared.raw("POST", "/rest/v1/lm_reactions_extra", body: row, headers: ["Prefer": "return=minimal"])
            }
        } catch {
            guard myId == me else { return }
            if reactionRevision[m.id] == sentRevision { updateReactionList(m.id, list) }
            say(error.localizedDescription)
        }
    }

    // MARK: обои чатов

    @Published var chatWalls: [String: ChatWall] = [:]

    func loadChatWalls() async {
        guard let me = myId else { return }
        guard let rows = try? await API.shared.select("lm_chat_wall", ["select": "chat_id,preset,url,blur,dim,set_by", "user_id": "eq." + me]) else { return }
        LocalCache.saveRows("walls", rows)
        applyWalls(rows)
    }

    private func applyWalls(_ rows: [JSON]) {
        var map: [String: ChatWall] = [:]
        for r in rows {
            guard let cid = r.str("chat_id") else { continue }
            map[cid] = ChatWall(preset: r.int("preset"), url: r.str("url"), blur: r.bool("blur"), dim: r.int("dim") ?? 0, setBy: r.str("set_by"))
        }
        chatWalls = map
    }

    func setWall(chat: String, preset: Int?, url: String?, blur: Bool, dim: Int, both: Bool) async -> Bool {
        var p: JSON = ["p_chat": chat, "p_blur": blur, "p_dim": dim, "p_both": both]
        p["p_preset"] = preset.map { $0 as Any } ?? NSNull()
        p["p_url"] = url.map { $0 as Any } ?? NSNull()
        do { _ = try await API.shared.rpc("lm_set_wall", p); await loadChatWalls(); return true }
        catch { say(error.localizedDescription); return false }
    }

    func clearWall(chat: String) async {
        guard let me = myId else { return }
        chatWalls[chat] = nil
        try? await API.shared.raw("DELETE", "/rest/v1/lm_chat_wall", query: [URLQueryItem(name: "chat_id", value: "eq." + chat), URLQueryItem(name: "user_id", value: "eq." + me)])
    }

    private func sorted(_ list: [Message]) -> [Message] {
        let real = list.filter { $0.id > 0 }.sorted { $0.id < $1.id }
        let pend = list.filter { $0.id <= 0 }
        return real + pend
    }

    // MARK: - «печатает…»

    /// «печатает…» слушаем во всех недавних чатах — чтобы видеть его и в списке чатов
    private func syncTypingChannels() {
        guard loggedIn, myId != nil else { return }
        var want = Set(chats.prefix(40).map { $0.id })
        if let o = openChatId { want.insert(o) }
        for (id, _) in typingChannels where !want.contains(id) {
            Realtime.shared.leave("lm-typing-" + id)
            typingChannels[id] = nil
        }
        for id in want where typingChannels[id] == nil { typingChannels[id] = makeTypingChannel(id) }
    }

    private func makeTypingChannel(_ id: String) -> Realtime.Channel {
        let ch = Realtime.shared.channel("lm-typing-" + id)
        ch.onBroadcast = { [weak self] ev, p in
            guard ev == "typing", let self = self, let uid = p.str("uid"), uid != self.myId else { return }
            self.typingAct[id + uid] = p.str("act") ?? "typing"
            if p.str("act") == "stop" { self.typing[id]?[uid] = nil; return }
            self.typing[id, default: [:]][uid] = p.str("name") ?? ""
            self.typingClear[id + uid]?.cancel()
            self.typingClear[id + uid] = Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: 4_000_000_000)
                if Task.isCancelled { return }
                self?.typing[id]?[uid] = nil
            }
        }
        return ch
    }

    /// Сообщить собеседникам: печатаю («typing»), записываю голосовое («voice») или кружок («video»), закончил («stop»)
    func userTyping(_ chatId: String, act: String = "typing") {
        guard peekRequest?.chatId != chatId else { return }
        guard let me = self.me else { return }
        let ch = typingChannels[chatId] ?? makeTypingChannel(chatId)
        typingChannels[chatId] = ch
        guard act != lastTypingAct || act == "stop" || Date().timeIntervalSince(lastTypingSent) > 2.5 else { return }
        lastTypingSent = Date()
        lastTypingAct = act
        Realtime.shared.broadcast(ch, event: "typing", payload: ["uid": me.id, "name": me.name, "act": act])
    }

    // MARK: черновики — недописанный текст по чатам, хранится на устройстве
    private var draftUploads: [String: Task<Void, Never>] = [:]
    func queueDraft(_ chat: String, text: String, reply: Int?) {
        guard let owner = myId else { return }
        let id = owner + ":" + chat
        draftUploads[id]?.cancel()
        let stamp = Int64(Date().timeIntervalSince1970 * 1000)
        let value = text.isEmpty ? "" : "\(reply ?? 0)\n" + text
        draftUploads[id] = Task {
            if !value.isEmpty { try? await Task.sleep(nanoseconds: 650_000_000) }
            guard !Task.isCancelled, self.myId == owner else { return }
            _ = try? await E2E.shared.syncDraft(chat, owner: owner, value: value, stamp: stamp)
            if !Task.isCancelled { self.draftUploads[id] = nil }
        }
    }

    func pendingDraft(_ chat: String) -> Bool {
        draftUploads[(myId ?? "") + ":" + chat] != nil
    }

    private var drafts: [String: String] = [:]
    @Published private(set) var draftsRev = 0
    private var draftsOwner: String?
    private var draftsKey: String? { myId.map { "lm_drafts_" + $0 } }
    func draft(_ chatId: String) -> String? {
        loadDraftsIfNeeded()
        let d = drafts[chatId] ?? ""
        return d.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : d
    }
    /// publish=false — тихо сохранить при наборе (без перерисовки всего приложения на каждую букву)
    func setDraft(_ chatId: String, _ text: String, publish: Bool = true) {
        loadDraftsIfNeeded()
        let v = text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : String(text.prefix(4000))
        if drafts[chatId] == v { if publish { draftsRev += 1 }; return }
        drafts[chatId] = v
        if let k = draftsKey { UserDefaults.standard.set(drafts, forKey: k) }
        if publish { draftsRev += 1 }
    }
    private func loadDraftsIfNeeded() {
        guard let k = draftsKey, draftsOwner != k else { return }
        draftsOwner = k
        drafts = (UserDefaults.standard.dictionary(forKey: k) as? [String: String]) ?? [:]
    }

    func typingText(_ chatId: String) -> String? {
        guard let t = typing[chatId], !t.isEmpty else { return nil }
        func verb(_ uid: String) -> String {
            switch typingAct[chatId + uid] {
            case "voice": return "записывает голосовое…"
            case "video": return "записывает видеосообщение…"
            default: return "печатает…"
            }
        }
        if chat(chatId)?.isPrivate == true, let u = t.keys.first { return verb(u) }
        if t.count == 1, let u = t.keys.first { return displayName(u) + " " + verb(u) }
        let names = t.keys.map { displayName($0) }.prefix(2)
        return names.joined(separator: ", ") + " печатают…"
    }

    // MARK: - живые обновления

    private func onDB(_ d: JSON) {
        let table = d.str("table") ?? ""
        let type = d.str("type") ?? ""
        let rec = d.dict("record")
        switch table {
        case "lm_messages":
            let m0 = Message(json: rec)
            guard m0.id > 0, !m0.chatId.isEmpty else { return }
            Task { @MainActor in
                if E2E.isEnc(m0.body) { await self.prep(m0.chatId) }
                let m = self.dec(m0)
                if type == "INSERT" { self.incoming(m) }
                else if type == "UPDATE" {
                    if var list = self.messages[m.chatId], let i = list.firstIndex(where: { $0.id == m.id }) {
                        if m.deleted { list.remove(at: i) } else { list[i] = m }
                        withAnimation(.easeOut(duration: 0.25)) { self.messages[m.chatId] = list }
                    }
                    if self.replyCache[m.id] != nil { self.replyCache[m.id] = m }
                    if m.kind == "call" { Task { await self.loadCalls() } }
                    self.scheduleReload()
                }
            }
        case "lm_members":
            if type == "UPDATE", let id = rec.str("chat_id"), let peer = rec.str("user_id"), peer != myId,
               let date = rec.date("last_read_at"),
               let i = chats.firstIndex(where: { $0.id == id && $0.isPrivate && $0.peerId == peer }),
               date > (chats[i].othersReadAt ?? .distantPast) {
                chats[i].othersReadAt = date
            }
            scheduleReload()
        case "lm_reactions", "lm_reactions_extra":
            let isExtra = table == "lm_reactions_extra"
            if type == "DELETE" {
                let old = d.dict("old_record")
                if let mid = old.int("message_id"), let uid = old.str("user_id"), uid != myId {
                    let e = old.str("emoji")
                    let next = (reactions[mid] ?? []).filter { !($0.userId == uid && $0.extra == isExtra && (e == nil || $0.emoji == e)) }
                    updateReactionList(mid, next)
                    if let c = old.str("chat_id"), unseenReact[c] != nil { reactionArrived(chatId: c) }
                }
            } else {
                var r = Reaction(json: rec)
                r.extra = isExtra
                guard r.messageId > 0, r.userId != myId else { return }
                var list = reactions[r.messageId] ?? []
                guard !list.contains(r) else { return }
                if let c = rec.str("chat_id") { reactionArrived(chatId: c) }
                ReactionFX.shared.mark(r.messageId, r.emoji)
                if !isExtra { list.removeAll { $0.userId == r.userId && !$0.extra } }
                list.removeAll { $0.userId == r.userId && $0.emoji == r.emoji }
                list.append(r)
                updateReactionList(r.messageId, list)
            }
        case "lm_chat_wall":
            Task { await loadChatWalls() }
        default:
            break
        }
    }

    private func incoming(_ m: Message) {
        if var list = messages[m.chatId], !list.contains(where: { $0.id == m.id }) {
            if m.senderId == myId, let i = list.firstIndex(where: { $0.pending && $0.kind == m.kind && $0.body == m.body }) {
                list.remove(at: i)
            }
            list.append(m)
            withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) { messages[m.chatId] = sorted(list) }
        }
        if let s = m.senderId { typing[m.chatId]?[s] = nil }
        if m.kind == "call" { Task { await loadCalls() } }
        scheduleReload()
        if m.kind == "system" && (m.meta.keys.contains("streak") || m.meta.keys.contains("streak_lost")) { Task { await Streaks.shared.load() } }
        guard m.senderId != myId, m.kind != "system" else { return }
        if chat(m.chatId)?.isPrivate == true { Task { try? await Task.sleep(nanoseconds: 600_000_000); await Streaks.shared.load() } }
        if let sid = m.senderId, profiles[sid] == nil { Task { _ = await profile(sid) } }
        // чат открыт (в том числе если поверх него открыт профиль собеседника) — баннер не нужен
        let visible = isActive && peekRequest?.chatId != m.chatId && (openChatId == m.chatId || path.last == m.chatId)
        // «Не беспокоить»: обычные сообщения приходят без звука, баннера и уведомления; срочные — громко
        let urgent = m.meta.bool("urgent")
        let quiet = DNDStore.shared.active && !urgent
        if isActive && m.kind != "call" && chat(m.chatId)?.muted != true && !quiet { if urgent { playUrgentSound() } else { playIncomingSound() } }
        let receipt = ["gift", "premium_gift", "lumen_transfer"].contains(m.kind)
        if visible {
            markRead(m.chatId)
            if !receipt { return }
        }
        // звонок, который ещё идёт, показывает экран звонка — отдельное уведомление не нужно
        if m.kind == "call" && (m.metaStatus == nil || m.metaStatus == "ended" || m.metaStatus == "rejected") { return }
        guard !notified.contains(m.id) else { return }
        notified.insert(m.id)
        guard !quiet, let account = myId else { return }
        Task {
            if chat(m.chatId) == nil { await loadChats() }
            let c = chat(m.chatId)
            if c?.muted == true { return }
            if let sid = m.senderId { _ = await profile(sid) }
            guard account == myId else { return }
            let senderName = displayName(m.senderId)
            var title: String
            var body = m.preview
            if m.kind == "gift" { body = "Вам отправили подарок" }
            if m.kind == "premium_gift" { body = "Вам подарили Lumo Premium" }
            if m.kind == "lumen_transfer" { body = "Вам перевели люмены" }
            if m.kind == "call" { body = m.isVideoCall ? "Пропущенный видеозвонок" : "Пропущенный звонок" }
            if m.kind == "capsule" { body = "Капсула времени" }
            if m.kind == "capsule_open" { body = "Капсула времени открылась" }
            if c?.isPrivate ?? true { title = (urgent ? "Срочно · " : "") + senderName }
            else if c?.isChannel == true { title = c?.displayName ?? "Канал" }
            else { title = c?.displayName ?? "Группа"; body = senderName + ": " + body }
            title = Notifier.addressed(c?.isChannel == false && c?.isPrivate == false ? senderName : title, me?.username ?? "", me?.name ?? "")
            // Баннер внутри приложения — показываем всегда, пока Lumo открыт, независимо
            // от того, разрешены ли системные уведомления (их могли и не разрешить)
            // пока грузились данные, этот чат могли открыть — тогда баннер не показываем
            if self.isActive && (receipt || (self.peekRequest?.chatId != m.chatId && self.openChatId != m.chatId && self.path.last != m.chatId)) {
                let av = (c?.isPrivate ?? true) ? c?.peerAvatar : c?.avatarURL
                let col = (c?.isPrivate ?? true) ? (c?.peerColor ?? 0) : (c?.color ?? 0)
                self.showBanner(IncomingBanner(id: "m\(m.id)", chatId: m.chatId, title: title, body: body, avatarURL: av, color: col, account: account))
            }
            // системное уведомление — только когда приложение свёрнуто
            if !self.isActive {
                let pr = m.senderId.flatMap { self.profiles[$0] }
                let snd = m.senderId.map { (id: $0, name: senderName, avatar: pr?.avatarURL, color: pr?.color ?? 0) }
                let isGroup = !(c?.isPrivate ?? true) && c?.isChannel != true
                let grp = isGroup ? (name: c?.displayName ?? "Группа", avatar: c?.avatarURL, color: c?.color ?? 0) : nil
                let chSender = c?.isChannel == true ? (id: m.chatId, name: c?.displayName ?? "Канал", avatar: c?.avatarURL, color: c?.color ?? 0) : nil
                Notifier.show(id: "m\(m.id)", title: title, body: body, chatId: m.chatId, urgent: urgent,
                              account: account, canReply: c?.canPost == true && m.kind != "call",
                              image: m.kind == "image" ? m.mediaURL : nil,
                              sender: chSender ?? snd, group: grp)
            }
        }
    }
}

/// Баннер нового сообщения внутри приложения (отдельный чат от открытого сейчас)
struct IncomingBanner: Identifiable, Equatable {
    let id: String
    let chatId: String
    let title: String
    let body: String
    let avatarURL: String?
    let color: Int
    var account: String? = nil
}

extension AppModel {
    /// Короткий звук нового сообщения, когда Lumo открыт (с беззвучным режимом iPhone не звучит)
    func playIncomingSound() {
        let now = Date()
        guard now.timeIntervalSince(AppModel.lastSound) > 0.8, CallManager.shared.state == .idle else { return }
        AppModel.lastSound = now
        AudioServicesPlaySystemSound(1003)
    }
    /// срочное: заметный звук и вибрация
    func playUrgentSound() {
        AppModel.lastSound = Date()
        AudioServicesPlayAlertSound(1005)
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
    static var lastSound = Date.distantPast
}

// MARK: - примерные данные для скриншотов (запуск с LUMO_SNAPSHOT)

extension AppModel {
    func loadDemo(_ mode: String) {
        let me = "00000000-0000-0000-0000-000000000001"
        let ann = "00000000-0000-0000-0000-000000000002"
        let max = "00000000-0000-0000-0000-000000000003"
        let kate = "00000000-0000-0000-0000-000000000004"
        demoUser = me
        started = true
        demo = mode
        let now = Date()
        func iso(_ s: Double) -> String { DateParser.string(now.addingTimeInterval(-s)) }
        self.me = Profile(json: ["id": me, "name": "Вы", "username": "me", "color": 1])
        profiles[me] = self.me
        profiles[ann] = Profile(json: ["id": ann, "name": "Анна Смирнова", "username": "anna_sm", "color": 0,
                                       "bio": "Люблю путешествия и кофе", "last_seen": iso(30)])
        profiles[max] = Profile(json: ["id": max, "name": "Максим", "username": "maxim", "color": 2, "last_seen": iso(600)])
        profiles[kate] = Profile(json: ["id": kate, "name": "Катя", "username": "katya", "color": 5, "last_seen": iso(3600)])
        online = [ann]
        chats = [
            ChatItem(json: ["chat_id": "c1", "type": "private", "peer_id": ann, "peer_name": "Анна Смирнова", "peer_username": "anna_sm",
                            "peer_color": 0, "last_id": 5, "last_kind": "text", "last_body": "До встречи!", "last_sender": ann,
                            "last_at": iso(60), "unread": 2, "role": "member"]),
            ChatItem(json: ["chat_id": "c2", "type": "private", "peer_id": max, "peer_name": "Максим", "peer_username": "maxim",
                            "peer_color": 2, "last_id": 9, "last_kind": "voice", "last_sender": max, "last_at": iso(900), "role": "member"]),
            ChatItem(json: ["chat_id": "c3", "type": "group", "title": "Друзья", "color": 3, "members_count": 5,
                            "last_id": 12, "last_kind": "text", "last_body": "Кто идёт в кино?", "last_sender": kate,
                            "last_sender_name": "Катя", "last_at": iso(3000), "unread": 4, "role": "member"]),
            ChatItem(json: ["chat_id": "c4", "type": "private", "peer_id": kate, "peer_name": "Катя", "peer_username": "katya",
                            "peer_color": 5, "last_id": 20, "last_kind": "video_note", "last_sender": me, "last_at": iso(7200), "role": "member"]),
        ]
        chatsLoaded = true
        typing["c2"] = [max: "Максим"]
        let texts: [(String, String, Double)] = [
            (ann, "Привет! Как дела?", 900), (me, "Привет! Всё отлично, а у тебя?", 840),
            (ann, "Тоже хорошо. Завтра встречаемся в 7?", 700), (me, "Да, договорились", 650),
            (ann, "Отлично, тогда до завтра", 120), (ann, "До встречи!", 60),
        ]
        messages["c1"] = texts.enumerated().map { i, t in
            Message(json: ["id": i + 1, "chat_id": "c1", "sender_id": t.0, "kind": "text", "body": t.1, "created_at": iso(t.2)])
        }
        if mode == "bot" {
            profiles[ann] = Profile(json: ["id": ann, "name": "Lumo Test Bot", "username": "testbot", "is_bot": true])
            chats[0] = ChatItem(json: ["chat_id": "c1", "type": "private", "peer_id": ann, "peer_name": "Lumo Test Bot",
                                      "peer_bot": true, "last_id": 6, "last_kind": "text", "last_body": "/help", "last_at": iso(60), "role": "member"])
            botMenus[ann] = ["Открыть", "https://example.com"]
            messages["c1"]?[5] = Message(json: ["id": 6, "chat_id": "c1", "sender_id": ann, "kind": "text",
                "body": "Команды: /start и /help", "created_at": iso(60),
                "meta": ["buttons": [[["text": "Помощь", "data": "help"], ["text": "Открыть", "web_app": "https://example.com"]]]]])
        }
        hasMore["c1"] = false
        loggedIn = true
        if mode != "list" && mode != "incoming" && mode != "me" && mode != "edit" && mode != "privacy" { path = ["c1"] }
        if mode == "edit" { tab = .settings; settingsPath = [.profileEdit] }
        if mode == "privacy" { tab = .settings; settingsPath = [.privacy] }
        if mode == "me" { tab = .settings; settingsPath = [.profile]; profiles[me]?.bio = "Lumo — бета-версия"; self.me = profiles[me] }
        if mode == "incoming" { CallManager.shared.demoIncoming(name: "Анна Смирнова") }
    }
}


struct UnseenReaction: Equatable {
    let emoji: String
    let count: Int
    let at: Date
    /// эмодзи для текста превью (свои картинки-реакции текстом не показать)
    var shown: String? { emoji.count <= 4 && !emoji.contains(":") ? emoji : nil }
}
