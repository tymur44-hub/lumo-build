package ru.volshebnymir.lumo.ui

import android.Manifest
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.pm.PackageManager
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.animateContentSize
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.togetherWith
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.Reply
import androidx.compose.material.icons.automirrored.filled.Send
import androidx.compose.material.icons.filled.*

import androidx.compose.material3.Icon
import androidx.compose.material3.TextButton
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.blur
import androidx.compose.foundation.verticalScroll
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.luminance
import androidx.compose.ui.graphics.compositeOver
import androidx.compose.foundation.border
import androidx.compose.ui.zIndex
import androidx.compose.material.icons.automirrored.filled.Forward
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.gestures.waitForUpOrCancellation
import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.material.icons.automirrored.filled.ExitToApp
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.LinkAnnotation
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextLinkStyles
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.text.withLink
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import coil.compose.AsyncImage
import coil.imageLoader
import androidx.compose.ui.graphics.toArgb
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.withTimeoutOrNull
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONArray
import ru.volshebnymir.lumo.core.E2E
import ru.volshebnymir.lumo.core.bool
import ru.volshebnymir.lumo.core.AppModel
import ru.volshebnymir.lumo.core.Api
import ru.volshebnymir.lumo.core.PhoneStore
import ru.volshebnymir.lumo.core.str
import ru.volshebnymir.lumo.core.date
import ru.volshebnymir.lumo.core.Lumens
import ru.volshebnymir.lumo.core.ChatItem
import ru.volshebnymir.lumo.core.Fmt
import ru.volshebnymir.lumo.core.Message
import ru.volshebnymir.lumo.core.Screen
import ru.volshebnymir.lumo.core.jsonOf
import ru.volshebnymir.lumo.core.premium
import ru.volshebnymir.lumo.core.isPremium
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.platform.LocalSoftwareKeyboardController
import ru.volshebnymir.lumo.core.scheduleMessage
import java.util.Date
import kotlin.math.roundToInt

private sealed class Row2 {
    abstract val key: String
    data class Msg(val m: Message, val first: Boolean, val last: Boolean, val album: List<Message> = emptyList()) : Row2() { override val key get() = "m" + m.id }
    data class Day(val d: Date) : Row2() { override val key get() = "d" + d.time }
}

private val FlowSearchTerm = compositionLocalOf { "" }
private val FlowBotCommand = compositionLocalOf<((String) -> Unit)?> { null }

val QUICK = listOf("👍", "❤️", "😂", "😮", "😢", "🔥", "🙏", "👏")

@OptIn(ExperimentalFoundationApi::class)
@Composable
fun ChatScreen(chatId: String, preview: Boolean = false, onPreviewClose: () -> Unit = {}, onPreviewExpand: () -> Unit = {}) {
    val p = P
    val ctx = LocalContext.current
    val scope = rememberCoroutineScope()
    val chat = AppModel.chat(chatId)
    val msgs = AppModel.messages[chatId] ?: emptyList()
    var text by rememberSaveable(chatId) { mutableStateOf(AppModel.draft(chatId) ?: "") }
    var reply by remember { mutableStateOf<Message?>(null) }
    var editing by remember { mutableStateOf<Message?>(null) }
    var searching by remember(chatId) { mutableStateOf(false) }
    var searchText by remember(chatId) { mutableStateOf("") }
    var searchHits by remember(chatId) { mutableStateOf<List<Message>>(emptyList()) }
    var searchIndex by remember(chatId) { mutableIntStateOf(0) }
    var searchBusy by remember(chatId) { mutableStateOf(false) }
    val searchFocus = remember { FocusRequester() }
    val keyboard = LocalSoftwareKeyboardController.current
    LaunchedEffect(AppModel.inlineSearchFor) {
        if (AppModel.inlineSearchFor == chatId && !preview) { AppModel.inlineSearchFor = null; searching = true }
    }
    LaunchedEffect(searching) {
        if (searching) { delay(80); searchFocus.requestFocus(); keyboard?.show() }
        else { searchText = ""; searchHits = emptyList(); keyboard?.hide() }
    }
    LaunchedEffect(searchText,searching) {
        searchHits = emptyList(); searchIndex = 0
        if (!searching || searchText.isBlank()) { searchBusy = false; return@LaunchedEffect }
        searchBusy = true; delay(300)
        val hits = AppModel.searchMessages(chatId,searchText)
        searchHits = hits; searchBusy = false
        if (hits.isNotEmpty()) AppModel.pendingJump = hits[0].id
    }
    BackHandler(searching) { searching = false }
    LaunchedEffect(chatId) {
        val owner = AppModel.myId ?: return@LaunchedEffect
        if (preview || AppModel.pendingDraft(chatId)) return@LaunchedEffect
        val before = text
        val raw = runCatching { E2E.syncDraft(chatId, owner) }.getOrNull() ?: return@LaunchedEffect
        if (text == before && editing == null && reply == null && AppModel.myId == owner && !AppModel.pendingDraft(chatId)) {
            val value = raw.substringAfter('\n', "")
            AppModel.setDraft(chatId, value)
            text = value
            val id = raw.substringBefore('\n').toIntOrNull() ?: 0
            if (id > 0) reply = AppModel.findMessage(id, chatId)
        }
    }
    LaunchedEffect(chatId, text) {
        if (!preview && editing == null && AppModel.draft(chatId).orEmpty() != text) {
            AppModel.setDraft(chatId, text)
            AppModel.queueDraft(chatId, text, reply?.id)
        }
    }
    var menuFor by remember { mutableStateOf<Message?>(null) }
    val pickSchedule = rememberLumoSchedulePicker()
    var showScheduled by remember { mutableStateOf(false) }
    var viewer by remember { mutableStateOf<Message?>(null) }
    var forwarding by remember { mutableStateOf<List<Message>?>(null) }
    var deleting by remember { mutableStateOf<List<Message>?>(null) }
    val selected = remember { mutableStateListOf<Int>() }
    val prot = chat?.isSystemLumo == true || ru.volshebnymir.lumo.core.Prot.map[chatId] == true
    LaunchedEffect(chatId) { ru.volshebnymir.lumo.core.Prot.load(chatId) }
    DisposableEffect(prot, preview) {
        var ac: android.content.Context? = ctx
        while (ac is android.content.ContextWrapper && ac !is android.app.Activity) ac = ac.baseContext
        val w = (ac as? android.app.Activity)?.window
        // A preview owns a separate secured dialog window; its disposal must not clear the real chat's flag.
        if (prot && !preview) w?.addFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE)
        onDispose { if (prot && !preview) w?.clearFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE) }
    }
    val list = rememberLazyListState()
    val followThreshold = with(LocalDensity.current) { 96.dp.roundToPx() }
    fun currentSpot(): Pair<Any, Int>? {
        if (list.firstVisibleItemIndex == 0 && list.firstVisibleItemScrollOffset <= followThreshold) return null
        val first = list.layoutInfo.visibleItemsInfo.firstOrNull { it.index == list.firstVisibleItemIndex }
        return first?.let { it.key to list.firstVisibleItemScrollOffset }
    }
    val owner = AppModel.myId
    val spotKey = (owner ?: "local") + ":" + chatId
    fun expandPreview() {
        if (!preview) return
        if (owner != null && AppModel.myId == owner) {
            ChatSpots.save(spotKey, currentSpot())
        }
        onPreviewExpand()
    }
    DisposableEffect(spotKey) {
        onDispose {
            if (!preview && AppModel.myId == owner) {
                ChatSpots.save(spotKey, currentSpot())
            }
        }
    }
    var restore by remember(spotKey) { mutableStateOf(if (preview) null else ChatSpots.take(spotKey)) }
    var refreshingHistory by remember(spotKey) { mutableStateOf(restore != null) }
    var loaded by remember { mutableStateOf(msgs.isNotEmpty()) }
    var flash by remember { mutableStateOf<Int?>(null) }
    var note by remember { mutableStateOf<NoteSession?>(null) }
    var reportMsg by remember { mutableStateOf<Message?>(null) }
    var tipMsg by remember { mutableStateOf<Message?>(null) }
    var readersMsg by remember { mutableStateOf<Message?>(null) }
    var remindFor by remember { mutableStateOf<Message?>(null) }
    var capsuleOpen by remember { mutableStateOf(false) }
    var gamesOpen by remember { mutableStateOf(false) }
    var capsuleReply by remember { mutableStateOf<Int?>(null) }
    var urgentOn by remember(chatId) { mutableStateOf(false) }
    val peerDnd = Dnd.peer(chat?.takeIf { it.isPrivate }?.peerId)
    LaunchedEffect(chat?.peerId) { chat?.takeIf { it.isPrivate }?.peerId?.let { Dnd.loadPeers(listOf(it)) } }
    // «Ответить позже»: открыли из напоминания — ставим ответ на это сообщение и открываем клавиатуру
    val pr = AppModel.pendingReply
    LaunchedEffect(pr, msgs.size) {
        if (pr == null || pr.first != chatId) return@LaunchedEffect
        var m = msgs.firstOrNull { it.id == pr.second }
        if (m == null && msgs.isNotEmpty()) m = Reminders.previews[pr.second] ?: runCatching {
            Api.select("lm_messages", mapOf("select" to "*", "id" to "eq.${pr.second}")).firstOrNull()?.let { Message.from(it) }
        }.getOrNull()
        if (m == null) return@LaunchedEffect
        AppModel.pendingReply = null
        reply = if (E2E.isEnc(m.body)) m.copy(body = E2E.decrypt(m.chatId, m.body)) else m
        editing = null
        AppModel.pendingJump = m.id
        Reminders.remove(m.id)
        delay(350)
        ComposerFocus.tick++
    }
    val notePerm = rememberLauncherForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) { r ->
        if (r.values.all { it }) note = NoteSession(true) else AppModel.say("Нужен доступ к камере и микрофону")
    }

    LaunchedEffect(chatId) {
        if (ru.volshebnymir.lumo.core.Demo.openMenu) { ru.volshebnymir.lumo.core.Demo.openMenu = false; delay(600); menuFor = AppModel.messages[chatId]?.firstOrNull { it.id == 2 } }
        if (!preview) AppModel.openChatId = chatId else AppModel.peekChatId = chatId
        val prepared = !preview && PeekChatHandoff.take(AppModel.myId, chatId) && AppModel.messages.containsKey(chatId)
        if (!prepared) AppModel.loadMessages(chatId,preserveHistory=refreshingHistory)
        loaded = true; refreshingHistory = false
        if (!preview) { AppModel.markRead(chatId); AppModel.loadViews(chatId) }
    }
    DisposableEffect(chatId) { onDispose { if (!preview && AppModel.openChatId == chatId) AppModel.openChatId = null; if (preview && AppModel.peekChatId == chatId) AppModel.peekChatId = null } }

    val rows = remember(msgs) {
        val raw = msgs.distinctBy { it.id }.filter { !it.deleted }
        // альбомы: подряд идущие фото/видео с общим meta.album сворачиваем в одно сообщение (по последнему)
        val albums = HashMap<Int, List<Message>>()
        val msgs = ArrayList<Message>(raw.size)
        var k = 0
        while (k < raw.size) {
            val m0 = raw[k]
            val a = m0.meta.optString("album")
            if (a.isNotEmpty() && (m0.kind == "image" || m0.kind == "video")) {
                var j = k + 1
                while (j < raw.size && raw[j].meta.optString("album") == a && raw[j].senderId == m0.senderId) j++
                val grp = raw.subList(k, j).toList()
                msgs.add(grp.last())
                if (grp.size > 1) albums[grp.last().id] = grp
                k = j
            } else { msgs.add(m0); k++ }
        }
        val out = mutableListOf<Row2>()
        for (i in msgs.indices.reversed()) {
            val m = msgs[i]
            val prev = msgs.getOrNull(i - 1); val next = msgs.getOrNull(i + 1)
            val first = prev == null || prev.senderId != m.senderId || prev.kind == "system" || !Fmt.isSameDay(prev.createdAt, m.createdAt)
            val last = next == null || next.senderId != m.senderId || next.kind == "system" || !Fmt.isSameDay(next.createdAt, m.createdAt)
            out.add(Row2.Msg(m, first, last, albums[m.id] ?: emptyList()))
            if (prev == null || !Fmt.isSameDay(prev.createdAt, m.createdAt)) out.add(Row2.Day(m.createdAt))
        }
        out
    }

    // новое сообщение: прочитать и прокрутить вниз, если мы внизу
    val newest = msgs.lastOrNull()?.id
    // A reverse lazy list preserves the old item's key on inserts, moving it to index 1+.
    // Remember that we were following the latest message before the new rows were measured.
    var followedNewest by remember(chatId) { mutableStateOf(newest) }
    var followLatest by remember(spotKey) { mutableStateOf(restore == null) }
    LaunchedEffect(list, spotKey) {
        snapshotFlow { Triple(list.isScrollInProgress, list.firstVisibleItemIndex, list.firstVisibleItemScrollOffset) }
            .collect { (scrolling, index, offset) ->
                if (scrolling && restore == null && !refreshingHistory) {
                    followLatest = index == 0 && offset <= followThreshold
                }
            }
    }
    LaunchedEffect(newest) {
        val old = followedNewest
        followedNewest = newest
        if (!preview) AppModel.markRead(chatId)
        if (newest == null || rows.isEmpty() || searching || restore != null || refreshingHistory || AppModel.pendingJump != null) return@LaunchedEffect
        val anchoredAtOldNewest = old != null && list.firstVisibleItemScrollOffset <= followThreshold &&
            list.layoutInfo.visibleItemsInfo.firstOrNull { it.index == list.firstVisibleItemIndex }?.key == "m$old"
        val ownMessage = msgs.lastOrNull()?.senderId == AppModel.myId
        if (!list.isScrollInProgress && (followLatest || anchoredAtOldNewest || ownMessage)) {
            androidx.compose.runtime.withFrameNanos { }
            if (list.isScrollInProgress) return@LaunchedEffect
            list.animateScrollToItem(0)
            followLatest = true
        }
    }
    LaunchedEffect(rows.size, restore, refreshingHistory, loaded) {
        val r = restore ?: return@LaunchedEffect
        val i = rows.indexOfFirst { it.key == r.first }
        if (i >= 0) { list.scrollToItem(i, r.second); followLatest = i == 0 && r.second <= followThreshold; restore = null }
        else if (!refreshingHistory && loaded) { restore = null; followLatest = true; if (rows.isNotEmpty()) list.scrollToItem(0) }
    }
    // Keep the preview in front until the real list has a viewport and its scroll anchor is restored.
    LaunchedEffect(chatId, preview, owner) {
        if (preview || !PeekChatHandoff.isOpening(owner, chatId)) return@LaunchedEffect
        snapshotFlow {
            list.layoutInfo.viewportSize.height > 0 && restore == null &&
                (AppModel.messages[chatId].isNullOrEmpty() || list.layoutInfo.visibleItemsInfo.isNotEmpty())
        }.first { it }
        withFrameNanos { }
        withFrameNanos { }
        PeekChatHandoff.markReady(owner, chatId)
    }
    // подгрузка старых
    LaunchedEffect(list, rows.size) {
        snapshotFlow { list.layoutInfo.visibleItemsInfo.lastOrNull()?.index ?: 0 }.collect { last ->
            if (last >= rows.size - 4 && AppModel.hasMore[chatId] == true && loaded) {
                loaded = false; AppModel.loadMessages(chatId, older = true); loaded = true
            }
        }
    }

    LaunchedEffect(rows.size,AppModel.pendingJump,loaded) {
        if(!loaded)return@LaunchedEffect
        if (preview || AppModel.stack.lastOrNull() != Screen.Chat(chatId)) return@LaunchedEffect
        val j = AppModel.pendingJump ?: return@LaunchedEffect
        val i = rows.indexOfFirst { it is Row2.Msg && (it.m.id == j || it.album.any{a->a.id==j}) }
        if (i >= 0) { list.animateScrollToItem(i); flash = j; AppModel.pendingJump = null }
        else if(AppModel.hasMore[chatId]==true && msgs.any{it.id>j} && msgs.none{it.id in 1 until j}) {
            val count=msgs.size
            AppModel.loadMessages(chatId,older=true)
            if(AppModel.messages[chatId]?.size==count && AppModel.pendingJump==j){AppModel.pendingJump=null;AppModel.say("Пост недоступен")}
        }else {AppModel.pendingJump=null;AppModel.say("Сообщение недоступно")}
    }
    LaunchedEffect(flash,searching) { if (!searching && flash != null) { delay(1250); flash = null } }
    fun scrollTo(id: Int) {
        val i = rows.indexOfFirst { it is Row2.Msg && it.m.id == id }
        if (i >= 0) scope.launch { list.animateScrollToItem(i); flash = id; delay(1200); flash = null } else AppModel.say("Сообщение далеко в истории")
    }

    val selecting = selected.isNotEmpty()
    val insertBotCommand: ((String) -> Unit)? = if (!preview && !selecting && !searching && chat?.canPost != false && chat?.isSystemLumo != true) {
        { command ->
            if (editing != null) AppModel.say("Сначала завершите редактирование")
            else {
                val draft = text.trim()
                text = when {
                    draft.isEmpty() || BOT_COMMAND.matches(draft) -> command
                    draft.substringAfterLast(' ') == command -> text
                    text.lastOrNull()?.isWhitespace() == true -> text + command
                    else -> "$text $command"
                }
                ComposerFocus.tick++
            }
        }
    } else null
    BackHandler(selecting) { selected.clear() }

    Box(Modifier.fillMaxSize().background(p.chatBg)) {
        Box(Modifier.fillMaxSize().then(when {
            note != null -> if (android.os.Build.VERSION.SDK_INT >= 31) Modifier.blur(22.dp) else Modifier.alpha(0.055f)
            menuFor != null && android.os.Build.VERSION.SDK_INT >= 31 -> Modifier.blur(10.dp)
            else -> Modifier
        })) {
        ChatWallBackground(chatId)
        Box(Modifier.fillMaxSize().background(Brush.verticalGradient(listOf(p.a1.copy(alpha = 0.07f), Color.Transparent, p.a2.copy(alpha = 0.06f)))))
        Column(Modifier.fillMaxSize().then(if (preview) Modifier else Modifier.statusBarsPadding()).imePadding()) {
            if (searching) {
                Row(Modifier.fillMaxWidth().padding(10.dp),verticalAlignment = Alignment.CenterVertically) {
                    Box(Modifier.weight(1f).glassChip(RoundedCornerShape(24.dp)).padding(12.dp)) {
                        if (searchText.isEmpty()) Text("Поиск в чате",color = p.muted)
                        BasicTextField(searchText,{ searchText = it },singleLine = true,textStyle = TextStyle(color = p.text,fontSize = 16.sp),cursorBrush = SolidColor(p.a1),modifier = Modifier.fillMaxWidth().focusRequester(searchFocus))
                    }
                    RoundIcon(Icons.Filled.Close) { searching = false }
                }
            } else if (selecting) SelectHeader(selected.size, onClose = { selected.clear() },
                onCopy = {
                    if (prot) AppModel.say("В защищённом чате копирование запрещено") else {
                        val t = msgs.filter { it.id in selected }.joinToString("\n") { it.body ?: "" }.trim()
                        copy(ctx, t)
                    }
                    selected.clear()
                },
                onForward = { if (prot) { AppModel.say("В защищённом чате пересылка запрещена"); selected.clear() } else forwarding = msgs.filter { it.id in selected } },
                onDelete = { deleting = msgs.filter { it.id in selected }.takeIf { it.isNotEmpty() } },
            ) else ChatHeader(chatId, chat,onSearch = { if (!preview) searching = true },preview = preview,onPreviewClose = onPreviewClose,onPreviewExpand = { expandPreview() })
            NetStatusBar()
            MiniPlayerBar(compact = true)
            if(!preview) VoiceFlowBar()
            if (chat?.type == "group") { val gstart = rememberGroupCallStarter(chatId, chat.displayName); GroupCallBanner(chatId) { gstart(false) } }
            PinnedBar(chat, chatId) { scrollTo(it) }
            PaidBar(chat, chatId)
            Box(Modifier.weight(1f)) {
                val deviceConfig = androidx.compose.ui.platform.LocalViewConfiguration.current
                val chatConfig = remember(deviceConfig) {
                    object : androidx.compose.ui.platform.ViewConfiguration by deviceConfig {
                        override val longPressTimeoutMillis: Long = minOf(deviceConfig.longPressTimeoutMillis, 170L)
                    }
                }
                LazyColumn(Modifier.fillMaxSize().clipToBounds().then(if (preview) Modifier.pointerInput(chatId) {
                    detectTapGestures(onTap = { expandPreview() })
                } else Modifier), state = list, reverseLayout = true, contentPadding = PaddingValues(horizontal = 8.dp, vertical = 8.dp)) {
                    items(rows, key = { it.key }) { r ->
                        when (r) {
                            is Row2.Day -> Box(Modifier.animateItem(fadeInSpec = null, fadeOutSpec = null)) { DayChip(r.d) }
                            is Row2.Msg -> {
                                val animateArrival = !preview && AppModel.isRecentLiveArrival(r.m.chatId, r.m.id)
                                Box(Modifier.animateItem(fadeInSpec = null, fadeOutSpec = null,
                                    placementSpec = androidx.compose.animation.core.spring(dampingRatio = 0.88f, stiffness = 420f))
                                    .flowMessageDrop(r.m.senderId == AppModel.myId, r.m.id, animateArrival)) {
                                CompositionLocalProvider(androidx.compose.ui.platform.LocalViewConfiguration provides chatConfig, FlowSearchTerm provides (if (searching) searchText else ""), FlowBotCommand provides insertBotCommand) { MessageRow(
                                onPost = { forwarding = r.album.ifEmpty { listOf(it) } }, m = r.m, chat = chat, first = r.first, last = r.last, album = r.album, allowQuickReaction = !preview, onOpen = { if (preview) expandPreview() else if (!selecting) viewer = it }, selecting = selecting, isSelected = r.m.id in selected, flash = flash == r.m.id || (searching && searchHits.any { it.id == r.m.id }),
                                onTap = { m ->
                                    if (preview) expandPreview()
                                    else if (selecting) { if (m.id in selected) selected.remove(m.id) else if (m.id > 0) selected.add(m.id) }
                                    else if (m.parts.isNotEmpty()) scope.launch {
                                        val f = AppModel.fetchBig(ctx, m)
                                        if (f != null) MediaUtil.openInLumo(ctx, f, m.fileName)
                                    }
                                    else if (m.kind == "image" || m.kind == "video") viewer = m
                                    else if (m.kind == "file" && Music.isAudio(m.fileName)) { if (Music.track?.id == m.id) Music.toggle() else Music.play(m, msgs) }
                                    else if (m.kind == "file") m.mediaUrl?.let { u -> scope.launch {
                                        // файл скачивается один раз; документы открываются в Lumo, APK — системным установщиком
                                        val f = ru.volshebnymir.lumo.core.FileStore.fetch(u, ru.volshebnymir.lumo.core.DataKind.File)
                                        if (f != null) MediaUtil.openInLumo(ctx, f, m.fileName) else AppModel.say("Не удалось скачать файл")
                                    } }
                                },
                                onLong = { m -> if (!preview) { if (selecting) { if (m.id > 0 && m.id !in selected) selected.add(m.id) } else if (m.kind != "system") menuFor = m } },
                                onReply = { m -> if (chat?.canPost != false && m.id > 0) { reply = m; editing = null } },
                                onReplyTap = { scrollTo(it) },
                            ) }
                                }
                            }
                        }
                    }
                    if (!loaded && msgs.isEmpty()) item { Box(Modifier.fillMaxWidth().padding(40.dp), contentAlignment = Alignment.Center) { androidx.compose.material3.CircularProgressIndicator(color = p.a1) } }
                    if (loaded && msgs.isEmpty()) item {
                        Column(Modifier.fillMaxWidth().padding(50.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                            if (chat?.isPrivate == true) {
                                EmptyChatMascot(104.dp)
                                Spacer(Modifier.height(14.dp))
                                Text("Сообщений пока нет", color = p.text, fontWeight = FontWeight.Bold, fontSize = 17.sp)
                                Text("Отправьте сообщение или напишите первым", color = p.muted, fontSize = 13.5.sp, textAlign = TextAlign.Center)
                            } else {
                                Icon(Icons.Filled.WavingHand, null, tint = p.a1, modifier = Modifier.size(52.dp))
                                Text("Сообщений пока нет", color = p.text, fontWeight = FontWeight.Bold, fontSize = 17.sp)
                                Text("Напишите что-нибудь!", color = p.muted, fontSize = 14.sp)
                            }
                        }
                    }
                }
                val showDown by remember { derivedStateOf { list.firstVisibleItemIndex > 3 } }
                // плавающая дата сверху — видна, пока листаешь
                val topDay by remember(rows) { derivedStateOf {
                    val i = list.layoutInfo.visibleItemsInfo.lastOrNull()?.index ?: -1
                    when (val r = rows.getOrNull(i)) { is Row2.Msg -> Fmt.day(r.m.createdAt); is Row2.Day -> Fmt.day(r.d); else -> null }
                } }
                var dayShown by remember { mutableStateOf(false) }
                LaunchedEffect(list.isScrollInProgress) {
                    if (list.isScrollInProgress) dayShown = true else { delay(1200); dayShown = false }
                }
                androidx.compose.animation.AnimatedVisibility(androidx.compose.ui.platform.LocalConfiguration.current.screenHeightDp > 420 && dayShown && topDay != null && list.firstVisibleItemIndex > 2, Modifier.align(Alignment.TopCenter).padding(top = 6.dp),
                    enter = fadeIn() + scaleIn(initialScale = 0.9f), exit = fadeOut()) {
                    if (Vice.on) VicePlaque(topDay ?: "")
                    else Text(topDay ?: "", color = p.text, fontSize = 13.sp, fontWeight = FontWeight.SemiBold,
                        modifier = Modifier.glassChip(RoundedCornerShape(14.dp)).padding(horizontal = 12.dp, vertical = 5.dp))
                }
                // непрочитанные упоминания меня (@юзернейм) — кнопка «@» над кнопкой «вниз»
                val myTag = AppModel.me?.username?.takeIf { it.isNotEmpty() }?.let { "@" + it.lowercase() }
                val since = remember(chatId) { chat?.lastReadAt ?: Date() }
                val seenMentions = remember(chatId) { mutableStateListOf<Int>() }
                val visibleIds by remember(rows) { derivedStateOf {
                    list.layoutInfo.visibleItemsInfo.mapNotNull { (rows.getOrNull(it.index) as? Row2.Msg)?.m?.id }.toSet()
                } }
                LaunchedEffect(visibleIds) { visibleIds.forEach { if (it !in seenMentions) seenMentions.add(it) } }
                val mentions = if (myTag == null) emptyList() else msgs.filter {
                    it.senderId != AppModel.myId && !it.deleted && it.createdAt.after(since) && it.id !in seenMentions && (it.body ?: "").lowercase().contains(myTag)
                }
                androidx.compose.animation.AnimatedVisibility(mentions.isNotEmpty(), Modifier.align(Alignment.BottomEnd).padding(end = 14.dp, bottom = if (showDown) 70.dp else 14.dp),
                    enter = scaleIn() + fadeIn(), exit = scaleOut() + fadeOut()) {
                    Box(Modifier.size(46.dp).glassChip(CircleShape).bouncy { mentions.minByOrNull { it.id }?.let { scrollTo(it.id) } }, contentAlignment = Alignment.Center) {
                        Text("@", color = p.a1, fontSize = 20.sp, fontWeight = FontWeight.Bold)
                    }
                }
                androidx.compose.animation.AnimatedVisibility(showDown, Modifier.align(Alignment.BottomEnd).padding(14.dp), enter = scaleIn() + fadeIn(), exit = scaleOut() + fadeOut()) {
                    Box(Modifier.size(46.dp).glassChip(CircleShape).bouncy { scope.launch { list.animateScrollToItem(0); followLatest = true } }, contentAlignment = Alignment.Center) {
                        Icon(Icons.Filled.KeyboardArrowDown, null, tint = p.text, modifier = Modifier.size(30.dp))
                    }
                }
            }
            val menuBot = if (chat?.isPrivate == true && peerBadges(chat).first) chat.peerId else null
            if (menuBot != null) {
                LaunchedEffect(menuBot) { AppModel.loadBotMenu(menuBot) }

            }
            if (searching) {
                Row(Modifier.fillMaxWidth().background(p.panel).padding(10.dp).navigationBarsPadding(),verticalAlignment = Alignment.CenterVertically) {
                    Text(if (searchBusy) "Поиск…" else if (searchText.isBlank()) "Введите слово" else if (searchHits.isEmpty()) "Ничего не найдено" else "${searchIndex+1} из ${searchHits.size}",color = p.muted,modifier = Modifier.weight(1f))
                    if (searchIndex > 0) RoundIcon(Icons.Filled.KeyboardArrowUp) { searchIndex--; AppModel.pendingJump = searchHits[searchIndex].id }
                    if (searchIndex+1 < searchHits.size) RoundIcon(Icons.Filled.KeyboardArrowDown) { searchIndex++; AppModel.pendingJump = searchHits[searchIndex].id }
                }
            } else {
            val blockedText = if (chat?.isPrivate == true) AppModel.peerBlockText(chat.peerId) else null
            if (peerDnd != null && blockedText == null) UrgentStrip(chat?.displayName ?: "", peerDnd, urgentOn) { urgentOn = !urgentOn }
            val stoppedBot = chat?.takeIf { it.isPrivate }?.peerId?.takeIf { AppModel.isBotUser(it) && it in AppModel.blockedByMe }
            if (stoppedBot != null) {
                Box(Modifier.fillMaxWidth().background(p.panel).navigationBarsPadding().padding(10.dp)) {
                    Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(14.dp)).background(p.accent)
                        .bouncy { scope.launch { AppModel.setBotStopped(stoppedBot, chatId, false) } }.padding(vertical = 14.dp),
                        horizontalArrangement = Arrangement.Center, verticalAlignment = Alignment.CenterVertically) {
                        Icon(Icons.Filled.PlayArrow, null, tint = Color.White, modifier = Modifier.size(20.dp)); Spacer(Modifier.width(6.dp))
                        Text("ПЕРЕЗАПУСТИТЬ БОТА", color = Color.White, fontWeight = FontWeight.Black, fontSize = 16.sp)
                    }
                }
            } else if (blockedText != null) {
                Text(blockedText, color = p.muted, fontWeight = FontWeight.SemiBold, textAlign = TextAlign.Center,
                    modifier = Modifier.fillMaxWidth().background(p.panel).navigationBarsPadding().padding(16.dp))
            } else if (chat != null && chat.isPrivate && peerBadges(chat).first && loaded && msgs.none { it.senderId == AppModel.myId }) {
                Box(Modifier.fillMaxWidth().background(p.panel).navigationBarsPadding().padding(10.dp)) {
                    Text("НАЧАТЬ", color = Color.White, fontWeight = FontWeight.Black, fontSize = 16.sp, textAlign = TextAlign.Center,
                        modifier = Modifier.fillMaxWidth().clip(RoundedCornerShape(14.dp)).background(p.accent)
                            .bouncy { scope.launch { AppModel.send(chatId, "text", "/start") } }.padding(vertical = 14.dp))
                }
            } else if (chat?.isSystemLumo == true) {
                LumoSystemCodePanel(chatId)
            } else if (chat != null && !chat.canPost) {
                Box(Modifier.fillMaxWidth().background(p.panel).navigationBarsPadding().padding(16.dp), contentAlignment = Alignment.Center) {
                    Row(Modifier.bouncy { scope.launch { AppModel.setMuted(chatId, !chat.muted) } }.padding(vertical = 2.dp), verticalAlignment = Alignment.CenterVertically) {
                        Icon(if (chat.muted) Icons.Filled.Notifications else Icons.Filled.NotificationsOff, null, tint = p.a1, modifier = Modifier.size(22.dp))
                        Spacer(Modifier.width(8.dp))
                        Text(if (chat.muted) "Включить звук" else "Убрать звук", color = p.a1, fontWeight = FontWeight.Bold, fontSize = 17.sp)
                    }
                }
            } else Composer(chatId, text, { text = it; if (it.isNotEmpty()) AppModel.userTyping(chatId) }, reply, editing,
                onCancel = { if (editing != null) text = ""; reply = null; editing = null },
                onSend = {
                    val t = text.trim()
                    if (t.isNotEmpty()) {
                        text = ""
                        val e = editing
                        if (e != null) { editing = null; if (t != e.body) scope.launch { AppModel.edit(e, t) } }
                        else {
                            val r = reply?.id; reply = null
                            val u = urgentOn; urgentOn = false
                            scope.launch {
                                AppModel.send(chatId, "text", t, meta = if (u) org.json.JSONObject().put("urgent", true) else org.json.JSONObject(), replyTo = r)
                                if (u) chat?.peerId?.let { Dnd.loadPeers(listOf(it)) }
                            }
                        }
                    }
                },
                onSendMenu = { which ->
                    val t = text.trim()
                    when (which) {
                        2 -> showScheduled = true
                        else -> if (t.isNotEmpty()) run {
                            if (which == 0) { text = ""; val r = reply?.id; reply = null; scope.launch { AppModel.send(chatId, "text", t, meta = org.json.JSONObject().put("silent", true), replyTo = r) } }
                            else pickSchedule { at ->
                                val r = reply?.id
                                scope.launch { if (AppModel.scheduleMessage(chatId, t, at, r)) { text = ""; reply = null; AppModel.say("Запланировано") } }
                            }
                        }
                    }
                },
                onFx = { e ->
                    val t = text.trim()
                    if (t.isNotEmpty()) AppModel.premium { text = ""; val r = reply?.id; reply = null; scope.launch { AppModel.send(chatId, "text", t, meta = org.json.JSONObject().put("fx", e), replyTo = r) } }
                },
                takeReply = { val r = reply?.id; reply = null; r },
                takeCaption = { val t = text.trim(); text = ""; t.ifEmpty { null } },
                onVideoNote = { lockedStart ->
                    val need = listOf(Manifest.permission.CAMERA, Manifest.permission.RECORD_AUDIO)
                        .filter { ContextCompat.checkSelfPermission(ctx, it) != PackageManager.PERMISSION_GRANTED }
                    if (need.isEmpty()) NoteSession(lockedStart).also { note = it } else { notePerm.launch(need.toTypedArray()); null }
                },
                onCapsule = { capsuleReply = reply?.id; reply = null; capsuleOpen = true },
                onGames = { gamesOpen = true },
            )
            }
        }

        }
        if (showScheduled) ScheduledDialog(chatId) { showScheduled = false }
        var fxPlay by remember { mutableStateOf<String?>(null) }
        var fxSeen by remember { mutableStateOf(0) }
        LaunchedEffect(msgs.lastOrNull()?.id) {
            val m = msgs.lastOrNull() ?: return@LaunchedEffect
            val fx = m.meta.optString("fx")
            if (fx.isNotEmpty() && m.id > 0 && m.id != fxSeen && FX_LIST.contains(fx) && System.currentTimeMillis() - m.createdAt.time < 15000) { fxSeen = m.id; fxPlay = fx }
        }
        fxPlay?.let { e -> FxOverlay(e) { fxPlay = null } }
        menuFor?.let { m ->
            MessageMenu(m, chat, onClose = { menuFor = null },
                onReact = { e -> menuFor = null; scope.launch { AppModel.react(m, e) } },
                onReply = { menuFor = null; reply = m; editing = null },
                onCopy = { menuFor = null; copy(ctx, m.body ?: "") },
                onEdit = { menuFor = null; editing = m; reply = null; text = m.body ?: "" },
                onForward = { menuFor = null; forwarding = listOf(m) },
                onPin = { menuFor = null; scope.launch { AppModel.pin(if (chat?.pinnedMessageId == m.id) null else m, chatId) } },
                onSelect = { menuFor = null; if (m.id > 0) selected.add(m.id) },
                onDelete = { menuFor = null; deleting = listOf(m) },
                onOpen = { menuFor = null; MediaUtil.save(ctx, m.mediaUrl, m.kind) },
                onReport = { menuFor = null; reportMsg = m },
                onTip = { menuFor = null; tipMsg = m },
                onReaders = { menuFor = null; readersMsg = m },
                onRemind = { menuFor = null; remindFor = m },
                onNotUrgent = { menuFor = null; scope.launch { Dnd.report(m) } },
            )
        }
        viewer?.let { photo -> MediaViewer(photo, allowExport = !prot, onForward = { forwarding = listOf(photo) }) { viewer = null } }
        remindFor?.let { m -> RemindPickerDialog(m) { remindFor = null } }
        if (capsuleOpen) CapsuleComposeDialog(chatId, capsuleReply) { capsuleOpen = false }
        if (gamesOpen) GamesDialog(chatId) { gamesOpen = false }
        tipMsg?.let { m -> if (chat?.isChannel == true) LumenReactDialog(m, chat.displayName) { tipMsg = null } else LumenReactDialog(m, AppModel.displayName(m.senderId)) { tipMsg = null } }
        readersMsg?.let { m -> ReadersDialog(m) { readersMsg = null } }
        reportMsg?.let { m -> ReportDialog(m.senderId, chatId, m.id) { reportMsg = null } }
        LaunchedEffect(note) {
            val ns = note ?: return@LaunchedEffect
            try { while (note === ns) { AppModel.userTyping(chatId, "video"); delay(1500) } } finally { AppModel.userTyping(chatId, "stop") }
        }
        note?.let { ns -> VideoNoteRecorder(chatId, ns, { val r = reply?.id; reply = null; r }) { if (note === ns) note = null } }
        forwarding?.let { f ->
            val albumKey=f.firstOrNull()?.meta?.optString("album").orEmpty()
            val onePost=f.size==1 || (albumKey.isNotEmpty() && f.all { it.meta.optString("album")==albumKey && it.senderId==f.first().senderId })
            if(chat?.isChannel==true && onePost && !prot) SharePostSheet(chat,f,{ forwarding=null }) { targets,caption ->
                forwarding=null;selected.clear()
                scope.launch {
                    var sent=0
                    for(id in targets) {
                        val album=java.util.UUID.randomUUID().toString()
                        val ok=f.all { part ->
                            val item=if(f.size==1) part else part.copy(meta=org.json.JSONObject(part.meta.toString()).put("album",album))
                            !item.deleted && item.id>0 && AppModel.forward(item,id)
                        }
                        if(ok && (caption.isBlank() || AppModel.send(id,"text",caption))) sent++
                    }
                    AppModel.say(if(sent==targets.size) "Пост отправлен" else "Отправлено в $sent из ${targets.size} чатов")
                }
            } else if(!prot) ForwardPicker(onClose = { forwarding = null }) { targets, hide ->
                forwarding = null; selected.clear()
                scope.launch {
                    for (t in targets) for (m in f) AppModel.forward(m, t, hide)
                    AppModel.say(if (targets.size > 1) "Переслано в ${targets.size} чата" else "Переслано")
                }
            }
        }
        deleting?.let { d ->
            val saved = chat?.isPrivate == true && chat.peerId == AppModel.myId
            val forAll = !saved && (d.all { it.senderId == AppModel.myId } || (chat?.isAdmin == true && chat.isPrivate == false))
            fun go(everyone: Boolean) { deleting = null; selected.clear(); scope.launch { AppModel.delete(d, everyone) } }
            BackHandler { deleting = null }
            val mineAll = d.all { it.senderId == AppModel.myId }
            Box(Modifier.fillMaxSize().background(Color.Black.copy(alpha = 0.5f)).clickable(remember { MutableInteractionSource() }, null) { deleting = null }) {
                Column(Modifier.align(Alignment.BottomCenter).fillMaxWidth().navigationBarsPadding().padding(horizontal = 12.dp, vertical = 24.dp),
                    horizontalAlignment = if (mineAll) Alignment.End else Alignment.Start, verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Box(Modifier.clip(RoundedCornerShape(18.dp)).background(p.panel2).padding(12.dp).widthIn(max = 300.dp)) {
                        Text(if (d.size > 1) "Удалить ${plural(d.size, "сообщение", "сообщения", "сообщений")}?" else d[0].preview, color = p.text, maxLines = 4, overflow = TextOverflow.Ellipsis)
                    }
                    Column(Modifier.width(290.dp).clip(RoundedCornerShape(28.dp)).background(p.panel).clickable(remember { MutableInteractionSource() }, null) {}) {
                        if (forAll) {
                            Text(if (chat?.isPrivate == true) "Удалить у меня и у ${chat.displayName}" else "Удалить у всех", color = p.danger, fontSize = 18.sp,
                                modifier = Modifier.fillMaxWidth().bouncy { go(true) }.padding(horizontal = 22.dp, vertical = 15.dp))
                            Box(Modifier.fillMaxWidth().height(1.dp).background(p.line))
                        }
                        Text(if (saved) "Удалить" else "Удалить у меня", color = p.danger, fontSize = 18.sp,
                            modifier = Modifier.fillMaxWidth().bouncy { go(saved) }.padding(horizontal = 22.dp, vertical = 15.dp))
                    }
                }
            }
        }
    }
}

fun copy(ctx: Context, t: String) {
    if (t.isEmpty()) return
    ctx.getSystemService(ClipboardManager::class.java).setPrimaryClip(ClipData.newPlainText("Lumo", t))
    AppModel.say("Скопировано")
}

@OptIn(ExperimentalFoundationApi::class)
@Composable
private fun ChatHeader(chatId: String, chat: ChatItem?, onSearch: () -> Unit = {}, preview: Boolean = false, onPreviewClose: () -> Unit = {}, onPreviewExpand: () -> Unit = {}) {
    val p = P
    val saved = chat?.isPrivate == true && chat.peerId == AppModel.myId
    var streakOpen by remember { mutableStateOf(false) }
    if (streakOpen) StreakSheet(chatId) { streakOpen = false }
    LaunchedEffect(chatId) { if (chat?.isPrivate == true) Streaks.load(force = false) }
    // шапка «жидкое стекло», как на iPhone: круглая «назад», капсула с аватаркой и именем, капсула звонков
    Row(Modifier.fillMaxWidth().padding(horizontal = 10.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(52.dp) .glassChip(CircleShape).bouncy { if (preview) onPreviewClose() else AppModel.pop() }, contentAlignment = Alignment.Center) {
            Icon(Icons.AutoMirrored.Filled.ArrowBack, null, tint = p.text, modifier = Modifier.size(24.dp))
        }
        Spacer(Modifier.width(8.dp))
        Box(Modifier.weight(1f).height(56.dp).glassChip(RoundedCornerShape(28.dp)).combinedClickable(onClick = {
            if (preview) onPreviewExpand() else if (chat != null && !saved && !chat.isSystemLumo) AppModel.push(if (chat.isPrivate && chat.peerId != null) Screen.Person(chat.peerId) else Screen.Info(chatId))
        },onLongClick = onSearch), contentAlignment = Alignment.CenterStart) {
            Box(Modifier.padding(start = 6.dp)) {
                if (chat?.isSystemLumo == true) LumoSystemAvatar(44.dp)
                else if (saved) Box(Modifier.size(44.dp).clip(CircleShape).background(p.accent), contentAlignment = Alignment.Center) { Icon(Icons.Filled.Bookmark, null, tint = Color.White) }
                else Avatar(chat?.displayName ?: "", chat?.displayAvatar, chat?.displayColor ?: 0, 44.dp, online = chat?.isPrivate == true && AppModel.isOnline(chat.peerId), storyUid = if (chat?.isPrivate == true) chat.peerId else null)
            }
            Column(Modifier.fillMaxWidth().padding(start = 54.dp, end = 12.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(if (saved) "Избранное" else chat?.displayName ?: "Чат", color = p.text, fontWeight = FontWeight.Bold, fontSize = 17.sp, maxLines = 1, overflow = TextOverflow.Ellipsis, modifier = Modifier.weight(1f, fill = false))
                    if (chat?.isSystemLumo == true) Icon(Icons.Filled.Verified, "Официальный Lumo", tint = p.a1, modifier = Modifier.size(17.dp))
                    if (chat?.isPrivate == true) { PeerBadges(chat); if (!saved && !chat.peerBot) StreakHeaderButton(chatId) { streakOpen = true } }
                }
                val t = AppModel.typingText(chatId)
                val dnd = Dnd.peer(chat?.takeIf { it.isPrivate }?.peerId)
                val status = when {
                    chat?.isSystemLumo == true -> "Системное уведомление"
                    t != null -> t
                    chat == null || saved -> ""
                    dnd != null -> Dnd.peerLine(dnd)
                    chat.isPrivate -> if (chat.peerBot) "бот" else AppModel.lastSeenText(chat.peerId, chat.peerLastSeen)
                    chat.isChannel -> plural(chat.membersCount, "подписчик", "подписчика", "подписчиков")
                    else -> plural(chat.membersCount, "участник", "участника", "участников")
                }
                androidx.compose.animation.AnimatedContent(status, transitionSpec = { (fadeIn(tween(220)) + androidx.compose.animation.slideInVertically { it / 2 }) togetherWith (fadeOut(tween(160)) + androidx.compose.animation.slideOutVertically { -it / 2 }) }, label = "st") { st ->
                    if (st.isNotEmpty()) Row(verticalAlignment = Alignment.CenterVertically) {
                        if (t != null) { TypingDots(p.a2); Spacer(Modifier.width(4.dp)) }
                        else if (dnd != null) { Icon(dndIcon(dnd.text), null, tint = Color(0xFF8E7BFF), modifier = Modifier.size(13.dp)); Spacer(Modifier.width(4.dp)) }
                        Text(st, color = if (t != null || st == "в сети") p.a2 else if (dnd != null && t == null) Color(0xFF8E7BFF) else p.muted, fontSize = 13.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    }
                }
            }
        }
        val callP = chat?.isPrivate == true && !saved && !peerBadges(chat).first
        val callG = chat?.type == "group"
        if (callP || callG) {
            Spacer(Modifier.width(8.dp))
            Row(Modifier.height(52.dp).glassChip(RoundedCornerShape(26.dp)).padding(horizontal = 4.dp), verticalAlignment = Alignment.CenterVertically) {
                if (callP) {
                    val call = rememberCallStarter()
                    RoundIcon(Icons.Filled.Call, size = 46.dp) { call(chat!!, false) }
                    RoundIcon(Icons.Filled.Videocam, size = 46.dp) { call(chat!!, true) }
                } else {
                    val gstart = rememberGroupCallStarter(chat!!.id, chat.displayName)
                    RoundIcon(Icons.Filled.Call, size = 46.dp) { gstart(false) }
                    RoundIcon(Icons.Filled.Videocam, size = 46.dp) { gstart(true) }
                }
            }
        }
    }
}

/** «Стеклянная» плашка: полупрозрачная, со светлым бликом сверху, тонкой кромкой и мягкой тенью */
@Composable
fun Modifier.glassChip(shape: androidx.compose.ui.graphics.Shape): Modifier {
    val p = P
    val dark = p.bg.luminance() < 0.5f
    return this
        .shadow(10.dp, shape, ambientColor = Color.Black.copy(alpha = 0.18f), spotColor = Color.Black.copy(alpha = 0.18f))
        .clip(shape)
        .background(p.panel.copy(alpha = if (dark) 0.72f else 0.78f))
        .background(Brush.verticalGradient(listOf(Color.White.copy(alpha = if (dark) 0.10f else 0.45f), Color.Transparent, Color.White.copy(alpha = if (dark) 0.04f else 0.15f))))
        .border(1.dp, Brush.verticalGradient(listOf(Color.White.copy(alpha = if (dark) 0.28f else 0.9f), Color.White.copy(alpha = if (dark) 0.06f else 0.35f))), shape)
}

@Composable
fun ChatMenu(c: ChatItem) {
    val p = P
    val scope = rememberCoroutineScope()
    var open by remember { mutableStateOf(false) }
    var menuPage by remember { mutableStateOf("main") }
    var confirmClear by remember { mutableStateOf(false) }
    var confirmLeave by remember { mutableStateOf(false) }
    var report by remember { mutableStateOf(false) }
    var bubDlg by remember { mutableStateOf(false) }
    if (bubDlg) BubbleColorDialog(c.id) { bubDlg = false }
    var wallDlg by remember { mutableStateOf(false) }
    if (wallDlg) ChatWallDialog(c.id, c.peerName, c.isPrivate) { wallDlg = false }
    Box {
        RoundIcon(Icons.Filled.MoreVert) { menuPage="main"; open = true }
        LumoMenu(open, { open = false; menuPage="main" }) {
            @Composable fun item(icon: androidx.compose.ui.graphics.vector.ImageVector, t: String, danger: Boolean = false, f: () -> Unit) =
                LumoMenuItem(text = { Text(t, color = if (danger) p.danger else p.text) }, leadingIcon = { Icon(icon, null, tint = if (danger) p.danger else p.text) }, onClick = { open = false; f() })
            if(menuPage == "main") {
            item(Icons.Filled.Search, if (c.isChannel) "Поиск по каналу" else "Поиск по переписке") { AppModel.inlineSearchFor = c.id; AppModel.open(c.id) }
            item(if (c.muted) Icons.Filled.Notifications else Icons.Filled.NotificationsOff, if (c.muted) "Включить уведомления" else "Без звука") { scope.launch { AppModel.setMuted(c.id, !c.muted) } }
            if(AppModel.isPremium && !c.isSystemLumo) LumoMenuItem(text={Text("Оформление")},leadingIcon={Icon(Icons.Filled.Palette,null)},onClick={menuPage="style"})
            LumoMenuItem(text={Text("Управление чатом")},leadingIcon={Icon(Icons.Filled.Shield,null)},onClick={menuPage="manage"})
            } else {
            LumoMenuItem(text={Text("Назад")},onClick={menuPage="main"})
            if(menuPage=="style") {
                if(AppModel.isPremium) item(Icons.Filled.Palette,"Цвет сообщений") { bubDlg=true }
                if(AppModel.isPremium && !c.isChannel) item(Icons.Filled.Wallpaper,"Обои чата") { wallDlg=true }
            } else {
            item(Icons.Filled.PushPin, if (c.pinned) "Открепить чат" else "Закрепить чат") { scope.launch { AppModel.setPinned(c.id, !c.pinned) } }
            if (AppModel.isPremium && !c.isChannel && !c.peerBot && c.peerId?.let { AppModel.isBotUser(it) } != true && (c.isPrivate || c.isAdmin)) {
                val on = ru.volshebnymir.lumo.core.Prot.on(c.id)
                item(Icons.Filled.Shield, if (on) "Разрешить пересылку и скриншоты" else "Запретить пересылку и скриншоты ★") {
                    if (on) scope.launch { ru.volshebnymir.lumo.core.Prot.set(c.id, false) } else AppModel.premium { scope.launch { ru.volshebnymir.lumo.core.Prot.set(c.id, true) } }
                }
            }
            if (!c.isSystemLumo) item(Icons.Filled.CleaningServices, "Очистить историю") { confirmClear = true }
            val peer = c.peerId
            if (c.isPrivate && peer != null && peer != AppModel.myId) {
                val blocked = peer in AppModel.blockedByMe
                if (AppModel.isBotUser(peer)) item(if (blocked) Icons.Filled.PlayArrow else Icons.Filled.Stop, if (blocked) "Перезапустить бота" else "Остановить бота", danger = !blocked) { scope.launch { AppModel.setBotStopped(peer, c.id, !blocked) } }
                else item(Icons.Filled.Block, if (blocked) "Разблокировать" else "Заблокировать", danger = !blocked) { scope.launch { AppModel.setBlocked(peer, !blocked) } }
                item(Icons.Filled.Flag, "Пожаловаться", danger = true) { report = true }
            }
            if (!c.isPrivate && !c.isSystemLumo) item(Icons.Filled.Flag, "Пожаловаться", danger = true) { report = true }
            if (!c.isSystemLumo) item(if (c.isPrivate || c.role == "owner") Icons.Filled.Delete else Icons.AutoMirrored.Filled.ExitToApp, chatDeleteTitle(c), danger = true) { confirmLeave = true }
            }
            }
        }
    }
    if (confirmClear) LumoAlert(onDismissRequest = { confirmClear = false }, title = { Text("Очистить историю?") }, text = { Text("Сообщения исчезнут только у вас") },
        confirmButton = { TextButton({ confirmClear = false; scope.launch { AppModel.clearChat(c.id) } }) { Text("Очистить", color = p.danger) } },
        dismissButton = { TextButton({ confirmClear = false }) { Text("Отмена") } })
    if (confirmLeave) ChatDeleteFlow(c) { confirmLeave = false }
    if (report) ReportDialog(if (c.isPrivate) c.peerId else null, c.id, null) { report = false }
}

fun plural(n: Int, one: String, few: String, many: String): String {
    val a = n % 100; val b = n % 10
    val w = if (a in 11..14) many else if (b == 1) one else if (b in 2..4) few else many
    return "$n $w"
}

/** Три прыгающие точки «печатает…» */
@Composable
fun TypingDots(color: Color) {
    val t = rememberInfiniteTransition(label = "dots")
    Row(horizontalArrangement = Arrangement.spacedBy(2.5.dp), verticalAlignment = Alignment.CenterVertically) {
        for (i in 0..2) {
            val y by t.animateFloat(0f, 1f, infiniteRepeatable(androidx.compose.animation.core.keyframes {
                durationMillis = 900; 0f at (i * 150); 1f at (i * 150 + 200); 0f at (i * 150 + 400)
            }), label = "d$i")
            Box(Modifier.offset(y = (-3 * y).dp).size(4.5.dp).clip(CircleShape).background(color.copy(alpha = 0.5f + 0.5f * y)))
        }
    }
}

@Composable
private fun SelectHeader(n: Int, onClose: () -> Unit, onCopy: () -> Unit, onForward: () -> Unit, onDelete: () -> Unit) {
    val p = P
    Row(Modifier.fillMaxWidth().background(p.panel).padding(horizontal = 4.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
        RoundIcon(Icons.Filled.Close) { onClose() }
        Text("Выбрано: $n", color = p.text, fontWeight = FontWeight.Bold, fontSize = 17.sp, modifier = Modifier.weight(1f).padding(start = 6.dp))
        RoundIcon(Icons.Filled.ContentCopy) { onCopy() }
        RoundIcon(Icons.Filled.Shortcut) { onForward() }
        RoundIcon(Icons.Filled.Delete, tint = p.danger) { onDelete() }
    }
}

/** Платные сообщения: цена для меня и кнопка «отключить для этого пользователя» у получателя */
@Composable
private fun PaidBar(chat: ChatItem?, chatId: String) {
    val p = P
    val peer = chat?.peerId
    if (chat == null || !chat.isPrivate || peer == null || peer == AppModel.myId) return
    val scope = rememberCoroutineScope()
    var price by remember(peer) { mutableStateOf(0) }
    LaunchedEffect(peer, AppModel.contacts.size) {
        val r = runCatching { Api.rpc("lm_paid_info", jsonOf("p_peer" to peer)) }.getOrNull()
        price = (r as? Number)?.toInt() ?: r?.toString()?.toIntOrNull() ?: 0
    }
    val paidIn = AppModel.messages[chatId]?.filter { it.senderId == peer && it.meta.optInt("paid") > 0 }.orEmpty()
    val show = AppModel.isContact(peer).not() && paidIn.isNotEmpty()
    AnimatedVisibility(price > 0 && !show) {
        Row(Modifier.fillMaxWidth().background(p.a1.copy(alpha = 0.12f)).padding(horizontal = 14.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
            LumenIcon(18.dp); Spacer(Modifier.width(8.dp))
            Text("Каждое сообщение этому пользователю стоит $price ${lumenWord(price.toLong())}", color = p.text, fontSize = 13.sp)
        }
    }
    AnimatedVisibility(show) {
        val total = paidIn.sumOf { it.meta.optInt("paid") }
        Column(Modifier.fillMaxWidth().background(p.panel.copy(alpha = 0.96f)).padding(14.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            Text("${AppModel.displayName(peer)} заплатил(а) за сообщения: $total ${lumenWord(total.toLong())}", color = p.text, fontSize = 14.sp, textAlign = TextAlign.Center)
            Spacer(Modifier.height(8.dp))
            Box(Modifier.clip(RoundedCornerShape(16.dp)).background(p.a1.copy(alpha = 0.16f)).bouncy {
                scope.launch {
                    runCatching { Api.rpc("lm_paid_trust", jsonOf("p_user" to peer)); AppModel.loadContacts() }
                        .onSuccess { AppModel.say("Платные сообщения отключены для этого пользователя") }.onFailure { AppModel.say(it.message ?: "Ошибка") }
                }
            }.padding(horizontal = 18.dp, vertical = 10.dp)) {
                Text("Отключить платные сообщения для этого пользователя", color = p.a1, fontWeight = FontWeight.Bold, fontSize = 13.5.sp, textAlign = TextAlign.Center)
            }
            Text("Он будет добавлен в контакты.", color = p.muted, fontSize = 12.sp, modifier = Modifier.padding(top = 4.dp))
        }
    }
}

@Composable
private fun PinnedBar(chat: ChatItem?, chatId: String, onTap: (Int) -> Unit) {
    val p = P
    val scope = rememberCoroutineScope()
    val id = chat?.pinnedMessageId ?: return
    val m = AppModel.findMessage(id, chatId)
    Row(Modifier.fillMaxWidth().background(p.panel.copy(alpha = 0.94f)).bouncy { onTap(id) }.padding(horizontal = 14.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.width(3.dp).height(34.dp).clip(RoundedCornerShape(2.dp)).background(p.accent))
        Spacer(Modifier.width(10.dp))
        Column(Modifier.weight(1f)) {
            Text("Закреплённое сообщение", color = p.a1, fontWeight = FontWeight.Bold, fontSize = 13.sp)
            Text(m?.preview ?: "…", color = p.text, fontSize = 14.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
        }
        if (chat.isPrivate || chat.isAdmin) Icon(Icons.Filled.Close, null, tint = p.muted, modifier = Modifier.size(22.dp).bouncy { scope.launch { AppModel.pin(null, chatId) } })
    }
}

@Composable
private fun DayChip(d: Date) {
    val p = P
    if (Vice.on) { Box(Modifier.fillMaxWidth().padding(vertical = 8.dp), contentAlignment = Alignment.Center) { VicePlaque(Fmt.day(d)) }; return }
    Box(Modifier.fillMaxWidth().padding(vertical = 8.dp), contentAlignment = Alignment.Center) {
        Text(Fmt.day(d), color = Color.White, fontSize = 13.sp, fontWeight = FontWeight.SemiBold,
            modifier = Modifier.clip(RoundedCornerShape(12.dp)).background(Color.Black.copy(alpha = 0.38f)).padding(horizontal = 12.dp, vertical = 4.dp))
    }
}

@OptIn(ExperimentalFoundationApi::class)
@Composable
private fun MessageRow(
    onPost: (Message) -> Unit, m: Message, chat: ChatItem?, first: Boolean, last: Boolean, selecting: Boolean, isSelected: Boolean, flash: Boolean,
    album: List<Message> = emptyList(), onOpen: (Message) -> Unit = {},
    onTap: (Message) -> Unit, onLong: (Message) -> Unit, onReply: (Message) -> Unit, onReplyTap: (Int) -> Unit,
    modifier: Modifier = Modifier,
    allowQuickReaction: Boolean = true,
) {
    val p = P
    val haptic = LocalHapticFeedback.current
    val density = LocalDensity.current
    val scope = rememberCoroutineScope()
    val allowed = Lumens.allowed(chat?.id)
    val quickHeart: (() -> Unit)? = if (allowQuickReaction && !selecting && m.id > 0 && !m.deleted &&
        m.kind != "system" && chat?.isSystemLumo != true && (allowed == null || "❤️" in allowed)) {
        { haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove); scope.launch { AppModel.react(m, "❤️") }; Unit }
    } else null
    var lumenDlg by remember { mutableStateOf(false) }
    if (lumenDlg && chat != null) LumenReactDialog(m, chat.displayName) { lumenDlg = false }
    val mine = m.senderId == AppModel.myId
    val group = chat?.type == "group"
    val canShare = chat?.isChannel==true && allowQuickReaction && !selecting && !m.deleted && m.id>0 && ru.volshebnymir.lumo.core.Prot.map[m.chatId]==false
    val shareButton: @Composable () -> Unit = {
        Icon(Icons.AutoMirrored.Filled.Forward,"Поделиться постом",modifier=Modifier.size(42.dp).padding(3.dp).clip(CircleShape).background(Color.Black.copy(alpha=.32f)).clickable { onPost(m) }.padding(7.dp),tint=Color.White)
    }
    val dx = remember { Animatable(0f) }
    val limit = with(density) { 70.dp.toPx() }
    val bgTarget = when { isSelected -> p.a1.copy(alpha = 0.18f); flash -> p.a2.copy(alpha = 0.18f); else -> Color.Transparent }
    val bg by androidx.compose.animation.animateColorAsState(bgTarget, tween(300), label = "bg")
    // One insertion animation is owned by the lazy-list item, not by the bubble itself.
    val rowGestures = modifier.fillMaxWidth().background(bg)
            // LazyColumn must see the final up to launch its fling. combinedClickable
            // already cancels taps when the vertical scroll consumes movement.
            .combinedClickable(interactionSource = remember { MutableInteractionSource() }, indication = null,
                onClick = { onTap(m) }, onDoubleClick = quickHeart, onLongClick = { haptic.performHapticFeedback(HapticFeedbackType.LongPress); onLong(m) })
            .pointerInput(m.id, selecting) {
                if (selecting) return@pointerInput
                var fired = false
                detectHorizontalDragGestures(
                    onDragStart = { fired = false },
                    onDragEnd = { if (dx.value <= -limit * 0.85f) onReply(m); scope.launch { dx.animateTo(0f, tween(180)) } },
                    onDragCancel = { scope.launch { dx.animateTo(0f) } },
                ) { _, d ->
                    val v = (dx.value + d).coerceIn(-limit * 1.2f, 0f)
                    scope.launch { dx.snapTo(v) }
                    if (!fired && v <= -limit * 0.85f) { fired = true; haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove) }
                }
            }
    if (!m.deleted && (m.kind == "gift" || m.kind == "lumen_transfer" || m.kind == "premium_gift")) {
        Column(rowGestures.offset { androidx.compose.ui.unit.IntOffset(dx.value.toInt(), 0) },
            horizontalAlignment = Alignment.CenterHorizontally) {
            if (m.kind == "gift") GiftMessageCard(m, chat) else WalletReceiptCard(m, chat)
            Reactions(m, false)
        }
        return
    }
    if (m.kind == "system" && (m.meta.has("streak") || m.meta.has("streak_lost"))) { StreakSystemPill(m); return }
    if (m.kind == "capsule_open") { CapsuleOpenPill(m) { onReplyTap(it) }; return }
    if (m.kind == "dice" || m.kind == "game") {
        val mineG = m.senderId == AppModel.myId
        Row(modifier.fillMaxWidth().background(if (flash) p.a2.copy(alpha = 0.18f) else Color.Transparent).padding(horizontal = 8.dp, vertical = 3.dp)) {
            if (mineG) Spacer(Modifier.weight(1f))
            Column(Modifier.combinedClickable(interactionSource = remember { MutableInteractionSource() }, indication = null,
                onClick = { if (!allowQuickReaction) onTap(m) }, onDoubleClick = quickHeart, onLongClick = { haptic.performHapticFeedback(HapticFeedbackType.LongPress); onLong(m) }),
                horizontalAlignment = if (mineG) Alignment.End else Alignment.Start) {
                if (chat?.type == "group" && !mineG) Text(AppModel.displayName(m.senderId), color = p.a2, fontWeight = FontWeight.Bold, fontSize = 13.sp, modifier = Modifier.padding(start = 6.dp, bottom = 2.dp))
                if (m.kind == "dice") ThrowBubble(m, mineG) else GameBubble(m, mineG)
                Reactions(m, mineG)
            }
            if (!mineG) Spacer(Modifier.weight(1f))
        }
        return
    }
    if (m.kind == "capsule") {
        val mineC = m.senderId == AppModel.myId
        Row(modifier.fillMaxWidth().background(if (flash) p.a2.copy(alpha = 0.18f) else Color.Transparent).padding(horizontal = 8.dp, vertical = 3.dp)) {
            if (mineC) Spacer(Modifier.weight(1f))
            Column(Modifier.combinedClickable(interactionSource = remember { MutableInteractionSource() }, indication = null,
                onClick = { if (!allowQuickReaction) onTap(m) }, onDoubleClick = quickHeart, onLongClick = { haptic.performHapticFeedback(HapticFeedbackType.LongPress); onLong(m) }),
                horizontalAlignment = if (mineC) Alignment.End else Alignment.Start) {
                if (chat?.type == "group" && !mineC) Text(AppModel.displayName(m.senderId), color = p.a2, fontWeight = FontWeight.Bold, fontSize = 13.sp, modifier = Modifier.padding(start = 6.dp, bottom = 2.dp))
                CapsuleCard(m, mineC, chat?.type == "group")
                Reactions(m, mineC)
            }
            if (!mineC) Spacer(Modifier.weight(1f))
        }
        return
    }
    if (m.kind == "system") {
        Box(Modifier.fillMaxWidth().padding(vertical = 6.dp), contentAlignment = Alignment.Center) {
            // как плашка с датой: тёмная подложка и белый текст — читается на любых обоях
            Row(Modifier.clip(RoundedCornerShape(12.dp)).background(Color.Black.copy(alpha = 0.38f)).padding(horizontal = 12.dp, vertical = 5.dp), verticalAlignment = Alignment.CenterVertically) {
                if (m.meta.has("gcall")) { Icon(Icons.Filled.Call, null, tint = Color.White, modifier = Modifier.size(13.dp)); Spacer(Modifier.width(6.dp)) }
                Text(m.body ?: "", color = Color.White, fontSize = 13.sp, fontWeight = FontWeight.SemiBold, textAlign = TextAlign.Center)
            }
        }
        return
    }
    BoxWithConstraints(Modifier.fillMaxWidth()){
    val reserve=(if(canShare)42 else 0)+(if(group&&!mine)40 else 0)+(if(selecting&&!mine)32 else 0)
    val limitWidth=minOf(560.dp,maxWidth*.80f,maxWidth-reserve.dp).coerceAtLeast(1.dp)
    Row(
        rowGestures
            .padding(top = if (first) 6.dp else 1.5.dp, bottom = 1.5.dp),
        verticalAlignment = Alignment.Bottom,
    ) {
        if (selecting) {
            Box(Modifier.width(0.dp).wrapContentWidth(Alignment.Start, unbounded = true).padding(bottom = 6.dp).size(24.dp).clip(CircleShape).background(if (isSelected) p.accent else SolidColor(p.muted.copy(alpha = 0.3f))), contentAlignment = Alignment.Center) {
                if (isSelected) Icon(Icons.Filled.Check, null, tint = Color.White, modifier = Modifier.size(16.dp))
            }
        }
        if (mine) Spacer(Modifier.weight(1f))
        if (mine && canShare) shareButton()
        if (group && !mine) {
            Box(Modifier.size(34.dp)) {
                if (last) { val pr = m.senderId?.let { AppModel.profiles[it] }; Avatar(AppModel.displayName(m.senderId), pr?.avatarUrl, pr?.color ?: 0, 34.dp,modifier=Modifier.clickable{m.senderId?.let{AppModel.push(Screen.Person(it))}}) }
            }
            Spacer(Modifier.width(6.dp))
        }
        Box(Modifier.offset { IntOffset(dx.value.roundToInt() + (if (selecting && !mine) 32.dp.roundToPx() else 0), 0) }.widthIn(max=limitWidth)) {
            Column(horizontalAlignment = if (mine) Alignment.End else Alignment.Start) {
                if (m.meta.bool("urgent")) UrgentTag()
                Bubble(m, chat, mine, group && !mine && first, last, onReplyTap, album, onOpen, onLumen={lumenDlg=true})
                if (chat?.isChannel != true && chat?.isSystemLumo != true) {
                    if (bareReactionBubble(m, album)) Reactions(m, mine)
                    TipPill(m, mine)
                }
            }
        }
        if (!mine && canShare) shareButton()
        if (dx.value < -8f) {
            Icon(Icons.AutoMirrored.Filled.Reply, null, tint = p.a1, modifier = Modifier.align(Alignment.CenterVertically).alpha((-dx.value / limit).coerceIn(0f, 1f)).size(26.dp))
        }
        if (!mine) Spacer(Modifier.weight(1f))
    }
    }
}

private fun bareReactionBubble(m: Message, album: List<Message>): Boolean =
    (!m.deleted && (m.kind == "video_note" || m.kind == "sticker")) ||
        (m.kind == "text" && !m.deleted && m.replyTo == null && m.forwardedFrom.isNullOrEmpty() &&
            m.meta.optJSONObject("story") == null && album.size <= 1 && NotoEmoji.isOnly(m.body))

@Composable
private fun Bubble(m: Message, chat: ChatItem?, mine: Boolean, showName: Boolean, tail: Boolean, onReplyTap: (Int) -> Unit, album: List<Message> = emptyList(), onOpen: (Message) -> Unit = {}, onLumen: () -> Unit = {}) {
    val p = P
    // сообщение из одних эмодзи — без пузыря, крупные анимированные эмодзи
    val bigEmo = m.kind == "text" && !m.deleted && m.replyTo == null && m.forwardedFrom.isNullOrEmpty() && m.meta.optJSONObject("story")==null && album.size <= 1 && NotoEmoji.isOnly(m.body)
    val bare = bareReactionBubble(m, album)
    val r = 18.dp; val small = 5.dp
    val shape = if (mine) RoundedCornerShape(r, r, if (tail) small else r, r) else RoundedCornerShape(r, r, r, if (tail) small else r)
    val fg = if (mine) Color.White else p.text
    val sub = if (mine) Color.White.copy(alpha = 0.75f) else p.muted
    val mod = if (bare) Modifier else Modifier.clip(shape).background(if (mine) (Extra.bubBrush(m.chatId) ?: (if (Vice.on) Vice.outBrush else p.out)) else SolidColor(p.bubble))
        .padding(if (m.kind == "image" || m.kind == "video") 4.dp else 10.dp, if (m.kind == "image" || m.kind == "video") 4.dp else 7.dp)
    Column(mod.animateContentSize(animationSpec = androidx.compose.animation.core.spring(dampingRatio = 0.88f, stiffness = 420f))) {
        val pad = if (m.kind == "image" || m.kind == "video") Modifier.padding(horizontal = 6.dp, vertical = 2.dp) else Modifier
        if (showName) Text(AppModel.displayName(m.senderId), color = p.nameColor(m.senderId?.let { AppModel.profiles[it]?.color } ?: 0),
            fontWeight = FontWeight.Bold, fontSize = 14.sp, modifier = pad.clickable{m.senderId?.let{AppModel.push(Screen.Person(it))}})
        if (!m.forwardedFrom.isNullOrEmpty()) {
            val uid=m.meta.optString("forward_author_id").takeIf { it.isNotBlank() }
            val pr=uid?.let { AppModel.profiles[it] }
            LaunchedEffect(uid) { if(uid!=null && pr==null) AppModel.loadProfiles(listOf(uid)) }
            Row(pad.then(if(uid!=null) Modifier.clickable { AppModel.push(Screen.Person(uid)) } else Modifier),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(4.dp)){
                Text("Переслано от",color=if(mine)Color.White.copy(alpha=.85f) else p.a1,fontSize=12.sp,maxLines=1,overflow=TextOverflow.Ellipsis)
                Avatar(pr?.name?:m.forwardedFrom.orEmpty(),pr?.avatarUrl,pr?.color?:0,20.dp)
                Text(pr?.name?:m.forwardedFrom.orEmpty(),color=if(mine)Color.White else p.a1,fontSize=13.sp,fontWeight=FontWeight.SemiBold,maxLines=1,overflow=TextOverflow.Ellipsis)
            }
        }
        if(!m.deleted) m.meta.optJSONObject("story")?.let { st ->
            val sid=st.optInt("id")
            if(sid>0) StoryReplyQuote(sid,st.optString("kind"),st.optString("mode")=="share",mine)
        }
        m.replyTo?.let { rid ->
            val q = AppModel.findMessage(rid, m.chatId)
            Row(pad.padding(vertical = 3.dp).clip(RoundedCornerShape(8.dp)).background(if (mine) Color.White.copy(alpha = 0.16f) else p.a1.copy(alpha = 0.1f))
                .bouncy { onReplyTap(rid) }.padding(end = 8.dp).height(IntrinsicSize.Min)) {
                Box(Modifier.width(3.dp).fillMaxHeight().background(if (mine) Color.White else p.a1))
                Column(Modifier.padding(start = 7.dp, top = 3.dp, bottom = 3.dp)) {
                    Text(q?.let { AppModel.displayName(it.senderId) } ?: "Сообщение", color = if (mine) Color.White else p.a1, fontWeight = FontWeight.Bold, fontSize = 13.sp, maxLines = 1)
                    Text(q?.preview ?: "…", color = fg.copy(alpha = 0.85f), fontSize = 13.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
                }
            }
        }
        if (m.deleted) {
            Text("Сообщение удалено", color = sub, fontStyle = FontStyle.Italic, fontSize = Look.fontSize.sp)
        } else if (album.size > 1) {
            AlbumGrid(album, onOpen)
        } else if (m.parts.isNotEmpty()) {
            // большой файл/видео частями: значок, имя, размер и прогресс скачивания
            val prog = AppModel.bigProgress[m.id]
            val ctxB = androidx.compose.ui.platform.LocalContext.current
            val ready = remember(m.id, prog) { AppModel.bigLocal(ctxB, m).exists() }
            Row(verticalAlignment = Alignment.CenterVertically) {
                Box(Modifier.size(44.dp).clip(CircleShape).background(if (mine) Color.White.copy(alpha = 0.22f) else p.a1), contentAlignment = Alignment.Center) {
                    if (prog != null) {
                        androidx.compose.material3.CircularProgressIndicator(progress = { prog.coerceAtLeast(0.04f) }, modifier = Modifier.size(38.dp), color = Color.White, strokeWidth = 3.dp, trackColor = Color.White.copy(alpha = 0.25f))
                        Text("${(prog * 100).toInt()}", color = Color.White, fontSize = 11.sp, fontWeight = FontWeight.Bold)
                    } else Icon(if (!ready) Icons.Filled.Download else if (m.kind == "video") Icons.Filled.PlayArrow else Icons.Filled.Description, null, tint = Color.White)
                }
                Spacer(Modifier.width(10.dp))
                Column(Modifier.widthIn(max = 200.dp)) {
                    Text(m.fileName, color = fg, fontWeight = FontWeight.SemiBold, maxLines = 2, overflow = TextOverflow.Ellipsis)
                    Text((if (m.kind == "video") "Видео · " else "") + (m.fileSize?.let { s -> if (prog != null) Fmt.size((s * prog).toLong()) + " из " + Fmt.size(s) else Fmt.size(s) } ?: "Файл"), color = sub, fontSize = 12.5.sp)
                }
            }
        } else when (m.kind) {
            "image" -> {
                val ratio = ((m.width ?: 1.0) / (m.height ?: 1.0)).toFloat().coerceIn(0.5f, 2f)
                Box(contentAlignment = Alignment.Center) {
                    AutoPhoto(m.localPath ?: m.mediaUrl, m.fileSize, Modifier.width(260.dp).aspectRatio(ratio).clip(RoundedCornerShape(14.dp)))
                    UploadOverlay(m.id)
                }
            }
            "video" -> Box(Modifier.width(260.dp).aspectRatio(((m.width ?: 16.0) / (m.height ?: 9.0)).toFloat().coerceIn(0.56f, 1.8f)).clip(RoundedCornerShape(14.dp)).background(Color.Black), contentAlignment = Alignment.Center) {
                AsyncImage(m.localPath ?: m.mediaUrl, null, Modifier.fillMaxSize(), contentScale = ContentScale.Crop)
                if (AppModel.upProgress.containsKey(m.id)) UploadOverlay(m.id)
                else Box(Modifier.size(50.dp).clip(CircleShape).background(Color.Black.copy(alpha = 0.5f)), contentAlignment = Alignment.Center) {
                    Icon(Icons.Filled.PlayArrow, null, tint = Color.White, modifier = Modifier.size(32.dp))
                }
            }
            "text" -> if (bigEmo) NotoEmojiRow(m.body ?: "")
            "voice" -> VoiceBubble(m, mine)
            "video_note" -> VideoNoteBubble(m, mine)
            "sticker" -> if (m.meta.has("anim")) AnimatedEmoji(m.body ?: "", 96.dp) else if (!m.mediaUrl.isNullOrEmpty()) AsyncImage(m.mediaUrl, null, Modifier.size(150.dp)) else StickerBody(m.body, 96.dp)
            "file" -> if (Music.isAudio(m.fileName)) AudioBubble(m, mine, fg, sub) else Row(verticalAlignment = Alignment.CenterVertically) {
                val upF = AppModel.upProgress[m.id]
                Box(Modifier.size(44.dp).clip(CircleShape).background(if (mine) Color.White.copy(alpha = 0.22f) else p.a1), contentAlignment = Alignment.Center) {
                    if (upF != null) {
                        val a by androidx.compose.animation.core.animateFloatAsState(upF, androidx.compose.animation.core.tween(250), label = "fu")
                        androidx.compose.material3.CircularProgressIndicator(progress = { a.coerceAtLeast(0.03f) }, color = Color.White, strokeWidth = 3.dp, trackColor = Color.White.copy(alpha = 0.25f), modifier = Modifier.size(38.dp))
                        Text("${(upF * 100).toInt()}", color = Color.White, fontSize = 11.sp, fontWeight = FontWeight.Bold)
                    } else Icon(Icons.Filled.Description, null, tint = Color.White)
                }
                Spacer(Modifier.width(10.dp))
                var onPhone by remember(m.mediaUrl) { mutableStateOf(m.mediaUrl?.let { ru.volshebnymir.lumo.core.FileStore.local(it, ru.volshebnymir.lumo.core.DataKind.File) } != null) }
                LaunchedEffect(m.mediaUrl) {
                    val u = m.mediaUrl ?: return@LaunchedEffect
                    if (!onPhone && ru.volshebnymir.lumo.core.AutoDownload.allow(ru.volshebnymir.lumo.core.DataKind.File, m.fileSize)) onPhone = ru.volshebnymir.lumo.core.FileStore.fetch(u, ru.volshebnymir.lumo.core.DataKind.File) != null
                }
                Column(Modifier.widthIn(max = 200.dp)) {
                    Text(m.fileName, color = fg, fontWeight = FontWeight.SemiBold, maxLines = 2, overflow = TextOverflow.Ellipsis)
                    val upF2 = AppModel.upProgress[m.id]; val upB = AppModel.upBytes[m.id]
                    if (upF2 != null && upB != null) Text("${(upF2 * 100).toInt()}% · ${Fmt.size((upB * upF2).toLong())} из ${Fmt.size(upB)}", color = sub, fontSize = 12.5.sp)
                    else Text((m.fileSize?.let { Fmt.size(it) } ?: "Файл") + if (onPhone) " · на телефоне" else "", color = sub, fontSize = 12.5.sp)
                }
            }
            "call" -> CallRecordContent(m, chat, mine, fg, sub)
        }
        if (!m.deleted && !m.body.isNullOrEmpty() && m.kind != "sticker" && m.kind != "system" && m.kind != "call" && !bigEmo) {
            val botPeer = chat?.isPrivate == true && peerBadges(chat).first
            val botAuthor = m.senderId?.let { AppModel.profiles[it] }?.isBot == true
            val cmdChat = if (botPeer || botAuthor) m.chatId else null
            val special = if (m.kind == "text") SpecialMsg.parse(m.body) else null
            if (m.kind == "text" && m.body == ru.volshebnymir.lumo.core.E2E.LOCKED) LockedMessage(m.chatId, fg, mine)
            else if (special != null) SpecialCard(special, fg, mine,m.chatId)
            else if (m.kind == "text") {
                val ref=m.meta.optJSONObject("story")
                val body=if(ref!=null && ref.optInt("id")>0 && ref.optString("mode")!="share")
                    m.body.replaceFirst(Regex("^↩[︎️]? Ответ на историю:"),"").trimStart()
                    else m.body
                if(body.isNotBlank()) RichText(body,fg,mine,cmdChat=cmdChat)
            } else RichText(m.body, fg, mine, Modifier.padding(horizontal = 6.dp, vertical = 3.dp), cmdChat)
        }
        val hasChannelFooter = chat?.isChannel == true && m.id > 0 && !m.deleted
        if (hasChannelFooter) {
            Row(Modifier.fillMaxWidth().padding(top = 4.dp), verticalAlignment = Alignment.Bottom,
                horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Reactions(m, mine, channel = true, onLumen = onLumen, insideBubble = !bare, modifier = Modifier.weight(1f))
                Box(Modifier.heightIn(min = 28.dp), contentAlignment = Alignment.CenterEnd) {
                    BubbleMeta(m, chat, mine, sub)
                }
            }
        } else if (!bare && !m.deleted && chat?.isSystemLumo != true) Reactions(m, mine, insideBubble = true)
        BotButtons(m, mine)
        val grp = if (chat?.isChannel == true) Lumens.linked(chat.id) else null
        LaunchedEffect(m.id) { if (m.id > 0 && !m.deleted && chat?.isSystemLumo != true) Lumens.request(m.id, grp != null) }
        // Calls own their footer; other message kinds keep the existing timestamp row.
        if (!hasChannelFooter && (m.kind != "call" || m.deleted)) {
            BubbleMeta(m, chat, mine, sub,
                modifier = Modifier.align(Alignment.End).then(if (bare) Modifier.padding(top = 3.dp).clip(RoundedCornerShape(10.dp)).background(Color.Black.copy(alpha = 0.35f)).padding(horizontal = 7.dp, vertical = 1.dp) else pad),
                bare = bare)
        }
        // комментарии внизу поста, как в Telegram: линия, аватарки последних комментаторов, «N комментариев», стрелка
        if (grp != null && m.id > 0 && !m.deleted && m.kind != "system" && !bare) {
            val n = Lumens.comments[m.id] ?: 0
            val hs = (Lumens.heads[m.id] ?: emptyList()).take(3)
            val tint = if (mine) Color.White else p.a2
            val ring = if (mine) p.a1 else p.bubble
            Box(Modifier.padding(top = 6.dp).fillMaxWidth().widthIn(min = 220.dp).height(0.7.dp).background(if (mine) Color.White.copy(alpha = 0.3f) else p.line))
            Row(Modifier.fillMaxWidth().widthIn(min = 220.dp).bouncy { AppModel.push(Screen.Comments(m.chatId, m.id)) }.padding(top = 8.dp, bottom = 2.dp),
                verticalAlignment = Alignment.CenterVertically) {
                if (n > 0 && hs.isNotEmpty()) {
                    Box(Modifier.width((30 + 20 * (hs.size - 1)).dp).height(30.dp)) {
                        hs.forEachIndexed { i, uid ->
                            val pr = AppModel.profiles[uid]
                            Avatar(AppModel.displayName(uid), pr?.avatarUrl, pr?.color ?: 0, 30.dp,
                                modifier = Modifier.offset(x = (20 * i).dp).zIndex((3 - i).toFloat()).border(2.dp, ring, CircleShape))
                        }
                    }
                } else Icon(Icons.Filled.ChatBubbleOutline, null, tint = tint, modifier = Modifier.size(21.dp))
                Spacer(Modifier.width(10.dp))
                Text(if (n == 0) "Оставить комментарий" else "$n ${lumenCommentWord(n)}", color = tint, fontSize = 16.sp, modifier = Modifier.weight(1f))
                Icon(Icons.Filled.ChevronRight, null, tint = tint, modifier = Modifier.size(22.dp))
            }
        }
    }
}

@Composable
private fun BubbleMeta(m: Message, chat: ChatItem?, mine: Boolean, sub: Color, modifier: Modifier = Modifier, bare: Boolean = false) {
    val read = mine && chat != null && chat.othersReadAt != null && !chat.othersReadAt.before(m.createdAt)
    Row(modifier,
        verticalAlignment = Alignment.CenterVertically) {
        if (m.editedAt != null && !m.deleted && m.kind != "call") Text("изм. ", color = if (bare) Color.White else sub, fontSize = 11.sp)
        if (chat?.isChannel == true) AppModel.msgViews[m.id]?.takeIf { it > 0 }?.let { v ->
            Icon(Icons.Filled.Visibility, null, tint = if (bare) Color.White else sub, modifier = Modifier.size(13.dp))
            Text(" " + viewsText(v) + "  ", color = if (bare) Color.White else sub, fontSize = 11.sp)
        }
        Text(Fmt.clock(m.createdAt), color = if (bare) Color.White else sub, fontSize = 11.sp)
        if (mine && chat?.isChannel != true) {
            Spacer(Modifier.width(3.dp))
            androidx.compose.animation.AnimatedContent(if(m.pending) 0 else if(read) 2 else 1,transitionSpec={ (fadeIn(tween(180))+scaleIn(initialScale=0.7f)) togetherWith fadeOut(tween(130)) },label="receipt") { state -> Icon(when(state) { 0 -> Icons.Filled.Schedule; 2 -> Icons.Filled.DoneAll; else -> Icons.Filled.Done },null,tint=if(bare) Color.White else sub,modifier=Modifier.size(14.dp)) }
        }
    }
}

@Composable
private fun CallRecordContent(m: Message, chat: ChatItem?, mine: Boolean, fg: Color, sub: Color) {
    val p = P
    val st = m.metaStatus
    val ended = st == "ended"
    val status = when {
        ended -> if (mine) "Исходящий" else "Входящий"
        st == "rejected" -> "Отклонённый"
        mine -> "Отменённый"
        else -> "Пропущенный"
    }
    val title = status + if (m.isVideoCall) " видеозвонок" else " звонок"
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(9.dp)) {
        Box(Modifier.size(38.dp).clip(CircleShape).background(if (ended) p.a1 else p.danger.copy(alpha = 0.85f)), contentAlignment = Alignment.Center) {
            Icon(if (m.isVideoCall) Icons.Filled.Videocam else Icons.Filled.Call, null, tint = Color.White, modifier = Modifier.size(21.dp))
        }
        // Measure the actual title and footer, not a full-width spacer or an overlay.
        // Each child is measured only once, including on narrow screens.
        Layout(content = {
            Text(title, color = fg, fontWeight = FontWeight.SemiBold, fontSize = 15.sp)
            if (ended) Text(Fmt.duration(m.duration), color = sub, fontSize = 12.5.sp, maxLines = 1)
            else Spacer(Modifier.size(0.dp))
            BubbleMeta(m, chat, mine, sub)
        }) { children, constraints ->
            val loose = constraints.copy(minWidth = 0, minHeight = 0)
            val titlePlace = children[0].measure(loose)
            val metaPlace = children[2].measure(loose)
            val gap = if (ended) 8.dp.roundToPx() else 0
            val durPlace = children[1].measure(loose.copy(maxWidth = (loose.maxWidth - metaPlace.width - gap).coerceAtLeast(0)))
            val w = maxOf(titlePlace.width, durPlace.width + gap + metaPlace.width).coerceIn(constraints.minWidth, constraints.maxWidth)
            val footerHeight = maxOf(durPlace.height, metaPlace.height)
            val footerTop = titlePlace.height + 2.dp.roundToPx()
            val h = (footerTop + footerHeight).coerceIn(constraints.minHeight, constraints.maxHeight)
            layout(w, h) {
                titlePlace.placeRelative(0, 0)
                durPlace.placeRelative(0, footerTop + (footerHeight - durPlace.height) / 2)
                metaPlace.placeRelative((w - metaPlace.width).coerceAtLeast(0), footerTop + (footerHeight - metaPlace.height) / 2)
            }
        }
    }
}

private val BOT_COMMAND = Regex("""(?<![\w/])/[A-Za-z][A-Za-z0-9_]{0,31}(?:@[A-Za-z0-9_]{3,32})?(?![\w/])""")
private val TOKENS = Regex("""\*\*(.+?)\*\*|__(.+?)__|~~(.+?)~~|`([^`]+)`|(https?://[^\s]+)|(@[A-Za-z0-9_]{3,})|((?<![\w/])/[A-Za-z][A-Za-z0-9_]{0,31}(?:@[A-Za-z0-9_]{3,32})?(?![\w/]))|\|\|([^|\n]+)\|\||\[([^\]\n]+)\]\(((?:https?://|date:|mailto:|tel:)[^)\s]+)\)""")

@Composable
fun RichText(s: String, color: Color, mine: Boolean, modifier: Modifier = Modifier, cmdChat: String? = null) {
    // цитаты: строки, начинающиеся с «> »
    if (s.startsWith("> ") || s.contains("\n> ")) {
        val segs = mutableListOf<Pair<Boolean, String>>()
        for (line in s.split("\n")) {
            val q = line.startsWith("> "); val t = if (q) line.drop(2) else line
            if (segs.isNotEmpty() && segs.last().first == q) segs[segs.size - 1] = q to (segs.last().second + "\n" + t) else segs.add(q to t)
        }
        val bar = if (mine) Color.White else P.a1
        Column(modifier, verticalArrangement = Arrangement.spacedBy(4.dp)) {
            segs.forEach { (q, t) ->
                if (q) Row(Modifier.height(IntrinsicSize.Min).clip(RoundedCornerShape(6.dp)).background(bar.copy(alpha = 0.14f))) {
                    Box(Modifier.width(3.dp).fillMaxHeight().background(bar))
                    RichText(t, color, mine, Modifier.padding(horizontal = 8.dp, vertical = 4.dp), cmdChat)
                } else RichText(t, color, mine, Modifier, cmdChat)
            }
        }
        return
    }
    val p = P
    val link = if (mine) Color.White else p.a2
    var opened by remember(s) { mutableStateOf(false) }
    val commandHandler = FlowBotCommand.current
    val currentCommandHandler by rememberUpdatedState(commandHandler)
    val text: AnnotatedString = remember(s, mine, p.a2, cmdChat, opened, commandHandler != null) {
        buildAnnotatedString {
            fun appendCommands(value: String) {
                if (cmdChat == null) { append(value); return }
                var start = 0
                val style = SpanStyle(color = if (mine) Color.White else Color(0xFF3AA0FF), fontWeight = FontWeight.SemiBold, textDecoration = TextDecoration.Underline)
                for (match in BOT_COMMAND.findAll(value)) {
                    append(value.substring(start, match.range.first))
                    val command = match.value
                    if (commandHandler != null) {
                        withLink(LinkAnnotation.Clickable("cmd:$command", TextLinkStyles(style)) { currentCommandHandler?.invoke(command) }) {
                            withStyle(style) { append(command) }
                        }
                    } else withStyle(style) { append(command) }
                    start = match.range.last + 1
                }
                append(value.substring(start))
            }
            var i = 0
            for (mt in TOKENS.findAll(s)) {
                append(s.substring(i, mt.range.first))
                val g = mt.groupValues
                when {
                    g[1].isNotEmpty() -> withStyle(SpanStyle(fontWeight = FontWeight.Bold)) { appendCommands(g[1]) }
                    g[2].isNotEmpty() -> withStyle(SpanStyle(fontStyle = FontStyle.Italic)) { appendCommands(g[2]) }
                    g[3].isNotEmpty() -> withStyle(SpanStyle(textDecoration = TextDecoration.LineThrough)) { appendCommands(g[3]) }
                    g[4].isNotEmpty() -> withStyle(SpanStyle(fontFamily = FontFamily.Monospace, background = Color.Black.copy(alpha = 0.18f))) { appendCommands(g[4]) }
                    g[5].isNotEmpty() -> withLink(LinkAnnotation.Url(g[5], TextLinkStyles(SpanStyle(color = link, textDecoration = TextDecoration.Underline)))) { append(g[5]) }
                    g[6].isNotEmpty() -> withLink(LinkAnnotation.Clickable("mention",TextLinkStyles(SpanStyle(color=link,fontWeight=FontWeight.SemiBold,textDecoration=TextDecoration.Underline))) { AppModel.scope.launch { AppModel.openByUsername(g[6].removePrefix("@")) } }) { append(g[6]) }
                    g[7].isNotEmpty() -> appendCommands(g[7])
                    g[8].isNotEmpty() -> if (opened) withStyle(SpanStyle(background = Color.Gray.copy(alpha = 0.22f))) { append(g[8]) }
                        else withLink(LinkAnnotation.Clickable("spoiler", TextLinkStyles(SpanStyle(color = color, background = color))) { opened = true }) { append(g[8]) }
                    g[9].isNotEmpty() -> {
                        val u = g[10]
                        if (u.startsWith("date:")) {
                            val ts = u.drop(5).toLongOrNull() ?: 0L
                            withLink(LinkAnnotation.Clickable("date", TextLinkStyles(SpanStyle(textDecoration = TextDecoration.Underline))) {
                                val f = java.text.DateFormat.getDateTimeInstance(java.text.DateFormat.FULL, java.text.DateFormat.SHORT, java.util.Locale("ru"))
                                AppModel.say(f.format(java.util.Date(ts * 1000)))
                            }) { append(g[9]) }
                        } else withLink(LinkAnnotation.Url(u, TextLinkStyles(SpanStyle(color = link, textDecoration = TextDecoration.Underline)))) { append(g[9]) }
                    }
                }
                i = mt.range.last + 1
            }
            append(s.substring(i))
        }
    }
    val query = FlowSearchTerm.current.trim()
    val marked = remember(text,query) {
        if (query.isBlank()) text else AnnotatedString.Builder(text).apply {
            var from = 0
            while (from < text.length) { val i = text.text.indexOf(query,from,ignoreCase=true); if(i<0) break; addStyle(SpanStyle(background=Color(0xFFEACB65),color=Color.Black),i,i+query.length);from=i+query.length }
        }.toAnnotatedString()
    }
    val onlyEmoji = s.length <= 8 && s.none { it.isLetterOrDigit() } && s.isNotBlank() && s.codePoints().anyMatch { it > 0x2000 }
    Text(marked, color = color, fontSize = if (onlyEmoji) 40.sp else Look.fontSize.sp, lineHeight = (Look.fontSize * 1.3f).sp, modifier = modifier)
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun Reactions(m: Message, mine: Boolean, channel:Boolean=false, onLumen:()->Unit={}, insideBubble:Boolean=false, modifier: Modifier = Modifier) {
    val p = P
    val scope = rememberCoroutineScope()
    val rs = AppModel.reactions[m.id].orEmpty()
    if (rs.isEmpty() && !channel) return
    FlowRow(modifier.padding(start = 3.dp, end = 8.dp, top = if (channel) 0.dp else 4.dp, bottom = if (insideBubble && !channel) 2.dp else 0.dp),
        horizontalArrangement = Arrangement.spacedBy(4.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
        if(channel) LumenReactChip(m,onLumen)
        rs.groupBy { it.emoji }.toList().sortedByDescending { it.second.size }.forEach { (e, l) ->
            key(m.id, e) {
                val my = l.any { it.userId == AppModel.myId }
                val cnt = l.size
                val fresh = remember { ReactionFX.take(m.id.toLong(), e) }
                val pop = remember { Animatable(if (fresh) 0.18f else 1f) }
                var burst by remember { mutableIntStateOf(if (fresh) 1 else 0) }
                var initial by remember { mutableStateOf(true) }
                LaunchedEffect(cnt, my) {
                    if (initial) {
                        initial = false
                        if (!fresh) return@LaunchedEffect
                    } else {
                        if (!ReactionFX.take(m.id.toLong(), e)) return@LaunchedEffect
                        burst++
                        pop.snapTo(0.58f)
                    }
                    pop.animateTo(1f, androidx.compose.animation.core.spring(dampingRatio = 0.58f, stiffness = 280f))
                }
                val onAccent = insideBubble && mine
                val fill = when {
                    onAccent && my -> SolidColor(Color.White.copy(alpha = 0.32f))
                    onAccent -> SolidColor(Color.White.copy(alpha = 0.15f))
                    my -> SolidColor(p.a1.copy(alpha = 0.18f))
                    insideBubble -> SolidColor(p.a1.copy(alpha = 0.08f))
                    else -> SolidColor(p.panel)
                }
                val tint = if (onAccent) Color.White else if (my) p.a1 else p.text
                Box(contentAlignment = Alignment.Center) {
                    Row(Modifier.graphicsLayer {
                        val k = pop.value
                        scaleX = k
                        scaleY = (k * 1.12f - 0.12f).coerceAtLeast(0.12f)
                        alpha = (k * 2f).coerceIn(0f,1f)
                        transformOrigin = androidx.compose.ui.graphics.TransformOrigin(0.5f,1f)
                    }.clip(CircleShape).background(fill)
                        .bouncy { scope.launch { AppModel.react(m, e) } }
                        .heightIn(min = 28.dp).padding(horizontal = 8.dp, vertical = 3.dp), verticalAlignment = Alignment.CenterVertically) {
                        Text(e, fontSize = 15.sp)
                        androidx.compose.animation.AnimatedContent(cnt, transitionSpec = {
                            (androidx.compose.animation.slideInVertically { it } + fadeIn()) togetherWith
                                (androidx.compose.animation.slideOutVertically { -it } + fadeOut())
                        }, label = "rc") { n ->
                            Text(" $n", color = tint, fontSize = 13.sp, fontWeight = FontWeight.Bold)
                        }
                    }
                    if (burst > 0 && !channel && !insideBubble) EmojiBurst(e, burst)
                }
            }
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun MessageMenu(
    m: Message, chat: ChatItem?, onClose: () -> Unit, onReact: (String) -> Unit, onReply: () -> Unit, onCopy: () -> Unit, onEdit: () -> Unit,
    onForward: () -> Unit, onPin: () -> Unit, onSelect: () -> Unit, onDelete: () -> Unit, onOpen: () -> Unit, onReport: () -> Unit, onTip: () -> Unit = {}, onReaders: () -> Unit = {},
    onRemind: (() -> Unit)? = null, onNotUrgent: (() -> Unit)? = null,
) {
    val p = P
    BackHandler { onClose() }
    val mine = m.senderId == AppModel.myId
    var shown by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) { shown = true }
    val compact = androidx.compose.ui.platform.LocalConfiguration.current.screenHeightDp < 690
    Box(Modifier.fillMaxSize().background(Color.Black.copy(alpha = 0.36f)).systemBarsPadding().clickable(remember { MutableInteractionSource() }, null) { onClose() }, contentAlignment = Alignment.Center) {
        AnimatedVisibility(shown, enter = scaleIn(tween(145), initialScale = 0.92f) + fadeIn(tween(110)), exit = fadeOut()) {
            Column(Modifier.padding(10.dp).widthIn(max = 370.dp).verticalScroll(rememberScrollState()), horizontalAlignment = Alignment.CenterHorizontally) {
                val allowedRx = Lumens.allowed(chat?.id)
                val rxList = if (allowedRx == null) QUICK else QUICK.filter { it in allowedRx } + allowedRx.filter { it !in QUICK }
                if (m.id > 0 && !m.deleted && rxList.isNotEmpty()) FlowRow(Modifier.fillMaxWidth().clip(RoundedCornerShape(24.dp)).background(p.panel).padding(5.dp), horizontalArrangement = Arrangement.SpaceEvenly) {
                    rxList.forEach { e -> Box(Modifier.size(if (compact) 35.dp else 38.dp).clip(CircleShape).bouncy { onReact(e) }, contentAlignment = Alignment.Center) { AnimatedEmoji(e, 22.dp, tappable = false) } }
                }
                Spacer(Modifier.height(10.dp))
                Box(Modifier.clip(RoundedCornerShape(18.dp)).background(p.panel2).padding(12.dp).widthIn(max = 300.dp)) {
                    Text(m.preview, color = p.text, maxLines = if (compact) 1 else 3, overflow = TextOverflow.Ellipsis)
                }
                Spacer(Modifier.height(10.dp))
                // меню как в Telegram: время сверху, значки слева, «Выбрать» отдельно снизу
                Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(26.dp))
                    .background(Brush.linearGradient(listOf(p.panel.copy(alpha = 0.97f), p.panel2.copy(alpha = 0.97f), p.a2.copy(alpha = 0.10f).compositeOver(p.panel))))
                    .border(0.8.dp, Color.White.copy(alpha = 0.12f), RoundedCornerShape(26.dp)).padding(vertical = 4.dp)) {
                    @Composable fun item(icon: androidx.compose.ui.graphics.vector.ImageVector, t: String, danger: Boolean = false, f: () -> Unit) {
                        Row(Modifier.fillMaxWidth(0.5f).heightIn(min = if (compact) 42.dp else 46.dp).clickable(onClick = f).padding(horizontal = 9.dp, vertical = 5.dp), verticalAlignment = Alignment.CenterVertically) {
                            Icon(icon, null, tint = if (danger) p.danger else p.text, modifier = Modifier.size(23.dp))
                            Spacer(Modifier.width(7.dp))
                            Text(t, color = if (danger) p.danger else p.text, fontSize = 14.sp)
                        }
                    }
                    val read = mine && chat != null && chat.othersReadAt != null && !chat.othersReadAt.before(m.createdAt)
                    Row(Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 12.dp), verticalAlignment = Alignment.CenterVertically) {
                        Icon(if (mine && chat?.isChannel != true) (if (read) Icons.Filled.DoneAll else Icons.Filled.Done) else Icons.Filled.Schedule, null,
                            tint = if (read) p.a2 else p.muted, modifier = Modifier.size(20.dp))
                        Spacer(Modifier.width(20.dp))
                        Text((if (m.editedAt != null) "изм. · " else "") + whenText(m.createdAt), color = p.muted, fontSize = 15.sp)
                    }
                    Box(Modifier.fillMaxWidth().padding(horizontal = 16.dp).height(1.dp).background(p.line))
                    FlowRow(Modifier.fillMaxWidth(), maxItemsInEachRow = 2) {
                    val ok = m.id > 0 && !m.deleted
                    if (ok && chat?.canPost != false) item(Icons.AutoMirrored.Filled.Reply, "Ответить", f = onReply)
                    val prot = chat?.isSystemLumo == true || ru.volshebnymir.lumo.core.Prot.on(chat?.id)
                    if (!m.body.isNullOrEmpty() && ok && !prot) item(Icons.Filled.ContentCopy, "Копировать", f = onCopy)
                    if (mine && m.kind in listOf("text", "image", "video", "file") && ok) item(Icons.Filled.EditNote, "Изменить", f = onEdit)
                    if (ok && (chat?.isPrivate == true || chat?.isAdmin == true))
                        item(Icons.Filled.PushPin, if (chat.pinnedMessageId == m.id) "Открепить" else "Закрепить", f = onPin)
                    if (ok && !prot) item(Icons.AutoMirrored.Filled.Forward, "Переслать", f = onForward)
                    if (!m.mediaUrl.isNullOrEmpty() && ok && !prot) item(Icons.Filled.Download, "Скачать", f = onOpen)
                    if (mine && ok && chat != null && !chat.isPrivate && !chat.isChannel) item(Icons.Filled.Visibility, "Кто прочитал и отреагировал", f = onReaders)
                    if (!mine && ok && m.senderId != null && onRemind != null) item(Icons.Filled.NotificationsActive, "Ответить позже", f = onRemind)
                    if (!mine && ok && m.meta.bool("urgent") && onNotUrgent != null) item(Icons.Filled.Bolt, "Это было не срочно", f = onNotUrgent)
                    if (!mine && ok && m.senderId != null) item(Icons.Filled.Star, "Отправить люмены", f = onTip)
                    if (!mine && ok) item(Icons.Filled.Flag, "Пожаловаться", f = onReport)
                    if (ok) item(Icons.Filled.DeleteOutline, "Удалить", danger = true, f = onDelete)
                    if (m.id > 0) {
                        item(Icons.Filled.CheckCircleOutline, "Выбрать", f = onSelect)
                    }
                    }
                }
            }
        }
    }
}

/** «сегодня в 23:32» */
fun whenText(d: java.util.Date): String {
    val now = java.util.Date()
    val hm = java.text.SimpleDateFormat("HH:mm", java.util.Locale("ru")).format(d)
    if (Fmt.isSameDay(d, now)) return "сегодня в $hm"
    if (Fmt.isSameDay(d, java.util.Date(now.time - 86_400_000))) return "вчера в $hm"
    return java.text.SimpleDateFormat("d MMM в HH:mm", java.util.Locale("ru")).format(d)
}

@OptIn(androidx.compose.material3.ExperimentalMaterial3Api::class)
@Composable
private fun SharePostSheet(channel: ChatItem, posts: List<Message>, close: () -> Unit, send: (List<String>,String) -> Unit) {
    val p = P
    val context = LocalContext.current
    val post=posts.last()
    val link = "https://lumomess.ru/#" + (channel.username.takeIf{channel.isPublic}?.takeIf { it.isNotBlank() }?.let { "@$it" } ?: "c=${channel.id}") + "/${post.id}"
    var q by remember { mutableStateOf("") }
    var caption by remember { mutableStateOf("") }
    var story by remember { mutableStateOf<PostDraft?>(null) }
    val chosen = remember { mutableStateListOf<String>() }
    val scope=rememberCoroutineScope()
    var preparing by remember { mutableStateOf(false) }
    val makeStory: () -> Unit = {
        if(!preparing){
            preparing=true
            scope.launch {
                try { story=kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.IO) { postCard(context,channel,posts,p) } }
                catch(e:Exception) { if(e is kotlinx.coroutines.CancellationException)throw e;AppModel.say("Не удалось загрузить пост") }
                finally { preparing=false }
            }
        }
    }
    val targets = remember(AppModel.chats.toList()) {
        AppModel.chats.filter { it.canPost }.sortedByDescending { c ->
            if(c.isPrivate && c.peerId == AppModel.myId) 101 else AppModel.messages[c.id].orEmpty().takeLast(100).count { it.senderId == AppModel.myId && !it.deleted }
        }
    }.filter { q.isBlank() || it.displayName.contains(q,true) }
    story?.let { uri ->
        androidx.compose.ui.window.Dialog(onDismissRequest={story=null}, properties=androidx.compose.ui.window.DialogProperties(usePlatformDefaultWidth=false)) {
            StoryEdit(uri.uri,false,close,{story=null},post=uri)
        }
        return
    }
    val state=androidx.compose.material3.rememberModalBottomSheetState(skipPartiallyExpanded=true)
    val scroll=androidx.compose.foundation.lazy.grid.rememberLazyGridState()
    var expanded by remember { mutableStateOf(false) }
    LaunchedEffect(scroll) { androidx.compose.runtime.snapshotFlow { scroll.firstVisibleItemIndex>0 || scroll.firstVisibleItemScrollOffset>10 }.collect { if(it) expanded=true } }
    val fraction by androidx.compose.animation.core.animateFloatAsState(if(expanded || q.isNotEmpty()) .92f else .68f,label="share")
    androidx.compose.material3.ModalBottomSheet(onDismissRequest=close,sheetState=state,containerColor=p.panel,shape=RoundedCornerShape(topStart=32.dp,topEnd=32.dp)) {
        Column(Modifier.fillMaxWidth().fillMaxHeight(fraction).imePadding().padding(horizontal=12.dp),verticalArrangement=Arrangement.spacedBy(10.dp)) {
            Row(verticalAlignment=Alignment.CenterVertically) {
                RoundIcon(Icons.Filled.Close) { close() }
                Text(if(chosen.isEmpty()) "Поделиться" else "Выбрано · ${chosen.size}",Modifier.weight(1f),fontWeight=FontWeight.Bold,color=p.text,textAlign=TextAlign.Center,fontSize=18.sp)
                RoundIcon(Icons.Filled.Share) {
                    val intent=android.content.Intent(android.content.Intent.ACTION_SEND).apply { type="text/plain";putExtra(android.content.Intent.EXTRA_TITLE,"Люмо · ${channel.displayName}");putExtra(android.content.Intent.EXTRA_TEXT,"${channel.displayName} · Люмо\n$link") }
                    context.startActivity(android.content.Intent.createChooser(intent,"Поделиться"))
                }
            }
            SearchBox(q,{q=it},Modifier.fillMaxWidth())
            androidx.compose.foundation.lazy.grid.LazyVerticalGrid(androidx.compose.foundation.lazy.grid.GridCells.Adaptive(62.dp),Modifier.weight(1f),state=scroll,verticalArrangement=Arrangement.spacedBy(12.dp)) {
                if(q.isBlank() && channel.isPublic) item {
                    Column(Modifier.clickable(onClick=makeStory),horizontalAlignment=Alignment.CenterHorizontally) {
                        if(preparing) androidx.compose.material3.CircularProgressIndicator(color=p.a1) else RoundIcon(Icons.Filled.Repeat, tint=Color.White,bg=p.a1,onClick=makeStory)
                        Text("Репост в истории",color=p.text,fontSize=11.sp,textAlign=TextAlign.Center)
                    }
                }
                items(targets.size,key={targets[it].id}) { i ->
                    val c=targets[i]
                    val selected=c.id in chosen
                    Column(Modifier.clip(RoundedCornerShape(15.dp)).clickable {
                        if(selected) chosen.remove(c.id) else { chosen.add(c.id);q="" }
                    },horizontalAlignment=Alignment.CenterHorizontally) {
                        Box {
                            Avatar(c.displayName,c.displayAvatar,c.displayColor,52.dp)
                            if(selected) Icon(Icons.Filled.CheckCircle,"Выбрано",Modifier.align(Alignment.BottomEnd).size(20.dp).background(Color.White,CircleShape),tint=p.a1)
                        }
                        Text(if(c.isPrivate&&c.peerId==AppModel.myId) "Избранное" else c.displayName,Modifier.padding(top=4.dp),fontSize=12.sp,lineHeight=14.sp,maxLines=2,color=if(selected)p.a1 else p.text,textAlign=TextAlign.Center)
                    }
                }
            }
            if(chosen.isNotEmpty()) Box(Modifier.fillMaxWidth().clip(CircleShape).background(p.bg).padding(13.dp)) {
                if(caption.isEmpty()) Text("Подпись…",color=p.muted)
                BasicTextField(caption,{caption=it},modifier=Modifier.fillMaxWidth(),textStyle=TextStyle(color=p.text,fontSize=16.sp),maxLines=3,cursorBrush=SolidColor(p.a1))
            }
            Box(Modifier.fillMaxWidth().height(50.dp).clip(CircleShape).background(p.accent).bouncy {
                if(chosen.isEmpty()){
                    context.getSystemService(android.content.ClipboardManager::class.java)?.setPrimaryClip(android.content.ClipData.newPlainText("Lumo",link))
                    close();AppModel.say("Ссылка скопирована")
                } else send(chosen.toList(),caption.trim())
            },contentAlignment=Alignment.Center) {
                Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(8.dp)){
                    Icon(if(chosen.isEmpty())Icons.Filled.Link else Icons.Filled.Send,null,tint=Color.White)
                    Text(if(chosen.isEmpty())"Скопировать ссылку" else "Отправить · ${chosen.size}",color=Color.White,fontWeight=FontWeight.Bold)
                }
            }
            Spacer(Modifier.height(4.dp))
        }
    }
}

internal data class PostDraft(val uri:android.net.Uri,val chat:String,val mid:Int,val height:Float)
private suspend fun postCard(context:android.content.Context,channel:ChatItem,posts:List<Message>,p:Palette):PostDraft {
    val post=posts.last()
    val media=posts.filter{it.kind in listOf("video","image","video_note")}.take(4)
    val tp=android.text.TextPaint(1).apply { textSize=30f;color=p.text.toArgb() }
    val body=posts.mapNotNull{it.body}.filter{it.isNotBlank()}.joinToString("\n").take(3000)
    val layout=android.text.StaticLayout.Builder.obtain(body,0,body.length,tp,512).setMaxLines(if(media.isEmpty())21 else 9).setEllipsize(android.text.TextUtils.TruncateAt.END).build()
    val h=132+(if(body.isEmpty())0 else layout.height)+(if(media.isEmpty())0 else 524)
    val bitmap=android.graphics.Bitmap.createBitmap(720,1280,android.graphics.Bitmap.Config.ARGB_8888)
    val canvas=android.graphics.Canvas(bitmap)
    val pen=android.graphics.Paint(3)
    canvas.translate(104f,(1280-h)/2f)
    pen.color=p.panel2.toArgb()
    canvas.drawRoundRect(-22f,0f,534f,h.toFloat(),38f,38f,pen)
    suspend fun load(u:String):android.graphics.Bitmap? {
        val req=coil.request.ImageRequest.Builder(context).data(u).allowHardware(false).size(800).build()
        return (context.imageLoader.execute(req).drawable as? android.graphics.drawable.BitmapDrawable)?.bitmap
    }
    fun draw(im:android.graphics.Bitmap,x:Float,y:Float,d:Float,r:Float){
        val rect=android.graphics.RectF(x,y,x+d,y+d)
        canvas.save();canvas.clipPath(android.graphics.Path().apply{addRoundRect(rect,r,r,android.graphics.Path.Direction.CW)})
        val side=minOf(im.width,im.height);val dx=(im.width-side)/2;val dy=(im.height-side)/2
        canvas.drawBitmap(im,android.graphics.Rect(dx,dy,dx+side,dy+side),rect,pen);canvas.restore()
    }
    pen.color=p.a1.toArgb();pen.textSize=28f;pen.isFakeBoldText=true
    canvas.drawCircle(27f,41f,27f,pen)
    channel.displayAvatar?.let{load(it)}?.let{draw(it,0f,14f,54f,27f)}
    val title=channel.displayName
    canvas.drawText(title.take(pen.breakText(title,true,444f,null)),68f,51f,pen)
    media.forEachIndexed{i,m->
        val url=m.mediaUrl ?: error("media")
        val im=if(m.kind=="image")load(url) else {
            val reader=android.media.MediaMetadataRetriever()
            try { reader.setDataSource(url,emptyMap<String,String>());reader.getFrameAtTime(100000) }finally{reader.release()}
        } ?: error("thumbnail")
        val d=if(media.size==1)512f else 254f
        val x=(i%2)*258f;val y=80f+(i/2)*258f
        draw(im,x,y,d,if(m.kind=="video_note")d/2 else 18f)
        if(m.kind!="image"){pen.color=0x88000000.toInt();canvas.drawCircle(x+d/2,y+d/2,36f,pen);pen.color=-1;canvas.drawText("▶",x+d/2-10,y+d/2+10,pen)}
    }
    if(body.isNotBlank()){canvas.save();canvas.translate(0f,if(media.isEmpty())80f else 604f);layout.draw(canvas);canvas.restore()}
    pen.color=p.muted.toArgb();pen.textSize=22f;pen.isFakeBoldText=false;pen.textAlign=android.graphics.Paint.Align.RIGHT
    canvas.drawText(Fmt.clock(post.createdAt),512f,h-18f,pen)
    val file=java.io.File.createTempFile("post-",".png",context.cacheDir)
    file.outputStream().use {bitmap.compress(android.graphics.Bitmap.CompressFormat.PNG,100,it)};bitmap.recycle()
    return PostDraft(android.net.Uri.fromFile(file),channel.id,post.id,h/1280f)
}

@Composable
internal fun ForwardPicker(linkOnly: Boolean = false, onClose: () -> Unit, onPick: (List<String>, Boolean) -> Unit) {
    val p = P
    BackHandler { onClose() }
    var q by remember { mutableStateOf("") }
    val picked = remember { mutableStateListOf<String>() }
    var hide by remember { mutableStateOf(false) }
    Box(Modifier.fillMaxSize().background(Color.Black.copy(alpha = 0.5f)).imePadding().clickable(remember { MutableInteractionSource() }, null) { onClose() }, contentAlignment = Alignment.BottomCenter) {
        val short = androidx.compose.foundation.layout.WindowInsets.ime.getBottom(androidx.compose.ui.platform.LocalDensity.current) > 0
        Column(Modifier.fillMaxWidth().fillMaxHeight(if(short) 1f else .86f).clip(RoundedCornerShape(topStart = 24.dp, topEnd = 24.dp)).background(p.bg)
            .clickable(remember { MutableInteractionSource() }, null) {}.navigationBarsPadding()) {
            Text(if (picked.isEmpty()) "Переслать в…" else "Выбрано: ${picked.size}", color = p.text, fontWeight = FontWeight.Black, fontSize = 20.sp, modifier = Modifier.padding(18.dp))
            if (picked.isNotEmpty()) {
                val chips = rememberScrollState()
                LaunchedEffect(picked.size, chips.maxValue) { chips.animateScrollTo(chips.maxValue) }
                Row(Modifier.fillMaxWidth().padding(horizontal=14.dp).horizontalScroll(chips),horizontalArrangement=Arrangement.spacedBy(6.dp)) {
                    picked.forEach { id ->
                        AppModel.chat(id)?.let { c ->
                            Row(Modifier.clip(CircleShape).background(p.a1.copy(alpha=.14f)).clickable { picked.remove(id) }.padding(6.dp),verticalAlignment=Alignment.CenterVertically) {
                                Avatar(c.displayName,c.displayAvatar,c.displayColor,28.dp)
                                Text(c.displayName,Modifier.padding(horizontal=6.dp).widthIn(max=120.dp),color=p.text,maxLines=1,fontSize=13.sp)
                                Icon(Icons.Filled.Close,"Убрать получателя",tint=p.a1,modifier=Modifier.size(16.dp))
                            }
                        }
                    }
                }
            }
            SearchBox(q, { q = it }, Modifier.padding(horizontal = 14.dp).fillMaxWidth())
            LazyColumn(Modifier.weight(1f)) {
                items(AppModel.chats.filter { it.canPost && (q.isBlank() || it.displayName.contains(q, true)) }, key = { it.id }) { c ->
                    val saved = c.isPrivate && c.peerId == AppModel.myId
                    val on = c.id in picked
                    Row(Modifier.fillMaxWidth().clickable { if (on) picked.remove(c.id) else { picked.add(c.id); q = "" } }.padding(horizontal = 16.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                        Avatar(c.displayName, c.displayAvatar, c.displayColor, 44.dp)
                        Spacer(Modifier.width(12.dp))
                        Text(if (saved) "Избранное" else c.displayName, color = p.text, fontWeight = FontWeight.SemiBold, fontSize = 16.sp, modifier = Modifier.weight(1f))
                        Icon(if (on) Icons.Filled.CheckCircle else Icons.Filled.RadioButtonUnchecked, null, tint = if (on) p.a1 else p.muted.copy(alpha = 0.5f), modifier = Modifier.size(24.dp))
                    }
                }
            }
            androidx.compose.animation.AnimatedVisibility(picked.isNotEmpty()) {
                Column(Modifier.fillMaxWidth().padding(14.dp)) {
                    if (!linkOnly) Row(Modifier.fillMaxWidth().clickable { hide = !hide }.padding(vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                        Text("Скрыть автора", color = p.text, fontSize = 15.sp, modifier = Modifier.weight(1f))
                        androidx.compose.material3.Switch(hide, { hide = it })
                    }
                    Box(Modifier.fillMaxWidth().height(50.dp).clip(RoundedCornerShape(16.dp)).background(p.accent).bouncy { onPick(picked.toList(), hide) }, contentAlignment = Alignment.Center) {
                        Text(if(linkOnly) "Отправить ссылку" else if (picked.size == 1) "Переслать" else "Переслать (${picked.size})", color = Color.White, fontWeight = FontWeight.SemiBold, fontSize = 17.sp)
                    }
                }
            }
        }
    }
}

@Composable
@OptIn(ExperimentalFoundationApi::class)
private fun Composer(
    chatId: String, text: String, onText: (String) -> Unit, reply: Message?, editing: Message?, onCancel: () -> Unit, onSend: () -> Unit,
    onSendMenu: (Int) -> Unit = {}, onFx: (String) -> Unit = {},
    takeReply: () -> Int?, takeCaption: () -> String?, onVideoNote: (Boolean) -> NoteSession?,
    onCapsule: (() -> Unit)? = null,
    onGames: (() -> Unit)? = null,
) {
    val p = P
    val ctx = LocalContext.current
    val scope = rememberCoroutineScope()
    val density = LocalDensity.current
    var attach by remember { mutableStateOf(false) }
    val inputFocus = remember { androidx.compose.ui.focus.FocusRequester() }
    val kb = androidx.compose.ui.platform.LocalSoftwareKeyboardController.current
    LaunchedEffect(ComposerFocus.tick) { if (ComposerFocus.tick > 0) { runCatching { inputFocus.requestFocus() }; kb?.show() } }
    var sendLumensTo by remember { mutableStateOf<String?>(null) }
    val chat = AppModel.chat(chatId)
    var recording by remember { mutableStateOf(false) }
    var locked by remember { mutableStateOf(false) }
    var dragY by remember { mutableFloatStateOf(0f) }
    var dragX by remember { mutableFloatStateOf(0f) }
    var recSec by remember { mutableIntStateOf(0) }
    val recordPrefs=ctx.getSharedPreferences("lm_record_modes",android.content.Context.MODE_PRIVATE)
    val recordKey=AppModel.myId.orEmpty()+":"+chatId
    var videoMode by remember(recordKey) { mutableStateOf(recordPrefs.getBoolean(recordKey,false)) }
    var stickers by remember { mutableStateOf(false) }
    var level by remember { mutableFloatStateOf(0f) }
    val recorder = remember { VoiceRecorder(ctx) }
    val limit = with(density) { 120.dp.toPx() }

    val pickMedia = rememberLauncherForActivityResult(ActivityResultContracts.PickMultipleVisualMedia(10)) { uris ->
        if (uris.isEmpty()) return@rememberLauncherForActivityResult
        val caption = takeCaption(); val r = takeReply()
        scope.launch { AppModel.sendAlbum(chatId, buildAlbumParts(ctx, uris, chatId), caption, r) }
    }
    val pickFile = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) { u ->
        if (u == null) return@rememberLauncherForActivityResult
        scope.launch {
            val size = withContext(Dispatchers.IO) { MediaUtil.size(ctx, u) }
            if (size > AppModel.uploadLimit()) { AppModel.say("Можно отправить файл до " + AppModel.limitText()); return@launch }
            val name = MediaUtil.name(ctx, u)
            val type = ctx.contentResolver.getType(u) ?: "application/octet-stream"
            val ext = name.substringAfterLast('.', "").lowercase().ifEmpty { "bin" }
            if (size > AppModel.bigChunk) { AppModel.sendBigFile(ctx, chatId, if (type.startsWith("video")) "video" else "file", u, name, ext, size, takeReply()); return@launch }
            val data = withContext(Dispatchers.IO) { MediaUtil.read(ctx, u) } ?: run { AppModel.say("Не удалось открыть файл"); return@launch }
            AppModel.sendMedia(chatId, "file", data, ext, type, jsonOf("name" to name, "size" to data.size))
        }
    }
    // камера: снимок фото
    val photoFile = remember { java.io.File(ctx.cacheDir, "cam.jpg") }
    val photoUri = remember { androidx.core.content.FileProvider.getUriForFile(ctx, ctx.packageName + ".files", photoFile) }
    val takePhoto = rememberLauncherForActivityResult(ActivityResultContracts.TakePicture()) { ok ->
        if (!ok) return@rememberLauncherForActivityResult
        scope.launch {
            val j = withContext(Dispatchers.IO) { runCatching { photoFile.readBytes() }.getOrNull()?.let { MediaUtil.jpeg(MediaUtil.fixRotation(photoFile, it)) } } ?: return@launch
            AppModel.sendMedia(chatId, "image", j.first, "jpg", "image/jpeg", jsonOf("w" to j.second, "h" to j.third), takeCaption(), takeReply())
        }
    }
    val camPerm = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { if (it) takePhoto.launch(photoUri) else AppModel.say("Нужен доступ к камере") }

    fun startRec(): Boolean {
        Voice.stop(); FloatingNote.stop()
        return if (recorder.start()) { recording = true; recSec = 0; true } else { AppModel.say("Не удалось включить микрофон"); false }
    }
    fun finishRec() {
        recording = false; locked = false
        val res = recorder.stop()
        if (res == null || res.second < 0.7) return
        recordPrefs.edit().putBoolean(recordKey,false).apply()
        val data = res.first.readBytes()
        AppModel.sendMedia(chatId, "voice", data, "m4a", "audio/mp4",
            jsonOf("dur" to maxOf(1, Math.round(res.second).toInt()), "wave" to JSONArray(res.third)), replyTo = takeReply(), local = res.first.absolutePath)
    }
    fun cancelRec() { recorder.cancel(); recording = false; locked = false }
    val micPerm = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { ok -> if (!ok) AppModel.say("Нужен доступ к микрофону") else AppModel.say("Удерживайте, чтобы записать") }
    LaunchedEffect(recording) {
        var t = 0
        while (recording) {
            if (t % 15 == 0) AppModel.userTyping(chatId, "voice")   // у собеседника: «записывает голосовое…»
            recorder.sample(); level = (recorder.levels.lastOrNull() ?: 0) / 31f; delay(100); t++; if (t % 10 == 0) recSec = t / 10
        }
        level = 0f
        if (t > 0) AppModel.userTyping(chatId, "stop")
    }
    DisposableEffect(Unit) { onDispose { if (recording) recorder.cancel() } }
    val haptic = LocalHapticFeedback.current

    // Retain the last preview while its exit animation is running; clear the actual
    // reply/edit state immediately so a cancelled reply can never be sent.
    val target = editing ?: reply
    var lastTarget by remember { mutableStateOf(target) }
    var lastWasEditing by remember { mutableStateOf(editing != null) }
    SideEffect {
        if (target != null) { lastTarget = target; lastWasEditing = editing != null }
    }
    Column(Modifier.fillMaxWidth().background(p.panel.copy(alpha = 0.97f)).navigationBarsPadding()) {
        AnimatedVisibility(
            visible = target != null,
            enter = androidx.compose.animation.expandVertically(expandFrom = Alignment.Bottom, animationSpec = tween(240)) + fadeIn(tween(190)),
            exit = androidx.compose.animation.shrinkVertically(shrinkTowards = Alignment.Bottom, animationSpec = tween(220)) + fadeOut(tween(160))
        ) {
            val m = target ?: lastTarget
            val isEditing = if (target != null) editing != null else lastWasEditing
            if (m != null) Row(Modifier.fillMaxWidth().padding(start = 14.dp, end = 6.dp, top = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                Icon(if (isEditing) Icons.Filled.Edit else Icons.AutoMirrored.Filled.Reply, null, tint = p.a1)
                Spacer(Modifier.width(10.dp))
                Box(Modifier.width(3.dp).height(34.dp).background(p.a1))
                Spacer(Modifier.width(8.dp))
                Column(Modifier.weight(1f)) {
                    Text(if (isEditing) "Редактирование" else "Ответ: " + AppModel.displayName(m.senderId), color = p.a1, fontWeight = FontWeight.Bold, fontSize = 13.5.sp)
                    Text(m.preview, color = p.text, fontSize = 14.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
                }
                RoundIcon(Icons.Filled.Close, 38.dp) { if (target != null) onCancel() }
            }
        }
        Row(Modifier.fillMaxWidth().padding(horizontal = 6.dp, vertical = 6.dp), verticalAlignment = Alignment.Bottom) {
            val hasText = text.isNotBlank()
            if (recording) {
                if (locked) RoundIcon(Icons.Filled.Delete, 48.dp, tint = p.danger) { cancelRec() }
                val inf = rememberInfiniteTransition(label = "rec")
                val a by inf.animateFloat(1f, 0.2f, infiniteRepeatable(tween(600), RepeatMode.Reverse), label = "a")
                Column(Modifier.weight(1f).height(58.dp).clip(RoundedCornerShape(22.dp)).background(p.panel2).padding(horizontal = 10.dp,vertical = 4.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Box(Modifier.size(8.dp).alpha(a).clip(CircleShape).background(Color(0xFFFF3B5C)))
                        Spacer(Modifier.width(7.dp))
                        Text(Fmt.duration(recSec.toDouble()),color = p.text,fontWeight = FontWeight.Bold,fontSize = 15.sp,maxLines = 1)
                        Spacer(Modifier.width(8.dp))
                        BoxWithConstraints(Modifier.weight(1f).height(24.dp),contentAlignment = Alignment.CenterEnd) {
                            val count = (maxWidth.value/4.5f).toInt().coerceIn(1,24)
                            Row(horizontalArrangement = Arrangement.spacedBy(2.dp),verticalAlignment = Alignment.CenterVertically) {
                                recorder.levels.takeLast(count).forEach { l ->
                                    Box(Modifier.width(2.5.dp).height((3 + 21*(l/31f).coerceIn(0f,1f)).dp).clip(CircleShape).background(p.a1.copy(alpha = 0.85f)))
                                }
                            }
                        }
                    }
                    Text(if (locked) "Запись без удержания" else if (dragX < -limit*0.75f) "Отпустите для отмены" else "‹ Влево — отмена",color = p.muted,fontSize = 12.sp,maxLines = 1,softWrap = false,overflow = TextOverflow.Ellipsis)
                }
                Spacer(Modifier.width(6.dp))
            } else {
                val miniBot = chat?.takeIf { it.isPrivate }?.peerId
                val miniMenu = miniBot?.let { AppModel.botMenus[it] }
                AnimatedVisibility(miniBot != null && miniMenu != null, enter = fadeIn(tween(180)) + scaleIn(tween(220), initialScale = 0.9f), exit = fadeOut(tween(130))) {
                    Row(Modifier.padding(end = 4.dp).height(48.dp).glassChip(RoundedCornerShape(26.dp))
                        .bouncy { if (miniBot != null) { kb?.hide(); AppModel.miniApp = ru.volshebnymir.lumo.core.MiniAppReq(miniBot) } }
                        .padding(3.dp), verticalAlignment = Alignment.CenterVertically) {
                        Row(Modifier.height(38.dp).clip(RoundedCornerShape(22.dp)).background(Color(0xFF008BEE))
                            .padding(horizontal = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Filled.CropSquare, contentDescription = "Мини-приложение", tint = Color.White, modifier = Modifier.size(19.dp))
                            Spacer(Modifier.width(4.dp))
                            Text("Открыть", color = Color.White, fontWeight = FontWeight.SemiBold, fontSize = 13.sp, maxLines = 1)
                        }
                    }
                }
                Box {
                    RoundIcon(Icons.Filled.AttachFile, 48.dp, tint = p.muted) { attach = true }
                    sendLumensTo?.let { u -> LumenSendDialog(u) { sendLumensTo = null } }
                    if (attach) AttachSheet(
                        chatId=chatId,
                        canLumens = chat?.isPrivate == true && chat.peerId != AppModel.myId && !peerBadges(chat).first,
                        onDismiss = { attach = false },
                        onSend = { uris, cap -> val r = takeReply(); scope.launch { AppModel.sendAlbum(chatId, buildAlbumParts(ctx, uris, chatId), cap, r) } },
                        onSystemPicker = { pickMedia.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageAndVideo)) },
                        onFile = { pickFile.launch(arrayOf("*/*")) },
                        onAudio = { pickFile.launch(arrayOf("audio/*")) },
                        onCamera = {
                            if (ContextCompat.checkSelfPermission(ctx, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) takePhoto.launch(photoUri)
                            else camPerm.launch(Manifest.permission.CAMERA)
                        },
                        onNote = { onVideoNote(true) },
                        onLumens = { sendLumensTo = chat?.peerId },
                        onPost = { kind, body, media, meta -> val r = takeReply(); scope.launch { AppModel.send(chatId, kind, body, media, meta, replyTo = r) } },
                        onCapsule = onCapsule?.takeIf { chat?.canPost != false },
                        onGames = onGames?.takeIf { chat?.canPost != false && chat?.isChannel != true && ru.volshebnymir.lumo.core.RemoteConfig.on("games") },
                    )
                }
                Row(Modifier.weight(1f).clip(RoundedCornerShape(22.dp)).background(p.panel2), verticalAlignment = Alignment.Bottom) {
                    Box(Modifier.weight(1f).padding(start = 16.dp, top = 12.dp, bottom = 12.dp)) {
                        if (text.isEmpty()) Text("Сообщение", color = p.muted, fontSize = 16.sp)
                        BasicTextField(text, onText, maxLines = 6, textStyle = TextStyle(color = p.text, fontSize = 16.sp), cursorBrush = SolidColor(p.a1),
                            modifier = Modifier.fillMaxWidth().focusRequester(inputFocus).onFocusChanged { if (it.isFocused) stickers = false })
                    }
                    RoundIcon(if (stickers) Icons.Filled.Keyboard else Icons.Filled.EmojiEmotions, 44.dp, tint = p.muted) { stickers = !stickers }
                }
                Spacer(Modifier.width(6.dp))
            }
            if (hasText && !recording) {
                var sendMenu by remember { mutableStateOf(false) }
                Box {
                    Box(Modifier.popIn().size(48.dp).clip(CircleShape).background(p.accent)
                        .combinedClickable(onClick = { onSend() }, onLongClick = { if (editing == null) sendMenu = true }), contentAlignment = Alignment.Center) {
                        Icon(if (editing != null) Icons.Filled.Check else Icons.AutoMirrored.Filled.Send, null, tint = Color.White)
                    }
                    if (sendMenu) SendMenuDialog(text.trim(), { sendMenu = false }, { e -> sendMenu = false; onFx(e) }, { w -> sendMenu = false; onSendMenu(w) }, { sendMenu = false; onSend() })
                }
            } else if (recording && locked) {
                Box(Modifier.size(48.dp).clip(CircleShape).background(p.accent).bouncy { finishRec() }, contentAlignment = Alignment.Center) {
                    Icon(Icons.AutoMirrored.Filled.Send, null, tint = Color.White)
                }
            } else {
                // нажатие — переключить голосовое/кружок; удержание — запись (вверх — без удержания, влево — отмена)
                // Keep the record control circular and inside the composer, even after a cancelled gesture.
                val pull by androidx.compose.animation.core.animateFloatAsState(
                    if (recording) (-dragY / limit).coerceIn(0f, 1f) else 0f, tween(85), label = "lock")
                val slide by androidx.compose.animation.core.animateFloatAsState(
                    if (recording) (-dragX / limit).coerceIn(0f, 1f) else 0f, tween(85), label = "cancel")
                Box(Modifier.size(48.dp)
                    .pointerInput(videoMode) {
                        awaitEachGesture {
                            val down = awaitFirstDown()
                            dragX = 0f; dragY = 0f
                            val quick = withTimeoutOrNull(160) { waitForUpOrCancellation() != null }
                            if (quick != null) {
                                if (quick) {
                                    videoMode = !videoMode
                                    recordPrefs.edit().putBoolean(recordKey,videoMode).apply()
                                    AppModel.say(if (videoMode) "Удерживайте, чтобы записать кружок" else "Удерживайте, чтобы записать голосовое")
                                }
                                return@awaitEachGesture
                            }
                            haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                            var session: NoteSession? = null
                            var voice = false
                            if (videoMode) { recordPrefs.edit().putBoolean(recordKey,true).apply(); session = onVideoNote(false) }
                            else if (ContextCompat.checkSelfPermission(ctx, Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) micPerm.launch(Manifest.permission.RECORD_AUDIO)
                            else voice = startRec()
                            var dx = 0f; var dy = 0f
                            var finished = false
                            try {
                            while (true) {
                                val ev = awaitPointerEvent()
                                val ch = ev.changes.firstOrNull { it.id == down.id } ?: break
                                dx = ch.position.x - down.position.x; dy = ch.position.y - down.position.y
                                dragX = dx; dragY = dy
                                session?.pull = (-dy/limit).coerceIn(0f,1f)
                                if (dy < -limit) {
                                    if (voice && !locked) { locked = true; haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove) }
                                    if (session != null && !session.locked) { session.locked = true; haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove) }
                                }
                                if (!ch.pressed) break
                            }
                            finished = true
                            if (session != null) { if (!session.locked) session.command = "cancel" }
                            else if (voice && !locked) { if (dx < -limit) cancelRec() else finishRec() }
                            } finally {
                                dragX = 0f; dragY = 0f
                                if (!finished) {
                                    if (session != null && !session.locked) session.command = "cancel"
                                    else if (voice && !locked) cancelRec()
                                }
                            }
                        }
                    }.graphicsLayer {
                        val pulse = if (recording) level * 0.14f else 0f
                        scaleX = 1f + pulse + slide * 0.13f - pull * 0.06f
                        scaleY = 1f + pulse + pull * 0.22f
                        translationY = -limit * pull * 0.55f
                        translationX = -limit * slide * 0.25f
                    }.clip(CircleShape).background(if (recording) SolidColor(p.danger) else p.accent),
                    contentAlignment = Alignment.Center) {
                    androidx.compose.animation.AnimatedContent(videoMode, label = "mode") { v ->
                        Icon(if (v) Icons.Filled.Videocam else Icons.Filled.Mic, null, tint = Color.White)
                    }
                }
            }
        }
        if (stickers && !recording) StickerPanel(onEmoji = { onText(text + it) }, onSticker = { s ->
            val r = takeReply(); scope.launch { AppModel.send(chatId, "sticker", s, replyTo = r) }
        }, onAnim = { e ->
            AppModel.premium { val r = takeReply(); scope.launch { AppModel.send(chatId, "sticker", e, meta = org.json.JSONObject().put("anim", true), replyTo = r) } }
        })
    }
}

private val EMOJI = "😀😃😄😁😆😅😂🤣😊😇🙂😉😍🥰😘😋😛😜🤪🤗🤔🤨😐😏😒🙄😬😌😔😴😷🤒🤧🥵🥶😎🤓🧐😕😟😮😲😳🥺😢😭😱😖😣😞😓😩😫🥱😤😡😠🤬😈💀💩🤡👻👽🤖😺😹😻🙈🙉🙊💋💌💘💝💖💗💓💞💕❣️💔❤️🧡💛💚💙💜🤎🖤🤍💯💥💫💦💨💬👋🤚🖐✋🖖👌🤌🤏✌️🤞🤟🤘🤙👈👉👆👇☝️👍👎✊👊🤛🤜👏🙌👐🤲🤝🙏💪🎉🎊🎁🔥⭐️🌟✨⚡️☀️🌙🌈❄️🍀🌹🌸🍕🍔🍟🍩🍰🎂☕️🍺🍷⚽️🏀🎮🎧🎵🚀✈️🚗🏠💡📱💻📷⏰✅❌❓❗️"

private fun graphemes(s: String): List<String> {
    val it = java.text.BreakIterator.getCharacterInstance()
    it.setText(s)
    val out = mutableListOf<String>()
    var start = it.first(); var end = it.next()
    while (end != java.text.BreakIterator.DONE) { out.add(s.substring(start, end)); start = end; end = it.next() }
    return out
}

@Composable
private fun StickerPanel(onEmoji: (String) -> Unit, onSticker: (String) -> Unit, onAnim: (String) -> Unit = {}) {
    val p = P
    var tab by remember { mutableIntStateOf(0) }
    val emoji = remember { graphemes(EMOJI) }
    Column(Modifier.fillMaxWidth().height(270.dp)) {
        Row(Modifier.padding(horizontal = 10.dp, vertical = 4.dp), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            Pill("Эмодзи", tab == 0) { tab = 0 }
            Pill("Стикеры", tab == 1) { tab = 1 }
            Pill("Анимации ★", tab == 2) { tab = 2 }
        }
        androidx.compose.foundation.lazy.grid.LazyVerticalGrid(
            androidx.compose.foundation.lazy.grid.GridCells.Adaptive(if (tab == 0) 44.dp else 76.dp), Modifier.fillMaxSize().padding(horizontal = 6.dp),
        ) {
            if (tab == 1) {
                items(STICKER_IDS.size) { i ->
                    val id = STICKER_IDS[i]
                    Box(Modifier.aspectRatio(1f).clip(RoundedCornerShape(10.dp)).bouncy { onSticker(STICKER_ART_PREFIX + id) }, contentAlignment = Alignment.Center) {
                        StickerImage(id, 54.dp)
                    }
                }
                // наборы стикеров с сервера
                ru.volshebnymir.lumo.core.RemoteConfig.packs.forEach { pk ->
                    item(span = { androidx.compose.foundation.lazy.grid.GridItemSpan(maxLineSpan) }) {
                        Text(pk.name, color = p.muted, fontWeight = FontWeight.Bold, fontSize = 13.sp, modifier = Modifier.padding(start = 8.dp, top = 10.dp, bottom = 4.dp))
                    }
                    items(pk.items.size) { i ->
                        val s = pk.items[i]
                        Box(Modifier.aspectRatio(1f).clip(RoundedCornerShape(10.dp)).bouncy { onSticker(ru.volshebnymir.lumo.core.STICKER_IMG_PREFIX + s.url) }, contentAlignment = Alignment.Center) {
                            RemoteSticker(s.url, 58.dp)
                        }
                    }
                }
            } else {
                val list = if (tab == 0) emoji else ANIMATED_EMOJI
                items(list.size) { i ->
                    Box(Modifier.aspectRatio(1f).clip(RoundedCornerShape(10.dp)).bouncy { if (tab == 0) onEmoji(list[i]) else onAnim(list[i]) }, contentAlignment = Alignment.Center) {
                        if (tab == 2) AnimatedEmoji(list[i], 40.dp, tappable = false) else Text(list[i], fontSize = 26.sp)
                    }
                }
            }
        }
    }
}

/** Запись кружка: удержание кнопки или «без удержания» */
class NoteSession(locked: Boolean) {
    var pull by mutableFloatStateOf(if (locked) 1f else 0f)
    var locked by mutableStateOf(locked)
    var command by mutableStateOf<String?>(null)
}


fun viewsText(n: Int): String = if (n >= 1000) String.format(java.util.Locale.US, "%.1fK", n / 1000.0).replace(".0K", "K") else n.toString()


/** Сообщение, которое этот телефон не смог расшифровать: объяснение и кнопка «Запросить ключ заново» */
@Composable
private fun LockedMessage(chatId: String, fg: Color, mine: Boolean) {
    val scope = rememberCoroutineScope()
    var busy by remember { mutableStateOf(false) }
    Column(Modifier.widthIn(max = 260.dp).padding(horizontal = 4.dp, vertical = 2.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.Filled.Lock, null, tint = fg, modifier = Modifier.size(17.dp))
            Spacer(Modifier.width(6.dp))
            Text("Не удалось открыть зашифрованное сообщение", color = fg, fontWeight = FontWeight.SemiBold, fontSize = 15.sp)
        }
        Spacer(Modifier.height(6.dp))
        Text("Похоже, ключ шифрования на этом телефоне устарел. Обновите ключ — обычно сообщение сразу откроется.", color = fg.copy(alpha = 0.8f), fontSize = 13.sp)
        Spacer(Modifier.height(8.dp))
        Row(Modifier.clip(CircleShape).background((if (mine) Color.White else P.a1).copy(alpha = 0.18f)).bouncy {
            if (busy) return@bouncy
            busy = true
            scope.launch {
                ru.volshebnymir.lumo.core.E2E.forceRefresh(chatId, AppModel.chat(chatId)?.peerId)
                AppModel.loadMessages(chatId)
                busy = false
                if ((AppModel.messages[chatId] ?: emptyList()).any { it.body == ru.volshebnymir.lumo.core.E2E.LOCKED })
                    AppModel.say("Не открылось — попросите собеседника отправить сообщение ещё раз")
            }
        }.padding(horizontal = 12.dp, vertical = 7.dp), verticalAlignment = Alignment.CenterVertically) {
            if (busy) androidx.compose.material3.CircularProgressIndicator(Modifier.size(14.dp), color = fg, strokeWidth = 2.dp)
            else Icon(Icons.Filled.Key, null, tint = fg, modifier = Modifier.size(15.dp))
            Spacer(Modifier.width(6.dp))
            Text("Запросить ключ заново", color = fg, fontWeight = FontWeight.SemiBold, fontSize = 14.sp)
        }
    }
}


/** Место в чате, где остановился (держим 2 минуты) */
/** Fresh preview history is already in AppModel; avoid a second request at handoff. */
object PeekChatHandoff {
    private var entry: Triple<String, String, Long>? = null
    private var pending: Pair<String, String>? = null
    private var ready: CompletableDeferred<Unit>? = null
    fun prepare(owner: String, chat: String) {
        ready?.cancel()
        pending = owner to chat
        ready = CompletableDeferred()
        entry = Triple(owner, chat, android.os.SystemClock.elapsedRealtime())
    }
    fun isOpening(owner: String?, chat: String): Boolean = owner != null && pending == (owner to chat)
    fun markReady(owner: String?, chat: String) { if (isOpening(owner, chat)) ready?.complete(Unit) }
    suspend fun awaitReady(owner: String?, chat: String) {
        if (isOpening(owner, chat)) withTimeoutOrNull(2000L) { ready?.await() }
    }
    fun finish(owner: String?, chat: String) {
        if (isOpening(owner, chat)) { pending = null; ready?.cancel(); ready = null; entry = null }
    }
    fun take(owner: String?, chat: String): Boolean {
        val e = entry ?: return false
        if (e.first != owner || e.second != chat) return false
        entry = null
        return android.os.SystemClock.elapsedRealtime() - e.third < 3_000
    }
}

object ChatSpots {
    private val spots = HashMap<String, Triple<Any, Int, Long>>()
    fun save(chat: String, spot: Pair<Any, Int>?) {
        if (spot == null) spots.remove(chat) else spots[chat] = Triple(spot.first, spot.second, System.currentTimeMillis())
    }
    fun take(chat: String): Pair<Any, Int>? {
        val s = spots.remove(chat) ?: return null
        return if (System.currentTimeMillis() - s.third <= 120_000) s.first to s.second else null
    }
}


/** Колечко отправки поверх фото/видео: проценты и мегабайты */
@Composable
fun UploadOverlay(id: Int) {
    val f = AppModel.upProgress[id] ?: return
    val total = AppModel.upBytes[id]
    val a by androidx.compose.animation.core.animateFloatAsState(f, androidx.compose.animation.core.tween(250), label = "up")
    Column(Modifier.clip(RoundedCornerShape(16.dp)).background(Color.Black.copy(alpha = 0.45f)).padding(horizontal = 14.dp, vertical = 10.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        Box(contentAlignment = Alignment.Center) {
            androidx.compose.material3.CircularProgressIndicator(progress = { a.coerceAtLeast(0.03f) }, color = Color.White, strokeWidth = 4.dp, trackColor = Color.White.copy(alpha = 0.28f), modifier = Modifier.size(54.dp))
            Text("${(f * 100).toInt()}%", color = Color.White, fontWeight = FontWeight.Bold, fontSize = 13.sp)
        }
        if (total != null) Text(Fmt.size((total * f).toLong()) + " / " + Fmt.size(total), color = Color.White, fontSize = 11.sp, fontWeight = FontWeight.SemiBold, modifier = Modifier.padding(top = 6.dp))
    }
}


@Composable
internal fun LumoSystemAvatar(size: androidx.compose.ui.unit.Dp) {
    val p = P
    Box(Modifier.size(size).clip(CircleShape).background(p.accent), contentAlignment = Alignment.Center) {
        androidx.compose.foundation.Image(
            painter = androidx.compose.ui.res.painterResource(ru.volshebnymir.lumo.R.drawable.ic_launcher_fg),
            contentDescription = "Lumo", modifier = Modifier.fillMaxSize()
        )
    }
}

@Composable
private fun LumoSystemCodePanel(chatId: String) {
    val p = P
    val scope = rememberCoroutineScope()
    val ctx = androidx.compose.ui.platform.LocalContext.current
    var displayed by remember(chatId) { mutableStateOf<String?>(null) }
    var note by remember(chatId) { mutableStateOf<String?>(null) }
    var busy by remember(chatId) { mutableStateOf(false) }
    var active by remember(chatId) { mutableStateOf(true) }
    var expires by remember(chatId) { mutableStateOf(0L) }
    var job by remember(chatId) { mutableStateOf<kotlinx.coroutines.Job?>(null) }
    DisposableEffect(ctx, chatId) {
        var ac: android.content.Context? = ctx
        while (ac is android.content.ContextWrapper && ac !is android.app.Activity) ac = ac.baseContext
        val owner = ac as? androidx.lifecycle.LifecycleOwner
        val observer = androidx.lifecycle.LifecycleEventObserver { _, e ->
            if (e == androidx.lifecycle.Lifecycle.Event.ON_PAUSE) {
                active = false; job?.cancel(); displayed = null; note = null; busy = false
            } else if (e == androidx.lifecycle.Lifecycle.Event.ON_RESUME) { active = true }
        }
        owner?.lifecycle?.addObserver(observer)
        onDispose { owner?.lifecycle?.removeObserver(observer); job?.cancel() }
    }
    LaunchedEffect(displayed) {
        if (displayed != null) {
            delay(minOf(15000L, (expires - System.currentTimeMillis()).coerceAtLeast(0L)))
            displayed = null
        }
    }
    Column(Modifier.fillMaxWidth().background(p.panel).navigationBarsPadding().padding(12.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        if (displayed != null) {
            Text(displayed.orEmpty(), color = p.text, fontSize = 30.sp, fontWeight = FontWeight.Bold)
            Text("Никому не сообщайте код", color = p.muted, fontSize = 12.sp)
            TextButton(onClick = { displayed = null }) { Text("Скрыть код") }
        } else {
            TextButton(enabled = !busy && active, onClick = {
                busy = true; note = null
                job = scope.launch {
                    try {
                        val j = PhoneStore.call("reveal", org.json.JSONObject(), auth = true)
                        val code = j.str("code")
                        val end = j.date("expires_at")?.time ?: 0L
                        if (active && code != null && end > System.currentTimeMillis()) { expires = end; displayed = code }
                        else if (active) note = "Нет активного кода на этом устройстве."
                    } catch (e: kotlinx.coroutines.CancellationException) { throw e }
                    catch (_: Exception) { if (active) note = "Не удалось получить код. Попробуйте ещё раз." }
                    finally { busy = false }
                }
            }) { Text(if (busy) "Проверка…" else "Показать код входа", color = p.a1) }
        }
        note?.let { Text(it, color = p.muted, fontSize = 12.sp) }
        Text("🔒 Официальный системный чат Lumo", color = p.muted, fontSize = 12.sp)
    }
}


@Composable
private fun StoryReplyQuote(id:Int,kind:String,shared:Boolean,mine:Boolean) {
    val p=P;val scope=rememberCoroutineScope()
    var loading by remember(id){mutableStateOf(false)}
    val story=AppModel.stories.asSequence().flatMap{it.items.asSequence()}.firstOrNull{it.id==id}
    val ink=if(mine)Color.White else p.a1
    Row(Modifier.padding(vertical=3.dp).clip(RoundedCornerShape(10.dp)).background(ink.copy(alpha=.13f)).bouncy {
        if(!loading){loading=true;scope.launch{
            val fresh=AppModel.resolveStory(id)
            loading=false
            if(fresh==null)AppModel.say("История больше недоступна") else Ui.openStory(fresh.userId,fresh.id)
        }}
    }.padding(7.dp),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(8.dp)){
        Box(Modifier.width(3.dp).height(46.dp).clip(RoundedCornerShape(3.dp)).background(ink))
        if(story!=null && story.kind!="video" && !story.noShot) AsyncImage(story.mediaUrl,null,Modifier.size(38.dp,48.dp).clip(RoundedCornerShape(7.dp)),contentScale=ContentScale.Crop)
        else Icon(if(kind=="video")Icons.Filled.PlayCircle else Icons.Filled.Photo,null,tint=ink,modifier=Modifier.size(36.dp))
        Column {
            Text("История",color=ink,fontWeight=FontWeight.Bold,fontSize=13.sp)
            Text(if(story==null)"Открыть историю" else if(kind=="video")"Видео" else "Фото",color=ink.copy(alpha=.8f),fontSize=12.sp)
        }
        if(loading) androidx.compose.material3.CircularProgressIndicator(Modifier.size(16.dp),color=ink,strokeWidth=2.dp)
        else Icon(Icons.Filled.ChevronRight,null,tint=ink,modifier=Modifier.size(15.dp))
    }
}

