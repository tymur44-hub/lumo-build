package ru.volshebnymir.lumo.ui

import androidx.compose.animation.core.*
import androidx.compose.foundation.Canvas
import androidx.compose.material.icons.filled.Star
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.composed
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import ru.volshebnymir.lumo.core.AppModel
import ru.volshebnymir.lumo.core.RemoteConfig
import kotlin.math.cos
import kotlin.math.sin

/**
 * Временная тема «Vice Nights» (до 1 декабря): закат над океаном, неон, пальмы.
 * Основные формы Lumo остаются — тема только добавляет краски.
 * Включает и выключает сервер (look.event), пользователь может отключить её в «Оформлении».
 */
object Vice {
    val pink get() = color("a1", 0xFFFF4F8B); val orange get() = color("a2", 0xFFFF8A3D); val sun get() = color("badge", 0xFFFFD36B)
    val teal = Color(0xFF2FD6D0); val night = Color(0xFF140A2E)
    val outBrush get() = Brush.linearGradient(listOf(pink, orange))
    val generic get() = RemoteConfig.eventDesign != null
    val title get() = RemoteConfig.eventTitle
    val description get() = if (generic) RemoteConfig.eventDescription else "Закат, неон и пальмы"
    fun color(key: String, fallback: Long) = Color(RemoteConfig.eventColor(key) ?: fallback)
    private val prefs get() = AppModel.ctx.getSharedPreferences("lumo_vice", android.content.Context.MODE_PRIVATE)
    private var offRevision by mutableIntStateOf(0)
    private val offKey get() = RemoteConfig.eventTheme?.takeIf { it != "vice" }?.let { "event_off_$it" } ?: "off"
    val off: Boolean get() { val revision = offRevision; return runCatching { prefs.getBoolean(offKey, false) }.getOrDefault(false) }
    fun changeOff(v: Boolean) { runCatching { prefs.edit().putBoolean(offKey, v).apply() }; offRevision++ }
    val available: Boolean get() = RemoteConfig.eventTheme == "vice" || generic
    val on: Boolean get() = available && !off
    /** узкий жирный шрифт заголовков */
    val titleFont = FontFamily(android.graphics.Typeface.create("sans-serif-condensed", android.graphics.Typeface.BOLD))
}

/** Небо на закате за шапкой списка чатов: градиент, солнце, город и пальмы, плавно уходит в фон */
fun Modifier.viceSky(height: androidx.compose.ui.unit.Dp = 240.dp): Modifier = composed {
    if (Vice.generic) {
        val aurora = RemoteConfig.eventTheme == "aurora"
        val phase by rememberInfiniteTransition(label = "auroraHeader").animateFloat(0f, (2 * Math.PI).toFloat(), infiniteRepeatable(tween(16000, easing = LinearEasing)), label = "phase")
        val painter = coil.compose.rememberAsyncImagePainter(RemoteConfig.eventImage("header") ?: RemoteConfig.eventImage("wall"))
        val bg = P.bg
        val start = Vice.color("bg", 0xFF101A32); val end = Vice.color("end", 0xFF243B59)
        return@composed drawBehind {
            val h = height.toPx().coerceAtMost(size.height)
            if (h > 0) {
                drawRect(Brush.verticalGradient(listOf(start, end), endY = h), size = Size(size.width, h))
                with(painter) { draw(Size(size.width, h)) }
                if (aurora) drawAurora(size.width, h, phase)
                drawRect(Brush.verticalGradient(listOf(Color.Transparent, bg), startY = h * 0.65f, endY = h), size = Size(size.width, h))
            }
        }
    }
    val t by rememberInfiniteTransition(label = "vice").animateFloat(0f, (2 * Math.PI).toFloat(), infiniteRepeatable(tween(6000, easing = LinearEasing)), label = "t")
    val bg = P.bg
    drawBehind { drawSky(size.width, height.toPx(), t, bg) }
}

private fun DrawScope.drawAurora(w: Float, h: Float, t: Float) {
    if (w <= 0f || h <= 0f) return
    for (band in 0..3) for (layer in 0..19) {
        val p = Path()
        for (i in 0..48) {
            val x = w * i / 48f
            val y = h * (.13f + band * .07f + sin(i / 48f * 6f + band + t) * .09f) + layer * 2.dp.toPx()
            if (i == 0) p.moveTo(x,y) else p.lineTo(x,y)
        }
        drawPath(p, (if (band % 2 == 0) Vice.pink else Vice.orange).copy(alpha = .07f * (1f-layer/20f)), style = Stroke(9.dp.toPx()))
    }
    for (ridge in 0..2) {
        val p = Path().apply {
            moveTo(0f,h)
            for (i in 0..40) lineTo(w*i/40f,h*(.72f+ridge*.09f+sin(i*.35f+ridge)*.045f))
            lineTo(w,h); close()
        }
        drawPath(p, listOf(Color(0xFF536D88),Color(0xFF253D57),Color(0xFF101E35))[ridge])
    }
    for (i in 0..64) {
        val x = ((i*73.37f + sin(t+i)*12f)%w+w)%w
        val y = (i*49.7f + t*h*(1+i%3)/(2*Math.PI).toFloat())%h
        drawCircle(Color.White.copy(alpha=.65f), (1+i%3).dp.toPx()/2, Offset(x,y))
    }
}

private fun DrawScope.drawSky(w: Float, h: Float, t: Float, bg: Color) {
    val sky = Brush.verticalGradient(0f to Color(0xFF2A0F52), 0.38f to Color(0xFF8A2C8F), 0.66f to Color(0xFFFF4F8B), 0.86f to Color(0xFFFF9A3D), 1f to Color(0xFFFFD36B), startY = 0f, endY = h)
    drawRect(sky, size = Size(w, h))
    // солнце с полосами
    val r = w * 0.2f * (1 + 0.015f * sin(t)); val c = Offset(w / 2, h * 0.78f)
    val circle = Path().apply { addOval(androidx.compose.ui.geometry.Rect(c, r)) }
    clipPath(circle) {
        drawRect(Brush.verticalGradient(listOf(Color(0xFFFFE58A), Color(0xFFFF8A3D)), startY = c.y - r, endY = c.y + r), Offset(c.x - r, c.y - r), Size(r * 2, r * 2))
        for (i in 0 until 5) drawRect(Color(0xFFFF4F8B).copy(alpha = 0.85f), Offset(c.x - r, c.y + r * (0.15f + i * 0.18f)), Size(r * 2, 2f + i * 1.5f))
    }
    // город
    val blocks = listOf(0f to .16f, .07f to .24f, .12f to .13f, .18f to .34f, .22f to .18f, .3f to .12f, .62f to .15f, .66f to .32f, .69f to .4f, .72f to .28f, .78f to .14f, .85f to .22f, .9f to .11f, 1f to .11f)
    val city = Path().apply {
        moveTo(0f, h); var y = h - h * blocks[0].second; lineTo(0f, y)
        for ((x, hh) in blocks) { lineTo(w * x, y); y = h - h * hh; lineTo(w * x, y) }
        lineTo(w, h); close()
    }
    drawPath(city, Color(0xFF1A0B33))
    // пальмы
    fun palm(x: Float, top: Float, lean: Float, ph: Float) {
        val tip = Offset(x + lean, top)
        drawPath(Path().apply { moveTo(x, h); quadraticBezierTo(x + lean * 0.2f, (h + top) / 2, tip.x, tip.y) }, Color(0xFF120826), style = Stroke(5.dp.toPx(), cap = StrokeCap.Round))
        val sway = sin(t * 1.3f + ph) * 3.dp.toPx(); val len = 40.dp.toPx()
        for (a in listOf(-160.0, -125.0, -95.0, -60.0, -25.0, 10.0)) {
            val rad = Math.toRadians(a)
            val end = Offset(tip.x + (cos(rad) * len).toFloat() + sway, tip.y + (sin(rad) * len * 0.55).toFloat() + 14.dp.toPx())
            val ctl = Offset(tip.x + (cos(rad) * len * 0.6).toFloat() + sway, tip.y + (sin(rad) * len * 0.6).toFloat() - 6.dp.toPx())
            drawPath(Path().apply { moveTo(tip.x, tip.y); quadraticBezierTo(ctl.x, ctl.y, end.x, end.y) }, Color(0xFF120826), style = Stroke(4.5.dp.toPx(), cap = StrokeCap.Round))
        }
    }
    palm(w * 0.1f, h * 0.36f, 10.dp.toPx(), 0f)
    palm(w * 0.88f, h * 0.46f, -12.dp.toPx(), 1.7f)
    // плавный переход в фон
    drawRect(Brush.verticalGradient(listOf(Color.Transparent, bg), startY = h * 0.62f, endY = h), size = Size(w, h))
}

/** Ночная сцена для фона переписки: градиент, неоновая сетка и пальма */
@Composable
fun ViceNightWall() {
    if (Vice.generic) { EventArt("wall"); return }
    Canvas(Modifier.fillMaxSize()) {
        val w = size.width; val h = size.height
        drawRect(Brush.verticalGradient(listOf(Color(0xFF1A0B3A), Color(0xFF2B0F4F), Color(0xFF4A1559), Color(0xFF6B1D55))))
        val horizon = h * 0.62f
        for (i in 0..8) { val k = i / 8f; val y = horizon + (h - horizon) * k * k; drawLine(Color(0xFF2FD6D0).copy(alpha = 0.18f), Offset(0f, y), Offset(w, y), 1.dp.toPx()) }
        for (i in -6..6) drawLine(Color(0xFFFF4F8B).copy(alpha = 0.16f), Offset(w / 2 + i * 14.dp.toPx(), horizon), Offset(w / 2 + i * w * 0.28f, h), 1.dp.toPx())
        val x = w * 0.78f; val top = h * 0.3f; val tip = Offset(x - 14.dp.toPx(), top)
        val col = Color(0xFFFF9A3D).copy(alpha = 0.18f)
        drawPath(Path().apply { moveTo(x, horizon); quadraticBezierTo(x, (horizon + top) / 2, tip.x, tip.y) }, col, style = Stroke(6.dp.toPx(), cap = StrokeCap.Round))
        for (a in listOf(-165.0, -130.0, -95.0, -60.0, -20.0, 15.0)) {
            val rad = Math.toRadians(a); val L = 70.dp.toPx()
            drawPath(Path().apply { moveTo(tip.x, tip.y); quadraticBezierTo(tip.x + (cos(rad) * L * 0.6).toFloat(), tip.y + (sin(rad) * L * 0.6).toFloat() - 8.dp.toPx(), tip.x + (cos(rad) * L).toFloat(), tip.y + (sin(rad) * L * 0.55).toFloat() + 22.dp.toPx()) }, col, style = Stroke(5.dp.toPx(), cap = StrokeCap.Round))
        }
    }
}

@Composable
fun EventArt(slot: String) {
    Box(Modifier.fillMaxSize().background(Brush.verticalGradient(listOf(Vice.color("bg", 0xFF101A32), Vice.color("end", 0xFF243B59))))) {
        val url = RemoteConfig.eventImage(slot) ?: RemoteConfig.eventImage("wall")
        if (url != null) coil.compose.AsyncImage(url, null, Modifier.fillMaxSize(), contentScale = androidx.compose.ui.layout.ContentScale.Crop)
        if (RemoteConfig.eventTheme == "aurora") {
            val phase by rememberInfiniteTransition(label = "auroraArt").animateFloat(0f, (2 * Math.PI).toFloat(), infiniteRepeatable(tween(16000, easing = LinearEasing)), label = "phase")
            Canvas(Modifier.fillMaxSize()) { drawAurora(size.width, size.height, phase) }
        }
    }
}

/** Плашка-«стикер» как на загрузочных экранах: жёлтая, с чёрной обводкой и тенью, чуть наклонена */
@Composable
fun VicePlaque(text: String) {
    if (Vice.generic) { Text(text, color = Vice.color("badge_text", 0xFFFFFFFF), fontSize = 13.sp, fontWeight = FontWeight.SemiBold, modifier = Modifier.background(Vice.sun, RoundedCornerShape(10.dp)).padding(horizontal = 12.dp, vertical = 5.dp)); return }
    Box(Modifier.rotate(-2f)) {
        Box(Modifier.matchParentSize().offset(2.5.dp, 2.5.dp).background(Color(0xFF0C0620), RoundedCornerShape(7.dp)))
        Text(text.uppercase(), color = Color(0xFF140A2E), fontSize = 13.sp, fontWeight = FontWeight.Black, fontFamily = Vice.titleFont, letterSpacing = 0.8.sp,
            modifier = Modifier.background(Vice.sun, RoundedCornerShape(7.dp)).padding(horizontal = 11.dp, vertical = 3.dp))
    }
}

/** Заголовок в стиле темы: узкий жирный капслок с неоновым свечением */
val viceTitleStyle get() = if (Vice.generic) TextStyle(fontWeight = FontWeight.ExtraBold, shadow = Shadow(Vice.pink.copy(alpha = 0.35f), Offset.Zero, 6f)) else TextStyle(color = Color.White, fontFamily = Vice.titleFont, fontWeight = FontWeight.Black,
    shadow = Shadow(Color(0xCCFF4F8B), Offset(0f, 2f), 14f))

/** Папка в списке чатов в теме: выбранная — жёлтая плашка с тенью, остальные — белым на стеклянной полосе */
@Composable
fun VicePill(text: String, on: Boolean, onClick: () -> Unit) {
    if (Vice.generic) { Box(Modifier.clip(RoundedCornerShape(12.dp)).background(if (on) Vice.sun else P.panel2).clickable(onClick = onClick).padding(horizontal = 14.dp, vertical = 8.dp)) { Text(text, color = if (on) Vice.color("badge_text", 0xFFFFFFFF) else P.text, fontWeight = FontWeight.SemiBold, fontSize = 14.sp, maxLines = 1) }; return }
    Box(Modifier.then(if (on) Modifier.rotate(-2f) else Modifier)) {
        if (on) Box(Modifier.matchParentSize().offset(2.dp, 2.dp).background(Color(0xFF0C0620), RoundedCornerShape(10.dp)))
        Box(Modifier.clip(RoundedCornerShape(10.dp)).background(if (on) Vice.sun else Color(0x57160A30))
            .clickable(onClick = onClick).padding(horizontal = 14.dp, vertical = 8.dp)) {
            Text(if (on) text.uppercase() else text, color = if (on) Vice.night else Color.White, fontWeight = if (on) FontWeight.Black else FontWeight.SemiBold,
                fontFamily = if (on) Vice.titleFont else null, fontSize = 14.5.sp, maxLines = 1, softWrap = false)
        }
    }
}

/** Звёзды «уровня розыска»: сколько чатов с непрочитанными (до пяти) */
@Composable
fun ViceStars(n: Int) {
    if (Vice.generic) return
    val t by rememberInfiniteTransition(label = "stars").animateFloat(0f, 1f, infiniteRepeatable(tween(700), RepeatMode.Reverse), label = "s")
    Row(Modifier.padding(start = 4.dp), horizontalArrangement = Arrangement.spacedBy(1.dp)) {
        for (i in 0 until 5) {
            val on = i < n
            androidx.compose.material3.Icon(androidx.compose.material.icons.Icons.Filled.Star, null,
                tint = if (on) Vice.sun else Color.White.copy(alpha = 0.3f),
                modifier = Modifier.size(13.dp).then(if (on) Modifier.graphicsLayer { val s = 1f + 0.15f * t; scaleX = s; scaleY = s } else Modifier))
        }
    }
}

/** Закат над океаном — фон входящего звонка */
@Composable
fun ViceCallSunset() {
    if (Vice.generic) { EventArt("call"); return }
    Box(Modifier.fillMaxSize()) {
        ViceNightWall()
        Box(Modifier.fillMaxSize().viceSky(560.dp))
    }
}

/** Вступление при запуске: комикс-панели, LUMO и плашка VICE NIGHTS */
@Composable
fun ViceIntro(onDone: () -> Unit) {
    if (Vice.generic) {
        var entered by remember { mutableStateOf(false) }
        val reveal by animateFloatAsState(if (entered) 1f else 0f, tween(850), label = "reveal")
        LaunchedEffect(Unit) { entered = true; kotlinx.coroutines.delay(2500); onDone() }
        Box(Modifier.fillMaxSize().clickable { onDone() }, contentAlignment = Alignment.Center) {
            EventArt("intro")
            Column(Modifier.graphicsLayer { alpha = reveal; scaleX = .82f + .18f * reveal; scaleY = scaleX }.background(Color.Black.copy(alpha = 0.35f), RoundedCornerShape(24.dp)).padding(24.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                Text("LUMO", color = Color.White, fontSize = 64.sp, fontWeight = FontWeight.Black)
                Text(Vice.title, color = Color.White, fontSize = 22.sp, fontWeight = FontWeight.Bold)
            }
        }; return
    }
    var step by remember { mutableIntStateOf(0) }
    var out by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) {
        for (s in 1..5) { kotlinx.coroutines.delay(if (s == 4) 250 else if (s == 5) 400 else 150); step = s }
        kotlinx.coroutines.delay(1150); out = true; kotlinx.coroutines.delay(500); onDone()
    }
    val spec = spring<Float>(dampingRatio = 0.62f, stiffness = 420f)
    val a1 by animateFloatAsState(if (step >= 1) 1f else 0f, spec, label = "a1")
    val a2 by animateFloatAsState(if (step >= 2) 1f else 0f, spec, label = "a2")
    val a3 by animateFloatAsState(if (step >= 3) 1f else 0f, spec, label = "a3")
    val lg by animateFloatAsState(if (step >= 4) 1f else 0f, spring(dampingRatio = 0.5f, stiffness = 500f), label = "lg")
    val st by animateFloatAsState(if (step >= 5) 1f else 0f, spring(dampingRatio = 0.45f, stiffness = 600f), label = "st")
    val wipe by animateFloatAsState(if (out) 1f else 0f, tween(500, easing = FastOutSlowInEasing), label = "w")
    androidx.compose.foundation.layout.BoxWithConstraints(Modifier.fillMaxSize()
        .graphicsLayer { translationX = size.width * wipe }
        .background(Color(0xFF140A2E))
        .clickable(remember { androidx.compose.foundation.interaction.MutableInteractionSource() }, null) { out = true }) {
        val w = maxWidth; val h = maxHeight
        @Composable fun panel(m: Modifier, content: @Composable () -> Unit) {
            Box(m.background(Color.White).padding(5.dp).border(4.dp, Color(0xFF0C0620)).clip(RoundedCornerShape(0.dp))) { content() }
        }
        panel(Modifier.size(w * 0.68f, h * 0.46f).offset(-w * 0.04f, -h * 0.03f).graphicsLayer { alpha = a1; rotationZ = -12f + 8f * a1; translationX = -200f * (1 - a1); translationY = -120f * (1 - a1) }) {
            Box(Modifier.fillMaxSize().viceSky(h * 0.46f))
        }
        panel(Modifier.size(w * 0.56f, h * 0.44f).offset(w * 0.5f, h * 0.22f).graphicsLayer { alpha = a2; rotationZ = 14f - 9f * a2; translationX = 260f * (1 - a2) }) {
            VicePalms()
        }
        panel(Modifier.size(w * 0.76f, h * 0.4f).offset(-w * 0.06f, h * 0.64f).graphicsLayer { alpha = a3; rotationZ = -6f + 9f * a3; translationY = 220f * (1 - a3) }) {
            ViceNightWall()
        }
        Column(Modifier.align(Alignment.Center), horizontalAlignment = Alignment.CenterHorizontally) {
            Box(Modifier.graphicsLayer { alpha = lg; val s = 2.6f - 1.6f * lg; scaleX = s; scaleY = s; rotationZ = -10f + 6f * lg }) {
                Text("LUMO", fontFamily = Vice.titleFont, fontWeight = FontWeight.Black, fontSize = 112.sp, color = Color(0xFF140A2E), modifier = Modifier.offset(7.dp, 7.dp))
                Text("LUMO", fontFamily = Vice.titleFont, fontWeight = FontWeight.Black, fontSize = 112.sp,
                    style = TextStyle(brush = Brush.verticalGradient(listOf(Color(0xFFFFE58A), Color(0xFFFFB347), Color(0xFFFF4F8B))),
                        shadow = Shadow(Color(0x99FF4F8B), Offset.Zero, 30f)))
            }
            Spacer(Modifier.height(10.dp))
            Box(Modifier.graphicsLayer { alpha = st; val s = 2.4f - 1f * st; scaleX = s; scaleY = s; rotationZ = 12f - 7f * st }) { VicePlaque("Vice Nights") }
        }
        if (step == 4) Box(Modifier.fillMaxSize().background(Color.White.copy(alpha = 0.6f)))
    }
}

/** Неоновые пальмы для вступления */
@Composable
fun VicePalms() {
    Canvas(Modifier.fillMaxSize()) {
        val w = size.width; val h = size.height
        drawRect(Color(0xFF0F0828))
        drawCircle(Color(0x2EFF4F8B), w * 0.18f, Offset(w * 0.72f, h * 0.28f))
        fun palm(x: Float, top: Float, c: Color, lw: Float, len: Float) {
            val tip = Offset(x + 22f, top)
            drawPath(Path().apply { moveTo(x, h); quadraticBezierTo(x + 4f, (h + top) / 2, tip.x, tip.y) }, c, style = Stroke(lw, cap = StrokeCap.Round))
            for (a in listOf(-160.0, -125.0, -95.0, -60.0, -25.0, 10.0)) {
                val r = Math.toRadians(a)
                drawPath(Path().apply { moveTo(tip.x, tip.y); quadraticBezierTo(tip.x + (cos(r) * len * 0.6).toFloat(), tip.y + (sin(r) * len * 0.6).toFloat() - 8f, tip.x + (cos(r) * len).toFloat(), tip.y + (sin(r) * len * 0.55).toFloat() + len * 0.3f) },
                    c, style = Stroke(lw * 0.85f, cap = StrokeCap.Round))
            }
        }
        palm(w * 0.5f, h * 0.36f, Color(0xFFFF4F8B), 6.dp.toPx(), w * 0.3f)
        palm(w * 0.2f, h * 0.62f, Color(0xD92FD6D0), 5.dp.toPx(), w * 0.2f)
    }
}
