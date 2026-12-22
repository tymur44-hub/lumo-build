package ru.volshebnymir.lumo.ui

import androidx.compose.material.icons.filled.Folder

import androidx.compose.material.icons.filled.Add

import androidx.compose.runtime.DisposableEffect

import androidx.compose.foundation.layout.fillMaxHeight

import androidx.compose.ui.focus.onFocusChanged
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Dp
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.ui.graphics.graphicsLayer
import kotlin.math.abs
import android.content.Intent
import androidx.compose.foundation.layout.requiredHeight
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.runtime.SideEffect
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material.icons.filled.KeyboardArrowUp
import androidx.compose.material.icons.filled.KeyboardArrowDown
import androidx.compose.material.icons.filled.MarkChatRead
import androidx.compose.material.icons.filled.Favorite
import androidx.compose.material.icons.automirrored.filled.Reply
import androidx.compose.material.icons.automirrored.filled.ExitToApp
import ru.volshebnymir.lumo.core.Message
import ru.volshebnymir.lumo.core.PhoneStore
import android.provider.Settings
import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInHorizontally
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutHorizontally
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.material.icons.filled.Edit
import androidx.compose.material.icons.filled.AddCircleOutline
import androidx.compose.material.icons.filled.Star
import androidx.compose.material.icons.filled.Verified
import androidx.compose.material.icons.filled.Archive
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.Logout
import androidx.compose.material.icons.filled.Bookmark
import androidx.compose.material.icons.filled.Call
import androidx.compose.material.icons.filled.Campaign
import androidx.compose.material.icons.filled.ChatBubble
import androidx.compose.material.icons.filled.Done
import androidx.compose.material.icons.filled.DoneAll
import androidx.compose.material.icons.filled.EditNote
import androidx.compose.material.icons.filled.Groups
import androidx.compose.material.icons.filled.Info
import androidx.compose.material.icons.filled.Mic
import androidx.compose.material.icons.filled.Notifications
import androidx.compose.material.icons.filled.NotificationsOff
import androidx.compose.material.icons.filled.Palette
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.PersonAdd
import androidx.compose.material.icons.filled.Photo
import androidx.compose.material.icons.filled.PushPin
import androidx.compose.material.icons.filled.Search
import androidx.compose.material.icons.filled.QrCodeScanner
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material.icons.filled.Videocam
import androidx.compose.material.icons.filled.AccountCircle
import androidx.compose.material.icons.filled.Description
import androidx.compose.material.icons.filled.EmojiEmotions
import androidx.compose.material.icons.filled.SlowMotionVideo
import androidx.compose.material3.CircularProgressIndicator


import androidx.compose.material3.Icon
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.derivedStateOf
import androidx.compose.animation.core.animateFloat
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import ru.volshebnymir.lumo.core.AppModel
import ru.volshebnymir.lumo.core.ChatItem
import ru.volshebnymir.lumo.core.Fmt
import ru.volshebnymir.lumo.core.Screen
import ru.volshebnymir.lumo.core.SearchResult
import ru.volshebnymir.lumo.core.Tab

private data class ChatPeekRequest(val chat: ChatItem, val owner: String?, val folder: String, val fromBanner: Boolean)

private object ChatPeekHostState {
    var request by mutableStateOf<ChatPeekRequest?>(null)
}

object ChatPeekHost {
    val showing: Boolean get() = ChatPeekHostState.request != null
    fun show(chat: ChatItem, folder: String = "all", fromBanner: Boolean = false) {
        if (ChatPeekHostState.request == null) ChatPeekHostState.request = ChatPeekRequest(chat, AppModel.myId, folder, fromBanner)
    }
    fun clear() { ChatPeekHostState.request = null }
}

@Composable
private fun GlobalChatPeek() {
    val request = ChatPeekHostState.request
    val owner = AppModel.myId
    val locked = Extra.hasLock && Extra.locked
    val allowed = AppModel.loggedIn && !locked
    LaunchedEffect(owner, allowed, request) {
        if (request != null && (!allowed || request.owner != owner)) ChatPeekHost.clear()
    }
    if (request != null && allowed && request.owner == owner) {
        androidx.compose.runtime.key(request) {
            ChatPreviewMenu(request.chat, request.folder, request.fromBanner) {
                if (ChatPeekHostState.request == request) ChatPeekHost.clear()
            }
        }
    }
}

@Composable
fun Root() {
    val p = P
    Box(Modifier.fillMaxSize().background(p.bg)) {
        val prefs = remember { AppModel.ctx.getSharedPreferences("lumo_prefs", android.content.Context.MODE_PRIVATE) }
        var permsDone by remember { mutableStateOf(prefs.getBoolean("lm_perms_done", false)) }
        if (!permsDone) PermissionsScreen { prefs.edit().putBoolean("lm_perms_done", true).apply(); permsDone = true }
        else if (AppModel.loggedIn) {
            val reserve by androidx.compose.animation.core.animateDpAsState(
                if (CallsUi.minimized && !CallsUi.pip && !ru.volshebnymir.lumo.core.Calls.video &&
                    ru.volshebnymir.lumo.core.Calls.state != ru.volshebnymir.lumo.core.Calls.State.Idle) 58.dp else 0.dp,
                label = "callInset")
            Box(Modifier.fillMaxSize().padding(top = reserve)) { MainScreen() }
        } else {
            var stage by remember { mutableIntStateOf(0) } // 0 приветствие, 1 номер, 2 вход по паролю
            LaunchedEffect(PhoneStore.legacyRequest) { if (PhoneStore.legacyRequest) { PhoneStore.legacyRequest = false; stage = 2 } }
            androidx.compose.animation.AnimatedContent(stage, transitionSpec = {
                (androidx.compose.animation.fadeIn(androidx.compose.animation.core.tween(420)) +
                    androidx.compose.animation.slideInHorizontally(androidx.compose.animation.core.tween(450)) { it / 4 }) togetherWith
                    (androidx.compose.animation.fadeOut(androidx.compose.animation.core.tween(250)) +
                        androidx.compose.animation.slideOutHorizontally(androidx.compose.animation.core.tween(450)) { -it / 6 })
            }, label = "login") { st ->
                when (st) {
                    0 -> WelcomeScreen { stage = 1 }
                    1 -> PhoneAuthScreen(bind = false, required = true) {}
                    else -> LoginScreen { stage = 1 }
                }
            }
            // до 6 ноября 2026 (по Москве) вход по паролю доступен всем, дальше — только после сбоя входа по номеру
            if (stage != 2 && (System.currentTimeMillis() < 1793912400000L || PhoneStore.authFailed || ru.volshebnymir.lumo.core.RemoteConfig.legacyLogin)) Box(Modifier.fillMaxSize().navigationBarsPadding().padding(bottom = 12.dp), contentAlignment = Alignment.BottomCenter) {
                androidx.compose.material3.Text("Войти по юзернейму и паролю", color = p.muted, fontSize = 13.sp, fontWeight = FontWeight.SemiBold, modifier = Modifier.bouncy { stage = 2 })
            }
            if (ru.volshebnymir.lumo.core.Accounts.list.isNotEmpty()) Box(Modifier.fillMaxWidth().statusBarsPadding().padding(10.dp)) {
                androidx.compose.material3.TextButton({ AppModel.switchAccount(ru.volshebnymir.lumo.core.Accounts.list.first().id) }) { androidx.compose.material3.Text("‹ Вернуться в аккаунт", color = p.a1) }
            }
        }
        if (permsDone && AppModel.loggedIn && AppModel.demoId == null) {
            if (PhoneStore.loaded && PhoneStore.status == "required") PhoneAuthScreen(bind = true, required = true) {}
            else if (PhoneUi.bind) PhoneAuthScreen(bind = true) { PhoneUi.bind = false }
            else if (PhoneStore.loaded && !PhoneStore.reminderShown && (PhoneStore.status == "remind" || PhoneStore.status == "skipped")) PhoneReminderDialog()
        }
        if (AppModel.loggedIn) { Ui.Overlays(); GroupCallOverlay(); IncomingGroupCallOverlay(); if (AppModel.demoId == null) FullScreenPrompt(); E2EDialogs(); DndSummaryDialog(); StreakCelebrationOverlay(); GameOverlay(); BannedOverlay() }
        if (AppModel.loggedIn) FlowNotificationHost(Modifier.align(Alignment.TopCenter).statusBarsPadding())
        GlobalChatPeek()
        CallsUi.Overlay()
        if (AppModel.loggedIn) LockOverlay()
        if (ru.volshebnymir.lumo.core.RemoteConfig.needsUpdate) UpdateRequiredScreen()
        if (AppModel.loggedIn && ru.volshebnymir.lumo.core.AndroidUpdater.available) AndroidUpdateBanner(Modifier.align(Alignment.TopCenter).statusBarsPadding())
        AnimatedVisibility(AppModel.toast != null, Modifier.align(Alignment.BottomCenter).padding(bottom = 110.dp, start = 24.dp, end = 24.dp),
            enter = fadeIn() + slideInVertically { it / 2 }, exit = fadeOut()) {
            Box(Modifier.clip(RoundedCornerShape(22.dp)).background(Color(0xEE1D1F3D)).padding(horizontal = 16.dp, vertical = 11.dp)) {
                Text(AppModel.toast ?: "", color = Color.White, fontWeight = FontWeight.SemiBold, textAlign = TextAlign.Center)
            }
        }
    }
}

/** мгновенный переход без анимации — после свайпа «назад» экран уже уехал пальцем */
private var navInstant = false

@Composable
private fun ScreenContent(s: Screen?) {
    when (s) {
        null -> Tabs()
        is Screen.Chat -> ChatScreen(s.id)
        is Screen.Info -> InfoScreen(s.chatId)
        is Screen.Person -> PersonScreen(s.userId)
        Screen.MyProfile -> MyProfileScreen()
        Screen.EditProfile -> EditProfileScreen()
        Screen.Appearance -> AppearanceScreen()
        Screen.About -> AboutScreen()
        Screen.NewChat -> NewChatScreen()
        Screen.CallsHistory -> CallsHistoryScreen()
        Screen.Notifications -> NotificationsScreen()
        Screen.Privacy -> PrivacyScreen()
        Screen.DataStorage -> DataStorageScreen()
        Screen.StorageUsage -> StorageUsageScreen()
        Screen.NetUsage -> NetUsageScreen()
        is Screen.AutoDl -> AutoDlScreen(s.cellular)
        is Screen.DocumentViewer -> DocumentViewerScreen(s.path, s.name)
        Screen.Blocked -> BlockedScreen()
        is Screen.ChatSearch -> ChatSearchScreen(s.chatId)
        is Screen.PrivacyKey -> PrivacyKeyScreen(s.key)
        Screen.EditUsername -> EditUsernameScreen()
        Screen.EditColor -> EditColorScreen()
        Screen.Premium -> PremiumScreen()
        Screen.MsgPrivacy -> MsgPrivacyScreen()
        Screen.Devices -> DevicesScreen()
        Screen.Language -> LanguageScreen()
        Screen.Phone -> PhoneSettingsScreen()
        Screen.Wallet -> WalletScreen()
        Screen.Gifts -> GiftsScreen()
        is Screen.Comments -> CommentsScreen(s.chatId, s.postId)
        is Screen.EditChat -> EditChatScreen(s.chatId)
        Screen.TwoFa -> TwoFaScreen()
        Screen.Reminders -> RemindersScreen()
        Screen.Dnd -> DndScreen()
        Screen.Capsules -> CapsulesScreen()
        Screen.Streaks -> StreakInfoScreen()
    }
}

@Composable
fun MainScreen() {
    // после входа сразу подтягиваем настройки с сервера (временная тема и т.п.)
    LaunchedEffect(Unit) { runCatching { ru.volshebnymir.lumo.core.RemoteConfig.refresh(force = true) } }
    val p = P
    LaunchedEffect(Unit) { AppModel.start() }
    val top = AppModel.stack.lastOrNull()
    val holder = androidx.compose.runtime.saveable.rememberSaveableStateHolder()
    val keyOf = { s: Screen? -> s?.toString() ?: "tabs" }
    val scope = rememberCoroutineScope()
    val drag = remember(top) { Animatable(0f) }
    var dragging by remember(top) { mutableStateOf(false) }
    var lastPop by remember { mutableStateOf(0L) }
    BackHandler(AppModel.stack.isNotEmpty()) { val now=android.os.SystemClock.elapsedRealtime(); if(!dragging && now-lastPop>450) { lastPop=now; navInstant=false; AppModel.pop() } }
    androidx.compose.foundation.layout.BoxWithConstraints(Modifier.fillMaxSize()) {
        val w = constraints.maxWidth.toFloat().coerceAtLeast(1f)
        val prev = if (AppModel.stack.size >= 2) AppModel.stack[AppModel.stack.size - 2] else null
        val profile = (top is Screen.Person || top is Screen.Info) && prev is Screen.Chat
        // под экраном — предыдущий, он «выезжает» из-под пальца, как в Telegram
        if (top != null && (dragging || drag.value > 0f)) {
            val k = drag.value / w
            Box(Modifier.fillMaxSize().graphicsLayer { translationX = if (profile) 0f else -w * 0.28f * (1f - k) }) {
                holder.SaveableStateProvider(keyOf(prev)) { ScreenContent(prev) }
            }
            Box(Modifier.fillMaxSize().background(Color.Black.copy(alpha = 0.28f * (1f - k))))
        }
        Box(
            Modifier.fillMaxSize()
                 .graphicsLayer { translationX = if (profile) 0f else drag.value
                    shadowElevation = if (drag.value > 0f) 24f else 0f
                    if (top is Screen.Person || top is Screen.Info || top == Screen.MyProfile) {
                        val progress = (drag.value / w).coerceIn(0f,1f)
                        scaleX = 1f - 0.58f * progress
                        scaleY = 1f - 0.90f * progress
                        transformOrigin = androidx.compose.ui.graphics.TransformOrigin(0.5f,0.065f)
                        shape = RoundedCornerShape((progress * 52).dp)
                        clip = progress > 0
                    } }
                .pointerInput(top) {
                    if (top == null) return@pointerInput
                    val slop = viewConfiguration.touchSlop
                    awaitEachGesture {
                        val down = awaitFirstDown(requireUnconsumed = false, pass = androidx.compose.ui.input.pointer.PointerEventPass.Initial)
                        val chatBack = top is Screen.Chat
                        if (down.position.x > (if (chatBack) 68.dp else 36.dp).toPx()) return@awaitEachGesture
                        var dx = 0f; var dy = 0f; var claimed = false
                        val vt = androidx.compose.ui.input.pointer.util.VelocityTracker()
                        vt.addPosition(down.uptimeMillis, down.position)
                        while (true) {
                            val ev = awaitPointerEvent(androidx.compose.ui.input.pointer.PointerEventPass.Initial)
                            val c = ev.changes.firstOrNull { it.id == down.id } ?: break
                            if (!c.pressed) break
                            val d = c.position - c.previousPosition
                            vt.addPosition(c.uptimeMillis, c.position)
                            if (!claimed) {
                                if (c.isConsumed) break
                                dx += d.x; dy += d.y
                                if (abs(dy) > slop && abs(dy) > abs(dx)) break
                                if (dx < -slop) break
                                if (dx > slop && dx > abs(dy) * (if (chatBack) 1.25f else 2f)) { claimed = true; dragging = true; c.consume() }
                            } else {
                                c.consume()
                                val nv = (drag.value + d.x).coerceIn(0f, w)
                                scope.launch { drag.snapTo(nv) }
                            }
                        }
                        if (claimed) {
                            val v = vt.calculateVelocity().x
                            scope.launch {
                                if (drag.value > w * 0.35f || v > 900f) {
                                    drag.animateTo(w, spring(dampingRatio = 1f, stiffness = 700f, visibilityThreshold = 1f), initialVelocity = v)
                                    if(AppModel.stack.lastOrNull()==top) { lastPop=android.os.SystemClock.elapsedRealtime();navInstant = true; AppModel.pop() }
                                    drag.snapTo(0f)
                                    dragging = false
                                } else {
                                    drag.animateTo(0f, spring(dampingRatio = 0.85f, stiffness = 600f), initialVelocity = v)
                                    dragging = false
                                }
                            }
                        }
                    }
                }
        ) {
            AnimatedContent(top, transitionSpec = {
                if (navInstant || (targetState is Screen.Chat && PeekChatHandoff.isOpening(AppModel.myId, (targetState as Screen.Chat).id))) { navInstant = false; androidx.compose.animation.EnterTransition.None togetherWith androidx.compose.animation.ExitTransition.None }
                else {
                    val forward = (targetState != null && initialState == null) || AppModel.stack.size > 0 && targetState != null && initialState != null && AppModel.stack.contains(initialState!!)
                    val ease = androidx.compose.animation.core.FastOutSlowInEasing
                    if (targetState is Screen.Person && initialState is Screen.Chat || targetState is Screen.Info && initialState is Screen.Chat) {
                        (androidx.compose.animation.scaleIn(tween(330,easing=ease),initialScale=0.28f,transformOrigin=androidx.compose.ui.graphics.TransformOrigin(0.5f,0.065f)) + fadeIn(tween(200))) togetherWith fadeOut(tween(290))
                    } else if (initialState is Screen.Person && targetState is Screen.Chat || initialState is Screen.Info && targetState is Screen.Chat) {
                        fadeIn(tween(230)) togetherWith (androidx.compose.animation.scaleOut(tween(300,easing=ease),targetScale=0.28f,transformOrigin=androidx.compose.ui.graphics.TransformOrigin(0.5f,0.065f)) + fadeOut(tween(270)))
                    } else if (forward) slideInHorizontally(tween(240, easing = ease)) { it } togetherWith slideOutHorizontally(tween(240, easing = ease)) { -it / 4 } + fadeOut(tween(240))
                    else slideInHorizontally(tween(240, easing = ease)) { -it / 4 } + fadeIn(tween(160)) togetherWith slideOutHorizontally(tween(240, easing = ease)) { it }
                }
            }, label = "nav") { s ->
                holder.SaveableStateProvider(keyOf(s)) { ScreenContent(s) }
            }
        }
        if(FloatingNote.player != null && top !is Screen.Chat && !(top == null && AppModel.tab == Tab.Chats)) {
            FloatingNoteOverlay(Modifier.align(Alignment.TopEnd).statusBarsPadding().padding(top=76.dp,end=12.dp))
        }
    }
}

@Composable
fun Tabs() {
    val p = P
    var searching by remember(AppModel.tab) { mutableStateOf(false) }
    val showDecorHeader = !searching && activeDecor()?.header == true
    val density = LocalDensity.current
    var dockHeightPx by remember { mutableIntStateOf(0) }
    // Keep a full-height viewport like iOS. Only the scroll content's trailing
    // padding reserves the measured dock height; rows can draw behind the dock.
    val dockClearance = if (dockHeightPx > 0) with(density) { dockHeightPx.toDp() } + 8.dp else 120.dp
    Box(Modifier.fillMaxSize().background(p.bg)) {
        Column(Modifier.fillMaxSize().then(if(showDecorHeader) Modifier.statusBarsPadding() else Modifier)) {
            if(showDecorHeader) SeasonalHeader()
            Box(Modifier.weight(1f).fillMaxWidth().then(if (searching) Modifier.navigationBarsPadding() else Modifier)) {
                AnimatedContent(AppModel.tab, modifier = Modifier.fillMaxSize(), transitionSpec = {
                    (fadeIn(tween(180)) + androidx.compose.animation.scaleIn(tween(200), initialScale = 0.985f)) togetherWith fadeOut(tween(120))
                }, label = "tabs") { t ->
                    when (t) {
                        Tab.Chats -> ChatListScreen(bottomPadding = dockClearance) { searching = it }
                        Tab.Contacts -> ContactsScreen(bottomPadding = dockClearance)
                        Tab.Calls -> CallsHistoryScreen(tab = true, bottomPadding = dockClearance)
                        Tab.Settings -> SettingsScreen(bottomPadding = dockClearance)
                    }
                }
            }
        }
        if (!searching) TabBar(Modifier.align(Alignment.BottomCenter).fillMaxWidth()
            .onSizeChanged { dockHeightPx = it.height }.padding(top = 8.dp))
    }
}

@Composable
fun TabBar(modifier: Modifier) {
    val p = P
    // внешний слой съедает все касания по области панели, чтобы нажатие между кнопками не попадало в чат под ней
    Box(modifier.fillMaxWidth().pointerInput(Unit) { detectTapGestures { } }) {
        Row(
            Modifier.navigationBarsPadding().padding(horizontal = 12.dp, vertical = 6.dp).fillMaxWidth()
                .clip(RoundedCornerShape(36.dp)).background(p.panel.copy(alpha = 0.90f)).padding(6.dp),
            horizontalArrangement = Arrangement.spacedBy(2.dp),
        ) {
            TabItem(Tab.Contacts, Icons.Filled.AccountCircle, "Контакты", 0)
            TabItem(Tab.Calls, Icons.Filled.Call, "Звонки", 0)
            TabItem(Tab.Chats, Icons.Filled.ChatBubble, "Чаты", AppModel.unreadTotal)
            TabItem(Tab.Settings, Icons.Filled.AccountCircle, "Профиль", 0)
        }
        if(activeDecor()?.dock == true) {
            SeasonalEdge("edge_left",Modifier.align(Alignment.TopStart).offset(x=20.dp,y=(-5).dp))
            SeasonalEdge("edge_right",Modifier.align(Alignment.TopEnd).offset(x=(-20).dp,y=(-5).dp))
        }
    }
}

@Composable
fun androidx.compose.foundation.layout.RowScope.TabItem(t: Tab, icon: ImageVector, label: String, badge: Int) {
    val p = P
    val on = AppModel.tab == t
    val scope = rememberCoroutineScope()
    val pop = remember { Animatable(1f) }
    val rot = remember { Animatable(0f) }
    val dy = remember { Animatable(0f) }
    val decorated = activeDecor()?.dock == true
    var seasonalTap by remember { mutableIntStateOf(0) }
    Box(
        Modifier.weight(1f).clip(RoundedCornerShape(30.dp)).background(if (on) p.a1.copy(alpha = 0.16f) else Color.Transparent)
            .bouncy {
                if (t == Tab.Chats) AppModel.chatsTopTick++
                AppModel.tab = t
                if (decorated) seasonalTap++ else {
                scope.launch { pop.animateTo(1.1f, tween(200)); pop.animateTo(1f, spring(0.85f, Spring.StiffnessLow)) }
                when (t) {
                    Tab.Settings -> scope.launch { rot.animateTo(rot.value + 120f, spring(0.85f, Spring.StiffnessVeryLow)) }
                    Tab.Chats -> scope.launch { for (a in listOf(-7f, 6f, 0f)) rot.animateTo(a, tween(200)) }
                    Tab.Contacts, Tab.Calls -> scope.launch { dy.animateTo(-3f, tween(200)); dy.animateTo(0f, spring(0.85f, Spring.StiffnessLow)) }
                }
                }
            }
            .padding(vertical = 7.dp),
        contentAlignment = Alignment.Center,
    ) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            if(decorated) SeasonalTabIcon(t,icon,on,seasonalTap,if(on)p.a1 else p.text)
            else Icon(icon, null, tint = if (on) p.a1 else p.text, modifier = Modifier.size(25.dp).offset(y = dy.value.dp).scale(pop.value).rotate(rot.value))
            Text(label, fontSize = 11.5.sp, fontWeight = FontWeight.Bold, color = if (on) p.a1 else p.text)
        }
        if (badge > 0) Box(Modifier.align(Alignment.TopCenter).offset(x = 18.dp).clip(CircleShape).background(p.danger).padding(horizontal = 6.dp, vertical = 1.dp)) {
            Text(if (badge > 99) "99+" else "$badge", color = Color.White, fontSize = 11.sp, fontWeight = FontWeight.Black)
        }
    }
}

@Composable
fun SearchBox(q: String, onQ: (String) -> Unit, modifier: Modifier = Modifier) {
    val p = P
    Row(modifier.clip(RoundedCornerShape(24.dp)).background(p.panel2).padding(horizontal = 14.dp, vertical = 12.dp), verticalAlignment = Alignment.CenterVertically) {
        Icon(Icons.Filled.Search, null, tint = p.muted, modifier = Modifier.size(20.dp))
        Spacer(Modifier.width(8.dp))
        Box(Modifier.weight(1f)) {
            if (q.isEmpty()) Text("Поиск", color = p.muted, fontSize = 16.sp)
            BasicTextField(q, onQ, singleLine = true, textStyle = TextStyle(color = p.text, fontSize = 16.sp), cursorBrush = SolidColor(p.a1), modifier = Modifier.fillMaxWidth())
        }
    }
}

@Composable
fun NetStatusBar() {
    val p = P
    AnimatedVisibility(AppModel.netStatus != null) {
        Row(Modifier.fillMaxWidth().height(32.dp), horizontalArrangement = Arrangement.Center, verticalAlignment = Alignment.CenterVertically) {
            CircularProgressIndicator(Modifier.size(14.dp), color = p.muted, strokeWidth = 2.dp)
            Spacer(Modifier.width(8.dp))
            Text(AppModel.netStatus ?: "", color = p.text, fontWeight = FontWeight.Bold, fontSize = 15.sp)
        }
    }
}

// ---------------- список чатов ----------------

@Composable
fun ChatListScreen(bottomPadding: Dp = 8.dp, onSearching: (Boolean) -> Unit = {}) {
    var searching by remember { mutableStateOf(false) }
    val focus = androidx.compose.ui.platform.LocalFocusManager.current
    val p = P
    var q by remember { mutableStateOf("") }
    var folder by remember { mutableStateOf("all") }
    var folderEditor by remember { mutableStateOf(false) }
    FlowFolders.sync()
    LaunchedEffect(FlowFolders.items.size,AppModel.myId,FlowFolders.visible(folder)) { if (!FlowFolders.visible(folder) || (folder.startsWith("f:") && FlowFolders.items.none { it.id==folder })) folder="all" }
    if (folderEditor) FlowFolderEditor(onClose = { folderEditor = false },onSelect = { folder = it; folderEditor = false })
    LaunchedEffect(AppModel.chats.size) { Streaks.load(force = false) }
    val results = remember { mutableStateListOf<SearchResult>() }
    LaunchedEffect(q) {
        results.clear()
        if (q.trim().length >= 2) { delay(250); results.addAll(AppModel.search(q.trim().removePrefix("@"))) }
    }
    // как в Telegram: истории свёрнуты в стопку у «Чаты»; потянуть список вниз — лента раскрывается, прокрутить вверх — сворачивается
    var storiesOpen by remember { mutableStateOf(false) }
    var pullFraction by remember { mutableStateOf(0f) }
    fun toggleStories() { storiesOpen = !storiesOpen; pullFraction = if(storiesOpen) 1f else 0f; if(storiesOpen) AppModel.scope.launch { AppModel.loadStories() } }
    LaunchedEffect(AppModel.myId) { if(AppModel.myId!=null) AppModel.loadStories() }
    val threshold = with(androidx.compose.ui.platform.LocalDensity.current) { 76.dp.toPx() }
    val spread by androidx.compose.animation.core.animateFloatAsState(pullFraction, spring(0.86f, 520f), label = "stories")
    fun closeSearch() {
        focus.clearFocus()
        q = ""
        searching = false
        onSearching(false)
    }
    BackHandler(searching) { closeSearch() }
    var emojiDlg by remember { mutableStateOf(false) }
    var editing by remember { mutableStateOf(false) }
    val chosen = remember(AppModel.myId) { mutableStateListOf<String>() }
    var confirmRemove by remember { mutableStateOf(false) }
    fun edit(on:Boolean) {
        editing=on
        chosen.clear()
        onSearching(on)
    }
    BackHandler(editing) { edit(false) }
    if (confirmRemove) LumoAlert(
        onDismissRequest={confirmRemove=false},
        title={Text("Удалить выбранные чаты?")},
        text={Text("Личные переписки удалятся у вас. Вы покинете выбранные группы и каналы. Свои группы и каналы сохранятся.")},
        confirmButton={androidx.compose.material3.TextButton(onClick={
            val owner=AppModel.myId
            val ids=chosen.toList()
            confirmRemove=false; edit(false)
            AppModel.scope.launch {
                for (id in ids) {
                    if (AppModel.myId != owner) break
                    val c=AppModel.chat(id) ?: continue
                    if (c.isPrivate || c.role!="owner") AppModel.deleteChat(id,false)
                }
            }
        }) { Text("Удалить у меня",color=p.danger) }},
        dismissButton={androidx.compose.material3.TextButton(onClick={confirmRemove=false}){Text("Отмена")}}
    )
    val scopeL = rememberCoroutineScope()
    val listState = androidx.compose.foundation.lazy.rememberLazyListState()
    val pull = remember(threshold, listState) {
        object : androidx.compose.ui.input.nestedscroll.NestedScrollConnection {
            private var gestureStarted = false
            private var fromTop = false
            override fun onPreScroll(available: androidx.compose.ui.geometry.Offset, source: androidx.compose.ui.input.nestedscroll.NestedScrollSource): androidx.compose.ui.geometry.Offset {
                if (!gestureStarted) {
                    gestureStarted = true
                    fromTop = available.y > 0 && !listState.canScrollBackward
                }
                if (available.y >= 0 || pullFraction <= 0f) return androidx.compose.ui.geometry.Offset.Zero
                val delta = maxOf(available.y, -pullFraction * threshold)
                pullFraction = (pullFraction + delta / threshold).coerceIn(0f,1f)
                return androidx.compose.ui.geometry.Offset(0f,delta)
            }
            override fun onPostScroll(consumed: androidx.compose.ui.geometry.Offset, available: androidx.compose.ui.geometry.Offset, source: androidx.compose.ui.input.nestedscroll.NestedScrollSource): androidx.compose.ui.geometry.Offset {
                if (!fromTop || available.y <= 0 || pullFraction >= 1f) return androidx.compose.ui.geometry.Offset.Zero
                val delta = minOf(available.y, (1f - pullFraction) * threshold)
                pullFraction = (pullFraction + delta / threshold).coerceIn(0f,1f)
                return androidx.compose.ui.geometry.Offset(0f,delta)
            }
            override suspend fun onPreFling(available: androidx.compose.ui.unit.Velocity): androidx.compose.ui.unit.Velocity {
                gestureStarted = false; fromTop = false
                val open = pullFraction > 0.5f
                if (open && !storiesOpen) scopeL.launch { AppModel.loadStories() }
                storiesOpen = open
                pullFraction = if (open) 1f else 0f
                return androidx.compose.ui.unit.Velocity.Zero
            }
        }
    }
    if (emojiDlg) EmojiPickerDialog { emojiDlg = false }
    Column(Modifier.fillMaxSize().then(if (Vice.on) Modifier.viceSky() else Modifier).statusBarsPadding()) {
        LiveLocationBanner()

        if (!searching) {
        NetStatusBar()
        MiniPlayerBar()
        BirthdayBar()
        Row(Modifier.padding(start = 14.dp, end = 14.dp, top = 6.dp), verticalAlignment = Alignment.CenterVertically) {
            Box {
                Text(if(editing) "Готово" else "Изм.",color=p.text,fontWeight=FontWeight.SemiBold,fontSize=16.sp,
                    modifier=Modifier.glassChip(CircleShape).bouncy { edit(!editing) }.padding(horizontal=16.dp,vertical=11.dp))
            }
            Row(Modifier.weight(1f), horizontalArrangement = Arrangement.Center, verticalAlignment = Alignment.CenterVertically) {
                androidx.compose.animation.AnimatedVisibility(spread < 0.95f && ru.volshebnymir.lumo.core.RemoteConfig.on("stories"),
                    enter = androidx.compose.animation.fadeIn() + androidx.compose.animation.scaleIn(initialScale = 0.5f),
                    exit = androidx.compose.animation.fadeOut() + androidx.compose.animation.scaleOut(targetScale = 0.5f)) { StoryStack { toggleStories() } }
                if (Vice.on) { Text("ЧАТЫ", style = viceTitleStyle, fontSize = 25.sp, maxLines = 1, softWrap = false, modifier = Modifier.padding(start = 6.dp)); ViceStars(minOf(5, AppModel.chats.count { it.unread > 0 && !it.muted })) }
                else Text("Чаты", color = p.text, fontWeight = FontWeight.Bold, fontSize = 19.sp, maxLines = 1, softWrap = false, modifier = Modifier.padding(start = 6.dp).bouncy { toggleStories() })
                val me = AppModel.me
                if (me?.premium == true) Box(Modifier.padding(start = 6.dp).clip(CircleShape).bouncy { emojiDlg = true }.padding(2.dp)) {
                    val es = me.emojiStatus
                    if (!es.isNullOrEmpty()) StatusEmoji(es, 20.sp) else Icon(Icons.Filled.Star, null, tint = p.a1, modifier = Modifier.size(18.dp))
                }
            }
            if (!editing) {
            Row(Modifier.glassChip(CircleShape), verticalAlignment = Alignment.CenterVertically) {
                Box(Modifier.size(42.dp).bouncy { Ui.qrMine = true }, contentAlignment = Alignment.Center) { Icon(Icons.Filled.QrCodeScanner, null, tint = p.text, modifier = Modifier.size(20.dp)) }
                Box(Modifier.size(36.dp).bouncy { toggleStories() }, contentAlignment = Alignment.Center) { Icon(Icons.Filled.AddCircleOutline, null, tint = p.text, modifier = Modifier.size(21.dp)) }
            }
            Spacer(Modifier.width(8.dp))
            Box(Modifier.size(44.dp).clip(CircleShape).background(p.a1).bouncy { AppModel.push(Screen.NewChat) }, contentAlignment = Alignment.Center) {
                Icon(Icons.Filled.Edit, null, tint = Color.White, modifier = Modifier.size(20.dp))
            }
            } else if (chosen.isNotEmpty()) Text(chosen.size.toString(),color=p.a1)
        }
        if (spread > 0.001f && ru.volshebnymir.lumo.core.RemoteConfig.on("stories")) {
            Box(Modifier.fillMaxWidth().height((112 * spread).dp).clipToBounds()) {
                Box(Modifier.requiredHeight(112.dp).graphicsLayer {
                    alpha = spread
                    scaleX = 0.88f + 0.12f * spread
                    scaleY = 0.66f + 0.34f * spread
                    transformOrigin = androidx.compose.ui.graphics.TransformOrigin(0.5f, 0f)
                }) { StoriesBar() }
            }
        }
        }
        // поиск уезжает, когда листаешь список вниз, и возвращается у начала списка
        val searchHidden by remember { derivedStateOf { listState.firstVisibleItemIndex > 0 || listState.firstVisibleItemScrollOffset > 80 } }
        androidx.compose.animation.AnimatedVisibility(!searchHidden || searching,
            enter = androidx.compose.animation.expandVertically() + androidx.compose.animation.fadeIn(),
            exit = androidx.compose.animation.shrinkVertically() + androidx.compose.animation.fadeOut()) {
            Row(Modifier.padding(horizontal = 14.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                SearchBox(q, { q = it }, Modifier.weight(1f).onFocusChanged {
                    if (it.hasFocus) { if(editing) edit(false); searching = true; onSearching(true) }
                })
                if (searching) RoundIcon(Icons.Filled.Close) { closeSearch() }
            }
        }
        if (!searching) {
            val unreadOf = { f: (ChatItem) -> Boolean -> AppModel.chats.count { it.unread > 0 && !it.muted && f(it) } }
            Column(Modifier.fillMaxWidth().padding(horizontal=14.dp,vertical=4.dp).clip(RoundedCornerShape(24.dp)).background(p.panel)) {
            Row(Modifier.horizontalScroll(rememberScrollState()).padding(horizontal = 4.dp, vertical = 4.dp), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                for ((k, t) in (listOf("all" to "Все", "private" to "Чаты", "group" to "Группы", "channel" to "Каналы", "unread" to "Непрочитанные").filter { FlowFolders.visible(it.first) } + FlowFolders.items.map { it.id to it.name })) {
                    val n = when (k) { "private" -> unreadOf { it.isPrivate || it.isSystemLumo }; "group" -> unreadOf { it.type == "group" }; "channel" -> unreadOf { it.isChannel }; "unread" -> unreadOf { true }; else -> 0 }
                    if (editing && k in listOf("private","group","channel","unread")) {
                        Pill("$t  ×",folder==k) { FlowFolders.setVisible(k,false); if(folder==k) folder="all" }
                    } else if (Vice.on) VicePill(if (n > 0) "$t  $n" else t, folder == k) { folder = k }
                    else Pill(if (n > 0) "$t  $n" else t, folder == k) { folder = k }
                }
                RoundIcon(Icons.Filled.Add,36.dp) { folderEditor = true }
            }
            VoiceFlowBar(inFolders=true)
            }
            val archivedList = AppModel.chats.filter { ChatArchive.has(it.id) }
            val list = AppModel.chats.filter { !ChatArchive.has(it.id) }.filter {
                FlowFolders.includes(folder,it.id) && when (folder) { "private" -> it.isPrivate || it.isSystemLumo; "group" -> it.type == "group"; "channel" -> it.isChannel; "unread" -> it.unread > 0; else -> true }
            }
            if (folder == "all") AnnounceCard()
            // нажали «Чаты» на панели — наверх списка
            LaunchedEffect(AppModel.chatsTopTick) { if (AppModel.chatsTopTick > 0) listState.animateScrollToItem(0) }
            LazyColumn(Modifier.weight(1f).fillMaxWidth().nestedScroll(pull), state = listState, contentPadding = androidx.compose.foundation.layout.PaddingValues(bottom = if(editing) 12.dp else bottomPadding)) {
                if (folder == "all" && Reminders.list.isNotEmpty()) item(key = "reminders") { RemindersBar() }
                if (folder == "all" && archivedList.isNotEmpty()) item(key = "archive") { ArchiveRow(archivedList) }
                if (!AppModel.chatsLoaded) items(8) { i -> SkeletonChatRow(i) }
                items(list.sortedByDescending { it.pinned }, key = { it.id }) { c -> ChatRow(c, Modifier,folder = folder, selection = if(editing) chosen else null) }
                if (AppModel.chatsLoaded && list.isEmpty()) item {
                    Text(if (folder == "all") "Пока нет чатов.\nНайдите людей через поиск или нажмите карандаш" else "Здесь пусто",
                        color = p.muted, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth().padding(40.dp))
                }
            }
            if (editing) Row(Modifier.fillMaxWidth().padding(8.dp).glassChip(CircleShape).padding(horizontal=12.dp),horizontalArrangement=Arrangement.SpaceBetween) {
                androidx.compose.material3.TextButton(onClick={
                    val ids=if(chosen.isEmpty()) AppModel.chats.filter { it.unread>0 }.map { it.id } else chosen.toList()
                    val owner=AppModel.myId
                    edit(false)
                    AppModel.scope.launch {
                        for(id in ids) {
                            if(AppModel.myId!=owner) break
                            AppModel.loadMessages(id)
                            if(AppModel.myId==owner) AppModel.markRead(id)
                        }
                    }
                }){Text(if(chosen.isEmpty()) "Прочитать все" else "Прочитать",fontSize=13.sp)}
                androidx.compose.material3.TextButton(enabled=chosen.isNotEmpty(),onClick={ chosen.toList().forEach { ChatArchive.set(it,true) }; edit(false) }){Text("В архив",fontSize=13.sp)}
                androidx.compose.material3.TextButton(enabled=chosen.isNotEmpty(),onClick={confirmRemove=true}){Text("Удалить",fontSize=13.sp)}
            }
        } else {
            VoiceFlowBar()
            if (q.isBlank()) FlowSearchHome { closeSearch() } else Discovery(q, results) { closeSearch() }
        }
    }
}

@Composable
fun ResultRow(r: SearchResult, onChosen: () -> Unit = {}) {
    val p = P
    val scope = rememberCoroutineScope()
    Row(Modifier.fillMaxWidth().bouncy {
        onChosen()
        scope.launch { if (r.kind == "user") AppModel.push(Screen.Person(r.id)) else if (AppModel.chat(r.id) != null) AppModel.open(r.id) else AppModel.join(r.id) }
    }.padding(horizontal = 14.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
        Avatar(r.name, r.avatarUrl, r.color, 52.dp)
        Spacer(Modifier.width(12.dp))
        Column {
            Text(r.name, color = p.text, fontWeight = FontWeight.Bold, fontSize = 16.sp)
            Text((r.username?.let { "@$it" } ?: "") + (if (r.kind == "group") " · группа" else if (r.kind == "channel") " · канал" else ""), color = p.muted, fontSize = 14.sp)
        }
    }
}

// Navigation must not depend on the recent-search cache or a previous back gesture.
private fun openChatRow(id: String) {
    val destination = Screen.Chat(id)
    if (AppModel.stack.lastOrNull() == destination || ChatPeekHost.showing) return
    AppModel.push(destination)
    AppModel.scope.launch {
        runCatching { FlowRecents.add(id) }.onFailure {
            android.util.Log.w("Lumo", "Skipping recent chat update", it)
        }
    }
}

@OptIn(ExperimentalFoundationApi::class)
@Composable
fun ChatRow(c: ChatItem, modifier: Modifier = Modifier, folder: String = "all", selection: MutableList<String>? = null) {
    val p = P
    val scope = rememberCoroutineScope()
    val saved = c.isPrivate && c.peerId == AppModel.myId
    Box(modifier) {
        Row(
            Modifier.fillMaxWidth().combinedClickable(onClick = {
                if (selection == null) openChatRow(c.id)
                else if (!selection.remove(c.id)) selection.add(c.id)
            }, onLongClick = { if(selection==null) ChatPeekHost.show(c, folder) })
                .padding(horizontal = 14.dp, vertical = 8.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            if (selection!=null) {
                Box(Modifier.size(23.dp).clip(CircleShape).background(if(c.id in selection) p.a1 else p.line),contentAlignment=Alignment.Center) {
                    if(c.id in selection) Icon(Icons.Filled.Done,null,tint=Color.White,modifier=Modifier.size(16.dp))
                    else Box(Modifier.size(20.dp).clip(CircleShape).background(p.bg))
                }
                Spacer(Modifier.width(8.dp))
            }
            if (c.isSystemLumo) LumoSystemAvatar(56.dp)
            else if (saved) Box(Modifier.size(56.dp).clip(CircleShape).background(p.accent), contentAlignment = Alignment.Center) { Icon(Icons.Filled.Bookmark, null, tint = Color.White) }
            else Avatar(c.displayName, c.displayAvatar, c.displayColor, 56.dp, online = c.isPrivate && AppModel.isOnline(c.peerId), storyUid = if (selection == null && c.isPrivate) c.peerId else null,modifier=if(selection==null)Modifier.clickable{AppModel.push(Screen.Info(c.id))} else Modifier)
            Spacer(Modifier.width(12.dp))
            Column(Modifier.weight(1f)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                  Row(Modifier.weight(1f), verticalAlignment = Alignment.CenterVertically) {
                    if (c.type == "group") Icon(Icons.Filled.Groups, null, tint = p.muted, modifier = Modifier.size(16.dp).padding(end = 3.dp))
                    if (c.isChannel && !c.isSystemLumo) Icon(Icons.Filled.Campaign, null, tint = p.muted, modifier = Modifier.size(16.dp).padding(end = 3.dp))
                    Text(if (saved) "Избранное" else c.displayName, color = p.text, fontWeight = FontWeight.Bold, fontSize = 16.5.sp, maxLines = 1,
                        overflow = TextOverflow.Ellipsis, modifier = Modifier.weight(1f, fill = false))
                    if (c.isSystemLumo) Icon(Icons.Filled.Verified, "Официальный Lumo", tint = p.a1, modifier = Modifier.size(17.dp))
                    if (c.isPrivate && !saved) { PeerBadges(c); StreakBadge(c.id) }
                    if (c.muted) Icon(Icons.Filled.NotificationsOff, null, tint = p.muted, modifier = Modifier.size(15.dp).padding(start = 3.dp))
                  }
                    val mine = c.lastSender == AppModel.myId && c.lastKind != "system" && !saved && !c.isChannel
                    if (mine) {
                        val read = c.othersReadAt != null && c.lastAt != null && !c.othersReadAt.before(c.lastAt)
                        Icon(if (read) Icons.Filled.DoneAll else Icons.Filled.Done, null, tint = p.a2, modifier = Modifier.size(16.dp))
                        Spacer(Modifier.width(3.dp))
                    }
                    Text(Fmt.listTime(c.lastAt), color = p.muted, fontSize = 12.5.sp)
                }
                Spacer(Modifier.height(2.dp))
                Row(verticalAlignment = Alignment.CenterVertically) {
                    val t = AppModel.typingText(c.id)
                    val ur = AppModel.unseenReact[c.id]
                    val dr = if (AppModel.openChatId != c.id) AppModel.draft(c.id) else null
                    if (t != null) Text(t, color = p.a2, fontWeight = FontWeight.SemiBold, fontSize = 14.5.sp, maxLines = 1, modifier = Modifier.weight(1f))
                    else if (dr != null) Text(androidx.compose.ui.text.buildAnnotatedString {
                        pushStyle(androidx.compose.ui.text.SpanStyle(color = Color(0xFFE5484D), fontWeight = FontWeight.SemiBold)); append("Черновик: "); pop()
                        append(dr.replace('\n', ' '))
                    }, color = p.muted, fontSize = 14.5.sp, maxLines = 2, overflow = TextOverflow.Ellipsis, modifier = Modifier.weight(1f))
                    else if (ur != null && (c.lastAt == null || !ur.at.before(c.lastAt))) {
                        // свежая реакция на моё сообщение, которую ещё не смотрели
                        Icon(Icons.AutoMirrored.Filled.Reply, null, tint = p.muted, modifier = Modifier.size(16.dp).padding(end = 4.dp).graphicsLayer { scaleX = -1f })
                        Text(ur.shown?.let { "Реакция $it на Ваше сообщение" } ?: "Реакция на Ваше сообщение", color = p.muted, fontSize = 14.5.sp,
                            maxLines = 2, overflow = TextOverflow.Ellipsis, modifier = Modifier.weight(1f))
                    }
                    else {
                        kindIcon(c.lastKind)?.takeIf { c.lastId != null && !c.lastDeleted }?.let { Icon(it, null, tint = p.muted, modifier = Modifier.size(16.dp).padding(end = 4.dp)) }
                        Text(c.preview(AppModel.myId), color = p.muted, fontSize = 14.5.sp, maxLines = 2, overflow = TextOverflow.Ellipsis, modifier = Modifier.weight(1f))
                    }
                    if (ur != null) Icon(Icons.Filled.Favorite, null, tint = if (c.muted) p.muted else Color(0xFFF0384F),
                        modifier = Modifier.padding(start = 4.dp, end = if (c.unread > 0) 4.dp else 0.dp).size(22.dp))
                    if (c.unread > 0) Box(Modifier.clip(CircleShape).background(if (c.muted) SolidColor(p.muted) else p.accent).padding(horizontal = 7.dp, vertical = 2.dp)) {
                        Text(if (c.unread > 99) "99+" else "${c.unread}", color = Color.White, fontSize = 12.sp, fontWeight = FontWeight.Black)
                    }
                    if (c.pinned) Icon(Icons.Filled.PushPin, "Закреплён", tint = p.muted, modifier = Modifier.size(14.dp))
                }
            }
        }
    }
}

/** Меню по долгому нажатию на чат: превью последних сообщений и действия под ним */
@Composable
fun ChatPreviewMenu(c: ChatItem, folder: String = "all", fromBanner: Boolean = false, onClose: () -> Unit) {
    val p = P
    val scope = rememberCoroutineScope()
    DisposableEffect(c.id) { AppModel.peekChatId = c.id; onDispose { if (AppModel.peekChatId == c.id) AppModel.peekChatId = null } }
    var expanded by remember { mutableStateOf(false) }
    var shown by remember { mutableStateOf(false) }
    var addFolder by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) { shown = true }
    val reveal by androidx.compose.animation.core.animateFloatAsState(if (shown) 1f else 0f,tween(180),label="peekReveal")
    val expansionAnim = remember { Animatable(0f) }
    val expansion = expansionAnim.value.coerceIn(0f, 1f)
    fun expand() {
        if (expanded) return
        expanded = true
        val owner = AppModel.myId
        scope.launch {
            try {
                // The root-owned preview remains on top throughout navigation.
                expansionAnim.animateTo(1f, tween(360, easing = androidx.compose.animation.core.FastOutSlowInEasing))
                if (AppModel.myId != owner) { onClose(); return@launch }
                if (owner != null) PeekChatHandoff.prepare(owner, c.id)
                AppModel.peekChatId = null
                if (AppModel.stack.lastOrNull() != Screen.Chat(c.id)) {
                    navInstant = true
                    AppModel.open(c.id)
                }
                // Do not uncover Tabs or a half-measured chat, even on a slow device.
                PeekChatHandoff.awaitReady(owner, c.id)
                androidx.compose.runtime.withFrameNanos { }
                onClose()
            } finally {
                PeekChatHandoff.finish(owner, c.id)
            }
        }
    }
    var deleteTarget by remember { mutableStateOf<ChatItem?>(null) }
    deleteTarget?.let { t -> ChatDeleteFlow(t) { deleteTarget = null; onClose() } }
    if (addFolder) FlowAddToFolder(c.id,{addFolder=false},{addFolder=false; onClose()})
    androidx.compose.ui.window.Dialog(onDismissRequest = { if (!expanded) onClose() }, properties = androidx.compose.ui.window.DialogProperties(usePlatformDefaultWidth = false, decorFitsSystemWindows = false)) {
        val w = (androidx.compose.ui.platform.LocalView.current.parent as? androidx.compose.ui.window.DialogWindowProvider)?.window
        val secure = c.isSystemLumo || ru.volshebnymir.lumo.core.Prot.map[c.id] == true
        DisposableEffect(w, secure) {
            try {
                if (secure) w?.addFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE) else w?.clearFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE)
                w?.setDimAmount(0f)
                w?.setWindowAnimations(0)
                // Configure the window once, rather than doing WindowManager
                // relayouts and expensive blur work on every animated frame.
                if (android.os.Build.VERSION.SDK_INT >= 31) w?.clearFlags(android.view.WindowManager.LayoutParams.FLAG_BLUR_BEHIND)
            } catch (_: Throwable) {}
            onDispose {}
        }
        androidx.compose.foundation.layout.BoxWithConstraints(
            Modifier.fillMaxSize().background(p.chatBg.copy(alpha = expansion)).statusBarsPadding().navigationBarsPadding()
        ) {
            val menuHeight = if (fromBanner) 0.dp else 270.dp
            val previewHeight = minOf(maxHeight * (if (fromBanner) 0.84f else 0.59f),
                (maxHeight - menuHeight - 22.dp).coerceAtLeast(100.dp))
            val previewWidth = (maxWidth - 26.dp).coerceAtLeast(1.dp)
            val top = if (fromBanner) 5.dp else ((maxHeight - previewHeight - menuHeight - 8.dp) / 2f).coerceAtLeast(0.dp)
            Box(Modifier.fillMaxSize().background(Color.Black.copy(alpha = 0.42f * reveal * (1f - expansion)))
                .clickable(indication = null, interactionSource = remember { MutableInteractionSource() }) { if (!expanded) onClose() })
            Box(Modifier.align(Alignment.TopCenter).offset(y = top * (1f - expansion) + 10.dp * (1f - reveal))
                .width(previewWidth + (maxWidth - previewWidth) * expansion).height(previewHeight + (maxHeight - previewHeight) * expansion)
                .graphicsLayer { alpha = reveal }
                .clip(RoundedCornerShape(30.dp * (1f - expansion).coerceIn(0f, 1f))).background(p.chatBg)) {
                ChatScreen(c.id,preview = true,onPreviewClose = { if (!expanded) onClose() },onPreviewExpand = { expand() })
            }
            if (!fromBanner && expansion < 0.5f) Column(Modifier.align(Alignment.TopCenter)
                .offset(y = top + previewHeight + 8.dp + 48.dp * expansion)
                .width(previewWidth).graphicsLayer { alpha = reveal * (1f - 2f * expansion).coerceIn(0f, 1f) }
                .clip(RoundedCornerShape(26.dp)).background(p.panel2.copy(alpha = 0.97f)).padding(6.dp)) {
                    @Composable fun row(icon: ImageVector, t: String, danger: Boolean = false, close: Boolean = true, f: () -> Unit) {
                        Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(20.dp)).bouncy { if (!expanded) { if (close) onClose(); f() } }.padding(horizontal = 14.dp, vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
                            Icon(icon, null, tint = if (danger) p.danger else p.text, modifier = Modifier.size(22.dp))
                            Spacer(Modifier.width(14.dp))
                            Text(t, color = if (danger) p.danger else p.text, fontSize = 16.sp)
                        }
                    }
                    row(Icons.Filled.MarkChatRead, "Отметить прочитанным") { AppModel.peekChatId = null; AppModel.scope.launch { AppModel.loadMessages(c.id); AppModel.markRead(c.id) } }
                    row(Icons.Filled.PushPin, if (c.pinned) "Открепить" else "Закрепить") { AppModel.scope.launch { AppModel.setPinned(c.id, !c.pinned) } }
                    row(Icons.Filled.Folder, if (folder == "all") "Добавить в папку" else "Убрать из папки",close = folder != "all") { if (folder != "all") FlowFolders.remove(folder,c.id) else addFolder = true }
                    row(if (c.muted) Icons.Filled.Notifications else Icons.Filled.NotificationsOff, if (c.muted) "Включить уведомления" else "Выключить уведомления") { AppModel.scope.launch { AppModel.setMuted(c.id, !c.muted) } }
                    row(if (c.isPrivate || c.role == "owner") Icons.Filled.Delete else Icons.AutoMirrored.Filled.ExitToApp, chatDeleteTitle(c), danger = true, close = false) { deleteTarget = c }
            }
        }
    }
}

fun kindIcon(kind: String?): ImageVector? = when (kind) {
    "voice" -> Icons.Filled.Mic
    "video_note" -> Icons.Filled.SlowMotionVideo
    "image" -> Icons.Filled.Photo
    "video" -> Icons.Filled.Videocam
    "file" -> Icons.Filled.Description
    "sticker" -> Icons.Filled.EmojiEmotions
    "call" -> Icons.Filled.Call
    else -> null
}

// ---------------- контакты ----------------

@Composable
fun ContactsScreen(bottomPadding: Dp = 8.dp) {
    val p = P
    var q by remember { mutableStateOf("") }
    val results = remember { mutableStateListOf<SearchResult>() }
    LaunchedEffect(q) {
        results.clear()
        if (q.trim().length >= 2) { delay(250); results.addAll(AppModel.search(q.trim().removePrefix("@")).filter { it.kind == "user" }) }
    }
    Column(Modifier.fillMaxSize().statusBarsPadding()) {
        Text("Контакты", color = p.text, fontWeight = FontWeight.Black, fontSize = 28.sp, modifier = Modifier.padding(horizontal = 18.dp, vertical = 8.dp))
        SearchBox(q, { q = it }, Modifier.padding(horizontal = 14.dp).fillMaxWidth())
        LazyColumn(Modifier.fillMaxSize(), contentPadding = androidx.compose.foundation.layout.PaddingValues(top = 8.dp, bottom = bottomPadding)) {
            if (q.isBlank()) item {
                val ctx = LocalContext.current
                Row(Modifier.fillMaxWidth().bouncy {
                    runCatching { ctx.startActivity(Intent.createChooser(Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, "Я в Lumo — напиши мне: " + AppModel.profileLink), "Поделиться").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
                }.padding(horizontal = 14.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                    Box(Modifier.size(50.dp).clip(CircleShape).background(p.accent), contentAlignment = Alignment.Center) { Icon(Icons.Filled.PersonAdd, null, tint = Color.White) }
                    Spacer(Modifier.width(12.dp))
                    Column {
                        Text("Пригласить друзей", color = p.text, fontWeight = FontWeight.Bold, fontSize = 16.sp)
                        Text("Поделиться ссылкой на мой профиль", color = p.muted, fontSize = 13.5.sp)
                    }
                }
            }
            if (q.isBlank()) {
                val list = AppModel.contacts.mapNotNull { AppModel.profiles[it] }.sortedWith(compareByDescending<ru.volshebnymir.lumo.core.Profile> { AppModel.isOnline(it.id) }.thenBy { AppModel.displayName(it.id) })
                if (list.isEmpty()) item { Text("Контактов пока нет. Найдите человека через поиск и добавьте его.", color = p.muted, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth().padding(40.dp)) }
                item { PhoneContactsSection() }
                items(list, key = { it.id }) { pr ->
                    Row(Modifier.fillMaxWidth().bouncy { AppModel.push(Screen.Person(pr.id)) }.padding(horizontal = 14.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                        Avatar(AppModel.displayName(pr.id), pr.avatarUrl, pr.color, 50.dp, online = AppModel.isOnline(pr.id), storyUid = pr.id)
                        Spacer(Modifier.width(12.dp))
                        Column {
                            Text(AppModel.displayName(pr.id), color = p.text, fontWeight = FontWeight.Bold, fontSize = 16.sp)
                            Text(AppModel.lastSeenText(pr.id), color = if (AppModel.isOnline(pr.id)) p.a2 else p.muted, fontSize = 13.5.sp)
                        }
                    }
                }
            } else items(results, key = { it.id }) { r ->
                Row(Modifier.fillMaxWidth().bouncy { AppModel.push(Screen.Person(r.id)) }.padding(horizontal = 14.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                    Avatar(r.name, r.avatarUrl, r.color, 50.dp)
                    Spacer(Modifier.width(12.dp))
                    Column {
                        Text(r.name, color = p.text, fontWeight = FontWeight.Bold, fontSize = 16.sp)
                        Text("@" + (r.username ?: ""), color = p.muted, fontSize = 13.5.sp)
                    }
                }
            }
        }
    }
}

// ---------------- настройки ----------------



/** Стопка аватаров с историями рядом с «Чаты» */
@Composable
fun StoryStack(onOpen: () -> Unit) {
    val p = P
    val me = AppModel.me
    val groups = AppModel.stories.filter { it.userId != AppModel.myId }.sortedByDescending { it.unseen }
    Row(Modifier.bouncy(onOpen), horizontalArrangement = Arrangement.spacedBy((-9).dp), verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(29.dp).clip(CircleShape).background(p.a1).padding(2.dp)) {
            Avatar(me?.name ?: "",me?.avatarUrl,me?.color ?: 0,25.dp)
            Box(Modifier.align(Alignment.BottomEnd).size(12.dp).clip(CircleShape).background(p.a1),contentAlignment=Alignment.Center) { Icon(Icons.Filled.Add,null,tint=Color.White,modifier=Modifier.size(9.dp)) }
        }
        groups.take(2).forEach { g -> Box(Modifier.size(29.dp).clip(CircleShape).background(if(g.unseen) p.a1 else p.muted).padding(2.dp)) { Avatar(g.name,g.avatarUrl,g.color,25.dp) } }
    }
}

/** Закреплённые чаты — кружками в одну строку над списком */
@OptIn(androidx.compose.foundation.ExperimentalFoundationApi::class)
@Composable
fun PinnedRow(list: List<ChatItem>) {
    val p = P
    val scope = rememberCoroutineScope()
    androidx.compose.foundation.lazy.LazyRow(contentPadding = androidx.compose.foundation.layout.PaddingValues(horizontal = 10.dp, vertical = 6.dp),
        horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        items(list, key = { "pin" + it.id }) { c ->
            val saved = c.isPrivate && c.peerId == AppModel.myId
            Box {
                Column(Modifier.width(70.dp).clip(RoundedCornerShape(16.dp))
                    .combinedClickable(onClick = { openChatRow(c.id) }, onLongClick = { ChatPeekHost.show(c) })
                    .padding(vertical = 4.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                    Box {
                        if (saved) Box(Modifier.size(60.dp).clip(CircleShape).background(p.accent), contentAlignment = Alignment.Center) { Icon(Icons.Filled.Bookmark, null, tint = Color.White) }
                        else Avatar(c.displayName, c.displayAvatar, c.displayColor, 60.dp, online = c.isPrivate && AppModel.isOnline(c.peerId))
                        if (c.unread > 0) Box(Modifier.align(Alignment.TopEnd).offset(x = 4.dp, y = (-2).dp)
                            .clip(CircleShape).background(p.bg).padding(2.dp).clip(CircleShape)
                            .background(if (c.muted) Color(0xFFA3A6B8) else p.a1).padding(horizontal = 5.dp).height(18.dp).widthIn(min = 18.dp),
                            contentAlignment = Alignment.Center) {
                            Text(if (c.unread > 99) "99+" else "${c.unread}", color = Color.White, fontSize = 11.sp, fontWeight = FontWeight.Bold)
                        }
                    }
                    Spacer(Modifier.height(5.dp))
                    Text(if (saved) "Избранное" else c.displayName.substringBefore(' '), color = p.text, fontSize = 12.sp, maxLines = 1,
                        overflow = TextOverflow.Ellipsis, fontWeight = if (c.unread > 0) FontWeight.SemiBold else FontWeight.Normal)
                }
            }
        }
    }
}

/** Заготовка строки, пока список грузится: серые плашки, мягко мерцают */
@Composable
fun SkeletonChatRow(i: Int) {
    val p = P
    val t = androidx.compose.animation.core.rememberInfiniteTransition(label = "sk")
    val a by t.animateFloat(1f, 0.45f, androidx.compose.animation.core.infiniteRepeatable(
        androidx.compose.animation.core.tween(900, delayMillis = i * 80), androidx.compose.animation.core.RepeatMode.Reverse), label = "a")
    Row(Modifier.fillMaxWidth().padding(horizontal = 14.dp, vertical = 10.dp).graphicsLayer { alpha = a }, verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(56.dp).clip(CircleShape).background(p.text.copy(alpha = 0.08f)))
        Spacer(Modifier.width(12.dp))
        Column {
            Box(Modifier.width(140.dp).height(12.dp).clip(CircleShape).background(p.text.copy(alpha = 0.08f)))
            Spacer(Modifier.height(9.dp))
            Box(Modifier.width(220.dp).height(10.dp).clip(CircleShape).background(p.text.copy(alpha = 0.06f)))
        }
    }
}


/** Архив чатов: хранится на телефоне, отдельно для каждого аккаунта */
object ChatArchive {
    private val ids = androidx.compose.runtime.mutableStateListOf<String>()
    private var uid = ""
    private val prefs get() = AppModel.ctx.getSharedPreferences("lumo_archive", android.content.Context.MODE_PRIVATE)
    private fun sync() {
        val me = AppModel.myId ?: return
        if (me == uid) return
        uid = me; ids.clear(); ids.addAll(prefs.getStringSet("a_$me", emptySet()) ?: emptySet())
    }
    fun has(id: String): Boolean { sync(); return id in ids }
    fun set(id: String, on: Boolean) {
        sync()
        if (on) { if (id !in ids) ids.add(id) } else ids.remove(id)
        prefs.edit().putStringSet("a_$uid", ids.toSet()).apply()
        AppModel.say(if (on) "Чат перенесён в архив" else "Чат возвращён из архива")
    }
}

/** Строка «Архив» над списком; нажатие раскрывает архивные чаты */
@Composable
fun ArchiveRow(list: List<ChatItem>) {
    val p = P
    var open by remember { mutableStateOf(false) }
    Column {
        Row(Modifier.fillMaxWidth().clickable { open = !open }.padding(horizontal = 14.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
            Box(Modifier.size(56.dp).clip(CircleShape).background(Color(0xFF8E93A6)), contentAlignment = Alignment.Center) {
                Icon(Icons.Filled.Archive, null, tint = Color.White, modifier = Modifier.size(26.dp))
            }
            Spacer(Modifier.width(12.dp))
            Column(Modifier.weight(1f)) {
                Text("Архив", color = p.text, fontWeight = FontWeight.Bold, fontSize = 16.5.sp)
                Text(list.take(4).joinToString(", ") { it.displayName }, color = p.muted, fontSize = 14.5.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
            }
            val n = list.sumOf { if (it.muted) 0 else it.unread }
            if (n > 0) Box(Modifier.clip(CircleShape).background(Color(0xFFA3A6B8)).padding(horizontal = 7.dp, vertical = 2.dp)) {
                Text("$n", color = Color.White, fontSize = 13.sp, fontWeight = FontWeight.Bold)
            }
            Icon(if (open) Icons.Filled.KeyboardArrowUp else Icons.Filled.KeyboardArrowDown, null, tint = p.muted)
        }
        androidx.compose.animation.AnimatedVisibility(open) {
            Column { list.forEach { ChatRow(it) } }
        }
    }
}

