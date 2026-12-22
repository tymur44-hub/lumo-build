package ru.volshebnymir.lumo.ui

import android.media.MediaPlayer
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.core.*
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*

import androidx.compose.material3.Checkbox
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.draw.blur
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import coil.compose.AsyncImage
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONObject
import ru.volshebnymir.lumo.core.AppModel
import ru.volshebnymir.lumo.core.isPremium
import ru.volshebnymir.lumo.core.date
import kotlin.math.cos
import kotlin.math.sin

// ---------------- оформление профиля (как в iOS) ----------------

object ProfileStyleKt {
    val colors: List<Pair<Long, Long>> = listOf(
        0xFF6F8CFF to 0xFF3D4FD8, 0xFFB06BFF to 0xFF6A2FD8, 0xFFFF6FAE to 0xFFD8336F, 0xFFFF8A4C to 0xFFE0442A,
        0xFFFFC24C to 0xFFE08A12, 0xFF4CD98A to 0xFF1F9E5C, 0xFF3CC6E0 to 0xFF1A7FA8, 0xFF7A8296 to 0xFF434A5E,
        0xFFFF5F6D to 0xFFC0263A, 0xFF9BE15D to 0xFF4CAF2E, 0xFF5EE7DF to 0xFF2A9D8F, 0xFF2B2D42 to 0xFF101120,
    )
    /** названия узоров общие с iOS (SF Symbols) → значки Material */
    val patterns: List<Pair<String, ImageVector>> = listOf(
        "star.fill" to Icons.Filled.Star, "heart.fill" to Icons.Filled.Favorite, "sparkles" to Icons.Filled.AutoAwesome,
        "moon.stars.fill" to Icons.Filled.NightsStay, "leaf.fill" to Icons.Filled.Eco, "bolt.fill" to Icons.Filled.Bolt,
        "music.note" to Icons.Filled.MusicNote, "pawprint.fill" to Icons.Filled.Pets, "snowflake" to Icons.Filled.AcUnit,
        "flame.fill" to Icons.Filled.LocalFireDepartment, "gamecontroller.fill" to Icons.Filled.SportsEsports, "crown.fill" to Icons.Filled.WorkspacePremium,
        "cloud.fill" to Icons.Filled.Cloud, "camera.fill" to Icons.Filled.PhotoCamera, "airplane" to Icons.Filled.Flight, "sun.max.fill" to Icons.Filled.WbSunny,
    )
    fun icon(name: String?): ImageVector = patterns.firstOrNull { it.first == name }?.second ?: Icons.Filled.Star
    fun brush(i: Int?): Brush? = i?.let { colors.getOrNull(it) }?.let { Brush.verticalGradient(listOf(Color(it.first), Color(it.second))) }

    private data class Dot(val dx: Float, val dy: Float, val size: Float, val alpha: Float)
    private val dots: List<Dot> = buildList {
        val counts = intArrayOf(7, 11, 15); val radii = floatArrayOf(92f, 140f, 190f); val sizes = floatArrayOf(22f, 19f, 16f)
        for (ring in 0..2) for (k in 0 until counts[ring]) {
            val a = k.toDouble() / counts[ring] * Math.PI * 2 + ring * 0.35
            add(Dot((cos(a) * radii[ring]).toFloat(), (sin(a) * radii[ring] * 0.82).toFloat(), sizes[ring], 0.42f - ring * 0.1f))
        }
    }

    /** Фон шапки: градиент, свечение за аватаром и узор кольцами, который медленно покачивается */
    @Composable
    fun Background(bg: Int?, pattern: String?, status: String?, centerY: Dp, modifier: Modifier = Modifier) {
        val p = P
        val tr = rememberInfiniteTransition(label = "pat")
        val k by tr.animateFloat(-1f, 1f, infiniteRepeatable(tween(7000, easing = FastOutSlowInEasing), RepeatMode.Reverse), label = "k")
        BoxWithConstraints(modifier) {
            val w = maxWidth
            brush(bg)?.let { b ->
                Box(Modifier.matchParentSize().background(b))
                Box(Modifier.offset(x = w / 2 - 210.dp, y = centerY - 210.dp).size(420.dp)
                    .background(Brush.radialGradient(listOf(Color.White.copy(alpha = 0.32f), Color.Transparent))))
            }
            if (!pattern.isNullOrEmpty()) {
                val useStatus = pattern == "@status" && !status.isNullOrEmpty()
                val tint = if (bg == null) p.a1 else Color.White
                val h = maxHeight
                Box(Modifier.matchParentSize().graphicsLayer {
                    rotationZ = 7f * k; val s = 1.01f + 0.04f * k; scaleX = s; scaleY = s
                    transformOrigin = TransformOrigin(0.5f, (centerY / h).coerceIn(0f, 1f))
                }) {
                    val field = remember(w,h,centerY) {
                        buildList {
                            addAll(dots)
                            val reach = w.value / 2 + 60f
                            val height = maxOf(centerY.value, h.value - centerY.value) + reach * .14f
                            var radius = 240f
                            while (radius <= Math.hypot(reach.toDouble(),height / .82) + 32) {
                                val count = (radius / 10).toInt()
                                repeat(count) { i ->
                                    val angle = i * 2 * Math.PI / count + radius * .013
                                    val x = cos(angle).toFloat() * radius
                                    val y = sin(angle).toFloat() * radius * .82f
                                    if (kotlin.math.abs(x) <= reach && kotlin.math.abs(y) <= height)
                                        add(Dot(x,y,16f,.21f))
                                }
                                radius += 54f
                            }
                        }
                    }
                    field.forEach { d ->
                        val a = if (useStatus) d.alpha * 0.9f else if (bg == null) d.alpha * 0.6f else d.alpha * 0.8f
                        Box(Modifier.offset(x = w / 2 + d.dx.dp - (d.size / 2).dp, y = centerY + d.dy.dp - (d.size / 2).dp).size(d.size.dp).graphicsLayer { alpha = a },
                            contentAlignment = Alignment.Center) {
                            if (useStatus) StatusEmoji(status!!, (d.size * 0.8f).sp)
                            else Icon(icon(if (pattern == "@status") "star.fill" else pattern), null, tint = tint, modifier = Modifier.size((d.size * 0.8f).dp))
                        }
                    }
                }
            }
        }
    }
}

/** Кнопка-«стекло» в цветной шапке */
@Composable
fun GlassTile(icon: ImageVector, label: String, light: Boolean, modifier: Modifier = Modifier, danger: Boolean = false, onClick: () -> Unit) {
    val p = P
    val fg = if (light) Color.White else if (danger) p.danger else p.a1
    Column(modifier.bouncy(onClick), horizontalAlignment = Alignment.CenterHorizontally) {
        Box(Modifier.size(52.dp).clip(CircleShape).background(if (light) Color.White.copy(alpha = 0.2f) else p.panel)
            .border(0.8.dp, if (light) Color.White.copy(alpha = 0.4f) else p.muted.copy(alpha = 0.2f), CircleShape),
            contentAlignment = Alignment.Center) {
            Icon(icon, null, tint = fg, modifier = Modifier.size(24.dp))
        }
        Spacer(Modifier.height(4.dp))
        Text(label, color = if (light) Color.White else p.text, fontSize = 12.5.sp, fontWeight = FontWeight.SemiBold, maxLines = 1)
    }
}

/**
 * Шапка профиля в стиле Telegram: цвет и узор, аватар, имя с эмодзи-статусом.
 * Нажатие на аватар раскрывает фото на всю ширину, повторное — открывает его целиком.
 */
@Composable
fun TgProfileHero(
    name: String, avatarUrl: String?, color: Int, status: String?, premiumStar: Boolean, verified: Boolean,
    subtitle: String, subtitleAccent: Boolean, bg: Int?, pattern: String?, storyUid: String?,
    onOpenPhoto: () -> Unit, onStatus: (() -> Unit)? = null,
    top: @Composable RowScope.(light: Boolean) -> Unit,
    bottom: @Composable ColumnScope.(light: Boolean) -> Unit,
) {
    val p = P
    var expanded by remember { mutableStateOf(false) }
    val styled = bg != null
    val haptic = androidx.compose.ui.platform.LocalHapticFeedback.current
    val screenW = LocalConfiguration.current.screenWidthDp.dp
    AnimatedContent(expanded && !avatarUrl.isNullOrEmpty(), transitionSpec = { (fadeIn(tween(220))+scaleIn(spring(dampingRatio=.83f,stiffness=390f),initialScale=.86f)) togetherWith (fadeOut(tween(160))+scaleOut(targetScale=.94f)) }, label = "hero") { big ->
        if (big) Column {
            Box(Modifier.fillMaxWidth().height(screenW).clickable { onOpenPhoto() }) {
                AsyncImage(avatarUrl, null, Modifier.fillMaxSize(), contentScale = ContentScale.Crop)
                Box(Modifier.fillMaxSize().background(Brush.verticalGradient(0.45f to Color.Transparent, 1f to Color.Black.copy(alpha = 0.6f))))
                Row(Modifier.fillMaxWidth().statusBarsPadding().padding(horizontal = 6.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) { top(true) }
                Column(Modifier.align(Alignment.BottomCenter).padding(18.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                    NameRow(name, status, premiumStar, verified, true, 26, onStatus)
                    Text(subtitle, color = Color.White.copy(alpha = 0.85f), fontSize = 15.sp)
                }
                Box(Modifier.align(Alignment.TopCenter).statusBarsPadding().padding(top = 54.dp).clip(RoundedCornerShape(10.dp)).background(Color.Black.copy(alpha = 0.3f))
                    .clickable { expanded = false }.padding(horizontal = 10.dp, vertical = 4.dp)) {
                    Icon(Icons.Filled.KeyboardArrowUp, null, tint = Color.White, modifier = Modifier.size(18.dp))
                }
            }
            Spacer(Modifier.height(12.dp))
            Column(Modifier.fillMaxWidth()) { bottom(false) }
        } else Box(Modifier.fillMaxWidth()) {
            if(!styled && storyUid!=null){
                Box(Modifier.matchParentSize().background(Brush.verticalGradient(listOf(p.a1.copy(alpha=.28f),p.bg))))
                if(!avatarUrl.isNullOrBlank())AsyncImage(avatarUrl,null,Modifier.matchParentSize().graphicsLayer{alpha=.32f}.blur(30.dp),contentScale=ContentScale.Crop)
                Box(Modifier.matchParentSize().background(Brush.verticalGradient(listOf(Color.Transparent,p.bg))))
            }
            ProfileStyleKt.Background(bg, pattern, status, 150.dp, Modifier.matchParentSize().clipToBounds())
            Column(Modifier.fillMaxWidth().statusBarsPadding().padding(bottom = if (styled) 20.dp else 6.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                Row(Modifier.fillMaxWidth().padding(horizontal = 6.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) { top(styled) }
                Box(contentAlignment=Alignment.Center){
                if(storyUid!=null){
                    val orbit=rememberInfiniteTransition(label="orbit")
                    val spin by orbit.animateFloat(-17f,7f,infiniteRepeatable(tween(7000),RepeatMode.Reverse),label="tilt")
                    Box(Modifier.width(262.dp).height(78.dp).graphicsLayer{rotationZ=spin}.border(1.dp,Color.White.copy(alpha=.5f),RoundedCornerShape(50)))
                    Box(Modifier.size(118.dp).border(2.dp,p.accent,CircleShape))
                }
                Box(Modifier.clip(CircleShape).clickable { if (!avatarUrl.isNullOrEmpty()) {
                    haptic.performHapticFeedback(androidx.compose.ui.hapticfeedback.HapticFeedbackType.TextHandleMove)
                    expanded = true
                } }) { Avatar(name, avatarUrl, color, 108.dp, online=subtitleAccent && storyUid!=null,storyUid = storyUid) }
                }
                Spacer(Modifier.height(12.dp))
                NameRow(name, status, premiumStar, verified, styled, 25, onStatus)
                if (subtitle.isNotEmpty()) Text(subtitle, color = if (styled) Color.White.copy(alpha = 0.85f) else if (subtitleAccent) p.a2 else p.muted, fontSize = 15.sp,
                    textAlign = TextAlign.Center, modifier = Modifier.padding(horizontal = 20.dp))
                Spacer(Modifier.height(12.dp))
                bottom(styled)
            }
        }
    }
}

@Composable
private fun NameRow(name: String, status: String?, premiumStar: Boolean, verified: Boolean, white: Boolean, size: Int, onStatus: (() -> Unit)?) {
    val p = P
    Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.padding(horizontal = 20.dp)) {
        Text(name, color = if (white) Color.White else p.text, fontWeight = FontWeight.Black, fontSize = size.sp, maxLines = 1, overflow = TextOverflow.Ellipsis, modifier = Modifier.weight(1f, fill = false))
        if (verified) Icon(Icons.Filled.Verified, null, tint = if (white) Color.White else p.a2, modifier = Modifier.padding(start = 5.dp).size((size * 0.75).dp))
        val m = Modifier.padding(start = 6.dp).clip(CircleShape).then(if (onStatus != null) Modifier.clickable { onStatus() } else Modifier).padding(2.dp)
        if (!status.isNullOrEmpty()) Box(m) { StatusEmoji(status, (size * 0.85).sp) }
        else if (premiumStar) Box(m) { Icon(Icons.Filled.Star, null, tint = if (white) Color.White else Color(0xFFFFB020), modifier = Modifier.size((size * 0.8).dp)) }
    }
}

// ---------------- музыка профиля ----------------

object ProfileMusic {
    var playing by mutableStateOf<String?>(null)
    private var mp: MediaPlayer? = null
    fun toggle(url: String) {
        if (playing == url) { stop(); return }
        stop()
        val src = ru.volshebnymir.lumo.core.Net.px(url) ?: url
        mp = MediaPlayer().apply {
            setDataSource(src)
            setOnPreparedListener { it.start() }
            setOnCompletionListener { playing = null }
            setOnErrorListener { _, _, _ -> playing = null; true }
            prepareAsync()
        }
        playing = url
    }
    fun stop() { runCatching { mp?.stop(); mp?.release() }; mp = null; playing = null }
}

@Composable
fun ProfileMusicRow(url: String, title: String, artist: String, light: Boolean, modifier: Modifier = Modifier) {
    val p = P
    val on = ProfileMusic.playing == url
    val tr = rememberInfiniteTransition(label = "wave")
    val w by tr.animateFloat(0f, 1f, infiniteRepeatable(tween(420), RepeatMode.Reverse), label = "w")
    DisposableEffect(url) { onDispose { if (ProfileMusic.playing == url) ProfileMusic.stop() } }
    Row(modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(if (light) Color.White.copy(alpha = 0.18f) else p.panel)
        .bouncy { ProfileMusic.toggle(url) }.padding(horizontal = 10.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(32.dp).clip(CircleShape).background(if (light) Color.White else p.a1), contentAlignment = Alignment.Center) {
            Icon(if (on) Icons.Filled.Pause else Icons.Filled.PlayArrow, null, tint = if (light) Color.Black else Color.White, modifier = Modifier.size(18.dp))
        }
        Column(Modifier.weight(1f).padding(horizontal = 10.dp)) {
            Text(title.ifEmpty { "Без названия" }, color = if (light) Color.White else p.text, fontWeight = FontWeight.SemiBold, fontSize = 15.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
            if (artist.isNotEmpty()) Text(artist, color = (if (light) Color.White else p.text).copy(alpha = 0.75f), fontSize = 13.sp, maxLines = 1)
        }
        Row(horizontalArrangement = Arrangement.spacedBy(2.dp), verticalAlignment = Alignment.CenterVertically, modifier = Modifier.height(18.dp)) {
            listOf(14, 8, 16, 10).forEachIndexed { i, hgt ->
                val f = if (on) (if (i % 2 == 0) w else 1f - w) else 0f
                Box(Modifier.width(3.dp).height((5 + (hgt - 5) * f).dp).clip(CircleShape).background(if (light) Color.White.copy(alpha = 0.85f) else p.a1))
            }
        }
        Icon(Icons.Filled.MusicNote, null, tint = if (light) Color.White.copy(alpha = 0.7f) else p.muted, modifier = Modifier.padding(start = 8.dp).size(16.dp))
    }
}

/** Строка редактирования: выбрать трек для профиля */
@Composable
fun ProfileMusicEditRow() {
    val p = P
    val ctx = LocalContext.current
    val scope = rememberCoroutineScope()
    var busy by remember { mutableStateOf(false) }
    val me = AppModel.me
    val pick = rememberLauncherForActivityResult(ActivityResultContracts.GetContent()) { u ->
        if (u != null) {
            busy = true
            scope.launch {
                val r = withContext(Dispatchers.IO) {
                    val data = runCatching { ctx.contentResolver.openInputStream(u)?.use { it.readBytes() } }.getOrNull()
                    val mmr = android.media.MediaMetadataRetriever()
                    val (t, a) = runCatching {
                        mmr.setDataSource(ctx, u)
                        (mmr.extractMetadata(android.media.MediaMetadataRetriever.METADATA_KEY_TITLE) ?: "") to (mmr.extractMetadata(android.media.MediaMetadataRetriever.METADATA_KEY_ARTIST) ?: "")
                    }.getOrDefault("" to "")
                    runCatching { mmr.release() }
                    var fname = ""
                    runCatching { ctx.contentResolver.query(u, null, null, null, null)?.use { c -> if (c.moveToFirst()) fname = c.getString(c.getColumnIndexOrThrow(android.provider.OpenableColumns.DISPLAY_NAME)) ?: "" } }
                    val ext = fname.substringAfterLast('.', "mp3").lowercase().takeIf { it in listOf("mp3", "m4a", "wav", "ogg") } ?: "mp3"
                    Triple(data, ext, (t.ifEmpty { fname.substringBeforeLast('.') }) to a)
                }
                val d = r.first
                if (d == null) AppModel.say("Не удалось открыть файл")
                else if (d.size > 15 * 1024 * 1024) AppModel.say("Файл больше 15 МБ")
                else AppModel.setProfileMusic(d, r.second, r.third.first, r.third.second)
                busy = false
            }
        }
    }
    Row(Modifier.fillMaxWidth().clickable { pick.launch("audio/*") }.padding(horizontal = 16.dp, vertical = 12.dp), verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(30.dp).clip(RoundedCornerShape(8.dp)).background(Color(0xFFFF2D55)), contentAlignment = Alignment.Center) {
            Icon(Icons.Filled.MusicNote, null, tint = Color.White, modifier = Modifier.size(18.dp))
        }
        Column(Modifier.weight(1f).padding(start = 14.dp)) {
            Text("Музыка профиля", color = p.text, fontSize = 16.sp)
            Text(if (me?.musicUrl == null) "Не выбрана" else me.musicTitle, color = p.muted, fontSize = 13.sp, maxLines = 1)
        }
        if (busy) CircularProgressIndicator(Modifier.size(20.dp), color = p.a1, strokeWidth = 2.dp)
        else if (me?.musicUrl != null) Icon(Icons.Filled.Cancel, null, tint = p.muted, modifier = Modifier.clip(CircleShape).clickable { busy = true; scope.launch { AppModel.setProfileMusic(null); busy = false } }.padding(4.dp))
    }
}

// ---------------- выбор оформления профиля ----------------

@Composable
fun ProfileStyleDialog(chatId: String? = null, onClose: () -> Unit) {
    val p = P
    val scope = rememberCoroutineScope()
    val me = AppModel.me
    val chat = chatId?.let { AppModel.chat(it) }
    var bg by remember { mutableStateOf(if (chatId == null) me?.profileBg else null) }
    var pattern by remember { mutableStateOf(if (chatId == null) me?.profilePattern else null) }
    var status by remember { mutableStateOf<String?>(null) }
    var pickStatus by remember { mutableStateOf(false) }
    var busy by remember { mutableStateOf(false) }
    val free = chatId != null || AppModel.isPremium
    LaunchedEffect(chatId) { if (chatId != null) AppModel.chatStyle(chatId)?.let { bg = it.bg; pattern = it.pattern; status = it.status } }
    val shownStatus = if (chatId != null) status else me?.emojiStatus
    if (pickStatus) EmojiPickerDialog(onPick = { status = it.ifEmpty { null } }) { pickStatus = false }
    Dialog(onClose, DialogProperties(usePlatformDefaultWidth = false)) {
        Column(Modifier.fillMaxWidth().padding(14.dp).clip(RoundedCornerShape(26.dp)).background(p.bg).verticalScroll(rememberScrollState())) {
            Box(Modifier.fillMaxWidth().height(230.dp)) {
                ProfileStyleKt.Background(bg, pattern, shownStatus, 105.dp, Modifier.matchParentSize())
                Column(Modifier.align(Alignment.Center), horizontalAlignment = Alignment.CenterHorizontally) {
                    Avatar(chat?.displayName ?: me?.name ?: "", chat?.displayAvatar ?: me?.avatarUrl, chat?.displayColor ?: me?.color ?: 0, 86.dp)
                    Spacer(Modifier.height(8.dp))
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text(chat?.displayName ?: me?.name ?: "", color = if (bg != null) Color.White else p.text, fontWeight = FontWeight.Black, fontSize = 20.sp, maxLines = 1)
                        if (!shownStatus.isNullOrEmpty()) Box(Modifier.padding(start = 6.dp)) { StatusEmoji(shownStatus, 18.sp) }
                    }
                }
            }
            if (chatId != null) {
                Row(Modifier.padding(horizontal = 14.dp, vertical = 10.dp).fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(p.panel).bouncy { pickStatus = true }.padding(14.dp),
                    verticalAlignment = Alignment.CenterVertically) {
                    if (!status.isNullOrEmpty()) StatusEmoji(status!!, 22.sp) else Icon(Icons.Filled.Block, null, tint = p.muted, modifier = Modifier.size(20.dp))
                    Spacer(Modifier.width(10.dp))
                    Text(if (status.isNullOrEmpty()) "Значок рядом с названием" else "Сменить значок рядом с названием", color = p.text, modifier = Modifier.weight(1f))
                    if (!status.isNullOrEmpty()) Text("Убрать", color = p.danger, modifier = Modifier.bouncy { status = null; if (pattern == "@status") pattern = null })
                }
            }
            Text("ЦВЕТ", color = p.muted, fontSize = 12.5.sp, modifier = Modifier.padding(start = 18.dp, top = 12.dp, bottom = 6.dp))
            Row(Modifier.padding(horizontal = 14.dp).horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                Box(Modifier.size(40.dp).clip(CircleShape).background(p.panel2).border(if (bg == null) 3.dp else 0.dp, p.a1, CircleShape).bouncy { bg = null }, contentAlignment = Alignment.Center) {
                    Icon(Icons.Filled.Block, null, tint = p.muted, modifier = Modifier.size(18.dp))
                }
                ProfileStyleKt.colors.forEachIndexed { i, _ ->
                    Box(Modifier.size(40.dp).clip(CircleShape).background(ProfileStyleKt.brush(i)!!).border(if (bg == i) 3.dp else 0.dp, Color.White, CircleShape).bouncy { bg = i })
                }
            }
            Text(if (chatId != null) "УЗОР" else "УЗОР · PREMIUM", color = p.muted, fontSize = 12.5.sp, modifier = Modifier.padding(start = 18.dp, top = 14.dp, bottom = 6.dp))
            val opts = buildList { add(null); if (!shownStatus.isNullOrEmpty()) add("@status"); addAll(ProfileStyleKt.patterns.map { it.first }) }
            opts.chunked(6).forEach { row ->
                Row(Modifier.padding(horizontal = 14.dp, vertical = 4.dp), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    row.forEach { o ->
                        Box(Modifier.size(46.dp).clip(RoundedCornerShape(12.dp)).background(if (pattern == o) p.a1.copy(alpha = 0.2f) else p.panel2)
                            .border(if (pattern == o) 2.dp else 0.dp, p.a1, RoundedCornerShape(12.dp))
                            .bouncy { if (o == null || free) pattern = o else AppModel.say("Узоры доступны в Lumo Premium") }, contentAlignment = Alignment.Center) {
                            when (o) {
                                null -> Icon(Icons.Filled.Block, null, tint = p.muted, modifier = Modifier.size(20.dp))
                                "@status" -> StatusEmoji(shownStatus ?: "", 20.sp)
                                else -> Icon(ProfileStyleKt.icon(o), null, tint = p.text, modifier = Modifier.size(22.dp))
                            }
                        }
                    }
                }
            }
            Spacer(Modifier.height(14.dp))
            Row(Modifier.padding(horizontal = 14.dp, vertical = 10.dp), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                Box(Modifier.weight(1f).height(48.dp).clip(RoundedCornerShape(24.dp)).background(p.panel2).bouncy(onClose), contentAlignment = Alignment.Center) { Text("Отмена", color = p.text, fontWeight = FontWeight.SemiBold) }
                Box(Modifier.weight(1f).height(48.dp).clip(RoundedCornerShape(24.dp)).background(p.accent).bouncy {
                    if (!busy) { busy = true; scope.launch {
                        val ok = if (chatId != null) AppModel.setChatStyle(chatId, bg, pattern, status) else AppModel.setProfileStyle(bg, pattern)
                        if (ok) { AppModel.say("Оформление сохранено"); onClose() }; busy = false } }
                }, contentAlignment = Alignment.Center) { if (busy) CircularProgressIndicator(Modifier.size(20.dp), color = Color.White, strokeWidth = 2.dp) else Text("Сохранить", color = Color.White, fontWeight = FontWeight.Bold) }
            }
        }
    }
}

// ---------------- публикации в профиле ----------------

@Composable
fun PostsGrid(items: List<JSONObject>, showPin: Boolean = false, open: (JSONObject) -> Unit) {
    items.chunked(3).forEach { row ->
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(2.dp)) {
            row.forEach { st ->
                val kind = st.optString("kind"); val url = st.optString("media_url")
                val thumb = if (kind == "video") st.optJSONObject("meta")?.optString("thumb")?.takeIf { it.isNotEmpty() } else url
                Box(Modifier.weight(1f).aspectRatio(9f / 16f).background(Color.Black).bouncy { open(st) }) {
                    if (thumb != null) AsyncImage(thumb, null, Modifier.fillMaxSize(), contentScale = ContentScale.Crop)
                    else Icon(Icons.Filled.PlayCircle, null, tint = Color.White.copy(alpha = 0.6f), modifier = Modifier.align(Alignment.Center))
                    Row(Modifier.align(Alignment.BottomStart).padding(6.dp), verticalAlignment = Alignment.CenterVertically) {
                        if (kind == "video") Icon(Icons.Filled.PlayArrow, null, tint = Color.White, modifier = Modifier.size(14.dp))
                        val v = st.optInt("views", 0)
                        if (v > 0) { Icon(Icons.Filled.Visibility, null, tint = Color.White, modifier = Modifier.size(13.dp)); Text(" $v", color = Color.White, fontSize = 11.sp, fontWeight = FontWeight.Bold) }
                    }
                    if (showPin && st.optBoolean("pinned")) Icon(Icons.Filled.PushPin, null, tint = Color.White,
                        modifier = Modifier.align(Alignment.TopEnd).padding(5.dp).size(20.dp).clip(CircleShape).background(Color.Black.copy(alpha = 0.45f)).padding(3.dp))
                }
            }
            repeat(3 - row.size) { Spacer(Modifier.weight(1f)) }
        }
        Spacer(Modifier.height(2.dp))
    }
}

/** Просмотр публикации на весь экран; владелец может убрать её из профиля или удалить */
@Composable
fun PostViewer(st: JSONObject, mine: Boolean, onClose: () -> Unit) {
    val ctx = LocalContext.current
    val scope = rememberCoroutineScope()
    var pinned by remember { mutableStateOf(st.optBoolean("pinned", true)) }
    var menu by remember { mutableStateOf(false) }
    var confirm by remember { mutableStateOf(false) }
    val id = st.optInt("id")
    BackHandler { onClose() }
    Dialog(onClose, DialogProperties(usePlatformDefaultWidth = false, decorFitsSystemWindows = false)) {
        Box(Modifier.fillMaxSize().background(Color.Black)) {
            if (st.optString("kind") == "video") {
                val player = remember(id) {
                    ru.volshebnymir.lumo.core.LumoPlayer.build(ctx).apply {
                        setMediaItem(androidx.media3.common.MediaItem.fromUri(ru.volshebnymir.lumo.core.Net.px(st.optString("media_url")) ?: st.optString("media_url"))); prepare(); playWhenReady = true
                    }
                }
                DisposableEffect(id) { onDispose { player.release() } }
                androidx.compose.ui.viewinterop.AndroidView({ c -> androidx.media3.ui.PlayerView(c).apply { useController = false; this.player = player } }, Modifier.fillMaxSize())
            } else AsyncImage(st.optString("media_url"), null, Modifier.fillMaxSize(), contentScale = ContentScale.Fit)
            Row(Modifier.fillMaxWidth().statusBarsPadding().padding(8.dp), verticalAlignment = Alignment.CenterVertically) {
                Text(ru.volshebnymir.lumo.core.Fmt.listTime(st.date("created_at")), color = Color.White, fontWeight = FontWeight.SemiBold, modifier = Modifier.weight(1f).padding(start = 8.dp))
                if (mine) Box {
                    RoundIcon(Icons.Filled.MoreHoriz, tint = Color.White) { menu = true }
                    LumoMenu(menu, { menu = false }) {
                        LumoMenuItem(text = { Text(if (pinned) "Убрать из профиля" else "Опубликовать в профиле") },
                            leadingIcon = { Icon(Icons.Filled.PushPin, null) }, onClick = { menu = false; scope.launch { AppModel.setStoryPinned(id, !pinned); pinned = !pinned } })
                        LumoMenuItem(text = { Text("Удалить", color = P.danger) }, leadingIcon = { Icon(Icons.Filled.Delete, null, tint = P.danger) },
                            onClick = { menu = false; confirm = true })
                    }
                }
                RoundIcon(Icons.Filled.Close, tint = Color.White) { onClose() }
            }
            val cap = st.optString("caption")
            if (cap.isNotEmpty() && cap != "null") Text(cap, color = Color.White, textAlign = TextAlign.Center, modifier = Modifier.align(Alignment.BottomCenter).fillMaxWidth()
                .background(Brush.verticalGradient(listOf(Color.Transparent, Color.Black.copy(alpha = 0.6f)))).navigationBarsPadding().padding(16.dp))
        }
    }
    if (confirm) LumoAlert(onDismissRequest = { confirm = false }, title = { Text("Удалить историю навсегда?") },
        confirmButton = { TextButton({ confirm = false; scope.launch { runCatching { ru.volshebnymir.lumo.core.Api.rpc("lm_story_delete", ru.volshebnymir.lumo.core.jsonOf("p_id" to id)) }; AppModel.loadStories(); AppModel.loadMe(); onClose() } }) { Text("Удалить", color = P.danger) } },
        dismissButton = { TextButton({ confirm = false }) { Text("Отмена") } })
}

/** Вкладка «Публикации» профиля */
@Composable
fun ProfilePostsTab(userId: String) {
    val p = P
    var posts by remember(userId) { mutableStateOf<List<JSONObject>?>(null) }
    var open by remember { mutableStateOf<JSONObject?>(null) }
    var rev by remember { mutableIntStateOf(0) }
    LaunchedEffect(userId, rev) { posts = AppModel.profilePosts(userId) }
    val l = posts
    when {
        l == null -> Box(Modifier.fillMaxWidth().height(100.dp), contentAlignment = Alignment.Center) { CircularProgressIndicator(color = p.a1, modifier = Modifier.size(26.dp)) }
        l.isEmpty() -> Column(Modifier.fillMaxWidth().padding(24.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            Icon(Icons.Filled.GridOn, null, tint = p.muted, modifier = Modifier.size(30.dp))
            Text(if (userId == AppModel.myId) "Опубликуйте историю в профиле — она останется здесь" else "Пока нет публикаций", color = p.muted, textAlign = TextAlign.Center, modifier = Modifier.padding(top = 6.dp))
        }
        else -> Column(Modifier.padding(horizontal = 14.dp).clip(RoundedCornerShape(14.dp))) { PostsGrid(l) { open = it } }
    }
    open?.let { PostViewer(it, userId == AppModel.myId) { open = null; rev++ } }
}

/** Экран «Архив историй» / «Опубликованные истории» */
@Composable
fun StoryArchiveScreen(postsOnly: Boolean, onClose: () -> Unit) {
    val p = P
    val ctx = LocalContext.current
    val scope = rememberCoroutineScope()
    var items by remember { mutableStateOf<List<JSONObject>?>(null) }
    var open by remember { mutableStateOf<JSONObject?>(null) }
    var stats by remember { mutableStateOf<JSONObject?>(null) }
    var viewers by remember { mutableStateOf<List<JSONObject>?>(null) }
    var rev by remember { mutableIntStateOf(0) }
    var tab by remember { mutableIntStateOf(if (postsOnly) 0 else 1) }
    var filter by remember { mutableIntStateOf(0) }
    var query by remember { mutableStateOf("") }
    var sortViews by remember { mutableStateOf(false) }
    var selecting by remember { mutableStateOf(false) }
    var selected by remember { mutableStateOf(setOf<Int>()) }
    var deleteIds by remember { mutableStateOf(listOf<Int>()) }
    var menu by remember { mutableStateOf(false) }
    LaunchedEffect(rev) {
        items = (AppModel.storyArchive() + AppModel.profilePosts(AppModel.myId ?: "")).distinctBy { it.optInt("id") }
    }
    fun active(st: JSONObject): Boolean = if (!st.isNull("expires_at") && st.optString("expires_at").isNotBlank()) {
        (st.date("expires_at")?.time ?: 0L) > System.currentTimeMillis()
    } else AppModel.stories.firstOrNull { it.userId == AppModel.myId }?.items?.any { it.id == st.optInt("id") } == true
    val l = items?.filter { st ->
        (if (tab == 0) active(st) else !active(st)) &&
        (filter == 0 || (if (filter == 1) st.optString("kind") != "video" else st.optString("kind") == "video")) &&
        (query.isBlank() || st.optString("caption").contains(query, true) || st.optString("created_at").contains(query, true))
    }?.sortedWith(compareByDescending<JSONObject> { it.optBoolean("pinned") }.thenByDescending { if (sortViews) it.optInt("views").toLong() else it.date("created_at")?.time ?: 0L })
    BackHandler { if (selecting) { selecting = false; selected = emptySet() } else onClose() }
    Column(Modifier.fillMaxSize().background(p.bg).clickable(remember { MutableInteractionSource() }, null) {}.statusBarsPadding().navigationBarsPadding().padding(horizontal = 12.dp)) {
        Row(Modifier.fillMaxWidth().padding(vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
            RoundIcon(Icons.Filled.Close) { onClose() }
            Text(if (selecting) "Выбрано: ${selected.size}" else "Мои истории", color = p.text, fontWeight = FontWeight.Bold, fontSize = 20.sp, modifier = Modifier.weight(1f).padding(start = 12.dp))
            Box {
                RoundIcon(Icons.Filled.MoreHoriz) { menu = true }
                LumoMenu(menu, { menu = false }) {
                    LumoMenuItem(text = { Text(if (selecting) "Отменить выбор" else "Выбрать несколько") }, onClick = { menu = false; selecting = !selecting; selected = emptySet() })
                    LumoMenuItem(text = { Text("Создать историю") }, onClick = { menu = false; onClose(); Ui.addStory = true })
                }
            }
        }
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(4.dp)) {
            listOf("Активные", "Архив", "Черновики").forEachIndexed { i, t ->
                Box(Modifier.weight(1f).clip(RoundedCornerShape(13.dp)).background(if (tab == i) p.a1.copy(alpha = .22f) else p.panel).bouncy { tab = i; selected = emptySet() }.padding(vertical = 11.dp), contentAlignment = Alignment.Center) {
                    Text(t, color = if (tab == i) p.a1 else p.muted, fontWeight = FontWeight.SemiBold, fontSize = 12.sp)
                }
            }
        }
        Spacer(Modifier.height(10.dp))
        if (tab == 2) {
            Column(Modifier.fillMaxWidth().padding(24.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(14.dp)) {
                Icon(Icons.Filled.Edit, null, tint = p.a1, modifier = Modifier.size(42.dp))
                Text(if (StoryVideoDraft.exists(ctx, AppModel.myId)) "Черновик видео сохранён" else "Нет сохранённых черновиков", color = p.text)
                GradientButton("Открыть редактор") { onClose(); Ui.addStory = true }
            }
        } else {
            androidx.compose.material3.OutlinedTextField(
                value = query, onValueChange = { query = it }, singleLine = true,
                placeholder = { Text("Поиск по историям", color = p.muted) },
                leadingIcon = { Icon(Icons.Filled.Search, null, tint = p.muted) },
                modifier = Modifier.fillMaxWidth(), shape = RoundedCornerShape(14.dp)
            )
            Spacer(Modifier.height(7.dp))
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                listOf("Все", "Фото", "Видео").forEachIndexed { i, t -> Pill(t, filter == i) { filter = i } }
                Spacer(Modifier.weight(1f))
                TextButton({ sortViews = !sortViews }) { Text(if (sortViews) "По просмотрам" else "По дате", color = p.a1, fontSize = 12.sp) }
            }
            Row(Modifier.fillMaxWidth().padding(vertical = 8.dp)) { Text(if (tab == 0) "Сейчас опубликовано" else "Прошлые истории", color = p.text, fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f)); Text("${l?.size ?: 0}", color = p.muted) }
            LazyColumn(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(9.dp)) {
                if (l == null) item { Box(Modifier.fillMaxWidth().padding(40.dp), contentAlignment = Alignment.Center) { CircularProgressIndicator(color = p.a1) } }
                else if (l.isEmpty()) item { Text("Историй пока нет", color = p.muted, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth().padding(40.dp)) }
                else items(l.chunked(2)) { row ->
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(9.dp)) {
                        row.forEach { st ->
                            val id = st.optInt("id")
                            val kind = st.optString("kind")
                            val thumb = if (kind == "video") st.optJSONObject("meta")?.optString("thumb") else st.optString("media_url")
                            var cardMenu by remember(id) { mutableStateOf(false) }
                            Box(Modifier.weight(1f).aspectRatio(.79f).clip(RoundedCornerShape(18.dp)).background(Color.Black).border(if (id in selected) 2.dp else 0.dp, if (id in selected) p.a1 else Color.Transparent, RoundedCornerShape(18.dp)).bouncy {
                                if (selecting) selected = if (id in selected) selected - id else selected + id else open = st
                            }) {
                                if (!thumb.isNullOrBlank()) AsyncImage(thumb, null, Modifier.fillMaxSize(), contentScale = ContentScale.Crop)
                                else Icon(if (kind == "video") Icons.Filled.PlayCircle else Icons.Filled.Photo, null, tint = Color.White, modifier = Modifier.align(Alignment.Center))
                                Box(Modifier.fillMaxSize().background(Brush.verticalGradient(listOf(Color.Transparent, Color.Transparent, Color.Black.copy(alpha = .88f)))))
                                Text(if (active(st)) "Активна" else "Архив", color = Color.White, fontSize = 10.sp, modifier = Modifier.align(Alignment.TopStart).padding(8.dp).clip(CircleShape).background(Color.Black.copy(alpha = .52f)).padding(6.dp))
                                Box(Modifier.align(Alignment.TopEnd).padding(6.dp)) {
                                    if (selecting) Icon(if (id in selected) Icons.Filled.CheckCircle else Icons.Filled.RadioButtonUnchecked, null, tint = Color.White, modifier = Modifier.padding(6.dp))
                                    else {
                                        RoundIcon(Icons.Filled.MoreHoriz, size = 32.dp, tint = Color.White, bg = Color.Black.copy(alpha = .5f)) { cardMenu = true }
                                        LumoMenu(cardMenu, { cardMenu = false }) {
                                            LumoMenuItem(text = { Text("Открыть") }, onClick = { cardMenu = false; open = st })
                                            LumoMenuItem(text = { Text("Статистика") }, onClick = { cardMenu = false; viewers = null; stats = st })
                                            LumoMenuItem(text = { Text(if (st.optBoolean("pinned")) "Убрать из профиля" else "Закрепить в профиле") }, onClick = { cardMenu = false; scope.launch { AppModel.setStoryPinned(id, !st.optBoolean("pinned")); rev++ } })
                                            LumoMenuItem(text = { Text("Удалить", color = p.danger) }, onClick = { cardMenu = false; deleteIds = listOf(id) })
                                        }
                                    }
                                }
                                Column(Modifier.align(Alignment.BottomStart).padding(10.dp)) {
                                    val caption = st.optString("caption").takeUnless { it == "null" }.orEmpty()
                                    if (caption.isNotEmpty()) Text(caption, color = Color.White, maxLines = 1, fontWeight = FontWeight.SemiBold, overflow = TextOverflow.Ellipsis)
                                    Text(ru.volshebnymir.lumo.core.Fmt.listTime(st.date("created_at")), color = Color.White.copy(alpha = .8f), fontSize = 11.sp)
                                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(5.dp)) {
                                        Icon(Icons.Filled.Visibility, null, tint = Color.White, modifier = Modifier.size(14.dp)); Text("${st.optInt("views")}", color = Color.White, fontSize = 12.sp)
                                        if (st.optBoolean("pinned")) Icon(Icons.Filled.PushPin, null, tint = Color.White, modifier = Modifier.size(14.dp))
                                        if (kind == "video") Icon(Icons.Filled.PlayArrow, null, tint = Color.White, modifier = Modifier.size(14.dp))
                                    }
                                }
                            }
                        }
                        repeat(2-row.size) { Spacer(Modifier.weight(1f)) }
                    }
                }
            }
            if (selecting && selected.isNotEmpty()) Row(Modifier.fillMaxWidth().padding(vertical = 6.dp).clip(RoundedCornerShape(18.dp)).background(p.panel), horizontalArrangement = Arrangement.SpaceEvenly) {
                TextButton({ val ids = selected; scope.launch { ids.forEach { AppModel.setStoryPinned(it, true) }; selected = emptySet(); selecting = false; rev++ } }) { Text("Закрепить", color = p.a1) }
                TextButton({ deleteIds = selected.toList() }) { Text("Удалить", color = p.danger) }
            }
        }
    }
    open?.let { PostViewer(it, true) { open = null; rev++ } }
    stats?.let { st ->
        LaunchedEffect(st.optInt("id")) {
            viewers = runCatching { (ru.volshebnymir.lumo.core.Api.rpc("lm_story_viewers", ru.volshebnymir.lumo.core.jsonOf("p_id" to st.optInt("id"))) as? org.json.JSONArray)?.let { arr -> (0 until arr.length()).mapNotNull { arr.optJSONObject(it) } }.orEmpty() }.getOrDefault(emptyList())
        }
        LumoAlert(onDismissRequest = { stats = null }, title = { Text("Статистика истории") }, confirmButton = { TextButton({ stats = null }) { Text("Закрыть") } }, text = {
            Column(Modifier.heightIn(max = 430.dp).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(9.dp)) {
                Text("${st.optInt("views")} просмотров", fontSize = 24.sp, fontWeight = FontWeight.Bold, color = p.text)
                val v = viewers
                if (v == null) CircularProgressIndicator(color = p.a1) else {
                    Text("${v.count { !it.isNull("reaction") && it.optString("reaction").isNotBlank() }} реакций зрителей", color = p.muted)
                    val dates = v.mapNotNull { it.date("viewed_at")?.time }.sorted()
                    if (dates.isNotEmpty()) {
                        val span = (dates.last() - dates.first()).coerceAtLeast(1)
                        val bins = (0..5).map { b -> dates.count { ((it - dates.first()) * 6 / span).toInt().coerceIn(0,5) == b } }
                        Text("Динамика просмотров", fontWeight = FontWeight.Bold)
                        Row(Modifier.fillMaxWidth().height(80.dp), verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                            bins.forEach { n -> Box(Modifier.weight(1f).height((n.toFloat() / (bins.maxOrNull() ?: 1).coerceAtLeast(1) * 76).coerceAtLeast(3f).dp).clip(RoundedCornerShape(5.dp)).background(p.a1)) }
                        }
                    }
                    Text("Кто посмотрел", fontWeight = FontWeight.Bold)
                    if (v.isEmpty()) Text("Нет доступных данных о зрителях", color = p.muted)
                    v.forEach { r -> Row(verticalAlignment = Alignment.CenterVertically) {
                        Avatar(r.optString("name"), r.optString("avatar_url").ifBlank { null }, r.optInt("color"), 38.dp)
                        Text(r.optString("name"), modifier = Modifier.weight(1f).padding(start = 8.dp))
                        if (!r.isNull("reaction")) Text(r.optString("reaction"))
                    } }
                }
            }
        })
    }
    if (deleteIds.isNotEmpty()) LumoAlert(onDismissRequest = { deleteIds = emptyList() }, title = { Text("Удалить истории навсегда?") },
        confirmButton = { TextButton({ val ids = deleteIds; deleteIds = emptyList(); scope.launch { ids.forEach { id -> runCatching { ru.volshebnymir.lumo.core.Api.rpc("lm_story_delete", ru.volshebnymir.lumo.core.jsonOf("p_id" to id)) } }; AppModel.loadStories(); AppModel.loadMe(); selected = emptySet(); selecting = false; rev++ } }) { Text("Удалить", color = p.danger) } },
        dismissButton = { TextButton({ deleteIds = emptyList() }) { Text("Отмена") } })
}

// ---------------- «Поделиться историей» ----------------

private val SBG = Color(0xFF121217)
private val SPANEL = Color(0xFF212128)
private val SBLUE = Color(0xFF8465E6)

@Composable
fun PeoplePickDialog(title: String, initial: Set<String>, onDone: (Set<String>) -> Unit, onDismiss: () -> Unit) {
    val p = P
    var sel by remember { mutableStateOf(initial) }
    val people = AppModel.contacts.toList()
    LumoAlert(onDismissRequest = onDismiss, containerColor = p.panel,
        title = { Text(title, color = p.text) },
        text = {
            if (people.isEmpty()) Text("В контактах пока никого", color = p.muted)
            else LazyColumn(Modifier.heightIn(max = 400.dp)) {
                items(people) { id ->
                    val pr = AppModel.profiles[id]
                    Row(Modifier.fillMaxWidth().bouncy { sel = if (id in sel) sel - id else sel + id }.padding(vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                        Avatar(AppModel.displayName(id), pr?.avatarUrl, pr?.color ?: 0, 38.dp)
                        Text(AppModel.displayName(id), color = p.text, modifier = Modifier.weight(1f).padding(start = 10.dp), maxLines = 1, overflow = TextOverflow.Ellipsis)
                        Checkbox(id in sel, { sel = if (id in sel) sel - id else sel + id })
                    }
                }
            }
        },
        confirmButton = { TextButton({ onDone(sel) }) { Text("Готово", color = p.a1) } },
        dismissButton = { TextButton(onDismiss) { Text("Отмена", color = p.muted) } })
}

class StoryShareState {
    var choice by mutableStateOf("all")
    var excl by mutableStateOf(setOf<String>())
    var sel by mutableStateOf(setOf<String>())
    var pinned by mutableStateOf(true)
    var shots by mutableStateOf(true)
    var hours by mutableIntStateOf(24)
    /** в формат сервера: аудитория и список */
    fun resolve(): Pair<String, List<String>> = when (choice) {
        "contacts" -> "contacts" to excl.toList()
        "close" -> "close" to emptyList()
        "only" -> "only" to sel.toList()
        else -> if (excl.isEmpty()) "all" to emptyList() else "except" to excl.toList()
    }
}

@Composable
fun StoryShareScreen(st: StoryShareState, busy: Boolean, onBack: () -> Unit, onPublish: () -> Unit) {
    val scope = rememberCoroutineScope()
    var pick by remember { mutableStateOf<String?>(null) }
    var close by remember { mutableStateOf(setOf<String>()) }
    LaunchedEffect(Unit) { close = AppModel.closeFriends() }
    BackHandler { onBack() }
    val me = AppModel.me
    Box(Modifier.fillMaxSize().background(SBG).clickable(remember { MutableInteractionSource() }, null) {}) {
        Column(Modifier.fillMaxSize().statusBarsPadding().verticalScroll(rememberScrollState()).padding(horizontal = 16.dp)) {
            Box(Modifier.fillMaxWidth().padding(vertical = 8.dp)) {
                Box(Modifier.size(34.dp).clip(CircleShape).background(Color.White.copy(alpha = 0.12f)).bouncy(onBack), contentAlignment = Alignment.Center) {
                    Icon(Icons.Filled.Close, null, tint = Color.White, modifier = Modifier.size(18.dp))
                }
                Text("Поделиться историей", color = Color.White, fontWeight = FontWeight.Bold, fontSize = 17.sp, modifier = Modifier.align(Alignment.Center))
            }
            Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(14.dp)).background(SPANEL).padding(12.dp), verticalAlignment = Alignment.CenterVertically) {
                Avatar(me?.name ?: "", me?.avatarUrl, me?.color ?: 0, 40.dp)
                Column(Modifier.padding(start = 12.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text(me?.name ?: "", color = Color.White, fontWeight = FontWeight.SemiBold)
                        if (me?.premium == true) { if (!me.emojiStatus.isNullOrEmpty()) StatusEmoji(me.emojiStatus, 15.sp, Modifier.padding(start = 4.dp)) else Icon(Icons.Filled.Star, null, tint = SBLUE, modifier = Modifier.padding(start = 4.dp).size(14.dp)) }
                    }
                    Text("личный аккаунт", color = Color.White.copy(alpha = 0.55f), fontSize = 13.sp)
                }
            }
            Text("КТО ВИДИТ ЭТУ ИСТОРИЮ", color = Color.White.copy(alpha = 0.55f), fontSize = 12.5.sp, modifier = Modifier.padding(start = 14.dp, top = 18.dp, bottom = 6.dp))
            Column(Modifier.clip(RoundedCornerShape(14.dp)).background(SPANEL)) {
                AudRow(st, "all", Icons.Filled.Campaign, Color(0xFF2F8CFF), "Все", if (st.choice == "all" && st.excl.isNotEmpty()) "кроме ${st.excl.size} чел." else "добавить исключения") { pick = "excl" }
                AudRow(st, "contacts", Icons.Filled.Person, Color(0xFF9B5CFF), "Мои контакты", if (st.choice == "contacts" && st.excl.isNotEmpty()) "кроме ${st.excl.size} чел." else "добавить исключения") { pick = "excl" }
                AudRow(st, "close", Icons.Filled.Star, Color(0xFF34C759), "Близкие друзья", if (close.isEmpty()) "выбрать" else "${close.size} чел. · изменить") { pick = "close" }
                AudRow(st, "only", Icons.Filled.Group, Color(0xFFFF9500), "Выбранные пользователи", if (st.sel.isEmpty()) "выбрать" else "${st.sel.size} чел. · изменить", last = true) { pick = "only" }
            }
            Text("Выберите пользователей, которые не будут видеть Вашу историю.", color = Color.White.copy(alpha = 0.55f), fontSize = 12.5.sp, modifier = Modifier.padding(14.dp, 6.dp))
            Column(Modifier.padding(top = 8.dp).clip(RoundedCornerShape(14.dp)).background(SPANEL)) {
                ToggleRow("Разрешить снимки экрана", st.shots) { st.shots = it }
                Box(Modifier.padding(start = 14.dp).fillMaxWidth().height(1.dp).background(Color.White.copy(alpha = 0.08f)))
                ToggleRow("Опубликовать в моём профиле", st.pinned) { st.pinned = it }
            }
            Text("История в профиле останется после 24 часов. Её смогут увидеть только те, кого Вы выбрали выше.", color = Color.White.copy(alpha = 0.55f), fontSize = 12.5.sp, modifier = Modifier.padding(14.dp, 6.dp))
            Row(Modifier.padding(top = 8.dp).fillMaxWidth().clip(RoundedCornerShape(14.dp)).background(SPANEL).padding(horizontal = 14.dp, vertical = 14.dp), verticalAlignment = Alignment.CenterVertically) {
                Text("Срок", color = Color.White, modifier = Modifier.weight(1f))
                listOf(24 to "24 ч", 48 to "48 ч", 72 to "3 дня", 168 to "7 дней").forEach { (h, t) ->
                    Text(t, color = if (st.hours == h) Color.White else SBLUE, fontSize = 13.5.sp, fontWeight = FontWeight.SemiBold,
                        modifier = Modifier.padding(start = 4.dp).clip(RoundedCornerShape(10.dp)).background(if (st.hours == h) SBLUE else Color.Transparent)
                            .clickable { if (h == 24 || AppModel.isPremium) st.hours = h else AppModel.say("Дольше 24 часов — в Lumo Premium") }.padding(horizontal = 8.dp, vertical = 5.dp))
                }
            }
            Spacer(Modifier.height(110.dp))
        }
        Box(Modifier.align(Alignment.BottomCenter).fillMaxWidth().background(SBG.copy(alpha = 0.96f)).navigationBarsPadding().padding(16.dp)) {
            val ok = !(st.choice == "only" && st.sel.isEmpty())
            StoryPublishBar(busy, AppModel.storyUpload, ok) { if (ok && !busy) onPublish() }
        }
    }
    when (pick) {
        "excl" -> PeoplePickDialog("Скрыть от", st.excl, { st.excl = it; pick = null }) { pick = null }
        "only" -> PeoplePickDialog("Кто увидит", st.sel, { st.sel = it; st.choice = "only"; pick = null }) { pick = null }
        "close" -> PeoplePickDialog("Близкие друзья", close, { close = it; pick = null; scope.launch { AppModel.setCloseFriends(it) } }) { pick = null }
    }
}

@Composable
private fun AudRow(st: StoryShareState, key: String, icon: ImageVector, tint: Color, title: String, sub: String, last: Boolean = false, subTap: () -> Unit) {
    Column {
        Row(Modifier.fillMaxWidth().clickable { st.choice = key; if (key == "only" && st.sel.isEmpty()) subTap() }.padding(horizontal = 12.dp, vertical = 9.dp), verticalAlignment = Alignment.CenterVertically) {
            Icon(if (st.choice == key) Icons.Filled.CheckCircle else Icons.Filled.RadioButtonUnchecked, null, tint = if (st.choice == key) SBLUE else Color.White.copy(alpha = 0.3f), modifier = Modifier.size(24.dp))
            Box(Modifier.padding(start = 12.dp).size(38.dp).clip(CircleShape).background(tint), contentAlignment = Alignment.Center) { Icon(icon, null, tint = Color.White, modifier = Modifier.size(20.dp)) }
            Column(Modifier.padding(start = 12.dp)) {
                Text(title, color = Color.White, fontWeight = FontWeight.Medium, fontSize = 16.sp)
                Text("$sub ›", color = SBLUE, fontSize = 13.sp, modifier = Modifier.clickable { subTap() })
            }
        }
        if (!last) Box(Modifier.padding(start = 96.dp).fillMaxWidth().height(1.dp).background(Color.White.copy(alpha = 0.08f)))
    }
}

@Composable
private fun ToggleRow(t: String, v: Boolean, f: (Boolean) -> Unit) {
    Row(Modifier.fillMaxWidth().clickable { f(!v) }.padding(horizontal = 14.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
        Text(t, color = Color.White, modifier = Modifier.weight(1f))
        Switch(v, f, colors = SwitchDefaults.colors(checkedTrackColor = Color(0xFF34C759), checkedThumbColor = Color.White))
    }
}

/** Кадр из видео для превью публикации */
fun videoThumb(ctx: android.content.Context, uri: android.net.Uri): ByteArray? = runCatching {
    val mmr = android.media.MediaMetadataRetriever()
    mmr.setDataSource(ctx, uri)
    val bmp = mmr.getFrameAtTime(100_000) ?: return null
    mmr.release()
    val scale = 540f / maxOf(bmp.width, 1)
    val b = if (scale < 1f) android.graphics.Bitmap.createScaledBitmap(bmp, (bmp.width * scale).toInt(), (bmp.height * scale).toInt(), true) else bmp
    java.io.ByteArrayOutputStream().also { b.compress(android.graphics.Bitmap.CompressFormat.JPEG, 72, it) }.toByteArray()
}.getOrNull()


/** Кнопка публикации: во время загрузки заливается слева направо, показывает проценты, потом «Публикуем…» */
@Composable
fun StoryPublishBar(busy: Boolean, progress: Float?, enabled: Boolean, onClick: () -> Unit) {
    val p = (progress ?: if (busy) 1f else 0f).coerceIn(0f, 1f)
    val anim by animateFloatAsState(p, tween(250), label = "pub")
    val done = busy && (progress == null || p >= 0.95f)
    val tr = rememberInfiniteTransition(label = "sh")
    val sh by tr.animateFloat(-0.3f, 1.3f, infiniteRepeatable(tween(1300, easing = LinearEasing)), label = "shx")
    BoxWithConstraints(Modifier.fillMaxWidth().height(52.dp).clip(RoundedCornerShape(26.dp))
        .background(if (busy) SBLUE.copy(alpha = 0.35f) else SBLUE.copy(alpha = if (enabled) 1f else 0.5f)).bouncy(onClick)) {
        if (busy) {
            val w = maxWidth
            Box(Modifier.fillMaxHeight().width(maxOf(52.dp, w * anim)).clip(RoundedCornerShape(26.dp)).background(SBLUE)) {
                Box(Modifier.fillMaxHeight().width(80.dp).offset(x = w * sh - 40.dp)
                    .background(Brush.horizontalGradient(listOf(Color.Transparent, Color.White.copy(alpha = 0.35f), Color.Transparent))))
            }
        }
        Row(Modifier.align(Alignment.Center), verticalAlignment = Alignment.CenterVertically) {
            if (done) { CircularProgressIndicator(Modifier.size(18.dp), color = Color.White, strokeWidth = 2.dp); Spacer(Modifier.width(8.dp)) }
            Text(if (!busy) "Опубликовать историю" else if (done) "Публикуем…" else "Загрузка ${(p * 100 / 0.95f).toInt().coerceAtMost(100)}%",
                color = Color.White, fontWeight = FontWeight.SemiBold, fontSize = 17.sp)
        }
    }
}
