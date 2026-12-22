package ru.volshebnymir.lumo.core

import kotlinx.coroutines.ensureActive

import android.content.Context
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.async
import kotlinx.coroutines.sync.withLock
import java.util.UUID
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import org.json.JSONArray
import org.json.JSONObject
import java.util.Date
import ru.volshebnymir.lumo.ui.DeviceSession

/** Экраны приложения (свой простой стек навигации) */
sealed class Screen {
    data class Chat(val id: String) : Screen()
    data class Info(val chatId: String) : Screen()
    data class Person(val userId: String) : Screen()
    data object MyProfile : Screen()
    data object EditProfile : Screen()
    data object Appearance : Screen()
    data object About : Screen()
    data object NewChat : Screen()
    data object CallsHistory : Screen()
    data object Notifications : Screen()
    data object Privacy : Screen()
    data object Blocked : Screen()
    data class ChatSearch(val chatId: String) : Screen()
    data class PrivacyKey(val key: String) : Screen()
    data object EditUsername : Screen()
    data object EditColor : Screen()
    data object Premium : Screen()
    data object MsgPrivacy : Screen()
    data object Devices : Screen()
    data object Language : Screen()
    data object Phone : Screen()
    data object Wallet : Screen()
    data object Gifts : Screen()
    data class Comments(val chatId: String, val postId: Int) : Screen()
    data class EditChat(val chatId: String) : Screen()
    data object TwoFa : Screen()
    data object Reminders : Screen()
    data object Dnd : Screen()
    data object Capsules : Screen()
    data object Streaks : Screen()
    data object DataStorage : Screen()
    data object StorageUsage : Screen()
    data object NetUsage : Screen()
    data class AutoDl(val cellular: Boolean) : Screen()
    data class DocumentViewer(val path: String, val name: String) : Screen()
}

enum class Tab { Contacts, Calls, Chats, Settings }

/** Состояние приложения: вход, чаты, сообщения, живые обновления. Всё меняется на главном потоке. */
object AppModel {
    val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)
    lateinit var ctx: Context

    var loggedIn by mutableStateOf(false)
    var me by mutableStateOf<Profile?>(null)
    /** мой аккаунт заблокирован администрацией — поверх всего показывается окно блокировки */
    var myBan by mutableStateOf<BanInfo?>(null)
    private var banJob: kotlinx.coroutines.Job? = null
    val chats = mutableStateListOf<ChatItem>()
    var chatsLoaded by mutableStateOf(false)
    val messages = mutableStateMapOf<String, List<Message>>()
    // черновики: недописанный текст по чатам, хранится на устройстве
    val drafts = mutableStateMapOf<String, String>()
    private var draftsOwner: String? = null
    private fun draftsLoad() {
        val k = myId?.let { "lm_drafts_$it" } ?: return
        if (draftsOwner == k) return
        draftsOwner = k
        drafts.clear()
        runCatching {
            val o = org.json.JSONObject(ctx.getSharedPreferences("lumo_prefs", Context.MODE_PRIVATE).getString(k, "{}") ?: "{}")
            o.keys().forEach { id -> o.optString(id).takeIf { it.isNotBlank() }?.let { drafts[id] = it } }
        }
    }
    fun draft(chatId: String): String? { return drafts[chatId]?.takeIf { it.isNotBlank() } }
    private val draftUploads = mutableMapOf<String, kotlinx.coroutines.Job>()
    fun pendingDraft(chat: String) = draftUploads.containsKey("$myId:$chat")

    fun queueDraft(chat: String, text: String, reply: Int?) {
        val owner = myId ?: return
        val id = "$owner:$chat"
        val stamp = System.currentTimeMillis()
        draftUploads[id]?.cancel()
        val value = if (text.isEmpty()) "" else (reply ?: 0).toString() + "\n" + text
        draftUploads[id] = scope.launch {
            kotlinx.coroutines.yield()
            if (value.isNotEmpty()) kotlinx.coroutines.delay(650)
            runCatching { E2E.syncDraft(chat, owner, value, stamp) }
            if (kotlin.coroutines.coroutineContext[kotlinx.coroutines.Job]?.isActive == true) draftUploads.remove(id)
        }
    }

    fun setDraft(chatId: String, text: String) {
        runCatching { draftsLoad() }
        val v = text.takeIf { it.isNotBlank() }?.take(4000)
        if (drafts[chatId] == v) return
        if (v == null) drafts.remove(chatId) else drafts[chatId] = v
        val k = draftsOwner ?: return
        runCatching {
            val o = org.json.JSONObject(); drafts.forEach { (id, t) -> o.put(id, t) }
            ctx.getSharedPreferences("lumo_prefs", Context.MODE_PRIVATE).edit().putString(k, o.toString()).apply()
        }
    }
    val hasMore = mutableStateMapOf<String, Boolean>()
    val profiles = mutableStateMapOf<String, Profile>()
    val reactions = mutableStateMapOf<Int, List<Reaction>>()
    val typing = mutableStateMapOf<String, Map<String, String>>()
    val online = mutableStateMapOf<String, Boolean>()
    val contacts = mutableStateListOf<String>()
    val aliases = mutableStateMapOf<String, String>()
    /** нажатие «Чаты» на нижней панели — список прокручивается наверх */
    var chatsTopTick by mutableIntStateOf(0)
    var tab by mutableStateOf(Tab.Chats)
    val stack = mutableStateListOf<Screen>()
    var toast by mutableStateOf<String?>(null)
    var netStatus by mutableStateOf<String?>(null)
    var botName by mutableStateOf<String?>(null)
    var peekChatId: String? = null
    var flowBanner by mutableStateOf<ru.volshebnymir.lumo.ui.FlowBanner?>(null)
    var pendingJump by mutableStateOf<Int?>(null)
    var inlineSearchFor by mutableStateOf<String?>(null)
    var openChatId: String? = null
        set(v) { if (field != v) { field = v; syncTyping() } }
    /** непросмотренные реакции на мои сообщения по чатам: «Реакция ... на Ваше сообщение» и сердечко в списке */
    val unseenReact = mutableStateMapOf<String, UnseenReaction>()
    private var unseenJob: Job? = null

    suspend fun loadUnseenReactions() {
        if (!loggedIn) return
        val rows = runCatching { (Api.rpc("lm_unseen_reactions") as? JSONArray).objects() }.getOrNull() ?: return
        LocalCache.saveRows(ctx, "unseen_react", rows)
        applyUnseen(rows)
    }

    private fun applyUnseen(rows: List<JSONObject>) {
        val m = HashMap<String, UnseenReaction>()
        for (r in rows) {
            val c = r.str("chat_id") ?: continue; val e = r.str("emoji") ?: continue
            if (c == openChatId) { scope.launch { seenReactions(c) }; continue }
            m[c] = UnseenReaction(e, r.int("cnt") ?: 1, Dates.parse(r.str("at")) ?: java.util.Date())
        }
        unseenReact.keys.filter { it !in m }.forEach { unseenReact.remove(it) }; unseenReact.putAll(m)
    }

    suspend fun seenReactions(chatId: String) {
        unseenReact.remove(chatId)
        runCatching { Api.rpc("lm_seen_reactions", jsonOf("p_chat" to chatId)) }
    }

    private fun reactionArrived(chatId: String) {
        if (chatId == openChatId) { scope.launch { seenReactions(chatId) }; return }
        unseenJob?.cancel()
        unseenJob = scope.launch { delay(600); loadUnseenReactions() }
    }
    var isActive = false
    var unreadTotal by mutableIntStateOf(0)

    private var started = false
    private val replyCache = mutableMapOf<Int, Message>()
    private val cleared = mutableMapOf<String, Date>()
    private val notified = java.util.concurrent.ConcurrentHashMap.newKeySet<Int>()
    fun claimNotification(id: Int) = notified.add(id)
    private val typingChannels = mutableMapOf<String, Realtime.Channel>()
    private val typingClear = mutableMapOf<String, Job>()
    private var lastTypingSent = 0L
    private var reloadJob: Job? = null
    private var toastJob: Job? = null
    private var netJob: Job? = null
    private var onlineChannel: Realtime.Channel? = null
    private var presenceJob: Job? = null

    var demoId: String? = null
    val myId: String? get() = Api.userId ?: demoId

    fun init(c: Context) {
        if (::ctx.isInitialized) return
        ctx = c.applicationContext
        Notifier.setup(ctx)
        Calls.init(ctx)
        Api.init(ctx)
        scope.launch { Fast.refreshNodes() }
        E2E.init(ctx)
        loggedIn = Api.session != null
        Api.onSession = { s ->
            scope.launch {
                if (s != null) Realtime.updateToken(s.access) else if (loggedIn) resetAfterLogout()
            }
        }
    }

    var openUrl: ((String) -> Unit)? = null

    /** Открытое мини-приложение бота */
    var miniApp by mutableStateOf<MiniAppReq?>(null)
    /** Кнопка мини-приложения у бота: id бота → (текст, адрес) */
    val botMenus = mutableStateMapOf<String, Pair<String, String>?>()

    suspend fun loadBotMenu(botId: String) {
        if (botMenus.containsKey(botId)) return
        val j = runCatching { Api.rpc("lm_bot_info", jsonOf("p_id" to botId)) as? JSONObject }.getOrNull()
        val u = j?.str("web_app_url")
        botMenus[botId] = if (u != null) (j?.str("menu_text") ?: "Открыть") to u else null
    }

    /** «Создать бота»: открывает конструктор в BotFather */
    suspend fun openBotFather() {
        val r = search("botfather").firstOrNull { it.username == "botfather" }
        if (r == null) { say("Конструктор ботов пока недоступен"); return }
        miniApp = MiniAppReq(r.id, null)
    }

    /** Нажатие кнопки под сообщением бота */
    fun botPress(m: Message, b: BotBtn) {
        if (!b.webApp.isNullOrEmpty() && m.senderId != null) { miniApp = MiniAppReq(m.senderId, b.webApp); return }
        if (!b.url.isNullOrEmpty()) {
            // оплата — в окне оплаты внутри Lumo
            if ((android.net.Uri.parse(b.url).host ?: "").endsWith("yoomoney.ru")) ru.volshebnymir.lumo.ui.Pay.open(b.url, ru.volshebnymir.lumo.ui.Pay.orderFrom(b.url))
            else openUrl?.invoke(b.url)
            return
        }
        val d = b.data ?: return
        scope.launch {
            try {
                val body = JSONObject().put("message_id", m.id).put("data", d)
                if (d.startsWith("pay_")) body.put("inline", true)
                val r = Api.botFunction("/cb", body) as? JSONObject
                val pu = r?.str("pay_url")
                if (pu != null) { ru.volshebnymir.lumo.ui.Pay.open(pu, r.str("order_id")); return@launch }
                r?.str("toast")?.let { say(it) }
            } catch (e: Exception) { say("Не удалось выполнить действие") }
        }
    }

    fun say(text: String) {
        toast = text
        toastJob?.cancel()
        toastJob = scope.launch { delay(2600); toast = null }
    }

    fun push(s: Screen) { stack.add(s) }
    fun pop(): Boolean { if (stack.isEmpty()) return false; stack.removeAt(stack.size - 1); return true }

    fun chat(id: String) = chats.firstOrNull { it.id == id }
    /** В сети — если человек разрешил мне видеть время захода */
    fun isOnline(uid: String?) = uid != null && uid !in blockedMe && profiles[uid]?.isBot != true && online[uid] == true && (uid == myId || profiles[uid]?.showSeen != false)
    fun displayName(uid: String?): String {
        if (uid == null) return "Lumo"
        if (uid == myId) return me?.name ?: "Вы"
        if (profiles[uid]?.isBot != true) aliases[uid]?.takeIf { it.isNotEmpty() }?.let { return it }
        return profiles[uid]?.name ?: "Пользователь"
    }

    fun lastSeenText(uid: String?, fallback: Date? = null): String {
        if (uid != null && uid in blockedMe) return "был очень давно"
        if (uid != null && profiles[uid]?.isBot == true) return "бот"
        if (isOnline(uid)) return "в сети"
        val p = uid?.let { profiles[it] }
        // самое свежее время из профиля и из списка чатов
        val d = listOfNotNull(p?.lastSeen, fallback).maxOrNull()
        return Fmt.lastSeen(d, p?.showSeen ?: true)
    }

    // ---------- запуск и вход ----------

    fun start() {
        if (!loggedIn || started || demoId != null) return
        started = true
        myId?.let { E2E.installLocal(it) }   // ключ с устройства — до сети
        // свои имена для контактов — с устройства, до сети (иначе мелькают имена, которые люди дали себе сами)
        if (aliases.isEmpty()) aliases.putAll(localAliases())
        // всё, что сохранено на устройстве для этого аккаунта, — сразу, до сети; сервер потом присылает изменения
        LocalCache.uid = myId ?: ""
        restoreFromDevice()
        scope.launch {
            if (chats.isEmpty()) LocalCache.loadChats(ctx)?.let { applyChats(it) }
            netStatus = "Соединение…"
            Realtime.onState = { ok -> netChanged(ok) }
            loadMe()
            launch { Lumens.load(); Lumens.loadCfg() }
            launch { ru.volshebnymir.lumo.ui.Reminders.load(); ru.volshebnymir.lumo.ui.Dnd.load(); ru.volshebnymir.lumo.ui.Streaks.load() }
            launch { PhoneStore.load(); if (PhoneStore.hasContactsAccess()) PhoneStore.syncContacts() }
            myId?.let { E2E.setup(it) }
            Push.register(ctx)
            netStatus = "Обновление…"
            loadContacts()
            loadChats()
            loadChatWalls()
            Realtime.connect()
            netStatus = null
            if (!Realtime.isOpen) netChanged(false)
            val db = Realtime.channel("lm-db", JSONArray()
                .put(jsonOf("event" to "INSERT", "schema" to "public", "table" to "lm_messages"))
                .put(jsonOf("event" to "UPDATE", "schema" to "public", "table" to "lm_messages"))
                .put(jsonOf("event" to "*", "schema" to "public", "table" to "lm_members"))
                .put(jsonOf("event" to "*", "schema" to "public", "table" to "lm_reactions"))
                .put(jsonOf("event" to "*", "schema" to "public", "table" to "lm_reactions_extra"))
                .put(jsonOf("event" to "*", "schema" to "public", "table" to "lm_chat_wall")))
            db.onChange = { onDB(it) }
            val sch = Realtime.channel("lm-stories")
            sch.onBroadcast = { _, _ -> storyJob?.cancel(); storyJob = scope.launch { delay(350); loadStories() } }
            Realtime.onReconnect = {
                scope.launch {
                    netStatus = "Обновление…"
                    loadChats(); loadStories()
                    openChatId?.let { loadMessages(it) }
                    if (Realtime.isOpen) netStatus = null
                }
            }
            myId?.let { id ->
                val oc = Realtime.channel("lm-online", presenceKey = id)
                val sessions = mutableMapOf<String,MutableSet<String>>()
                fun refs(data: JSONObject,key:String):Set<String> {
                    val list = data.optJSONObject(key)?.optJSONArray("metas") ?: return emptySet()
                    return (0 until list.length()).mapNotNull { list.optJSONObject(it)?.optString("phx_ref")?.takeIf { r -> r.isNotEmpty() } }.toSet()
                }
                oc.onPresenceState = { st ->
                    sessions.clear(); online.clear()
                    st.keys().forEach { sessions[it]=refs(st,it).toMutableSet(); online[it]=true }
                }
                oc.onPresenceDiff = { joins, leaves ->
                    leaves.keys().forEach { k ->
                        val lost = refs(leaves,k)
                        sessions[k]?.removeAll(lost)
                        if (lost.isEmpty() || sessions[k].isNullOrEmpty()) {
                            sessions.remove(k)
                            if (!joins.has(k)) {
                                online.remove(k)
                                profiles[k]?.let { profiles[k] = it.copy(lastSeen = Date()) }
                                chats.indexOfFirst { it.peerId == k }.takeIf { it >= 0 }?.let { i -> chats[i] = chats[i].copy(peerLastSeen = Date()) }
                            }
                        }
                    }
                    joins.keys().forEach { sessions.getOrPut(it) { mutableSetOf() }.addAll(refs(joins,it)); online[it] = true }
                }
                if (isActive) Realtime.track(oc, jsonOf("at" to System.currentTimeMillis()))
                onlineChannel = oc
                CallsBridge.attach(id)
                ru.volshebnymir.lumo.ui.GroupCalls.attach(id)
                banJob?.cancel()
                banJob = scope.launch { while (true) { checkBan(); kotlinx.coroutines.delay(45_000) } }
            }
            if (isActive) { presence(true); scope.launch { touchSession() } }
            presenceJob?.cancel()
            presenceJob = scope.launch { while (true) { delay(45_000); if (isActive) { presence(true); touchSession(); loadBlocks() } } }
            botName = (runCatching { Api.function("/config", auth = false) }.getOrNull() as? JSONObject)?.str("bot")
            if (keepAlive) LumoService.start(ctx)
            loadExtras(); loadBlocks(); loadStories()
        }
    }

    suspend fun login(username: String, password: String) {
        Api.signIn(username.lowercase(), password)
        loggedIn = true
        start()
    }

    suspend fun register(username: String, password: String, name: String) {
        Api.register(username.lowercase(), password, name)
        loggedIn = true
        start()
    }

    /** Вход по токену, который выдал сервер после проверки кода */
    suspend fun phoneLogin(th: String, created: Boolean) {
        Api.verifyMagic(th)
        loggedIn = true
        start()
        if (created) say("Аккаунт создан — имя и юзернейм можно поменять в настройках")
    }

    /** Вход через Telegram: true — вошли, false — ещё ждём */
    suspend fun telegramCheck(key: String): Boolean {
        val j = Api.function("/tglogin", jsonOf("key" to key), auth = false) as? JSONObject ?: JSONObject()
        val th = j.str("th")
        if (th != null) {
            Api.verifyMagic(th)
            loggedIn = true
            start()
            if (j.bool("new")) say("Аккаунт создан: @" + (j.str("username") ?: "") + " — имя и юзернейм можно поменять в настройках")
            return true
        }
        if (j.str("error") == "expired") throw ApiError("Ссылка устарела — нажмите кнопку ещё раз", 0)
        return false
    }

    suspend fun telegramBot(): String? {
        if (botName == null) botName = (runCatching { Api.function("/config", auth = false) }.getOrNull() as? JSONObject)?.str("bot")
        return botName
    }

    fun logout() {
        ru.volshebnymir.lumo.ui.Music.stop()
        scope.launch {
            ru.volshebnymir.lumo.ui.LiveLocationService.stopAll(ctx)
            presence(false)
            Push.unregister(ctx)
            Api.userId?.let { Accounts.remove(it) }
            Api.signOut()
            resetAfterLogout()
            // если есть другой сохранённый аккаунт — входим в него
            Accounts.list.firstOrNull()?.let { switchAccount(it.id) }
        }
    }

    /** Добавить аккаунт: текущий остаётся сохранённым, открывается экран входа. false — достигнут лимит */
    fun addAccount(): Boolean {
        if (Accounts.list.size >= Accounts.limit()) return false
        scope.launch {
            ru.volshebnymir.lumo.ui.LiveLocationService.stopAll(ctx)
            presence(false)
            Push.unregister(ctx)
            resetAfterLogout()
            Api.forget()
        }
        return true
    }

    /** Переключиться на сохранённый аккаунт */
    fun switchAccount(id: String) {
        val acc = Accounts.list.firstOrNull { it.id == id } ?: return
        // снимок старого аккаунта — потом он «перелистнётся», как страница книги
        if (id == myId || ru.volshebnymir.lumo.ui.AccountFlip.page != null) return
        ru.volshebnymir.lumo.ui.AccountFlip.capture(acc.name, acc.avatar)
        scope.launch {
            if (loggedIn) { ru.volshebnymir.lumo.ui.LiveLocationService.stopAll(ctx);presence(false); resetAfterLogout() }
            Api.restore(acc)
            loggedIn = true
            start()
            // ждём, пока новый аккаунт подгрузится, но не дольше 0.7 секунды
            val deadline = System.currentTimeMillis() + 700
            while (chats.isEmpty() && System.currentTimeMillis() < deadline) kotlinx.coroutines.delay(50)
            ru.volshebnymir.lumo.ui.AccountFlip.turn()
        }
    }

    // ---- сеансы (раздел «Устройства») ----
    val deviceId: String
        get() {
            val p = ctx.getSharedPreferences("lumo_prefs", Context.MODE_PRIVATE)
            return p.getString("lm_device_id", null) ?: java.util.UUID.randomUUID().toString().also { p.edit().putString("lm_device_id", it).apply() }
        }
    val deviceName: String
        get() = (android.os.Build.MANUFACTURER.replaceFirstChar { it.uppercase() } + " " + android.os.Build.MODEL).trim() + " · Android " + android.os.Build.VERSION.RELEASE

    /** Отметить это устройство в списке сеансов; если сеанс завершили на другом устройстве — выйти */
    suspend fun touchSession() {
        if (!loggedIn) return
        val sp = ctx.getSharedPreferences("lumo_prefs", Context.MODE_PRIVATE)
        val fresh = !sp.getBoolean("lm_sess_active", false)
        val ver = runCatching { ctx.packageManager.getPackageInfo(ctx.packageName, 0).versionName }.getOrNull() ?: ""
        val r = runCatching {
            Api.rpc("lm_session_touch", jsonOf("p_device" to deviceId, "p_name" to deviceName, "p_platform" to "android", "p_version" to ver, "p_fresh" to fresh)) as? JSONObject
        }.getOrNull() ?: return
        if (r.bool("revoked")) {
            sp.edit().putBoolean("lm_sess_active", false).apply()
            logout()
            say("Сеанс завершён на другом устройстве")
        } else sp.edit().putBoolean("lm_sess_active", true).apply()
    }

    suspend fun loadSessions(): List<DeviceSession> =
        runCatching { Api.select("lm_sessions", mapOf("select" to "id,device_id,name,platform,app_version,created_at,last_active,revoked", "order" to "last_active.desc")) }
            .getOrNull().orEmpty().filter { !it.bool("revoked") }.map {
                DeviceSession(it.str("id") ?: "", it.str("device_id") ?: "", it.str("name") ?: "Устройство", it.str("platform") ?: "web", it.str("app_version") ?: "", it.date("last_active"))
            }

    suspend fun endSession(id: String) { runCatching { Api.rpc("lm_session_kill", jsonOf("p_id" to id)) } }

    fun resetAfterLogout() {
        ru.volshebnymir.lumo.ui.Voice.stop(); ru.volshebnymir.lumo.ui.FloatingNote.stop(); ru.volshebnymir.lumo.ui.Music.stop()
        peekChatId = null; inlineSearchFor = null; flowBanner = null; pendingJump = null
        banJob?.cancel(); banJob = null; myBan = null
        PhoneStore.reset()
        Lumens.reset()
        ctx.getSharedPreferences("lumo_prefs", Context.MODE_PRIVATE).edit().putBoolean("lm_sess_active", false).apply()
        LumoService.stop(ctx)
        CallsBridge.detach()
        Realtime.disconnect()
        presenceJob?.cancel()
        typingChannels.clear()
        onlineChannel = null
        started = false
        loggedIn = false
        E2E.forget()
        me = null
        liveArrivals.clear()
        chats.clear(); messages.clear(); profiles.clear(); reactions.clear(); stack.clear(); contacts.clear(); aliases.clear()
        chatsLoaded = false
        netStatus = null
        stories.clear(); calls.clear(); blockedByMe.clear(); blockedMe.clear(); staffRole = null; tgLinked = false
        chatWalls.clear(); unseenReact.clear(); cachedProfiles.clear(); freshProfiles.clear(); profilesSaveJob?.cancel(); LocalCache.uid = ""
    }

    private fun netChanged(ok: Boolean) {
        netJob?.cancel()
        if (ok) { if (netStatus == "Соединение…") netStatus = null; return }
        netJob = scope.launch { delay(900); if (loggedIn && !Realtime.isOpen) netStatus = "Соединение…" }
    }

    fun foreground(active: Boolean) {
        isActive = active
        if (!loggedIn || demoId != null) return
        if (active) {
            scope.launch { Net.pick() }
            scope.launch { loadBlocks() }
            Realtime.ensure()
            onlineChannel?.let { Realtime.track(it, jsonOf("at" to System.currentTimeMillis())) }
            presence(true)
            scope.launch { ru.volshebnymir.lumo.ui.Dnd.checkEnded(); ru.volshebnymir.lumo.ui.Reminders.load(); ru.volshebnymir.lumo.ui.Streaks.load() }
            scope.launch {
                if (E2E.status == E2E.Status.NeedRestore || (E2E.status == E2E.Status.Ready && !E2E.backedUp)) myId?.let { E2E.setup(it) }
                loadMe() // статус (Premium, эмодзи-статус и т.п.) мог поменяться, пока приложение было в фоне
                loadChats()
                openChatId?.let { loadMessages(it); markRead(it) }
            }
            Notifier.clearAll(ctx)
        } else {
            onlineChannel?.let { Realtime.untrack(it) }
            presence(false)
        }
    }

    private val presenceLock = kotlinx.coroutines.sync.Mutex()
    private fun presence(on: Boolean) {
        val owner = myId ?: return
        scope.launch {
            presenceLock.withLock {
                if (owner == myId && (!on || isActive))
                    runCatching { Api.rpc("lm_presence", jsonOf("p_active" to on)) }
            }
        }
    }

    // ---------- профиль ----------

    /** Профили с учётом настроек конфиденциальности (сервер скрывает то, что видеть нельзя) */
    private val cachedProfiles = HashMap<String, JSONObject>()
    private var profilesSaveJob: Job? = null
    private val freshProfiles = HashSet<String>()

    private fun restoreFromDevice() {
        if (contacts.isEmpty()) LocalCache.loadRows(ctx, "contacts")?.let { r -> contacts.addAll(r.mapNotNull { it.str("contact_id") }) }
        if (chatWalls.isEmpty()) LocalCache.loadRows(ctx, "walls")?.let { applyWalls(it) }
        if (stories.isEmpty()) LocalCache.loadRows(ctx, "stories")?.let { applyStories(it) }
        if (unseenReact.isEmpty()) LocalCache.loadRows(ctx, "unseen_react")?.let { applyUnseen(it) }
        LocalCache.loadRows(ctx, "profiles")?.forEach { r ->
            val id = r.str("id") ?: return@forEach
            cachedProfiles[id] = r
            if (!profiles.containsKey(id)) profiles[id] = Profile.from(r)
        }
    }

    private fun rememberProfiles(rows: List<JSONObject>) {
        rows.forEach { r -> r.str("id")?.let { cachedProfiles[it] = r } }
        profilesSaveJob?.cancel()
        profilesSaveJob = scope.launch { delay(2000); LocalCache.saveRows(ctx, "profiles", cachedProfiles.values.take(800)) }
    }

    private suspend fun fetchProfiles(ids: Collection<String>): List<Profile> {
        val rows = (runCatching { Api.rpc("lm_profiles_get", jsonOf("p_ids" to JSONArray(ids.distinct()))) }.getOrNull() as? JSONArray).objects()
        if (rows.isNotEmpty()) rememberProfiles(rows)
        return rows.map { Profile.from(it) }
    }

    val msgViews = mutableStateMapOf<Int, Int>()

    /** Просмотры постов канала: число подписчиков, дочитавших чат до поста */
    suspend fun loadViews(chatId: String) {
        val c = chat(chatId) ?: return
        if (!c.isChannel) return
        val ids = (messages[chatId] ?: emptyList()).filter { it.id > 0 }.takeLast(80).map { it.id }
        if (ids.isEmpty()) return
        val a = runCatching { Api.rpc("lm_msg_views", jsonOf("p_chat" to chatId, "p_ids" to org.json.JSONArray(ids))) as? org.json.JSONArray }.getOrNull() ?: return
        for (i in 0 until a.length()) { val o = a.optJSONObject(i) ?: continue; msgViews[o.optInt("id")] = o.optInt("n") }
    }

    suspend fun loadMe() {
        val id = myId ?: return
        fetchProfiles(listOf(id)).firstOrNull()?.let { me = it; profiles[id] = it; Accounts.info(id, it.name, it.username, it.avatarUrl) }
    }

    suspend fun loadProfiles(ids: Collection<String>) {
        // профили с устройства показываются сразу, но один раз за запуск сверяются с сервером
        val need = ids.filter { (!profiles.containsKey(it) || it !in freshProfiles) && it.isNotEmpty() }.distinct()
        freshProfiles.addAll(need)
        if (need.isEmpty()) return
        fetchProfiles(need).forEach { profiles[it.id] = it }
    }

    suspend fun refreshProfile(id: String) {
        fetchProfiles(listOf(id)).firstOrNull()?.let { profiles[id] = it }
    }

    suspend fun setUsername(username: String) {
        val u = username.trim().lowercase().removePrefix("@")
        if (u != me?.username) Api.rpc("lm_set_username", jsonOf("p_username" to u))
        loadMe()
    }

    suspend fun saveProfile(name: String, username: String, bio: String) {
        val id = myId ?: return
        setUsername(username)
        Api.update("lm_profiles", mapOf("id" to id), jsonOf("name" to name, "bio" to bio))
        loadMe()
    }

    /** Имя, фамилия, о себе, день рождения (yyyy-MM-dd или null) */
    suspend fun saveProfileFull(first: String, last: String, bio: String, birthday: String?) {
        val id = myId ?: return
        val full = listOf(first.trim(), last.trim()).filter { it.isNotEmpty() }.joinToString(" ")
        if (full.isEmpty()) throw ApiError("Укажите имя", 0)
        Api.update("lm_profiles", mapOf("id" to id), jsonOf("name" to full, "last_name" to last.trim(), "bio" to bio.trim(), "birthday" to birthday))
        loadMe()
    }

    suspend fun setColor(c: Int) { val id = myId ?: return; runCatching { Api.update("lm_profiles", mapOf("id" to id), jsonOf("color" to c)) }; loadMe() }

    suspend fun setChannel(chatId: String?) { val id = myId ?: return; runCatching { Api.update("lm_profiles", mapOf("id" to id), jsonOf("channel_id" to chatId)) }; loadMe() }

    suspend fun setPrivacyKey(key: String, value: String) {
        runCatching { Api.rpc("lm_set_privacy", jsonOf("p_key" to key, "p_value" to value)); loadMe() }.onFailure { say(it.message ?: "Ошибка") }
    }

    suspend fun setAvatar(bytes: ByteArray?) {
        val id = myId ?: return
        val url = bytes?.let { Api.upload(it, "jpg", "image/jpeg") }
        Api.update("lm_profiles", mapOf("id" to id), jsonOf("avatar_url" to url))
        loadMe()
    }

    suspend fun setPassword(pw: String) { Api.raw("PUT", "/auth/v1/user", body = jsonOf("password" to pw)) }

    // ---------- контакты ----------

    // имена, которые я дал контактам, хранятся на устройстве (и дублируются на сервер для других устройств)
    private val aliasKey get() = myId?.let { "lm_aliases_$it" }
    private val pendingAliases = mutableSetOf<String>()
    /** всё, что записано на устройстве; пустая строка — имя сброшено на этом устройстве */
    private fun localAliasesRaw(): Map<String, String> = runCatching {
        val k = aliasKey ?: return emptyMap()
        val o = org.json.JSONObject(ctx.getSharedPreferences("lumo_prefs", Context.MODE_PRIVATE).getString(k, "{}") ?: "{}")
        o.keys().asSequence().associateWith { o.optString(it) }
    }.getOrDefault(emptyMap())
    fun localAliases(): Map<String, String> = localAliasesRaw().filterValues { it.isNotBlank() }
    private fun saveAliases(cleared: String? = null) { val k = aliasKey ?: return; runCatching {
        val o = org.json.JSONObject()
        localAliasesRaw().forEach { (id, a) -> if (a.isBlank()) o.put(id, "") }   // отметки «сброшено» сохраняем
        aliases.forEach { (id, a) -> o.put(id, a) }
        if (cleared != null) o.put(cleared, "")
        ctx.getSharedPreferences("lumo_prefs", Context.MODE_PRIVATE).edit().putString(k, o.toString()).apply() } }

    suspend fun loadContacts() {
        val rows = runCatching { Api.select("lm_contacts", mapOf("select" to "contact_id,alias,created_at", "order" to "created_at.desc")) }.getOrNull()
        if (rows == null) { if (aliases.isEmpty()) aliases.putAll(localAliases()); return }
        contacts.clear(); contacts.addAll(rows.mapNotNull { it.str("contact_id") })
        LocalCache.saveRows(ctx, "contacts", rows.map { JSONObject().put("contact_id", it.str("contact_id") ?: "") })
        val fresh = HashMap<String, String>()
        rows.forEach { r -> val id = r.str("contact_id"); val a = r.str("alias"); if (id != null && !a.isNullOrEmpty()) fresh[id] = a }
        // главное — то, что записано на этом устройстве: оно важнее сервера, а сервер догоняем
        val resync = mutableListOf<Pair<String, String>>()
        localAliasesRaw().forEach { (id, a) ->
            if (!contacts.contains(id)) return@forEach
            if (a.isBlank()) { if (fresh.remove(id) != null) resync += id to "" }
            else if (fresh[id] != a) { fresh[id] = a; resync += id to a }
        }
        aliases.keys.retainAll(fresh.keys); aliases.putAll(fresh); saveAliases()
        resync.forEach { (id, a) -> scope.launch { runCatching { Api.rpc("lm_set_alias", jsonOf("p_user" to id, "p_alias" to a)) } } }
        loadProfiles(contacts)
    }

    fun isContact(id: String) = contacts.contains(id)

    suspend fun addContact(id: String) {
        if (isBotUser(id)) { say("Ботов нельзя добавить в контакты"); return }
        saveRemoved(removedSet() - id)
        runCatching { Api.insertQuiet("lm_contacts", jsonOf("contact_id" to id)) }.onFailure { say(it.message ?: "Ошибка") }
        loadContacts()
        val saved = PhoneStore.saveToPhonebook(id, displayName(id))
        say(if (saved) "Добавлено в контакты и в телефон" else "Добавлено в контакты")
    }

    private fun removedKey() = "lm_contact_removed_" + (myId ?: "")
    private fun removedSet(): MutableSet<String> =
        ctx.getSharedPreferences("lumo_prefs", Context.MODE_PRIVATE).getStringSet(removedKey(), emptySet())!!.toMutableSet()
    private fun saveRemoved(s: Set<String>) = ctx.getSharedPreferences("lumo_prefs", Context.MODE_PRIVATE).edit().putStringSet(removedKey(), s).apply()

    /** Люди из записной книжки, которые есть в Lumo, — сами в контакты, с именем как в телефоне.
     *  Кого удалили из контактов вручную — обратно не добавляем. */
    suspend fun autoAddPhoneContacts(list: List<Pair<String, String>>) {
        val me = myId ?: return
        if (list.isEmpty()) return
        if (contacts.isEmpty()) loadContacts()
        val removed = removedSet()
        val added = ArrayList<String>()
        for ((id, name) in list) {
            if (id == me || isContact(id) || id in removed || isBotUser(id) || id in added) continue
            if (runCatching { Api.insertQuiet("lm_contacts", jsonOf("contact_id" to id)) }.isFailure) continue
            added += id
            val n = name.trim()
            if (n.isNotEmpty() && !n.startsWith("+") && aliases[id] == null) {
                aliases[id] = n; saveAliases()
                runCatching { Api.rpc("lm_set_alias", jsonOf("p_user" to id, "p_alias" to n)) }
            }
        }
        if (added.isNotEmpty()) { loadContacts(); loadChats() }
    }

    suspend fun removeContact(id: String) {
        saveRemoved(removedSet() + id)
        runCatching { Api.delete("lm_contacts", mapOf("contact_id" to id)) }
        loadContacts(); say("Удалено из контактов")
    }

    suspend fun setAlias(id: String, alias: String) {
        // сразу на устройстве — имя меняется мгновенно и не зависит от сети
        val v = alias.trim()
        if (v.isEmpty()) aliases.remove(id) else aliases[id] = v
        saveAliases(if (v.isEmpty()) id else null); pendingAliases.add(id)
        runCatching { Api.rpc("lm_set_alias", jsonOf("p_user" to id, "p_alias" to alias)) }.onSuccess { pendingAliases.remove(id) }.onFailure { say(it.message ?: "Ошибка") }
        loadContacts(); loadChats()
    }

    // ---------- чаты ----------

    private var crashFlushed = false
    suspend fun loadChats() {
        if (!crashFlushed && myId != null) { crashFlushed = true; scope.launch { CrashReporter.flush(ctx) }; Outbox.restore() }
        runCatching { draftsLoad() }
        if (!loggedIn) return
        try {
            val rows = (Api.rpc("lm_chats_v2") as? JSONArray).objects()
            LocalCache.saveChats(ctx, rows)
            applyChats(rows)
            scope.launch { loadUnseenReactions() }
        } catch (e: ApiError) {
            if (e.status == 401) Api.forget()
            if (chats.isEmpty()) LocalCache.loadChats(ctx)?.let { applyChats(it) }
        } catch (_: Exception) {
            // нет сети и список чатов ещё не загружен — показываем последний сохранённый
            if (chats.isEmpty()) LocalCache.loadChats(ctx)?.let { applyChats(it) }
        }
    }

    private suspend fun applyChats(rows: List<JSONObject>) {
        val raw = rows.map { ChatItem.from(it) }.map { if (it.isPrivate && it.peerId in blockedMe) it.copy(peerAvatar = null, peerLastSeen = null) else it }
        E2E.prefetch(raw.filter { it.isPrivate }.mapNotNull { it.peerId })
        val list = raw.map { c ->
            val a = c.peerId?.let { aliases[it] }
            if (!a.isNullOrEmpty()) c.copy(peerName = a) else c
        }.map { c ->
            if (c.isPrivate && E2E.isEnc(c.lastBody)) { E2E.prepare(c.id, c.peerId); c.copy(lastBody = E2E.decrypt(c.id, c.lastBody)) } else c
        }.sortedWith(compareByDescending<ChatItem> { it.pinned }.thenByDescending { it.lastAt?.time ?: 0 })
        chats.clear(); chats.addAll(list)
        chatsLoaded = true
        unreadTotal = list.filter { !it.muted }.sumOf { it.unread }
        syncTyping()
        loadProfiles(list.mapNotNull { it.peerId })
        if (list.any { it.isChannel }) scope.launch { Lumens.loadCfg() }
    }

    fun scheduleReload() {
        reloadJob?.cancel()
        reloadJob = scope.launch { delay(400); loadChats() }
    }

    fun open(chatId: String) {
        ru.volshebnymir.lumo.ui.FlowRecents.add(chatId)
        tab = Tab.Chats
        stack.clear()
        stack.add(Screen.Chat(chatId))
    }

    suspend fun openDM(userId: String) {
        try {
            val cid = Api.rpc("lm_open_dm", jsonOf("p_other" to userId)) as? String ?: return
            loadChats(); open(cid)
        } catch (e: Exception) { say(e.message ?: "Ошибка") }
    }

    suspend fun search(q: String): List<SearchResult> =
        (runCatching { Api.rpc("lm_search", jsonOf("q" to q)) }.getOrNull() as? JSONArray).objects().map { SearchResult.from(it) }

    suspend fun setMuted(chatId: String, on: Boolean) {
        runCatching { Api.update("lm_members", mapOf("chat_id" to chatId, "user_id" to (myId ?: "")), jsonOf("muted" to on)) }
        loadChats()
    }

    suspend fun join(chatId: String) {
        try { Api.rpc("lm_join", jsonOf("p_chat" to chatId)); loadChats(); open(chatId) } catch (e: Exception) { say(e.message ?: "Ошибка") }
    }

    // ---------- сообщения ----------

    /** Расшифровать сообщение личного чата (ключ чата уже подготовлен через prep) */
    private fun dec(m: Message): Message =
        if (!E2E.isEnc(m.body)) m else m.copy(body = E2E.decrypt(m.chatId, m.body), enc = true)

    suspend fun prep(chatId: String) {
        if (chat(chatId) == null) loadChats()
        val c = chat(chatId) ?: return
        if (c.isPrivate) { E2E.prepare(chatId, c.peerId); E2E.refresh(chatId, c.peerId) }
    }

    suspend fun loadMessages(chatId: String, older: Boolean = false, preserveHistory: Boolean = false) {
        val me = myId ?: return
        // сразу показываем переписку с устройства (с реакциями), потом обновляем с сервера
        if (!older && messages[chatId].isNullOrEmpty()) {
            chat(chatId)?.let { if (it.isPrivate) E2E.prepare(chatId, it.peerId) }
            LocalCache.loadMessages(ctx, chatId)?.let { cached ->
                val cachedMessages = cached.map { dec(Message.from(it)) }.reversed().filter { it.id !in hidden }
                val cachedReactions = LocalCache.loadRows(ctx, "react_$chatId")?.map { Reaction.from(it, it.optBoolean("extra")) }?.groupBy { it.messageId }.orEmpty()
                if (myId != me) return
                cachedMessages.forEach { m -> if (!reactions.containsKey(m.id)) reactions[m.id] = cachedReactions[m.id].orEmpty() }
                messages[chatId] = cachedMessages
            }
        }
        prep(chatId)
        if (!cleared.containsKey(chatId)) {
            val r = runCatching { Api.select("lm_members", mapOf("select" to "cleared_at", "chat_id" to "eq.$chatId", "user_id" to "eq.$me")).firstOrNull() }.getOrNull()
            cleared[chatId] = r?.date("cleared_at") ?: Date(0)
        }
        val q = mutableMapOf("select" to "*", "chat_id" to "eq.$chatId", "deleted" to "eq.false", "order" to "id.desc", "limit" to "50")
        cleared[chatId]?.takeIf { it.time > 0 }?.let { q["created_at"] = "gt." + Dates.string(it) }
        val current = messages[chatId] ?: emptyList()
        if (older) current.firstOrNull { it.id > 0 }?.let { q["id"] = "lt.${it.id}" }
        val rows = runCatching { Api.select("lm_messages", q) }.getOrNull() ?: run {
            // нет сети — показываем последнюю сохранённую переписку этого чата
            if (!older && current.isEmpty()) {
                LocalCache.loadMessages(ctx, chatId)?.let { cached ->
                    val arr = cached.map { dec(Message.from(it)) }.reversed().filter { it.id !in hidden }
                    messages[chatId] = arr
                    hasMore[chatId] = false
                }
            }
            return
        }
        // удалённые только у меня
        runCatching { Api.select("lm_hidden", mapOf("select" to "message_id", "chat_id" to "eq.$chatId")) }.getOrNull()
            ?.forEach { r -> r.int("message_id")?.let { hidden.add(it) } }
        val arr = rows.map { dec(Message.from(it)) }.reversed().filter { it.id !in hidden }
        if (myId != me) return
        // Fetch both reaction types in parallel, before exposing a new page of messages.
        // Never clear existing reactions while a network request is still in flight.
        val ids = arr.map { it.id }
        if (ids.isNotEmpty()) {
            val before = ids.associateWith { reactions[it] }
            val filter = mapOf("select" to "message_id,user_id,emoji", "message_id" to "in.(" + ids.joinToString(",") + ")")
            val (rr, rx) = kotlinx.coroutines.coroutineScope {
                val normal = async { runCatching { Api.select("lm_reactions", filter) }.getOrNull() }
                val extra = async { runCatching { Api.select("lm_reactions_extra", filter) }.getOrNull() }
                normal.await() to extra.await()
            }
            kotlinx.coroutines.currentCoroutineContext().ensureActive()
            if (myId != me) return
            val normalById = rr?.map { Reaction.from(it) }?.groupBy { it.messageId }
            val extraById = rx?.map { Reaction.from(it, true) }?.groupBy { it.messageId }
            ids.forEach { id ->
                // Keep a reaction changed by Realtime or the user during this refresh.
                if (reactions[id] == before[id]) {
                    val existing = reactions[id].orEmpty()
                    val normal = if (normalById == null) existing.filter { !it.extra } else normalById[id].orEmpty()
                    val extra = if (extraById == null) existing.filter { it.extra } else extraById[id].orEmpty()
                    reactions[id] = normal + extra
                }
            }
            if (!older && rr != null && rx != null) {
                val saved = ids.flatMap { id -> reactions[id].orEmpty().map { r ->
                    jsonOf("message_id" to id, "user_id" to r.userId, "emoji" to r.emoji, "extra" to r.extra)
                } }
                LocalCache.saveRows(ctx, "react_$chatId", saved)
            }
        }
        if (myId != me) return
        val latest = messages[chatId] ?: current
        val boundary = rows.lastOrNull()?.int("id")
        val newestFetched = rows.firstOrNull()?.int("id")
        val retained = if(preserveHistory && !older && boundary != null && rows.size==50) latest.filter { !it.pending && !it.deleted && it.id !in hidden && it.id>0 && it.id<boundary && it.createdAt.time>(cleared[chatId]?.time ?: 0L) } else emptyList()
        val arrivedDuringFetch = if (!older && newestFetched != null) latest.filter { it.id > newestFetched && !it.deleted && it.id !in hidden } else emptyList()
        messages[chatId] = if (older) arr.filter { m -> latest.none { it.id == m.id } } + latest else sorted((retained + arr + arrivedDuringFetch + latest.filter { it.pending }).distinctBy { it.id })
        if (!older) LocalCache.saveMessages(ctx, chatId, rows)
        if(retained.isEmpty()) hasMore[chatId] = rows.size == 50
        loadProfiles(arr.mapNotNull { it.senderId })
        val need = arr.mapNotNull { it.replyTo }.toMutableList()
        chat(chatId)?.pinnedMessageId?.let { need.add(it) }
        val missing = need.filter { findMessage(it, chatId) == null }.distinct()
        if (missing.isNotEmpty()) {
            runCatching { Api.select("lm_messages", mapOf("select" to "*", "id" to "in.(" + missing.joinToString(",") + ")")) }.getOrNull()
                ?.forEach { val m = dec(Message.from(it)); replyCache[m.id] = m }
        }
    }

    fun findMessage(id: Int, chatId: String): Message? = messages[chatId]?.firstOrNull { it.id == id } ?: replyCache[id]

    fun markRead(chatId: String) {
        if (peekChatId == chatId) return
        if (unseenReact.containsKey(chatId)) scope.launch { seenReactions(chatId) }
        val me = myId ?: return
        if (!isActive) return
        val last = messages[chatId]?.lastOrNull { it.id > 0 } ?: return
        val i = chats.indexOfFirst { it.id == chatId }
        if (i >= 0) {
            val c = chats[i]
            if (c.unread == 0 && c.lastReadAt != null && !c.lastReadAt.before(last.createdAt)) return
            chats[i] = c.copy(unread = 0, lastReadAt = Date(last.createdAt.time + 1))
        }
        unreadTotal = chats.filter { !it.muted }.sumOf { it.unread }
        Notifier.clearChat(ctx, chatId)
        scope.launch {
            runCatching { Api.update("lm_members", mapOf("chat_id" to chatId, "user_id" to me), jsonOf("last_read_at" to Dates.string(Date(last.createdAt.time + 1)))) }
        }
    }

    private fun sorted(list: List<Message>) = list.filter { it.id > 0 }.sortedBy { it.id } + list.filter { it.id <= 0 }

    suspend fun send(chatId: String, kind: String, body: String? = null, media: String? = null, meta: JSONObject = JSONObject(),
                     replyTo: Int? = null, forwardedFrom: String? = null, pendingId: Int? = null, queueOffline: Boolean = true): Boolean {
        val me = myId ?: return false
        val pid = pendingId ?: Message.pending(chatId, me, kind, body, meta, replyTo).also { if (openChatId == chatId && isActive) markLiveArrival(chatId, it.id); messages[chatId] = (messages[chatId] ?: emptyList()) + it }.id
        return try {
            suspend fun insertRow(): JSONObject? {
                var wire = body
                if (kind == "text" && body != null) {
                    prep(chatId)
                    val encrypted = E2E.encrypt(chatId, body)
                    if (encrypted != null) wire = encrypted
                    else if (chat(chatId)?.let { it.isPrivate && !it.peerBot && !isBotUser(it.peerId) } == true) throw ApiError("Ключ шифрования пока недоступен. Сообщение не отправлено", 409)
                }
                val noticeMeta = JSONObject(meta.toString())
                if (kind == "text") {
                    when (ru.volshebnymir.lumo.ui.SpecialMsg.parse(body)) {
                        is ru.volshebnymir.lumo.ui.SpecialMsg.Loc -> noticeMeta.put("notice_type", "location")
                        is ru.volshebnymir.lumo.ui.SpecialMsg.Live -> noticeMeta.put("notice_type", "live_location")
                        is ru.volshebnymir.lumo.ui.SpecialMsg.Contact -> noticeMeta.put("notice_type", "contact")
                        else -> Unit
                    }
                }
                val row = jsonOf("chat_id" to chatId, "sender_id" to me, "kind" to kind, "meta" to noticeMeta)
                wire?.let { row.put("body", it) }; media?.let { row.put("media_url", it) }
                replyTo?.let { row.put("reply_to", it) }; forwardedFrom?.let { row.put("forwarded_from", it) }
                return Api.insert("lm_messages", row)
            }
            val saved = try { insertRow() } catch (e: ApiError) {
                // у собеседника только что появился ключ — обновляем и пробуем ещё раз
                if (e.message?.contains("зашифровано") == true) { E2E.dropCaches(); insertRow() } else throw e
            } ?: throw ApiError("Не отправлено", 500)
            Outbox.remove(pid)
            val m = dec(Message.from(saved))
            val list = (messages[chatId] ?: emptyList()).filter { it.id != pid }.let { l -> if (l.any { it.id == m.id }) l else l + m }
            messages[chatId] = sorted(list)
            scheduleReload()
            ru.volshebnymir.lumo.ui.Reminders.repliedIn(chatId)
            if (chat(chatId)?.isPrivate == true) scope.launch { delay(600); ru.volshebnymir.lumo.ui.Streaks.load() }
            true
        } catch (e: Exception) {
            // нет связи — сообщение остаётся с часиками и уйдёт само, когда сеть вернётся
            if (queueOffline && Outbox.isOffline(e)) {
                Outbox.add(Outbox.Item(pid, chatId, kind, body, media, meta.toString(), replyTo, forwardedFrom))
                return false
            }
            messages[chatId] = (messages[chatId] ?: emptyList()).filter { it.id != pid }
            Outbox.remove(pid)
            say("Не отправлено: " + (e.message ?: ""))
            false
        }
    }

    /** Отправка: сколько уже ушло (0..1) и общий размер — для колечка с процентами и мегабайтами */
    val upProgress = androidx.compose.runtime.mutableStateMapOf<Int, Float>()
    val upBytes = androidx.compose.runtime.mutableStateMapOf<Int, Long>()
    private val mainH = android.os.Handler(android.os.Looper.getMainLooper())
    private fun upTick(id: Int, f: Float) { mainH.post { if (upProgress.containsKey(id) && f > (upProgress[id] ?: 0f)) upProgress[id] = f } }

    fun sendMedia(chatId: String, kind: String, data: ByteArray, ext: String, contentType: String, meta: JSONObject,
                  body: String? = null, replyTo: Int? = null, local: String? = null) {
        val me = myId ?: return
        val temp = Message.pending(chatId, me, kind, body, meta, replyTo, local)
        messages[chatId] = (messages[chatId] ?: emptyList()) + temp
        scope.launch {
            try {
                // видео с камеры сжимаем до 720p — меньше трафика у отправителя и получателей
                upProgress[temp.id] = 0f; upBytes[temp.id] = data.size.toLong()
                val small = if (kind == "video") VideoCompress.compress(ctx, data, ext) else null
                if (small != null) upBytes[temp.id] = small.size.toLong()
                val url = if (small != null) { meta.put("size", small.size); Api.upload(small, "mp4", "video/mp4") { upTick(temp.id, it) } } else Api.upload(data, ext, contentType) { upTick(temp.id, it) }
                upProgress[temp.id] = 1f
                send(chatId, kind, body, url, meta, replyTo, pendingId = temp.id)
            } catch (e: Exception) {
                messages[chatId] = (messages[chatId] ?: emptyList()).filter { it.id != temp.id }
                say("Ошибка загрузки: " + (e.message ?: ""))
            } finally { upProgress.remove(temp.id); upBytes.remove(temp.id) }
        }
    }

    // большие файлы: до 100 МБ, с Premium до 200 МБ; хранилище берёт до 50 МБ за раз — режем на части
    val bigChunk = 45 * 1024 * 1024
    fun uploadLimit(): Long = (if (isPremium) 200L else 100L) * 1024 * 1024
    fun limitText(): String = if (isPremium) "200 МБ" else "100 МБ (с Premium — 200 МБ)"

    /** Отправка большого файла частями, читая его с диска по кускам (без загрузки целиком в память) */
    fun sendBigFile(ctx: android.content.Context, chatId: String, kind: String, uri: android.net.Uri, name: String, ext: String, size: Long, replyTo: Int? = null) {
        val me = myId ?: return
        val meta = jsonOf("name" to name, "size" to size)
        val temp = Message.pending(chatId, me, kind, null, meta, replyTo, null)
        messages[chatId] = (messages[chatId] ?: emptyList()) + temp
        scope.launch {
            upProgress[temp.id] = 0f; upBytes[temp.id] = size
            try {
                val parts = JSONArray()
                var done = 0L
                kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.IO) {
                    ctx.contentResolver.openInputStream(uri)?.use { ins ->
                        var i = 0
                        while (true) {
                            val buf = ByteArray(bigChunk)
                            var n = 0
                            while (n < bigChunk) { val r = ins.read(buf, n, bigChunk - n); if (r < 0) break; n += r }
                            if (n == 0) break
                            val base = done
                            parts.put(Api.upload(if (n == bigChunk) buf else buf.copyOf(n), "$ext.p$i", "application/octet-stream") { f -> if (size > 0) upTick(temp.id, (base + f * n) / size.toFloat()) })
                            done += n
                            i++
                            if (n < bigChunk) break
                        }
                    } ?: throw Exception("Не удалось открыть файл")
                }
                if (parts.length() == 0) throw Exception("Пустой файл")
                meta.put("parts", parts)
                send(chatId, kind, null, parts.getString(0), meta, replyTo, pendingId = temp.id)
            } catch (e: Exception) {
                messages[chatId] = (messages[chatId] ?: emptyList()).filter { it.id != temp.id }
                say("Ошибка загрузки: " + (e.message ?: ""))
            } finally { upProgress.remove(temp.id); upBytes.remove(temp.id) }
        }
    }

    /** Скачать части большого файла и склеить в один файл в кэше; прогресс — в bigProgress */
    val bigProgress = androidx.compose.runtime.mutableStateMapOf<Int, Float>()
    fun bigLocal(ctx: android.content.Context, m: Message): java.io.File =
        java.io.File(java.io.File(ctx.cacheDir, "bigfiles").apply { mkdirs() }, "${m.id}-" + m.fileName.replace('/', '_'))
    suspend fun fetchBig(ctx: android.content.Context, m: Message): java.io.File? {
        val out = bigLocal(ctx, m)
        if (out.exists()) return out
        if (bigProgress.containsKey(m.id)) return null
        val parts = m.parts; if (parts.isEmpty()) return null
        bigProgress[m.id] = 0f
        val tmp = java.io.File(out.path + ".part")
        return try {
            kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.IO) {
                java.io.FileOutputStream(tmp).use { os ->
                    parts.forEachIndexed { i, p ->
                        val u = java.net.URL(Net.px(p) ?: p)
                        (u.openConnection() as java.net.HttpURLConnection).run {
                            connectTimeout = 20000; readTimeout = 60000
                            if (responseCode >= 300) throw Exception("HTTP $responseCode")
                            inputStream.use { it.copyTo(os, 256 * 1024) }
                            disconnect()
                        }
                        kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.Main) { bigProgress[m.id] = (i + 1f) / parts.size }
                    }
                }
                tmp.renameTo(out)
            }
            out
        } catch (e: Exception) { tmp.delete(); say("Не удалось скачать файл"); null }
        finally { bigProgress.remove(m.id) }
    }

    suspend fun forward(m: Message, to: String, hideAuthor: Boolean = false): Boolean {
        // без подписи «Переслано от…» — как своё сообщение
        val forwardMeta = JSONObject(m.meta.toString()).apply { remove("forward_author_id") }
        if (hideAuthor) return send(to, m.kind, m.body, m.mediaUrl, forwardMeta)
        val from = m.forwardedFrom?.takeIf { it.isNotEmpty() } ?: chat(m.chatId)?.takeIf { it.isChannel }?.displayName ?: displayName(m.senderId)
        val author = if (!m.forwardedFrom.isNullOrEmpty()) m.meta.optString("forward_author_id").takeIf { it.isNotBlank() } else if (chat(m.chatId)?.isChannel != true) m.senderId else null
        author?.let { forwardMeta.put("forward_author_id",it) }
        return send(to, m.kind, m.body, m.mediaUrl, forwardMeta, forwardedFrom = from)
    }

    private val hidden = mutableSetOf<Int>()

    suspend fun delete(m: Message) = delete(listOf(m), true)

    /** Удалить сообщения: у всех (исчезают полностью) или только у себя */
    suspend fun delete(list: List<Message>, everyone: Boolean) {
        var ids = list.map { it.id }.filter { it > 0 }.toSet()
        val chatId = list.firstOrNull()?.chatId ?: return
        if (ids.isEmpty()) return
        // альбом удаляется целиком
        val albums = list.mapNotNull { it.meta.optString("album").takeIf { a -> a.isNotEmpty() } }.toSet()
        if (albums.isNotEmpty()) ids = ids + (messages[chatId] ?: emptyList()).filter { it.id > 0 && it.meta.optString("album") in albums }.map { it.id }
        messages[chatId] = (messages[chatId] ?: emptyList()).filter { it.id !in ids }
        try {
            for (id in ids) {
                if (everyone) Api.update("lm_messages", mapOf("id" to id.toString()), jsonOf("deleted" to true))
                else {
                    hidden.add(id)
                    Api.raw("POST", "/rest/v1/lm_hidden", body = jsonOf("message_id" to id, "chat_id" to chatId),
                        headers = mapOf("Prefer" to "resolution=ignore-duplicates,return=minimal"))
                }
            }
            if (everyone && chat(chatId)?.pinnedMessageId?.let { it in ids } == true) runCatching { Api.update("lm_chats", mapOf("id" to chatId), jsonOf("pinned_message_id" to null)) }
            scheduleReload()
        } catch (e: Exception) { say(e.message ?: "Ошибка"); loadMessages(chatId) }
    }

    suspend fun edit(m: Message, text: String) {
        prep(m.chatId)
        val encrypted = if (m.kind == "text") E2E.encrypt(m.chatId, text) else null
        if (m.kind == "text" && encrypted == null && chat(m.chatId)?.let { it.isPrivate && !it.peerBot && !isBotUser(it.peerId) } == true) { say("Ключ шифрования пока недоступен"); return }
        val wire = encrypted ?: text
        runCatching { Api.update("lm_messages", mapOf("id" to m.id.toString()), jsonOf("body" to wire, "edited_at" to Dates.string(Date()))) }.onFailure { say(it.message ?: "") }
    }

    suspend fun pin(m: Message?, chatId: String) {
        runCatching { Api.update("lm_chats", mapOf("id" to chatId), jsonOf("pinned_message_id" to m?.id)) }
            .onSuccess { m?.let { replyCache[it.id] = it }; loadChats(); say(if (m == null) "Сообщение откреплено" else "Сообщение закреплено") }
            .onFailure { say(it.message ?: "") }
    }

    suspend fun react(m: Message, emoji: String) {
        val me = myId ?: return
        if (m.id <= 0) return
        val list = reactions[m.id] ?: emptyList()
        val mine = list.filter { it.userId == me }
        val others = list.filter { it.userId != me }
        val had = mine.firstOrNull { it.emoji == emoji }
        if (had != null) {
            reactions[m.id] = others + mine.filter { it.emoji != emoji }
            runCatching { Api.delete(if (had.extra) "lm_reactions_extra" else "lm_reactions", mapOf("message_id" to m.id.toString(), "user_id" to me, "emoji" to emoji)) }
            return
        }
        val row = jsonOf("message_id" to m.id, "user_id" to me, "chat_id" to m.chatId, "emoji" to emoji)
        ru.volshebnymir.lumo.ui.ReactionFX.mark(m.id.toLong(), emoji)
        val merge = mapOf("Prefer" to "resolution=merge-duplicates,return=minimal")
        try {
            if (!isPremium) {
                // бесплатно: одна реакция, новая заменяет прежнюю
                reactions[m.id] = others + Reaction(m.id, me, emoji)
                Api.raw("POST", "/rest/v1/lm_reactions", mapOf("on_conflict" to "message_id,user_id"), row, merge)
                return
            }
            if (mine.size >= 3) { say("Можно поставить не больше 3 реакций"); return }
            if (mine.none { !it.extra }) {
                reactions[m.id] = others + mine + Reaction(m.id, me, emoji)
                Api.raw("POST", "/rest/v1/lm_reactions", mapOf("on_conflict" to "message_id,user_id"), row, merge)
            } else {
                reactions[m.id] = others + mine + Reaction(m.id, me, emoji, true)
                Api.raw("POST", "/rest/v1/lm_reactions_extra", emptyMap(), row, mapOf("Prefer" to "return=minimal"))
            }
        } catch (e: Exception) {
            reactions[m.id] = list
            say(e.message ?: "Не удалось поставить реакцию")
        }
    }

    // ---------- обои чатов ----------

    val chatWalls = mutableStateMapOf<String, ChatWall>()

    suspend fun loadChatWalls() {
        val me = myId ?: return
        val rows = runCatching { Api.select("lm_chat_wall", mapOf("select" to "chat_id,preset,url,blur,dim,set_by", "user_id" to "eq.$me")) }.getOrNull() ?: return
        LocalCache.saveRows(ctx, "walls", rows)
        applyWalls(rows)
    }

    private fun applyWalls(rows: List<JSONObject>) {
        val map = rows.mapNotNull { r -> r.str("chat_id")?.let { it to ChatWall(r.int("preset"), r.str("url"), r.bool("blur"), r.int("dim") ?: 0, r.str("set_by")) } }.toMap()
        chatWalls.clear(); chatWalls.putAll(map)
    }

    suspend fun setWall(chat: String, preset: Int?, url: String?, blur: Boolean, dim: Int, both: Boolean): Boolean {
        val p = JSONObject().put("p_chat", chat).put("p_blur", blur).put("p_dim", dim).put("p_both", both)
            .put("p_preset", preset ?: JSONObject.NULL).put("p_url", url ?: JSONObject.NULL)
        return try { Api.rpc("lm_set_wall", p); loadChatWalls(); true } catch (e: Exception) { say(e.message ?: "Не удалось установить обои"); false }
    }

    suspend fun clearWall(chat: String) {
        val me = myId ?: return
        chatWalls.remove(chat)
        runCatching { Api.delete("lm_chat_wall", mapOf("chat_id" to chat, "user_id" to me)) }
    }

    // ---------- «печатает…» во всех недавних чатах ----------

    private fun syncTyping() {
        if (!loggedIn || myId == null) return
        val want = chats.take(40).map { it.id }.toMutableSet()
        openChatId?.let { want.add(it) }
        typingChannels.keys.filter { it !in want }.forEach { Realtime.leave("lm-typing-$it"); typingChannels.remove(it) }
        want.filter { it !in typingChannels }.forEach { typingChannels[it] = makeTyping(it) }
    }

    private fun makeTyping(id: String): Realtime.Channel {
        val ch = Realtime.channel("lm-typing-$id")
        ch.onBroadcast = { ev, p ->
            val uid = p.str("uid")
            if (ev == "typing" && uid != null && uid != myId) {
                typingAct[id + uid] = p.str("act") ?: "typing"
                typingClear[id + uid]?.cancel()
                if (p.str("act") == "stop") typing[id] = (typing[id] ?: emptyMap()) - uid
                else {
                    typing[id] = (typing[id] ?: emptyMap()) + (uid to (p.str("name") ?: ""))
                    typingClear[id + uid] = scope.launch { delay(4000); typing[id] = (typing[id] ?: emptyMap()) - uid }
                }
            }
        }
        return ch
    }

    private val typingAct = mutableMapOf<String, String>()
    private var lastTypingAct = ""

    /** Сообщить собеседникам: печатаю («typing»), записываю голосовое («voice») или кружок («video»), закончил («stop») */
    fun userTyping(chatId: String, act: String = "typing") {
        if (peekChatId == chatId) return
        val m = me ?: return
        val ch = typingChannels[chatId] ?: makeTyping(chatId).also { typingChannels[chatId] = it }
        if (act == lastTypingAct && act != "stop" && System.currentTimeMillis() - lastTypingSent < 2500) return
        lastTypingSent = System.currentTimeMillis()
        lastTypingAct = act
        Realtime.broadcast(ch, "typing", jsonOf("uid" to m.id, "name" to m.name, "act" to act))
    }

    fun typingText(chatId: String): String? {
        val t = typing[chatId]?.takeIf { it.isNotEmpty() } ?: return null
        fun verb(uid: String) = when (typingAct[chatId + uid]) { "voice" -> "записывает голосовое…"; "video" -> "записывает видеосообщение…"; else -> "печатает…" }
        if (chat(chatId)?.isPrivate == true) return verb(t.keys.first())
        if (t.size == 1) return displayName(t.keys.first()) + " " + verb(t.keys.first())
        return t.keys.take(2).joinToString(", ") { displayName(it) } + " печатают…"
    }

    // ---------- живые обновления ----------

    private fun onDB(d: JSONObject) {
        val table = d.optString("table"); val type = d.optString("type"); val rec = d.obj("record")
        when (table) {
            "lm_messages" -> {
                val m0 = Message.from(rec)
                if (m0.id <= 0 || m0.chatId.isEmpty()) return
                scope.launch {
                    if (E2E.isEnc(m0.body)) prep(m0.chatId)
                    val m = dec(m0)
                    if (type == "INSERT") incoming(m) else if (type == "UPDATE") {
                        messages[m.chatId]?.let { l -> messages[m.chatId] = if (m.deleted) l.filter { it.id != m.id } else l.map { if (it.id == m.id) m else it } }
                        if (replyCache.containsKey(m.id)) replyCache[m.id] = m
                        scheduleReload()
                    }
                }
            }
            "lm_members" -> scheduleReload()
            "lm_reactions", "lm_reactions_extra" -> {
                val isExtra = table == "lm_reactions_extra"
                if (type == "DELETE") {
                    val old = d.obj("old_record"); val mid = old.int("message_id"); val uid = old.str("user_id"); val e = old.str("emoji")
                    if (mid != null && uid != null && uid != myId) reactions[mid] = (reactions[mid] ?: emptyList()).filterNot { it.userId == uid && it.extra == isExtra && (e == null || it.emoji == e) }
                    old.str("chat_id")?.let { if (unseenReact.containsKey(it)) reactionArrived(it) }
                } else {
                    val r = Reaction.from(rec, isExtra)
                    if (r.messageId <= 0 || r.userId == myId) return
                    rec.str("chat_id")?.let { reactionArrived(it) }
                    ru.volshebnymir.lumo.ui.ReactionFX.mark(r.messageId.toLong(), r.emoji)
                    var l = reactions[r.messageId] ?: emptyList()
                    if (!isExtra) l = l.filterNot { it.userId == r.userId && !it.extra }
                    reactions[r.messageId] = l.filterNot { it.userId == r.userId && it.emoji == r.emoji } + r
                }
            }
            "lm_chat_wall" -> scope.launch { loadChatWalls() }
        }
    }

    // Monotonic local arrival time, not the sender/server timestamp. Bounded and
    // scoped to this account; populated before publishing the new message list.
    private val liveArrivals = LinkedHashMap<Pair<String, Int>, Long>()
    private fun markLiveArrival(chatId: String, id: Int) {
        liveArrivals[chatId to id] = android.os.SystemClock.elapsedRealtime()
        while (liveArrivals.size > 128) liveArrivals.remove(liveArrivals.keys.first())
    }
    fun isRecentLiveArrival(chatId: String, id: Int): Boolean {
        val time = liveArrivals[chatId to id] ?: return false
        return android.os.SystemClock.elapsedRealtime() - time < 1200L
    }

    private fun incoming(m: Message) {
        messages[m.chatId]?.let { list ->
            if (list.none { it.id == m.id }) {
                var l = list
                if (m.senderId == myId) { val i = l.indexOfFirst { it.pending && it.kind == m.kind && it.body == m.body }; if (i >= 0) l = l.filterIndexed { k, _ -> k != i } }
                if (m.senderId != myId && openChatId == m.chatId && isActive) markLiveArrival(m.chatId, m.id)
                messages[m.chatId] = sorted(l + m)
            }
        }
        m.senderId?.let { s -> typing[m.chatId]?.let { typing[m.chatId] = it - s } }
        scheduleReload()
        if (m.kind == "system" && (m.meta.has("streak") || m.meta.has("streak_lost"))) scope.launch { ru.volshebnymir.lumo.ui.Streaks.load() }
        if (m.senderId == myId && m.kind != "system") ru.volshebnymir.lumo.ui.Reminders.repliedIn(m.chatId)
        if (m.senderId == myId || m.kind == "system") return
        if (chat(m.chatId)?.isPrivate == true) scope.launch { delay(600); ru.volshebnymir.lumo.ui.Streaks.load() }
        val urgent = m.meta.bool("urgent")
        val quiet = ru.volshebnymir.lumo.ui.Dnd.active && !urgent
        scope.launch { m.senderId?.let { loadProfiles(listOf(it)) } }
        val visible = isActive && openChatId == m.chatId && peekChatId != m.chatId
        val c = chat(m.chatId)
        if (isActive && m.kind != "call" && c?.muted != true && !quiet && !m.meta.bool("silent") && Calls.state==Calls.State.Idle && ru.volshebnymir.lumo.ui.GroupCalls.current==null) { Notifier.beep(); if (urgent) Notifier.urgentBuzz(ctx) }
        if (visible) {
            scope.launch { delay(300); markRead(m.chatId) }
            if (m.kind !in listOf("gift","premium_gift","lumen_transfer") || quiet) return
        }
        if (m.kind == "call" && (m.metaStatus == null || m.metaStatus == "ended" || m.metaStatus == "rejected")) return
        if (!claimNotification(m.id)) return
        scope.launch {
            if (chat(m.chatId) == null) loadChats()
            val ch = chat(m.chatId)
            if (ch?.muted == true) return@launch
            m.senderId?.let { loadProfiles(listOf(it)) }
            val sender = displayName(m.senderId)
            var body = when (m.kind) {
                "gift" -> "Вам отправили подарок"
                "premium_gift" -> "Вам подарили Lumo Premium"
                "lumen_transfer" -> "Вам перевели люмены"
                else -> m.preview
            }
            if (m.kind == "call") body = if (m.isVideoCall) "Пропущенный видеозвонок" else "Пропущенный звонок"
            val title = when {
                ch == null || ch.isPrivate -> sender
                ch.isChannel -> ch.displayName
                else -> { body = "$sender: $body"; ch.displayName }
            }
            if (m.kind == "capsule") body = "Капсула времени"
            val pr = m.senderId?.let { profiles[it] }
            val grp = ch != null && !ch.isPrivate && !ch.isChannel
            val av = if (ch == null || ch.isPrivate) (pr?.avatarUrl ?: ch?.displayAvatar) else ch.displayAvatar
            val col = if (ch == null || ch.isPrivate) (pr?.color ?: ch?.displayColor ?: 0) else ch.displayColor
            if (isActive) {
                if (!quiet && (m.kind in listOf("gift","premium_gift","lumen_transfer") || (openChatId != m.chatId && peekChatId != m.chatId))) flowBanner = ru.volshebnymir.lumo.ui.FlowBanner(m.id,m.chatId,if (urgent) "Срочно · $title" else title,body,av,col)
                return@launch
            }
            Notifier.message(ctx, m.id, if (urgent) "Срочно · $title" else title, body, m.chatId, quiet = quiet, urgent = urgent,
                avatar = av, color = col, faceName = if (ch == null || ch.isPrivate) sender else ch.displayName, sender = if (grp) sender else null)
        }
    }


    // ---------- дополнительно: Telegram, роли, блокировки, звонки, истории, QR ----------

    /** «Ответить позже»: открыть чат с ответом на это сообщение (чат, сообщение) */
    var pendingReply by mutableStateOf<Pair<String, Int>?>(null)
    var staffRole by mutableStateOf<String?>(null)
    var tgLinked by mutableStateOf(false)
    val blockedByMe = mutableStateListOf<String>()
    val blockedMe = mutableStateListOf<String>()
    val calls = mutableStateListOf<Message>()
    val stories = mutableStateListOf<StoryGroup>()

    var keepAlive: Boolean
        get() = ctx.getSharedPreferences("lumo_prefs", Context.MODE_PRIVATE).getBoolean("keep_alive", true)
        set(v) {
            ctx.getSharedPreferences("lumo_prefs", Context.MODE_PRIVATE).edit().putBoolean("keep_alive", v).apply()
            if (v) LumoService.start(ctx) else LumoService.stop(ctx)
        }

    val profileLink get() = Config.SITE + "#@" + (me?.username ?: "")

    suspend fun loadExtras() {
        if (botName == null) botName = (runCatching { Api.function("/config", auth = false) }.getOrNull() as? JSONObject)?.str("bot")
        tgLinked = runCatching { Api.select("lm_tg_links", mapOf("select" to "enabled")).firstOrNull()?.bool("enabled") ?: false }.getOrDefault(false)
        staffRole = runCatching { Api.rpc("lm_staff_role") as? String }.getOrNull()
    }

    suspend fun telegramLink(): String? {
        val bot = telegramBot() ?: return null
        val code = runCatching { Api.rpc("lm_tg_code") as? String }.getOrNull()
        return "https://t.me/$bot" + (code?.let { "?start=$it" } ?: "")
    }

    suspend fun telegramOff() {
        runCatching { Api.update("lm_tg_links", mapOf("user_id" to (myId ?: "")), jsonOf("enabled" to false)) }
        loadExtras()
    }

    suspend fun setPrivacy(showSeen: Boolean? = null, callsFrom: String? = null) {
        val id = myId ?: return
        val v = JSONObject()
        showSeen?.let { v.put("show_seen", it) }; callsFrom?.let { v.put("calls_from", it) }
        runCatching { Api.update("lm_profiles", mapOf("id" to id), v); loadMe() }.onFailure { say(it.message ?: "Ошибка") }
    }

    suspend fun deleteAccount() {
        val r = Api.function("/account", jsonOf("action" to "delete")) as? JSONObject
        r?.str("error")?.let { throw ApiError(it, 0) }
        Api.forget()
    }

    suspend fun openByUsername(username: String) {
        val u = username.trim().removePrefix("@").lowercase()
        val r = try {
            Api.select("lm_profiles", mapOf("select" to "id", "username" to "eq.$u")).firstOrNull()
        } catch (cancel: kotlinx.coroutines.CancellationException) {
            throw cancel
        } catch (_: Exception) {
            say("Не удалось проверить профиль. Проверьте соединение")
            return
        }
            ?: run { say("Пользователь @$u не найден"); return }
        val p = fetchProfiles(listOf(r.str("id") ?: "")).firstOrNull() ?: return
        profiles[p.id] = p
        if (p.id == myId) { say("Это ваш профиль"); return }
        openDM(p.id)
    }

    suspend fun loadBlocks() {
        val j = runCatching { Api.rpc("lm_my_blocks") as? JSONObject }.getOrNull() ?: return
        fun arr(k: String) = j.optJSONArray(k)?.let { a -> (0 until a.length()).map { a.optString(it) } } ?: emptyList()
        blockedByMe.clear(); blockedByMe.addAll(arr("mine"))
        val hidden = arr("me").toSet()
        val previous = blockedMe.toSet()
        if (previous != hidden) {
            blockedMe.clear(); blockedMe.addAll(hidden)
            hidden.forEach { id -> profiles[id]?.let { profiles[id] = it.copy(avatarUrl = null, lastSeen = null) } }
            chats.indices.forEach { i ->
                val row = chats[i]
                if (row.isPrivate && row.peerId in hidden) chats[i] = row.copy(peerAvatar = null, peerLastSeen = null)
            }
            (previous - hidden).forEach { refreshProfile(it) }
            if ((previous - hidden).isNotEmpty()) loadChats()
        }
    }

    suspend fun checkBan() {
        if (!loggedIn) return
        val j = runCatching { Api.rpc("lm_my_ban") as? JSONObject }.getOrNull() ?: return
        myBan = BanInfo.from(j)
    }

    /** Подать апелляцию; null — успешно, иначе текст ошибки */
    suspend fun submitAppeal(text: String): String? = try {
        (Api.rpc("lm_appeal_submit", jsonOf("p_text" to text)) as? JSONObject)?.let { myBan = BanInfo.from(it) }; null
    } catch (e: Exception) { e.message ?: "Ошибка" }

    fun isBotUser(uid: String?): Boolean {
        uid ?: return false
        if (profiles[uid]?.isBot == true) return true
        return chats.any { it.isPrivate && it.peerId == uid && it.peerBot }
    }

    /** Бота не блокируют, а останавливают; перезапуск снова отправляет /start */
    suspend fun setBotStopped(id: String, chatId: String?, stop: Boolean) {
        runCatching {
            Api.rpc("lm_block", jsonOf("p_user" to id, "p_on" to stop)); loadBlocks()
            if (!stop && !chatId.isNullOrEmpty()) send(chatId, "text", "/start")
        }.onSuccess { say(if (stop) "Бот остановлен" else "Бот перезапущен") }.onFailure { say(it.message ?: "Ошибка") }
    }

    suspend fun setBlocked(id: String, on: Boolean) {
        runCatching { Api.rpc("lm_block", jsonOf("p_user" to id, "p_on" to on)); loadBlocks() }
            .onSuccess { say(if (on) "Пользователь заблокирован" else "Пользователь разблокирован") }.onFailure { say(it.message ?: "Ошибка") }
    }

    suspend fun report(user: String?, chat: String?, message: Int?, reason: ReportReason, comment: String): Boolean = try {
        val em = if (chat != null && message != null) findMessage(message, chat)?.takeIf { it.enc } else null
        if (em != null) {
            // сообщение зашифровано: сервер его прочитать не может, поэтому прикладываем текст, который видит пожаловавшийся
            Api.rpc("lm_report_e2e", jsonOf("p_user" to user, "p_chat" to chat, "p_message" to message, "p_reason" to reason.name, "p_comment" to comment, "p_plain" to (em.body ?: "")))
        } else
        Api.rpc("lm_report", jsonOf("p_user" to user, "p_chat" to chat, "p_message" to message, "p_reason" to reason.name, "p_comment" to comment))
        say("Жалоба отправлена. Спасибо!"); true
    } catch (e: Exception) { say(e.message ?: "Ошибка"); false }

    /** Почему нельзя писать или звонить человеку */
    fun peerBlockText(uid: String?): String? {
        uid ?: return null
        if (profiles[uid]?.banned == true) return "Аккаунт заблокирован"
        if (uid in blockedByMe) return if (isBotUser(uid)) "Бот остановлен" else "Вы заблокировали этого пользователя"
        if (uid in blockedMe) return "Пользователь ограничил сообщения"
        return null
    }

    suspend fun setPinned(chatId: String, on: Boolean) {
        runCatching { Api.update("lm_members", mapOf("chat_id" to chatId, "user_id" to (myId ?: "")), jsonOf("pinned" to on)) }
        loadChats()
    }

    suspend fun addMembers(chatId: String, ids: List<String>) {
        runCatching { Api.rpc("lm_add_members", jsonOf("p_chat" to chatId, "p_members" to JSONArray(ids))); loadChats() }.onFailure { say(it.message ?: "Ошибка") }
    }

    suspend fun removeMember(chatId: String, uid: String) {
        runCatching { Api.delete("lm_members", mapOf("chat_id" to chatId, "user_id" to uid)); loadChats() }.onFailure { say(it.message ?: "Ошибка") }
    }

    suspend fun setRole(chatId: String, uid: String, role: String) {
        runCatching { Api.rpc("lm_set_role", jsonOf("p_chat" to chatId, "p_user" to uid, "p_role" to role)) }.onFailure { say(it.message ?: "Ошибка") }
    }

    suspend fun saveChat(chatId: String, title: String, description: String) {
        runCatching { Api.update("lm_chats", mapOf("id" to chatId), jsonOf("title" to title, "description" to description)); loadChats() }.onFailure { say(it.message ?: "Ошибка") }
    }

    suspend fun saveChatFull(chatId: String, title: String, description: String, isPublic: Boolean, username: String?): Boolean =
        runCatching {
            Api.update("lm_chats", mapOf("id" to chatId), jsonOf("title" to title, "description" to description, "is_public" to isPublic, "username" to username))
            loadChats()
        }.isSuccess

    suspend fun setReactions(chatId: String, list: List<String>?) {
        runCatching { Api.rpc("lm_set_reactions", jsonOf("p_chat" to chatId, "p_list" to (list?.let { JSONArray(it) } ?: JSONObject.NULL))); Lumens.loadCfg() }.onFailure { say(it.message ?: "Ошибка") }
    }

    suspend fun linkDiscussion(channel: String, group: String?) {
        runCatching { Api.rpc("lm_link_discussion", jsonOf("p_channel" to channel, "p_group" to group)); Lumens.loadCfg(); loadChats() }
            .onSuccess { say(if (group == null) "Группа отвязана" else "Обсуждение подключено") }.onFailure { say(it.message ?: "Ошибка") }
    }

    suspend fun removeChatAvatar(chatId: String) {
        runCatching { Api.update("lm_chats", mapOf("id" to chatId), JSONObject().put("avatar_url", JSONObject.NULL)); loadChats() }
            .onSuccess { say("Фото удалено") }.onFailure { say(it.message ?: "Ошибка") }
    }

    suspend fun setChatAvatar(chatId: String, jpeg: ByteArray) {
        runCatching {
            val url = Api.upload(jpeg, "jpg", "image/jpeg")
            Api.update("lm_chats", mapOf("id" to chatId), jsonOf("avatar_url" to url)); loadChats()
        }.onFailure { say(it.message ?: "Ошибка") }
    }

    suspend fun loadCalls() {
        val rows = runCatching { Api.select("lm_messages", mapOf("select" to "*", "kind" to "eq.call", "order" to "id.desc", "limit" to "100")) }.getOrNull() ?: return
        calls.clear(); calls.addAll(rows.map { Message.from(it) })
    }

    suspend fun searchMessages(chatId: String, q: String): List<Message> {
        val owner = myId ?: return emptyList()
        val needle = q.trim()
        if (needle.isEmpty()) return emptyList()
        prep(chatId)
        if (!cleared.containsKey(chatId)) {
            val r = runCatching { Api.select("lm_members",mapOf("select" to "cleared_at","chat_id" to "eq.$chatId","user_id" to "eq.$owner")).firstOrNull() }.getOrNull()
            cleared[chatId] = r?.date("cleared_at") ?: Date(0)
        }
        val blockedIds = (runCatching { Api.select("lm_hidden",mapOf("select" to "message_id","chat_id" to "eq.$chatId")) }.getOrNull() ?: emptyList()).mapNotNull { it.int("message_id") }.toSet() + hidden
        val result = mutableListOf<Message>()
        var cursor: Int? = null
        while (result.size < 60 && myId == owner) {
            kotlinx.coroutines.currentCoroutineContext().ensureActive()
            val params = mutableMapOf("select" to "*","chat_id" to "eq.$chatId","deleted" to "eq.false","order" to "id.desc","limit" to "150")
            cursor?.let { params["id"] = "lt.$it" }
            cleared[chatId]?.takeIf { it.time > 0 }?.let { params["created_at"] = "gt." + Dates.string(it) }
            val raw = runCatching { Api.select("lm_messages",params) }.getOrNull() ?: break
            if (myId != owner) return emptyList()
            val page = raw.map { dec(Message.from(it)) }
            result += page.filter { it.id !in blockedIds && it.kind !in listOf("system","call") && it.body.orEmpty().contains(needle,ignoreCase = true) }
            val last = page.lastOrNull()?.id
            if (raw.size != 150 || last == null || last == cursor) break
            cursor = last
        }
        if (myId != owner) return emptyList()
        if (result.isEmpty()) result += messages[chatId].orEmpty().asReversed().filter { !it.deleted && it.id !in blockedIds && it.body.orEmpty().contains(needle,ignoreCase = true) }
        return result.take(60).onEach { replyCache[it.id] = it }
    }

    private var storyJob: Job? = null
    suspend fun loadStories() {
        val raw = runCatching { Api.rpc("lm_stories_feed") }.getOrNull() as? JSONArray ?: return
        val list = raw.objects()
        LocalCache.saveRows(ctx, "stories", list)
        applyStories(list)
    }

    private fun applyStories(raw: List<JSONObject>) {
        val rows = raw.map { StoryItem.from(it) }
        val groups = rows.groupBy { it.userId }.map { (uid, l) ->
            val items = l.sortedBy { it.createdAt }
            val f = items.first()
            StoryGroup(uid, aliases[uid]?.takeIf { it.isNotEmpty() } ?: f.name, f.avatarUrl, f.color, items,
                uid != myId && items.any { !it.seen }, items.last().createdAt)
        }.sortedWith(compareByDescending<StoryGroup> { it.userId == myId }.thenByDescending { it.unseen }.thenByDescending { it.last })
        stories.clear(); stories.addAll(groups)
    }

    suspend fun addStory(kind: String, data: ByteArray, ext: String, contentType: String, caption: String, meta: JSONObject, hours: Int = 24, aud: String = "all", allow: List<String> = emptyList(), pinned: Boolean = false, thumb: ByteArray? = null): Boolean = try {
        storyUpload = 0f
        val small = if (kind == "video") VideoCompress.compress(ctx, data, ext) else null
        val url = try {
            Api.upload(small ?: data, if (small != null) "mp4" else ext, if (small != null) "video/mp4" else contentType) { p -> val v = p * 0.95f; android.os.Handler(android.os.Looper.getMainLooper()).post { if (storyUpload != null && v > (storyUpload ?: 0f)) storyUpload = v } }
        } catch (e: Exception) { storyUpload = null; throw e }
        if (thumb != null) runCatching { meta.put("thumb", Api.upload(thumb, "jpg", "image/jpeg")) }
        Api.rpc("lm_story_add3", jsonOf("p_kind" to kind, "p_url" to url, "p_caption" to caption, "p_meta" to meta, "p_hours" to hours, "p_aud" to aud, "p_allow" to JSONArray(allow), "p_pinned" to pinned))
        storyUpload = null
        loadStories(); loadMe(); say("История опубликована"); true
    } catch (e: Exception) { storyUpload = null; say("Ошибка: " + (e.message ?: "")); false }

    /** прогресс загрузки истории 0…1, null — ничего не грузится */
    var storyUpload by androidx.compose.runtime.mutableStateOf<Float?>(null)

    // публикации в профиле, архив, близкие друзья, музыка и оформление профиля
    suspend fun profilePosts(uid: String): List<JSONObject> = (runCatching { Api.rpc("lm_profile_posts", jsonOf("p_user" to uid)) }.getOrNull() as? JSONArray).objects()
    suspend fun storyArchive(): List<JSONObject> = (runCatching { Api.rpc("lm_story_archive") }.getOrNull() as? JSONArray).objects()
    suspend fun setStoryPinned(id: Int, on: Boolean) { runCatching { Api.rpc("lm_story_set_pinned", jsonOf("p_id" to id, "p_on" to on)) }; loadMe() }
    suspend fun closeFriends(): Set<String> {
        val r = runCatching { Api.rpc("lm_close_friends_get") }.getOrNull() as? JSONArray ?: return emptySet()
        return (0 until r.length()).mapNotNull { i -> r.opt(i)?.let { v -> if (v is JSONObject) v.optString("lm_close_friends_get") else v.toString() } }.toSet()
    }
    suspend fun setCloseFriends(ids: Set<String>) { runCatching { Api.rpc("lm_close_friends_set", jsonOf("p_ids" to JSONArray(ids.toList()))) } }
    suspend fun setProfileMusic(data: ByteArray?, ext: String = "mp3", title: String = "", artist: String = ""): Boolean = try {
        if (data != null) {
            val ct = when (ext) { "m4a" -> "audio/mp4"; "wav" -> "audio/wav"; "ogg" -> "audio/ogg"; else -> "audio/mpeg" }
            val url = Api.upload(data, ext, ct)
            Api.rpc("lm_set_profile_music", jsonOf("p" to jsonOf("url" to url, "title" to title, "artist" to artist)))
        } else Api.rpc("lm_set_profile_music", jsonOf("p" to null))
        loadMe(); true
    } catch (e: Exception) { say(e.message ?: "Ошибка"); false }
    /** Оформление канала/группы: цвет шапки, узор, эмодзи-статус; связанное обсуждение */
    data class ChatStyle(val bg: Int?, val pattern: String?, val status: String?, val linked: String?, val verified: Boolean)

    suspend fun chatStyle(chatId: String): ChatStyle? = try {
        Api.select("lm_chats", mapOf("select" to "profile_bg,profile_pattern,emoji_status,linked_chat_id,verified", "id" to "eq.$chatId"))
            .firstOrNull()?.let { r ->
                ChatStyle(if (r.isNull("profile_bg")) null else r.optInt("profile_bg"), r.optString("profile_pattern").ifEmpty { null }.takeIf { !r.isNull("profile_pattern") },
                    r.optString("emoji_status").ifEmpty { null }.takeIf { !r.isNull("emoji_status") },
                    r.optString("linked_chat_id").ifEmpty { null }.takeIf { !r.isNull("linked_chat_id") }, r.optBoolean("verified"))
            }
    } catch (_: Exception) { null }

    suspend fun setChatStyle(chatId: String, bg: Int?, pattern: String?, status: String?): Boolean = try {
        Api.rpc("lm_set_chat_style", jsonOf("p_chat" to chatId, "p_bg" to bg, "p_pattern" to pattern, "p_status" to status)); true
    } catch (e: Exception) { say(e.message ?: "Ошибка"); false }

    suspend fun setProfileStyle(bg: Int?, pattern: String?): Boolean = try {
        Api.rpc("lm_set_profile_style", jsonOf("p_bg" to bg, "p_pattern" to pattern)); loadMe(); true
    } catch (e: Exception) { say(e.message ?: "Ошибка"); false }

    fun viewStory(s: StoryItem) {
        if (s.userId == myId || s.seen) return
        scope.launch { runCatching { Api.rpc("lm_story_view", jsonOf("p_id" to s.id)) } }
        val gi = stories.indexOfFirst { g -> g.items.any { it.id == s.id } }
        if (gi >= 0) {
            val g = stories[gi]
            val items = g.items.map { if (it.id == s.id) it.copy(seen = true) else it }
            stories[gi] = g.copy(items = items, unseen = items.any { !it.seen })
        }
    }

    /** сердечко на истории: повторное нажатие снимает */
    suspend fun reactStory(s: StoryItem) {
        val want = !s.liked
        setStoryLiked(s.id, want)
        val r = runCatching { Api.rpc("lm_story_react", jsonOf("p_id" to s.id, "p_emoji" to "❤️")) }
        if (r.isFailure) setStoryLiked(s.id, !want) else (r.getOrNull() as? Boolean)?.let { setStoryLiked(s.id, it) }
    }

    private fun setStoryLiked(id: Int, v: Boolean) {
        for (gi in stories.indices) {
            val g = stories[gi]
            if (g.items.any { it.id == id }) stories[gi] = g.copy(items = g.items.map { if (it.id == id) it.copy(liked = v) else it })
        }
    }

    suspend fun deleteStory(s: StoryItem) {
        runCatching { Api.rpc("lm_story_delete", jsonOf("p_id" to s.id)); loadStories() }.onSuccess { say("История удалена") }.onFailure { say(it.message ?: "Ошибка") }
    }

    suspend fun storyViewers(s: StoryItem): List<JSONObject> = (runCatching { Api.rpc("lm_story_viewers", jsonOf("p_id" to s.id)) }.getOrNull() as? JSONArray).objects()

    suspend fun resolveStory(id:Int): StoryItem? {
        val raw=runCatching { Api.rpc("lm_stories_feed") }.getOrNull() as? JSONArray ?: return null
        applyStories(raw.objects())
        return stories.flatMap{it.items}.firstOrNull{it.id==id}
    }

    suspend fun replyStory(s: StoryItem, text: String): Boolean {
        return try {
            if(resolveStory(s.id)==null){say("История больше недоступна");return false}
            val cid = Api.rpc("lm_open_dm", jsonOf("p_other" to s.userId)) as? String ?: return false
            prep(cid)
            if(chat(cid)==null){say("Не удалось открыть личный чат");return false}
            val ok=send(cid,"text",text,meta=jsonOf("story" to jsonOf("id" to s.id,"kind" to s.kind,"owner" to s.userId,"mode" to "reply")))
            if(ok)say("Ответ отправлен")
            ok
        } catch(e:Exception){say(e.message ?: "Ошибка");false}
    }

    suspend fun shareStory(s:StoryItem,cid:String,comment:String=""):Boolean {
        val fresh=resolveStory(s.id)
        if(fresh==null || fresh.noShot || chat(cid)?.canPost!=true){say("История недоступна для пересылки");return false}
        return send(cid,"text",comment.trim().take(1000).ifEmpty{"История"},meta=jsonOf("story" to jsonOf("id" to s.id,"kind" to s.kind,"owner" to s.userId,"mode" to "share")))
    }

    /** Вход на компьютере по QR-коду */
    suspend fun approveQR(key: String) {
        val ch = Realtime.channel("lm-qr-$key")
        var result: String? = null
        ch.onBroadcast = { ev, p -> val t = p.str("t"); if (ev == "qr" && (t == "ok" || t == "fail")) result = t }
        Realtime.waitJoined(ch)
        Realtime.broadcast(ch, "qr", jsonOf("t" to "scan"))
        try {
            val j = Api.function("/qr", JSONObject()) as? JSONObject
            val th = j?.str("th") ?: throw ApiError("Не удалось подтвердить вход", 0)
            Realtime.broadcast(ch, "qr", jsonOf("t" to "login", "th" to th))
            repeat(30) { if (result == null) delay(500) }
            say(when (result) { "ok" -> "Готово! Вы вошли на компьютере"; "fail" -> "Не получилось — обновите QR-код на компьютере"; else -> "Компьютер не ответил — отсканируйте код заново" })
        } catch (e: Exception) { say(e.message ?: "Ошибка") }
        Realtime.leave("lm-qr-$key")
    }

    // ---------- чаты: группы, выход, очистка ----------

    suspend fun clearChat(chatId: String) {
        try {
            val t = Api.rpc("lm_clear_chat", jsonOf("p_chat" to chatId)) as? String
            cleared[chatId] = Dates.parse(t) ?: Date()
            messages[chatId] = emptyList(); hasMore[chatId] = false
            loadChats(); say("История очищена")
        } catch (e: Exception) { say(e.message ?: "Ошибка") }
    }

    suspend fun leave(chatId: String) {
        val id = myId ?: return
        try {
            Api.delete("lm_members", mapOf("chat_id" to chatId, "user_id" to id))
            stack.clear(); loadChats()
        } catch (e: Exception) { say(e.message ?: "Ошибка") }
    }

    suspend fun createChat(type: String, title: String, description: String, members: List<String>,
                           username: String? = null, protectedChat: Boolean = false, requests: Boolean = false, invite: String? = null,
                           avatar: ByteArray? = null, navigate: Boolean = true): String? = try {
        val p = jsonOf("p_type" to type, "p_title" to title, "p_members" to JSONArray(members), "p_description" to description,
            "p_protected" to protectedChat, "p_requests" to requests)
        if (!username.isNullOrBlank()) p.put("p_username", username.lowercase())
        if (!invite.isNullOrBlank()) p.put("p_invite", invite)
        val cid = Api.rpc("lm_create_chat_v3", p) as? String
        if (cid != null && avatar != null) runCatching {
            val url = Api.upload(avatar, "jpg", "image/jpeg")
            Api.update("lm_chats", mapOf("id" to cid), jsonOf("avatar_url" to url))
        }
        loadChats(); if (navigate) cid?.let { open(it) }; cid
    } catch (e: Exception) { say(e.message ?: "Ошибка"); null }

    /** Удалить чат: «у себя» (выйти; в личных ещё очистить историю) или «у всех» (владелец; в личном — у обоих) */
    suspend fun deleteChat(chatId: String, everyone: Boolean) {
        val id = myId ?: return
        try {
            if (everyone) Api.rpc("lm_delete_chat", jsonOf("p_chat" to chatId, "p_all" to true))
            else {
                if (chat(chatId)?.isPrivate == true) runCatching { Api.rpc("lm_clear_chat", jsonOf("p_chat" to chatId)) }
                Api.delete("lm_members", mapOf("chat_id" to chatId, "user_id" to id))
            }
            messages[chatId] = emptyList()
            stack.clear(); loadChats()
        } catch (e: Exception) { say(e.message ?: "Ошибка") }
    }

    suspend fun inviteCode(chatId: String, reset: Boolean = false): String? =
        runCatching { Api.rpc("lm_chat_invite", jsonOf("p_chat" to chatId, "p_reset" to reset)) as? String }.getOrNull()

    class AlbumPart(val kind: String, val data: ByteArray, val ext: String, val mime: String, val meta: JSONObject)

    /** Несколько фото/видео одним альбомом: у всех частей общий meta.album, подпись — у последней */
    fun sendAlbum(chatId: String, parts: List<AlbumPart>, caption: String?, replyTo: Int?) {
        val me = myId ?: return
        if (parts.isEmpty()) return
        val album = if (parts.size > 1) UUID.randomUUID().toString() else null
        val base = -(System.currentTimeMillis() % 1_000_000_000).toInt() - 5000
        val temps = parts.mapIndexed { i, pt ->
            val meta = JSONObject(pt.meta.toString())
            if (album != null) meta.put("album", album)
            Message.pending(chatId, me, pt.kind, if (i == parts.size - 1) caption else null, meta, if (i == 0) replyTo else null).copy(id = base + i)
        }
        messages[chatId] = (messages[chatId] ?: emptyList()) + temps
        scope.launch {
            val urls = parts.map { pt -> async { runCatching {
                val small = if (pt.kind == "video") VideoCompress.compress(ctx, pt.data, pt.ext) else null
                if (small != null) Api.upload(small, "mp4", "video/mp4") else Api.upload(pt.data, pt.ext, pt.mime)
            }.getOrNull() } }.map { it.await() }
            temps.forEachIndexed { i, t ->
                val u = urls[i]
                if (u == null) { messages[chatId] = (messages[chatId] ?: emptyList()).filter { it.id != t.id }; say("Ошибка загрузки"); return@forEachIndexed }
                send(chatId, t.kind, t.body, u, t.meta, t.replyTo, pendingId = t.id)
            }
        }
    }

    suspend fun members(chatId: String): List<Pair<String, String>> {
        val rows = runCatching { Api.select("lm_members", mapOf("select" to "user_id,role", "chat_id" to "eq.$chatId")) }.getOrNull() ?: emptyList()
        val list = rows.map { (it.str("user_id") ?: "") to (it.str("role") ?: "member") }
        loadProfiles(list.map { it.first })
        val order = mapOf("owner" to 0, "admin" to 1)
        return list.sortedWith(compareBy<Pair<String, String>> { order[it.second] ?: 2 }.thenBy { displayName(it.first) })
    }

    suspend fun sharedMedia(chatId: String, kinds: List<String>): List<Message> =
        (runCatching { Api.select("lm_messages", mapOf("select" to "*", "chat_id" to "eq.$chatId", "deleted" to "eq.false",
            "kind" to "in.(" + kinds.joinToString(",") + ")", "order" to "id.desc", "limit" to if ("text" in kinds) "300" else "60")) }.getOrNull() ?: emptyList()).map { dec(Message.from(it)) }
}


data class UnseenReaction(val emoji: String, val count: Int, val at: java.util.Date) {
    /** эмодзи для текста превью (свои картинки-реакции текстом не показать) */
    val shown: String? get() = if (emoji.length <= 8 && !emoji.contains(":")) emoji else null
}
