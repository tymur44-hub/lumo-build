package ru.volshebnymir.lumo.ui

import androidx.compose.animation.core.animateFloatAsState

import androidx.compose.ui.graphics.graphicsLayer

import androidx.compose.ui.input.pointer.PointerEventPass

import androidx.compose.ui.input.pointer.pointerInput

import android.Manifest
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.snap
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.draw.drawBehind
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.gestures.detectVerticalDragGestures
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.animation.slideInVertically
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.VolumeUp
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.Icon
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.draw.scale
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import kotlinx.coroutines.delay
import org.webrtc.VideoTrack
import ru.volshebnymir.lumo.core.AppModel
import ru.volshebnymir.lumo.core.Calls
import ru.volshebnymir.lumo.core.ChatItem
import ru.volshebnymir.lumo.core.Fmt
import kotlin.math.cos
import kotlin.math.sin

/** Начать звонок: сперва спрашиваем микрофон (и камеру для видео) */
@Composable
fun rememberCallStarter(): (ChatItem, Boolean) -> Unit {
    var pending by remember { mutableStateOf<Pair<ChatItem, Boolean>?>(null) }
    val launcher = rememberLauncherForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) { res ->
        val p = pending ?: return@rememberLauncherForActivityResult
        pending = null
        if (res[Manifest.permission.RECORD_AUDIO] == false && !Calls.has(Manifest.permission.RECORD_AUDIO)) { AppModel.say("Нужен доступ к микрофону"); return@rememberLauncherForActivityResult }
        Calls.startCall(p.first, p.second)
    }
    return start@{ chat, video ->
        if (!chat.isPrivate || chat.peerBot || AppModel.isBotUser(chat.peerId)) return@start
        val need = mutableListOf<String>()
        if (!Calls.has(Manifest.permission.RECORD_AUDIO)) need.add(Manifest.permission.RECORD_AUDIO)
        if (video && !Calls.has(Manifest.permission.CAMERA)) need.add(Manifest.permission.CAMERA)
        if (need.isEmpty()) Calls.startCall(chat, video) else { pending = chat to video; launcher.launch(need.toTypedArray()) }
    }
}

@Composable
fun rememberAnswer(): () -> Unit {
    val launcher = rememberLauncherForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) { Calls.answer() }
    return {
        val need = mutableListOf<String>()
        if (!Calls.has(Manifest.permission.RECORD_AUDIO)) need.add(Manifest.permission.RECORD_AUDIO)
        if (Calls.video && !Calls.has(Manifest.permission.CAMERA)) need.add(Manifest.permission.CAMERA)
        if (need.isEmpty()) Calls.answer() else launcher.launch(need.toTypedArray())
    }
}

@Composable
fun VideoView(track: VideoTrack?, mirror: Boolean, overlay: Boolean, modifier: Modifier) {
    var view by remember { mutableStateOf<TextureRenderer?>(null) }
    AndroidView({ c -> TextureRenderer(c).apply { init(Calls.eglBase.eglBaseContext, mirror); view = this } }, modifier, onRelease = { it.release() }, update = { it.setMirrored(mirror) })
    DisposableEffect(track, view) {
        val v = view
        if (v != null) track?.addSink(v)
        onDispose { if (v != null) runCatching { track?.removeSink(v) } }
    }
}

/** Переливающийся фон звонка */
@Composable
fun AuroraBackground(speed: Float) {
    val p = P
    val t = rememberInfiniteTransition(label = "aur")
    val a by t.animateFloat(0f, (2 * Math.PI).toFloat(), infiniteRepeatable(tween((9000 / speed).toInt(), easing = LinearEasing)), label = "a")
    Canvas(Modifier.fillMaxSize()) {
        drawRect(Color(0xFF0B0B1E))
        val w = size.width; val h = size.height
        val blobs = listOf(p.a1 to 0f, p.a2 to 2.1f, Color(0xFFFF5B8A) to 4.2f)
        blobs.forEach { (c, ph) ->
            val cx = w * (0.5f + 0.35f * cos(a + ph)); val cy = h * (0.45f + 0.3f * sin(a * 0.8f + ph))
            drawCircle(Brush.radialGradient(listOf(c.copy(alpha = 0.55f), Color.Transparent), Offset(cx, cy), w * 0.8f), w * 0.8f, Offset(cx, cy))
        }
    }
}

@Composable
private fun PulseRings(size: Int) {
    val t = rememberInfiniteTransition(label = "pulse")
    val k by t.animateFloat(0f, 1f, infiniteRepeatable(tween(1800, easing = LinearEasing)), label = "k")
    Canvas(Modifier.size((size * 1.9f).dp)) {
        for (i in 0..2) {
            val f = (k + i / 3f) % 1f
            drawCircle(Color.White.copy(alpha = 0.35f * (1 - f)), radius = size.dp.toPx() / 2 * (1 + f * 0.85f), style = androidx.compose.ui.graphics.drawscope.Stroke(2.dp.toPx()))
        }
    }
}

object CallsUi {
    /** окно звонка сейчас в режиме «картинка в картинке» */
    var pip by mutableStateOf(false)
    /** звонок свёрнут внутри приложения (стрелка вниз) */
    var minimized by mutableStateOf(false)

    @Composable
    fun Overlay() {
        val inCall = Calls.state != Calls.State.Idle
        LaunchedEffect(inCall, Calls.state == Calls.State.Incoming) { if (!inCall || Calls.state == Calls.State.Incoming) minimized = false }
        val show = inCall && (!minimized || pip)
        // разворачивается из окошка: увеличение + проявление; сворачивается — уезжает вверх и уменьшается
        AnimatedVisibility(show,
            enter = fadeIn(tween(260)) + scaleIn(initialScale = 0.35f, transformOrigin = androidx.compose.ui.graphics.TransformOrigin(0.85f, 0.12f), animationSpec = spring(0.82f, Spring.StiffnessMediumLow)),
            exit = fadeOut(tween(220)) + scaleOut(targetScale = 0.3f, transformOrigin = androidx.compose.ui.graphics.TransformOrigin(0.85f, 0.08f), animationSpec = tween(320))) { Screen() }
        AnimatedVisibility(inCall && minimized && !pip,
            enter = fadeIn(tween(250)) + scaleIn(initialScale = 0.6f, transformOrigin = androidx.compose.ui.graphics.TransformOrigin(0.85f, 0f)),
            exit = fadeOut(tween(160)) + scaleOut(targetScale = 1.3f)) { Mini() }
    }

    /** Свёрнутый звонок: аудио — плашка сверху, видео — окошко, которое можно перетаскивать */
    @Composable
    private fun Mini() {
        var now by remember { mutableLongStateOf(System.currentTimeMillis()) }
        LaunchedEffect(Unit) { while (true) { now = System.currentTimeMillis(); delay(1000) } }
        val status = if (Calls.onHold) "На удержании" else if (Calls.peerHold) "Собеседник на удержании" else Calls.statusText.ifEmpty { Calls.startedAt?.let { Fmt.duration((now - it) / 1000.0) } ?: "Соединение…" }
        if (!Calls.video) {
            Box(Modifier.fillMaxWidth().statusBarsPadding().padding(horizontal = 14.dp, vertical = 4.dp)) {
                Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(50)).background(Brush.horizontalGradient(listOf(Color(0xFF22C55E), Color(0xFF16A34A))))
                    .bouncy { minimized = false }.padding(start = 8.dp, end = 6.dp, top = 6.dp, bottom = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                    Box(Modifier.size(34.dp).clip(CircleShape).background(Color.White.copy(alpha = 0.22f)), contentAlignment = Alignment.Center) {
                        Icon(Icons.Filled.Call, null, tint = Color.White, modifier = Modifier.size(16.dp))
                    }
                    Spacer(Modifier.width(10.dp))
                    Column(Modifier.weight(1f)) {
                        Text(Calls.peerName, color = Color.White, fontWeight = FontWeight.Bold, fontSize = 14.sp, maxLines = 1)
                        Text(status, color = Color.White.copy(alpha = 0.85f), fontWeight = FontWeight.SemiBold, fontSize = 12.sp)
                    }
                    Box(Modifier.size(34.dp).clip(CircleShape).background(Color.White.copy(alpha = if (Calls.muted) 0.4f else 0.18f)).bouncy { Calls.toggleMute() }, contentAlignment = Alignment.Center) {
                        Icon(if (Calls.muted) Icons.Filled.MicOff else Icons.Filled.Mic, null, tint = Color.White, modifier = Modifier.size(16.dp))
                    }
                    Spacer(Modifier.width(6.dp))
                    Box(Modifier.size(34.dp).clip(CircleShape).background(P.danger).bouncy { Calls.endTapped() }, contentAlignment = Alignment.Center) {
                        Icon(Icons.Filled.CallEnd, null, tint = Color.White, modifier = Modifier.size(16.dp))
                    }
                }
            }
        } else {
            val density = androidx.compose.ui.platform.LocalDensity.current
            BoxWithConstraints(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding()) {
                val w = 118.dp; val h = 170.dp; val m = 12.dp
                val maxX = with(density) { (maxWidth - w - m * 2).toPx() }
                val maxY = with(density) { (maxHeight - h - m * 2 - 70.dp).toPx() }
                var corner by remember { mutableIntStateOf(1) }
                var drag by remember { mutableStateOf(androidx.compose.ui.geometry.Offset.Zero) }
                val tx by animateFloatAsState((if (corner % 2 == 0) 0f else maxX) + drag.x, if (drag == androidx.compose.ui.geometry.Offset.Zero) spring(0.75f, Spring.StiffnessMediumLow) else snap(), label = "mx")
                val ty by animateFloatAsState((if (corner < 2) with(density) { 50.dp.toPx() } else maxY) + drag.y, if (drag == androidx.compose.ui.geometry.Offset.Zero) spring(0.75f, Spring.StiffnessMediumLow) else snap(), label = "my")
                Box(Modifier.padding(m).graphicsLayer { translationX = tx; translationY = ty }.size(w, h)
                    .shadow(16.dp, RoundedCornerShape(18.dp)).clip(RoundedCornerShape(18.dp)).background(Color.Black)
                    .border(1.dp, Color.White.copy(alpha = 0.25f), RoundedCornerShape(18.dp))
                    .pointerInput(Unit) {
                        detectDragGestures(
                            onDragEnd = {
                                val baseX = if (corner % 2 == 0) 0f else maxX; val baseY = if (corner < 2) 50.dp.toPx() else maxY
                                val l = baseX + drag.x < maxX / 2; val t = baseY + drag.y < maxY / 2
                                corner = (if (t) 0 else 2) + (if (l) 0 else 1); drag = androidx.compose.ui.geometry.Offset.Zero
                            },
                            onDragCancel = { drag = androidx.compose.ui.geometry.Offset.Zero },
                        ) { ch, d -> ch.consume(); drag += d }
                    }
                    .bouncy { minimized = false }) {
                    val relay = Calls.relayImage
                    if (Calls.remoteVideo != null && !Calls.peerCamOff && (Calls.p2p || Calls.reconnecting)) VideoView(Calls.remoteVideo, false, true, Modifier.fillMaxSize())
                    else if (relay != null && !Calls.peerCamOff) Image(relay.asImageBitmap(), null, Modifier.fillMaxSize(), contentScale = ContentScale.Crop)
                    else Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) { Avatar(Calls.peerName, Calls.peerAvatar, Calls.peerColor, 64.dp) }
                    Text(status, color = Color.White, fontWeight = FontWeight.Bold, fontSize = 11.sp,
                        modifier = Modifier.align(Alignment.BottomCenter).padding(bottom = 6.dp).clip(RoundedCornerShape(50)).background(Color.Black.copy(alpha = 0.45f)).padding(horizontal = 7.dp, vertical = 3.dp))
                }
            }
        }
    }

    @Composable
    private fun Screen() {
        // «Назад» — свернуть звонок внутри приложения (разговор продолжается)
        BackHandler(Calls.state != Calls.State.Incoming) { minimized = true }
        var now by remember { mutableLongStateOf(System.currentTimeMillis()) }
        LaunchedEffect(Unit) { while (true) { now = System.currentTimeMillis(); delay(1000) } }
        val active = Calls.state == Calls.State.Active
        val showRemote = Calls.video && active && (Calls.p2p || Calls.reconnecting) && Calls.remoteVideo != null && !Calls.peerCamOff
        val relay = Calls.relayImage
        val showRelay = Calls.video && active && !Calls.p2p && relay != null && !Calls.peerCamOff
        val status = if (Calls.onHold) "На удержании" else if (Calls.peerHold) "Собеседник на удержании" else Calls.statusText.ifEmpty { Calls.startedAt?.let { Fmt.duration((now - it) / 1000.0) } ?: "" }
        // в видеозвонке кнопки сами плавно прячутся через 5 секунд, касание экрана возвращает их
        var lastTouch by remember { mutableLongStateOf(System.currentTimeMillis()) }
        val videoOn = showRemote || showRelay
        var selfLarge by remember { mutableStateOf(false) }
        val swapped = selfLarge && videoOn && Calls.localVideo != null && !Calls.camOff && !pip
        LaunchedEffect(Calls.state) { if (Calls.state == Calls.State.Idle) selfLarge = false }
        val hide = (videoOn && now - lastTouch > 5000) || pip
        val uiAlpha by animateFloatAsState(if (hide) 0f else 1f, tween(450), label = "ui")
        var pull by remember { mutableFloatStateOf(0f) }
        var pulling by remember { mutableStateOf(false) }
        val visiblePull by androidx.compose.animation.core.animateFloatAsState(pull,
            animationSpec = if (pulling) androidx.compose.animation.core.snap() else spring(0.76f, Spring.StiffnessMediumLow), label = "callPull")
        Box(Modifier.fillMaxSize().graphicsLayer {
            translationY = visiblePull
            scaleX = 1f - (visiblePull / size.height.coerceAtLeast(1f)).coerceAtMost(0.28f)
            scaleY = scaleX
            shape = RoundedCornerShape((visiblePull / density / 2f).coerceAtMost(44f).dp)
            clip = visiblePull > 0
        }.pointerInput(Calls.state == Calls.State.Incoming, pip) {
            if (pip || Calls.state == Calls.State.Incoming) return@pointerInput
            detectVerticalDragGestures(
                onDragStart = { pulling = it.y < 190.dp.toPx() },
                onDragEnd = {
                    if (pulling && pull > 90.dp.toPx()) minimized = true
                    pulling = false; pull = 0f
                },
                onDragCancel = { pulling = false; pull = 0f }
            ) { _, delta -> if (pulling) pull = (pull + delta).coerceIn(0f, 300.dp.toPx()) }
        }.pointerInput(Unit) {
            awaitPointerEventScope { while (true) { awaitPointerEvent(PointerEventPass.Initial); lastTouch = System.currentTimeMillis(); now = lastTouch } }
        }.clickable(remember { MutableInteractionSource() }, null) {}) {
            // временная тема: входящий — закат над океаном, разговор — ночная неоновая сетка
            if (Vice.on) { if (Vice.generic) EventArt("call") else if (active) ViceNightWall() else ViceCallSunset() } else AuroraBackground(if (active) 0.7f else 1.4f)
            if (swapped) VideoView(Calls.localVideo, Calls.frontCamera, false, Modifier.fillMaxSize())
            else if (showRemote) VideoView(Calls.remoteVideo, false, false, Modifier.fillMaxSize())
            else if (showRelay && relay != null) Image(relay.asImageBitmap(), null, Modifier.fillMaxSize(), contentScale = ContentScale.Crop)
            if (!(pip && videoOn)) Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().graphicsLayer { alpha = if (videoOn) uiAlpha else 1f },
                horizontalAlignment = Alignment.CenterHorizontally) {
                if (!showRemote && !showRelay) {
                    Box(Modifier.height(50.dp), contentAlignment = Alignment.Center) {
                        val cc = Calls.callCode
                        if (cc != null && active) CallCodeBadge(cc)
                    }
                    if (Vice.on && Calls.state == Calls.State.Incoming) VicePlaque(if (Calls.video) "Входящий видеозвонок" else "Входящий звонок")
                    Box(Modifier.height(220.dp), contentAlignment = Alignment.Center) {
                        if (!active) PulseRings(130)
                        Box(Modifier.border(if (Vice.on) 4.dp else 2.dp, if (Vice.on) Vice.sun else Color.White.copy(alpha = 0.35f), CircleShape)) { Avatar(Calls.peerName, Calls.peerAvatar, Calls.peerColor, 130.dp) }
                    }
                    if (Vice.on) Text(Calls.peerName.uppercase(), style = viceTitleStyle, fontSize = 38.sp, maxLines = 1)
                    else Text(Calls.peerName, color = Color.White, fontWeight = FontWeight.Bold, fontSize = 30.sp)
                    Spacer(Modifier.height(6.dp))
                    if (active && !Calls.muted && !Calls.onHold) SpeechBars()
                    Text(status, color = Color.White.copy(alpha = 0.75f), fontWeight = FontWeight.SemiBold, fontSize = 17.sp)
                    if (Vice.on && active && !Calls.reconnecting) { Spacer(Modifier.height(10.dp)); VicePlaque("Отличная связь") }
                } else {
                    Row(Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
                        Text("${Calls.peerName} · $status", color = Color.White, fontWeight = FontWeight.Bold, fontSize = 17.sp, modifier = Modifier.weight(1f))
                        val cc = Calls.callCode
                        if (cc != null && active) CallCodeBadge(cc)
                    }
                }
                Spacer(Modifier.weight(1f))
                if (!(videoOn && hide)) Controls() else Spacer(Modifier.height(150.dp))
                Spacer(Modifier.height(30.dp))
            }
            // стрелка вниз — свернуть звонок, разговор продолжается
            if (!pip && Calls.state != Calls.State.Incoming) Box(Modifier.align(Alignment.TopStart).statusBarsPadding().padding(12.dp)
                .graphicsLayer { alpha = if (videoOn) uiAlpha else 1f }
                .size(44.dp).clip(CircleShape).background(Color.Black.copy(alpha = 0.3f)).bouncy { minimized = true }, contentAlignment = Alignment.Center) {
                Icon(Icons.Filled.KeyboardArrowDown, null, tint = Color.White, modifier = Modifier.size(28.dp))
            }
            if(active && !pip && !Calls.onHold && !Calls.peerHold) {
                var choose by remember { mutableStateOf(false) }
                Box(Modifier.align(Alignment.TopEnd).statusBarsPadding().padding(12.dp).size(44.dp).clip(CircleShape)
                    .background(Color.Black.copy(alpha=0.4f)).bouncy { if(!GroupCalls.converting) choose=true },contentAlignment=Alignment.Center) {
                    Text(if(GroupCalls.converting) "…" else "+",fontSize=26.sp,color=Color.White)
                }
                if(choose) AddCallPeople { choose=false }
            }
            AnimatedVisibility(Calls.reconnecting && !pip, Modifier.align(Alignment.Center),
                enter = scaleIn(initialScale = 0.85f) + fadeIn(), exit = scaleOut(targetScale = 0.85f) + fadeOut()) {
                Row(Modifier.clip(RoundedCornerShape(50)).background(Color.Black.copy(alpha = 0.55f)).padding(horizontal = 18.dp, vertical = 11.dp),
                    verticalAlignment = Alignment.CenterVertically) {
                    androidx.compose.material3.CircularProgressIndicator(Modifier.size(18.dp), color = Color.White, strokeWidth = 2.dp)
                    Spacer(Modifier.width(10.dp))
                    Text("Повторное подключение…", color = Color.White, fontWeight = FontWeight.SemiBold, fontSize = 15.sp)
                }
            }
            val lv = Calls.localVideo
            if (!pip && Calls.video && lv != null && !Calls.camOff && Calls.state != Calls.State.Incoming) {
                Box(Modifier.statusBarsPadding().padding(top = 50.dp, end = 16.dp).align(Alignment.TopEnd)
                    .size(112.dp, 160.dp).clip(RoundedCornerShape(16.dp)).border(1.dp, Color.White.copy(alpha = 0.3f), RoundedCornerShape(16.dp))
                    .clickable { if (videoOn) { selfLarge = !selfLarge; lastTouch = System.currentTimeMillis() } }) {
                    if (swapped && showRelay && relay != null) Image(relay.asImageBitmap(), null, Modifier.fillMaxSize(), contentScale = ContentScale.Crop)
                    else VideoView(if (swapped) Calls.remoteVideo else lv, !swapped && Calls.frontCamera, true, Modifier.fillMaxSize())
                }
            }
        }
    }

    @Composable
    private fun Controls() {
        val p = P
        val answer = rememberAnswer()
        if (Calls.state == Calls.State.Incoming) {
            Row(horizontalArrangement = Arrangement.spacedBy(80.dp)) {
                Ringing(Icons.Filled.CallEnd, p.danger, "Отклонить", false) { Calls.endTapped() }
                Ringing(if (Calls.video) Icons.Filled.Videocam else Icons.Filled.Call, Color(0xFF2ECC71), "Ответить", true) { answer() }
            }
        } else {
            Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(22.dp)) {
                Row(horizontalArrangement = Arrangement.spacedBy(18.dp)) {
                    Round(if (Calls.muted) Icons.Filled.MicOff else Icons.Filled.Mic, Calls.muted, "Микрофон") { Calls.toggleMute() }
                    val camOn = Calls.localVideo != null && !Calls.camOff
                    Round(if (camOn) Icons.Filled.Videocam else Icons.Filled.VideocamOff, !camOn, "Камера") {
                        if (Calls.localVideo == null && !Calls.has(Manifest.permission.CAMERA)) AppModel.say("Разрешите доступ к камере в настройках Android") else Calls.toggleCamera()
                    }
                    AnimatedVisibility(camOn, enter = scaleIn() + fadeIn(), exit = scaleOut() + fadeOut()) {
                        Round(Icons.Filled.Cameraswitch, false, "Повернуть") { Calls.flipCamera() }
                    }
                    Round(Icons.AutoMirrored.Filled.VolumeUp, Calls.speaker, "Динамик") { Calls.toggleSpeaker() }
                }
                Round(Icons.Filled.CallEnd, false, "Завершить", bg = p.danger) { Calls.endTapped() }
            }
        }
    }

    @Composable
    private fun Round(icon: ImageVector, on: Boolean, label: String, bg: Color? = null, onClick: () -> Unit) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            val comic = Vice.on && (on || bg != null)
            Box(Modifier.size(64.dp).then(if (comic) Modifier.drawBehind { drawCircle(Color(0xFF0C0620), size.minDimension / 2, center + Offset(3.dp.toPx(), 3.dp.toPx())) } else Modifier)
                .clip(CircleShape).background(bg ?: if (on) (if (Vice.on) Vice.sun else Color.White) else Color.White.copy(alpha = 0.18f)).border(0.8.dp, Color.White.copy(alpha = 0.32f), CircleShape).bouncy(onClick), contentAlignment = Alignment.Center) {
                Icon(icon, null, tint = if (on && bg == null) Color.Black else Color.White, modifier = Modifier.size(28.dp))
            }
            Spacer(Modifier.height(6.dp))
            Text(label, color = Color.White.copy(alpha = 0.85f), fontSize = 12.sp)
        }
    }

    /** Кнопки входящего: «Ответить» покачивается, обе пульсируют */
    @Composable
    private fun Ringing(icon: ImageVector, color: Color, label: String, answer: Boolean, onClick: () -> Unit) {
        val t = rememberInfiniteTransition(label = "r")
        val s by t.animateFloat(1f, 1.12f, infiniteRepeatable(tween(700), RepeatMode.Reverse), label = "s")
        val r by t.animateFloat(-14f, 14f, infiniteRepeatable(tween(160), RepeatMode.Reverse), label = "rot")
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Box(Modifier.size(74.dp).scale(s).clip(CircleShape).background(color).bouncy(onClick), contentAlignment = Alignment.Center) {
                Icon(icon, null, tint = Color.White, modifier = Modifier.size(34.dp).rotate(if (answer) r else 0f))
            }
            Spacer(Modifier.height(8.dp))
            Text(label, color = Color.White, fontSize = 13.sp)
        }
    }
}

@Composable
private fun SpeechBars() {
    var values by remember { mutableStateOf(List(7) { 0f }) }
    LaunchedEffect(Unit) {
        while (true) {
            Calls.sampleMic { values = values.drop(1) + it }
            delay(135)
        }
    }
    Row(Modifier.height(20.dp), horizontalArrangement = Arrangement.spacedBy(3.dp), verticalAlignment = Alignment.CenterVertically) {
        values.forEach { peak ->
            val h by androidx.compose.animation.core.animateFloatAsState(3f + 16f * peak, androidx.compose.animation.core.tween(120), label = "speech")
            Box(Modifier.size(3.dp, h.dp).background(Color.White, RoundedCornerShape(2.dp)))
        }
    }
}
