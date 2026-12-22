package ru.volshebnymir.lumo.ui

import androidx.compose.animation.core.animateFloat
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.Send
import androidx.compose.material.icons.filled.*

import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.Slider
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import ru.volshebnymir.lumo.core.*
import kotlin.math.cos
import kotlin.math.sin

private object LumenCut {
    data class V(val x: Float,val y: Float,val z: Float) {
        operator fun minus(b: V) = V(x-b.x,y-b.y,z-b.z)
        fun dot(b: V) = x*b.x+y*b.y+z*b.z
    }
    class Face(val band: Int, val points: List<V>) {
        val normal: V
        init {
            val a = points[1]-points[0]
            val b = points[2]-points[0]
            val n = V(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x)
            val k = (if(n.dot(points[0]) < 0f) -1f else 1f) / kotlin.math.sqrt(n.dot(n))
            normal = V(n.x*k,n.y*k,n.z*k)
        }
    }
    private fun ring(radius: Float,z: Float) = List(6) { i ->
        val angle = Math.toRadians(60.0*i-90.0)
        V(cos(angle).toFloat()*radius,sin(angle).toFloat()*radius,z)
    }
    val facets = buildList<Face> {
        val front = ring(.96f,.075f)
        val back = ring(.96f,-.075f)
        repeat(6) { i ->
            val j = (i+1)%6
            add(Face(0,listOf(front[i],front[j],back[j],back[i])))
        }
        for(sign in listOf(1f,-1f)) {
            val a = if(sign > 0) front else back
            val b = ring(.86f,.19f*sign)
            val c = ring(.68f,.27f*sign)
            repeat(6) { i ->
                val j = (i+1)%6
                add(Face(1,listOf(a[i],a[j],b[j],b[i])))
                add(Face(2,listOf(b[i],b[j],c[i])))
                add(Face(3,listOf(c[i],b[j],c[j])))
            }
            add(Face(4,c))
            add(Face(5,List(8) { i ->
                val r = if(i%2==0) .54f else .143f
                val angle = Math.toRadians(45.0*i)
                V(cos(angle).toFloat()*r,sin(angle).toFloat()*r,.27f*sign)
            }))
        }
    }
}

private class LumenSpin {
    var angles by mutableStateOf(Offset.Zero)
    var dragging = false
    var started = android.os.SystemClock.uptimeMillis()
    var origin = Offset.Zero
    var velocity = Offset.Zero
    var settling = false
    fun release(speed: Offset) {
        dragging = false
        origin = angles
        velocity = speed
        started = android.os.SystemClock.uptimeMillis()
        settling = true
    }
    fun reset() {
        angles = Offset.Zero
        release(Offset.Zero)
        started -= 1500L
    }
    fun advance() {
        if (dragging) return
        val age = (android.os.SystemClock.uptimeMillis() - started) / 1000f
        val turn = 2f * kotlin.math.PI.toFloat()
        if (settling && age < 1.5f) {
            val t = (1f - age/1.25f).coerceIn(0f,1f)
            val u = ((age-.25f)/1.25f).coerceIn(0f,1f)
            val ease = u*u*u*(10f+u*(6f*u-15f))
            val travel = velocity * .3125f
            val end = origin + travel
            val snap = Offset(kotlin.math.round(end.x/turn),kotlin.math.round(end.y/turn)) * turn
            angles = origin + travel * (1f-t*t*t*t) + (snap-end) * ease
        } else {
            val idle = (age - (if (settling) 3f else 0f)).coerceAtLeast(0f)
            val ramp = idle.coerceAtMost(1f)
            angles = Offset(((idle-ramp+ramp*ramp*.5f)%20f)*turn/20f,0f)
        }
    }
}

@Composable
fun LumenIcon(size: Dp = 20.dp, modifier: Modifier = Modifier, interactive: Boolean = false) {
    val spin = remember { LumenSpin() }
    val diameter = size
    val reduced = android.os.Build.VERSION.SDK_INT >= 26 && !android.animation.ValueAnimator.areAnimatorsEnabled()
    if (interactive && !reduced) LaunchedEffect(spin) {
        while (true) withFrameNanos { spin.advance() }
    }
    val drag = if (!interactive) Modifier else Modifier.pointerInput(size, reduced) {
        val factor = 4.1f / diameter.toPx()
        val tracker = androidx.compose.ui.input.pointer.util.VelocityTracker()
        var last = 0L
        detectDragGestures(
            onDragStart = {
                spin.dragging = true
                tracker.resetTracking()
                last = android.os.SystemClock.uptimeMillis()
            },
            onDragEnd = {
                if (reduced) spin.reset()
                else {
                    val speed = tracker.calculateVelocity()
                    val stale = android.os.SystemClock.uptimeMillis() - last > 90L
                    spin.release(if (stale) Offset.Zero else Offset(
                        (speed.x*factor).coerceIn(-24f,24f),(-speed.y*factor).coerceIn(-24f,24f)))
                }
            },
            onDragCancel = { if (reduced) spin.reset() else spin.release(Offset.Zero) }
        ) { change, delta ->
            change.consume()
            last = change.uptimeMillis
            tracker.addPosition(last, change.position)
            spin.angles += Offset(delta.x,-delta.y)*factor
        }
    }.pointerInput(Unit) {
        detectTapGestures(onDoubleTap = { spin.reset() })
    }
    Canvas(modifier.size(size).then(drag)) {
        val yaw = if (interactive) spin.angles.x else -.22f
        val tilt = if (interactive) spin.angles.y else .13f
        val ca = cos(yaw); val sa = sin(yaw)
        val cb = cos(tilt); val sb = sin(tilt)
        val unit = this.size.minDimension * .49f
        fun rotate(p: LumenCut.V): LumenCut.V {
            val z = p.z*ca-p.x*sa
            return LumenCut.V(p.x*ca+p.z*sa,p.y*cb-z*sb,p.y*sb+z*cb)
        }
        val path = Path()
        for(face in LumenCut.facets) {
            val n = rotate(face.normal)
            if(n.z*4.5f <= n.dot(rotate(face.points.first()))) continue
            path.reset()
            face.points.forEachIndexed { index, point ->
                val p = rotate(point)
                val k = unit*4.5f/(4.5f-p.z)
                val x = center.x+p.x*k
                val y = center.y+p.y*k
                if(index==0) path.moveTo(x,y) else path.lineTo(x,y)
            }
            path.close()
            val light = (-.44f*n.x-.64f*n.y+.63f*n.z).coerceIn(0f,1f)
            val flash = Math.pow((-.27f*n.x-.35f*n.y+.897f*n.z).coerceIn(0f,1f).toDouble(),32.0).toFloat()
            val l = (light*.72f+flash*.70f+(if(face.band==3) .18f else 0f)).coerceIn(0f,1f)
            val colors = when(face.band) {
                5 -> listOf(Color.White,Color(0xFFFFF5C5),Color.White)
                4 -> listOf(Color(0xFFFFEC94),Color(0xFFFFAC32),Color(0xFFFF7134),Color(0xFFEF3466))
                else -> listOf(Color(1f,.44f+.55f*l,.08f+.69f*l),Color(.73f+.27f*l,.12f+.63f*l,.06f+.12f*l))
            }
            val start = Offset(unit*(.28f+.4f*n.x),0f)
            drawPath(path,Brush.linearGradient(colors,start,Offset(unit*1.65f,unit*1.95f)))
            if(flash>.025f) drawPath(path,Color.White.copy(alpha=flash*.52f))
            drawPath(path,Color.White.copy(alpha=.16f+l*.38f),style=Stroke(maxOf(.35f,unit*.012f)))
        }
    }
}

private fun plr(n: Long, a: String, b: String, c: String): String {
    val m = n % 100
    return if (m in 11..14) c else when (n % 10) { 1L -> a; 2L, 3L, 4L -> b; else -> c }
}
fun lumenWord(n: Long) = plr(n, "люмен", "люмена", "люменов")

@Composable
fun WalletScreen() {
    val p = P
    val scope = rememberCoroutineScope()
    var rows by remember { mutableStateOf<List<LedgerRow>>(emptyList()) }
    var loaded by remember { mutableStateOf(false) }
    var busy by remember { mutableStateOf(false) }
    var tab by remember { mutableIntStateOf(0) }
    var allHistory by remember { mutableStateOf(false) }
    suspend fun reload() {
        Lumens.load(); val a = Lumens.history()
        AppModel.loadProfiles(a.mapNotNull { it.refUser })
        rows = a; loaded = true
    }
    LaunchedEffect(Pay.paidTick) { reload() }
    val filtered = when (tab) { 1 -> rows.filter { it.delta > 0 }; 2 -> rows.filter { it.delta < 0 }; else -> rows }
    val shown = rows.take(3)
    Column(Modifier.fillMaxSize().background(p.bg).verticalScroll(rememberScrollState())) {
        TopBar("Кошелёк")
        Column(Modifier.fillMaxWidth().padding(horizontal = 16.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            FlowWalletCard()
            Row(Modifier.fillMaxWidth().padding(vertical=14.dp),horizontalArrangement=Arrangement.spacedBy(8.dp)){
                listOf(Triple(Icons.Filled.Add,"Пополнить",{Pay.buy=true}),Triple(Icons.Filled.Send,"Отправить",{Pay.friend=true}),Triple(Icons.Filled.CardGiftcard,"Подарки",{AppModel.push(Screen.Gifts)}),Triple(Icons.Filled.History,"История",{tab=0;allHistory=true})).forEach{(ic,title,action)->
                    Column(Modifier.weight(1f).height(70.dp).glassChip(RoundedCornerShape(19.dp)).bouncy{action()},horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.Center){Icon(ic,null,tint=p.a1,modifier=Modifier.size(24.dp));Text(title,color=p.text,fontSize=10.sp,maxLines=1)}
                }
            }
        }
        if(allHistory) androidx.compose.ui.window.Dialog(onDismissRequest={allHistory=false},properties=androidx.compose.ui.window.DialogProperties(usePlatformDefaultWidth=false)){
            Column(Modifier.fillMaxSize().background(p.bg).statusBarsPadding().navigationBarsPadding().padding(16.dp)){
                Row(verticalAlignment=Alignment.CenterVertically){Text("История операций",modifier=Modifier.weight(1f),fontSize=20.sp,fontWeight=FontWeight.Bold,color=p.text);RoundIcon(Icons.Filled.Close){allHistory=false}}
                Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(5.dp)){listOf("Все","Зачисления","Списания").forEachIndexed{i,t->Pill(t,tab==i){tab=i}}}
                LazyColumn(Modifier.weight(1f)){items(filtered){r->Row(Modifier.fillMaxWidth().padding(12.dp),verticalAlignment=Alignment.CenterVertically){Column(Modifier.weight(1f)){Text(when(r.kind){"buy"->"Покупка люменов";"daily"->"Ежедневный бонус";"grant"->"Начисление от Lumo";"gift_buy"->"Покупка подарка";"gift_sell"->"Продажа подарка";"tip_in"->"Получение люменов";"tip_out"->"Отправка люменов";"game_win"->"Выигрыш в игре";"game_stake"->"Ставка в игре";"game_refund"->"Возврат ставки";else->"Операция"},color=p.text);Text(whenText(r.at),color=p.muted,fontSize=12.sp)};Text((if(r.delta>0)"+" else "")+r.delta,color=if(r.delta>0)Color(0xFF2BC46F)else p.danger)}}}
            }
        }
        Text("Последние операции",color=p.text,fontSize=21.sp,fontWeight=FontWeight.Bold,modifier=Modifier.padding(16.dp))
        if (shown.isEmpty()) {
            Column(Modifier.fillMaxWidth().padding(vertical = 26.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                Icon(Icons.Filled.History, null, tint = p.muted.copy(alpha = 0.6f), modifier = Modifier.size(30.dp))
                Text(if (loaded) "Операций пока нет" else "Загрузка…", color = p.muted, fontSize = 15.sp)
            }
        } else Column(Modifier.padding(horizontal = 16.dp).fillMaxWidth().clip(RoundedCornerShape(22.dp)).background(p.panel)) {
            shown.forEachIndexed { i, r ->
                if (i > 0) Box(Modifier.padding(start = 70.dp).fillMaxWidth().height(1.dp).background(p.line))
                Row(Modifier.fillMaxWidth().padding(horizontal = 14.dp, vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
                    val u = r.refUser
                    if (u != null) { val pr = AppModel.profiles[u]; Avatar(AppModel.displayName(u), pr?.avatarUrl, pr?.color ?: 0, 44.dp) }
                    else {
                        val (ic, c1, c2) = when (r.kind) {
                            "buy" -> Triple(Icons.Filled.CreditCard, 0xFF2BD67B, 0xFF18A957)
                            "daily" -> Triple(Icons.Filled.CalendarMonth, 0xFFFFB347, 0xFFFF7A3D)
                            "gift_buy", "gift_sell" -> Triple(Icons.Filled.CardGiftcard, 0xFFFF7AB8, 0xFFC65CFF)
                            "game_win", "game_stake", "game_refund" -> Triple(Icons.Filled.SportsEsports, 0xFF8A7BFF, 0xFF5B5CFF)
                            else -> Triple(Icons.Filled.AutoAwesome, 0xFF36B8FF, 0xFF3A7BFF)
                        }
                        Box(Modifier.size(44.dp).clip(CircleShape).background(Brush.linearGradient(listOf(Color(c1), Color(c2)))), contentAlignment = Alignment.Center) {
                            Icon(ic, null, tint = Color.White, modifier = Modifier.size(21.dp))
                        }
                    }
                    Spacer(Modifier.width(12.dp))
                    Column(Modifier.weight(1f)) {
                        val title = when (r.kind) {
                            "tip_in", "tip_out" -> u?.let { AppModel.displayName(it) } ?: "Пользователь"
                            "buy" -> "Покупка люменов"; "daily" -> "Ежедневный бонус"; "grant" -> "Начисление от Lumo"
                            "gift_buy" -> "Покупка подарка"; "gift_sell" -> "Продажа подарка"
                            "game_win" -> "Выигрыш в игре"; "game_stake" -> "Ставка в игре"; "game_refund" -> "Возврат ставки"
                            else -> "Операция"
                        }
                        Text(title, color = p.text, fontWeight = FontWeight.SemiBold, fontSize = 15.5.sp, maxLines = 1)
                        val sub = when (r.kind) { "tip_in" -> "Отправил(а) вам люмены"; "tip_out" -> "Вы отправили люмены"; "buy" -> "Оплата картой"; else -> null }
                        if (sub != null) Text(sub, color = p.muted, fontSize = 13.sp, maxLines = 1)
                        Text(whenText(r.at), color = p.muted, fontSize = 12.5.sp)
                    }
                    Text((if (r.delta > 0) "+" else "−") + kotlin.math.abs(r.delta), color = if (r.delta > 0) Color(0xFF2BC46F) else Color(0xFFFF4D6A), fontWeight = FontWeight.Bold, fontSize = 16.5.sp)
                    Spacer(Modifier.width(5.dp))
                    LumenIcon(17.dp)
                }
            }
        }
        Box(Modifier.fillMaxWidth().padding(16.dp).height(48.dp).glassChip(RoundedCornerShape(24.dp)).bouncy { tab=0;allHistory=true },contentAlignment = Alignment.Center) { Text("Показать все операции",color = p.a1,fontWeight = FontWeight.SemiBold) }
        Text("На что потратить",color=p.text,fontSize=20.sp,fontWeight=FontWeight.Bold,modifier=Modifier.padding(16.dp))
        if(RemoteConfig.on("gifts")) Card { SettingsRow(Icons.Filled.CardGiftcard,p.a1,"Подарки","Порадовать друзей"){AppModel.push(Screen.Gifts)};Divider();SettingsRow(Icons.Filled.Redeem,p.a1,"Коллекции","Редкие подарки"){AppModel.push(Screen.Gifts)} }
        Text("ЗАРАБОТАТЬ ЛЮМЕНЫ", color = p.muted, fontSize = 12.sp, fontWeight = FontWeight.Bold, modifier = Modifier.padding(start = 30.dp, bottom = 6.dp))
        Card {
            SettingsRow(Icons.Filled.CalendarMonth, Color(0xFFFF9A3D), "Ежедневный бонус",
                if (Lumens.streak > 0) "Серия ${Lumens.streak} ${plr(Lumens.streak.toLong(), "день", "дня", "дней")} подряд — завтра +${minOf(3 + Lumens.streak, 10)}" else "Заходите каждый день — до 10 люменов в день") {}
            Divider()
            SettingsRow(Icons.Filled.Favorite, Color(0xFFFF5E8A), "Поддержка от читателей", "Люмены за ваши сообщения и посты в каналах") {}
            Divider()
            SettingsRow(Icons.Filled.SportsEsports, Color(0xFF7C5CFF), "Игры с друзьями", "Ставки и выигрыши в играх Lumo") {}
            if (RemoteConfig.on("gifts")) {
                Divider()
                SettingsRow(Icons.Filled.Redeem, Color(0xFFC65CFF), "Подарки", "Подарки за люмены — дарите и храните в профиле") { AppModel.push(Screen.Gifts) }
            }
        }
        Spacer(Modifier.height(12.dp))
        Card {
            SettingsRow(Icons.Filled.VerifiedUser, Color(0xFF2BD67B), "Оплата работает", "Банковской картой через ЮMoney. Люмены и Premium зачисляются автоматически, обычно за минуту.") { Pay.buy = true }
        }
        Box(Modifier.fillMaxWidth().padding(16.dp).height(50.dp).glassChip(RoundedCornerShape(25.dp)).bouncy { if(Lumens.canClaim&&!busy){busy=true;scope.launch{runCatching{Lumens.claim();reload()}.onFailure{AppModel.say(it.message?:"Ошибка")};busy=false}} },contentAlignment=Alignment.Center){Text(if(Lumens.canClaim)"Получить бонус дня" else "Бонус получен",color=p.a1,fontWeight=FontWeight.SemiBold)}
        Spacer(Modifier.height(30.dp).navigationBarsPadding())
    }
}

/** Живая иконка люмена: мерцающее свечение, покачивание и искры, которые разлетаются вокруг */
@Composable
fun LumenLive(size: Dp = 96.dp, modifier: Modifier = Modifier) {
    val tr = androidx.compose.animation.core.rememberInfiniteTransition(label = "lumen")
    val t by tr.animateFloat(0f, 1f, androidx.compose.animation.core.infiniteRepeatable(androidx.compose.animation.core.tween(3000, easing = androidx.compose.animation.core.LinearEasing)), label = "t")
    val pulse by tr.animateFloat(0.9f, 1.08f, androidx.compose.animation.core.infiniteRepeatable(androidx.compose.animation.core.tween(1600, easing = androidx.compose.animation.core.FastOutSlowInEasing), androidx.compose.animation.core.RepeatMode.Reverse), label = "p")
    Box(modifier.size(size * 2.2f), contentAlignment = Alignment.Center) {
        Canvas(Modifier.fillMaxSize()) {
            val c = center
            val R = this.size.minDimension / 2
            drawCircle(Brush.radialGradient(listOf(Color(0xFFFFB347).copy(alpha = 0.55f * pulse), Color.Transparent), center = c, radius = R * 0.9f * pulse), radius = R * 0.9f * pulse, center = c)
            for (i in 0 until 12) {
                val ph = (t + i / 12f) % 1f
                val ang = Math.toRadians(i * 30.0 + 360.0 * t * 0.25)
                val d = size.toPx() * (0.5f + 0.62f * ph)
                val a = (1f - ph).coerceIn(0f, 1f)
                val x = c.x + cos(ang).toFloat() * d; val y = c.y + sin(ang).toFloat() * d
                val r = (3.5f + 4f * (1 - ph)) * density
                val col = if (i % 2 == 0) Color(0xFFFFE08A) else Color(0xFFFF8FB5)
                drawLine(col.copy(alpha = a), Offset(x - r, y), Offset(x + r, y), 2.2f * density, androidx.compose.ui.graphics.StrokeCap.Round)
                drawLine(col.copy(alpha = a), Offset(x, y - r), Offset(x, y + r), 2.2f * density, androidx.compose.ui.graphics.StrokeCap.Round)
            }
        }
        LumenIcon(size, interactive = true)
    }
}

/** Стеклянная карточка в стиле «жидкого стекла» */
@Composable
fun GlassCard(modifier: Modifier = Modifier, content: @Composable ColumnScope.() -> Unit) {
    val shape = RoundedCornerShape(34.dp)
    Column(
        modifier.clip(shape)
            .background(Brush.linearGradient(listOf(Color.White.copy(alpha = 0.22f), Color.White.copy(alpha = 0.07f), Color(0xFFB69CFF).copy(alpha = 0.14f))))
            .border(1.2.dp, Brush.linearGradient(listOf(Color.White.copy(alpha = 0.65f), Color.White.copy(alpha = 0.08f), Color.White.copy(alpha = 0.35f))), shape),
        content = content,
    )
}

/** Отправить люмены человеку (msgId — если это благодарность за конкретное сообщение) */
@Composable
fun LumenSendDialog(userId: String, msgId: Int? = null, onClose: () -> Unit) {
    val p=P
    val scope=rememberCoroutineScope()
    val owner=Lumens.transferWithoutDebit
    var amount by remember(userId) { mutableStateOf("5") }
    var review by remember(userId) { mutableStateOf(false) }
    var busy by remember { mutableStateOf(false) }
    var done by remember { mutableStateOf(false) }
    var failure by remember { mutableStateOf<String?>(null) }
    val n=amount.toIntOrNull() ?: 0
    val limit = if (msgId == null) Lumens.transferLimit else Lumens.tipLimit
    val valid=n>0 && limit != null && n <= limit && (owner || n.toLong()<=Lumens.balance)
    LaunchedEffect(userId) { Lumens.load() }
    SheetDialog({ if (!busy) { if(review && !done) review=false else onClose() } }) {
        Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).padding(19.dp),verticalArrangement=Arrangement.spacedBy(19.dp),horizontalAlignment=Alignment.CenterHorizontally) {
            Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically) {
                RoundIcon(if(review && !done) Icons.Filled.KeyboardArrowLeft else Icons.Filled.Close) { if(!busy) { if(review && !done) review=false else onClose() } }
                Column(Modifier.weight(1f),horizontalAlignment=Alignment.CenterHorizontally) {
                    Text(if(done) "Готово" else "Перевод люменов",color=p.text,fontSize=18.sp,fontWeight=FontWeight.Bold)
                    Text(if(done) "Завершено" else if(review) "Подтверждение · 2 из 2" else "Сумма · 1 из 2",color=p.muted,fontSize=12.sp)
                }
                Spacer(Modifier.width(44.dp))
            }
            androidx.compose.animation.AnimatedContent(targetState=if(done) 2 else if(review) 1 else 0,label="lumen transfer") { step ->
                Column(Modifier.fillMaxWidth(),verticalArrangement=Arrangement.spacedBy(17.dp),horizontalAlignment=Alignment.CenterHorizontally) {
                    if(step==2) {
                        Box(Modifier.size(142.dp).background(p.a1.copy(alpha=.12f),CircleShape),contentAlignment=Alignment.Center) {
                            Box(Modifier.size(110.dp).background(p.a1.copy(alpha=.22f),CircleShape),contentAlignment=Alignment.Center) { Icon(Icons.Filled.CheckCircle,null,tint=p.a1,modifier=Modifier.size(76.dp)) }
                        }
                        Text("Люмены отправлены!",color=p.text,fontSize=24.sp,fontWeight=FontWeight.Bold)
                        Text("$n ${lumenWord(n.toLong())} · ${AppModel.displayName(userId)}",color=p.muted)
                        GiftDetailRow("Статус","Успешно")
                        GiftDetailRow("Получатель",AppModel.displayName(userId))
                        GradientButton("Готово", onClick = onClose)
                    } else {
                        GiftRecipientCard(userId)
                        if(step==1) {
                            Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(19.dp)) {
                                LumenIcon(48.dp, interactive = true); Icon(Icons.AutoMirrored.Filled.Send,null,tint=p.a1)
                                val pr=AppModel.profiles[userId]
                                Avatar(AppModel.displayName(userId),pr?.avatarUrl,pr?.color ?: 0,56.dp)
                            }
                            Text("$n ${lumenWord(n.toLong())}",color=p.text,fontSize=32.sp,fontWeight=FontWeight.Bold)
                            Text("Проверьте данные перед отправкой",color=p.muted,fontSize=14.sp)
                            GiftDetailRow("Сумма перевода","$n лм")
                            GiftDetailRow("Остаток",if(owner)"Без списания" else "${(Lumens.balance-n).coerceAtLeast(0)} лм")
                        } else {
                            Column(Modifier.fillMaxWidth().background(Brush.linearGradient(listOf(Color(0xFF514DE3),Color(0xFF8B6EEB))),RoundedCornerShape(25.dp)).padding(20.dp),verticalArrangement=Arrangement.spacedBy(8.dp)) {
                                Text("Lumo Wallet",color=Color.White,fontWeight=FontWeight.SemiBold)
                                Text("Доступный баланс",color=Color.White.copy(alpha=.8f),fontSize=12.sp)
                                Text("${Lumens.balance} ✦",color=Color.White,fontSize=32.sp,fontWeight=FontWeight.Bold)
                            }
                            Text("СУММА ПЕРЕВОДА",color=p.muted,fontSize=12.sp,fontWeight=FontWeight.SemiBold)
                            Row(Modifier.fillMaxWidth().background(p.panel,RoundedCornerShape(20.dp)).padding(12.dp),verticalAlignment=Alignment.CenterVertically) {
                                BasicTextField(amount,{amount=it.filter { c->c in '0'..'9' }},textStyle=TextStyle(color=p.text,fontSize=44.sp,fontWeight=FontWeight.Bold,textAlign=TextAlign.Center),cursorBrush=SolidColor(p.a1),keyboardOptions=androidx.compose.foundation.text.KeyboardOptions(keyboardType=androidx.compose.ui.text.input.KeyboardType.Number),modifier=Modifier.weight(1f),singleLine=true)
                                LumenIcon(30.dp)
                            }
                            Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(6.dp)) {
                                listOf(10,50,100,250,500).forEach { v ->
                                    Box(Modifier.weight(1f).height(37.dp).glassChip(RoundedCornerShape(24.dp)).background(if(n==v)p.a1.copy(alpha=.18f) else Color.Transparent,RoundedCornerShape(24.dp)).bouncy { amount=v.toString() },contentAlignment=Alignment.Center) { Text("$v",color=p.text,fontSize=13.sp,fontWeight=FontWeight.SemiBold) }
                                }
                            }
                            GiftDetailRow("Останется в кошельке",if(owner)"Без списания" else if(valid)"${Lumens.balance-n} лм" else "—")
                            if(limit != null) GiftDetailRow("Лимит за перевод","$limit лм")
                            else TextButton(onClick={scope.launch { Lumens.load() }}) { Text("Повторить загрузку лимита") }
                            if(limit != null && n > limit) Text("Превышен лимит перевода",color=p.danger,fontSize=13.sp)
                            else if(!owner && n.toLong()>Lumens.balance) Text("Недостаточно люменов",color=p.danger,fontSize=13.sp)
                        }
                        failure?.let { Text(it,color=p.danger,fontSize=13.sp) }
                        GradientButton(if(step==1) "Подтвердить перевод" else "Продолжить", loading = busy, enabled = valid && !busy) {
                            if(valid && !busy) {
                                if(step==0) { failure=null;review=true } else {
                                    busy=true;failure=null
                                    scope.launch {
                                        try { if(msgId!=null) Lumens.tip(msgId,n) else Lumens.send(userId,n);done=true }
                                        catch(e:Exception) { failure=e.message ?: "Ошибка перевода" }
                                        finally { busy=false }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
fun TipDialog(m: Message, onClose: () -> Unit) {
    val id = m.senderId
    if (id == null) { onClose(); return }
    LumenSendDialog(id, m.id, onClose)
}

/** Сумма люменов под сообщением */
@Composable
fun TipPill(m: Message, mine: Boolean) {
    val n = Lumens.tips[m.id] ?: 0L
    if (n <= 0) return
    val p = P
    Row(Modifier.padding(top = 3.dp).clip(RoundedCornerShape(14.dp)).background(if (mine) Color.White.copy(alpha = 0.2f) else p.panel).padding(horizontal = 8.dp, vertical = 3.dp), verticalAlignment = Alignment.CenterVertically) {
        LumenIcon(15.dp)
        Text(" $n", color = if (mine) Color.White else p.text, fontSize = 13.sp, fontWeight = FontWeight.Bold)
    }
}

/** Комментарии к посту канала: сообщения привязанной группы */
@Composable
fun CommentsScreen(chatId: String, postId: Int) {
    val p = P
    val scope = rememberCoroutineScope()
    var list by remember(postId) { mutableStateOf<List<Message>>(emptyList()) }
    var text by remember(postId) { mutableStateOf("") }
    var busy by remember(postId) { mutableStateOf(false) }
    var loaded by remember(postId) { mutableStateOf(false) }
    var failed by remember(postId) { mutableStateOf(false) }
    var followBottom by remember(postId) { mutableStateOf(true) }
    var request by remember(postId) { mutableIntStateOf(0) }
    val post = AppModel.findMessage(postId, chatId)
    val channel = AppModel.chats.firstOrNull { it.id == chatId }
    val state = rememberLazyListState()
    suspend fun reload(forceScroll: Boolean = false) {
        val seq = ++request
        try {
            val a = Api.rpc("lm_comments", jsonOf("p_post" to postId)) as? org.json.JSONArray
            if (a == null) { if (seq == request) failed = true; return }
            val next = a.objects().map { Message.from(it) }
            AppModel.loadProfiles(next.mapNotNull { it.senderId })
            if (seq != request) return
            followBottom = forceScroll || !loaded || (state.layoutInfo.visibleItemsInfo.lastOrNull()?.index ?: 0) >= list.lastIndex - 1
            list = next; loaded = true; failed = false
        } catch (e: kotlinx.coroutines.CancellationException) { throw e }
        catch (_: Exception) { if (seq == request) failed = true }
    }
    LaunchedEffect(postId) { while (true) { reload(); delay(4000) } }
    LaunchedEffect(list.lastOrNull()?.id) { if (list.isNotEmpty() && followBottom) state.animateScrollToItem(list.lastIndex) }
    DisposableEffect(postId) { onDispose { Lumens.refreshComments(postId) } }
    val canSend = text.isNotBlank() && !busy
    Column(Modifier.fillMaxSize().background(p.bg).imePadding()) {
        TopBar("Комментарии")
        if (loaded) Text("${list.size} ${lumenCommentWord(list.size)}", color = p.muted, fontSize = 12.sp, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth().padding(bottom = 6.dp))
        post?.let {
            Row(Modifier.padding(horizontal = 14.dp, vertical = 6.dp).fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(p.panel).padding(10.dp), verticalAlignment = Alignment.CenterVertically) {
                Box(Modifier.width(3.dp).height(42.dp).clip(CircleShape).background(p.a1))
                Spacer(Modifier.width(10.dp))
                Avatar(channel?.displayName ?: "Канал", channel?.displayAvatar, channel?.displayColor ?: 0, 36.dp)
                Spacer(Modifier.width(10.dp))
                Column(Modifier.weight(1f)) {
                    Text(channel?.displayName ?: "Публикация", color = p.a1, fontWeight = FontWeight.SemiBold, fontSize = 13.sp, maxLines = 1)
                    Text(it.preview, color = p.text, maxLines = 2, fontSize = 14.sp, overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis)
                }
            }
        }
        Box(Modifier.fillMaxWidth().height(0.5.dp).background(p.muted.copy(alpha = 0.25f)))
        if (failed && loaded) TextButton(onClick = { scope.launch { reload() } }, modifier = Modifier.fillMaxWidth()) { Text("Не удалось обновить · Повторить", color = p.a1) }
        LazyColumn(Modifier.weight(1f).fillMaxWidth(), state = state, contentPadding = PaddingValues(horizontal = 14.dp, vertical = 14.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            if (!loaded) item {
                Box(Modifier.fillMaxWidth().padding(32.dp), contentAlignment = Alignment.Center) {
                    if (failed) TextButton(onClick = { scope.launch { reload() } }) { Text("Не удалось загрузить. Повторить", color = p.a1) }
                    else androidx.compose.material3.CircularProgressIndicator(color = p.a1, modifier = Modifier.size(26.dp))
                }
            }
            if (loaded && list.isEmpty()) item {
                Column(Modifier.fillMaxWidth().padding(vertical = 42.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Icon(Icons.Filled.ChatBubbleOutline, null, tint = p.a1, modifier = Modifier.size(40.dp))
                    Text("Пока нет комментариев", color = p.text, fontSize = 17.sp, fontWeight = FontWeight.SemiBold)
                    Text("Начните обсуждение этой публикации.", color = p.muted, fontSize = 14.sp, textAlign = TextAlign.Center)
                }
            }
            items(list, key = { it.id }) { c ->
                val pr = c.senderId?.let { AppModel.profiles[it] }
                val own = c.senderId == AppModel.myId
                Row(Modifier.fillMaxWidth(), horizontalArrangement = if(own) Arrangement.End else Arrangement.Start, verticalAlignment = Alignment.Bottom) {
                    if (own) Spacer(Modifier.width(40.dp))
                    else {
                        Avatar(AppModel.displayName(c.senderId), pr?.avatarUrl, pr?.color ?: 0, 34.dp,modifier=Modifier.clickable{c.senderId?.let{AppModel.push(Screen.Person(it))}})
                        Spacer(Modifier.width(8.dp))
                    }
                    Column(Modifier.weight(1f, fill = false).widthIn(max = 470.dp).clip(RoundedCornerShape(18.dp)).background(if(own) p.a1.copy(alpha=.14f) else p.panel).padding(horizontal = 12.dp, vertical = 9.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                        Text(if(own) "Вы" else AppModel.displayName(c.senderId),modifier=Modifier.clickable{c.senderId?.let{AppModel.push(Screen.Person(it))}}, color = p.nameColor(pr?.color ?: 0), fontWeight = FontWeight.SemiBold, fontSize = 13.sp, maxLines = 1)
                        RichText(c.body ?: c.preview, p.text, false)
                        Text(Fmt.clock(c.createdAt), color = p.muted, fontSize = 11.sp, modifier = Modifier.align(Alignment.End))
                    }
                    if (!own) Spacer(Modifier.width(22.dp))
                }
            }
        }
        Row(Modifier.fillMaxWidth().background(p.panel).navigationBarsPadding().padding(10.dp), verticalAlignment = Alignment.Bottom) {
            Box(Modifier.weight(1f).clip(RoundedCornerShape(23.dp)).background(p.panel2).padding(horizontal = 15.dp, vertical = 12.dp)) {
                if (text.isEmpty()) Text("Написать комментарий…", color = p.muted, fontSize = 16.sp)
                BasicTextField(text, { text = it.take(2000) }, textStyle = TextStyle(color = p.text, fontSize = 16.sp), cursorBrush = SolidColor(p.a1), maxLines = 5, modifier = Modifier.fillMaxWidth())
            }
            Spacer(Modifier.width(8.dp))
            Box(Modifier.size(46.dp).clip(CircleShape).background(if (!canSend) SolidColor(p.panel2) else p.accent).clickable(enabled = canSend) {
                if (!canSend) return@clickable
                busy = true; val t = text.trim()
                scope.launch {
                    try {
                        Api.rpc("lm_comment_add", jsonOf("p_post" to postId, "p_body" to t))
                        if (text.trim() == t) text = ""
                        reload(forceScroll = true)
                    } catch (e: Exception) { AppModel.say(e.message ?: "Ошибка") } finally { busy = false }
                }
            }, contentAlignment = Alignment.Center) {
                if (busy) androidx.compose.material3.CircularProgressIndicator(modifier = Modifier.size(22.dp), color = p.muted, strokeWidth = 2.dp)
                else Icon(Icons.Filled.ArrowUpward, "Отправить комментарий", tint = if(canSend) Color.White else p.muted)
            }
        }
    }
}

fun lumenCommentWord(n: Int) = plr(n.toLong(), "комментарий", "комментария", "комментариев")


/** Люмены как реакция на пост канала (без имени получателя) */
@Composable
fun LumenReactDialog(m: Message, channel: String, onClose: () -> Unit) {
    val p = P
    val scope = rememberCoroutineScope()
    var reviewed by remember { mutableStateOf<Int?>(null) }
    val review = reviewed != null
    val cap = (Lumens.tipLimit ?: 0).coerceAtLeast(0)
    LaunchedEffect(Unit) { Lumens.load() }
    val maxV = if (Lumens.transferWithoutDebit) cap else minOf(cap.toLong(), Lumens.balance).toInt()
    var amount by remember { mutableStateOf(10f) }
    var busy by remember { mutableStateOf(false) }
    var done by remember { mutableStateOf(false) }
    val n = reviewed ?: amount.coerceIn(1f, maxOf(1, maxV).toFloat()).toInt()
    LumoAlert(
        onDismissRequest = { if (!busy) onClose() }, containerColor = p.panel,
        title = { Text("Реакция люменами", color = p.text) },
        text = {
            Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.fillMaxWidth()) {
                Text(channel,color=p.a1,fontWeight=FontWeight.Bold,maxLines=1)
                m.body?.takeIf { it.isNotBlank() }?.let { Text(it,color=p.muted,maxLines=2,fontSize=14.sp) }
                Text("Баланс  ${Lumens.balance} лм",color=p.muted,fontSize=14.sp)
                if (done) {
                    LumenLive(90.dp)
                    Text("Отправлено", color = p.text, fontSize = 22.sp, fontWeight = FontWeight.Black)
                } else if (maxV < 1) {
                    LumenLive(80.dp)
                    Text("Проверьте баланс и доступность реакций в кошельке.", color = p.muted, textAlign = TextAlign.Center)
                } else {
                    Row(Modifier.clip(RoundedCornerShape(20.dp)).background(Brush.verticalGradient(listOf(Color(0xFFFFB347), Color(0xFFF2994A)))).padding(horizontal = 16.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                        LumenIcon(22.dp)
                        Text(" $n", color = Color.White, fontSize = 26.sp, fontWeight = FontWeight.Black)
                    }
                    if(!review) Row {
                        listOf(1,5,10,50,100).filter { it<=maxV }.forEach { v ->
                            Text(v.toString(),Modifier.clip(RoundedCornerShape(12.dp)).background(if(n==v)p.panel2 else Color.Transparent).clickable { amount=v.toFloat() }.padding(9.dp),color=p.a1)
                        }
                    }
                    if (!review && maxV > 1) Slider(value = n.toFloat(), onValueChange = { amount = it }, valueRange = 1f..maxV.toFloat())
                    Text("Выберите количество люменов для отправки $channel в поддержку этой публикации.", color = p.text, textAlign = TextAlign.Center, fontSize = 15.sp)
                }
            }
        },
        confirmButton = {
            if (!done && maxV >= 1) TextButton(enabled = !busy && n <= maxV, onClick = {
                if (busy || n > maxV) return@TextButton
                if (!review) { reviewed=n; return@TextButton }
                busy = true
                scope.launch {
                    runCatching { Lumens.tip(m.id, n) }
                        .onSuccess { done = true; delay(1200); onClose() }
                        .onFailure { AppModel.say(it.message ?: "Ошибка"); busy = false }
                }
            }) { Text(if(review) "Отправить $n лм" else "Продолжить") }
        },
        dismissButton = { TextButton(enabled=!busy,onClick={ if(review) reviewed=null else onClose() }) { Text(if(review) "Изменить" else "Закрыть") } },
    )
}

/** Кнопка-реакция «люмены» под постом канала */
@Composable
fun LumenReactChip(m: Message, onClick: () -> Unit) {
    val p = P
    val n = Lumens.tips[m.id] ?: 0L
    Row(Modifier.heightIn(min = 28.dp).clip(RoundedCornerShape(16.dp)).background(Color(0xFFF5B04A).copy(alpha = 0.22f))
        .border(1.dp, Color(0xFFF5B04A).copy(alpha = 0.5f), RoundedCornerShape(16.dp)).bouncy(onClick).padding(horizontal = 10.dp, vertical = 4.dp), verticalAlignment = Alignment.CenterVertically) {
        Box { LumenIcon(17.dp);Text("✧",color=Color(0xFFFFD98A),fontSize=8.sp,modifier=Modifier.align(Alignment.TopEnd)) }
        if (n > 0) Text(" $n", color = p.text, fontSize = 13.sp, fontWeight = FontWeight.Bold)
    }
}

/** Кто прочитал сообщение в группе и кто поставил реакцию */
@Composable
fun ReadersDialog(m: Message, onClose: () -> Unit) {
    val p = P
    var rows by remember { mutableStateOf<List<Triple<String, java.util.Date?, String?>>>(emptyList()) }
    var loaded by remember { mutableStateOf(false) }
    LaunchedEffect(m.id) {
        val a = runCatching { Api.rpc("lm_msg_readers", jsonOf("p_msg" to m.id)) as? org.json.JSONArray }.getOrNull()
        val out = ArrayList<Triple<String, java.util.Date?, String?>>(); val seen = HashSet<String>()
        if (a != null) for (i in 0 until a.length()) {
            val o = a.optJSONObject(i) ?: continue
            val u = o.optString("user_id"); if (u.isEmpty() || !seen.add(u)) continue
            out.add(Triple(u, o.date("read_at"), o.str("emoji")))
        }
        AppModel.loadProfiles(out.map { it.first })
        rows = out; loaded = true
    }
    LumoAlert(onDismissRequest = onClose, containerColor = p.panel, title = { Text("Просмотры", color = p.text) },
        text = {
            Column(Modifier.verticalScroll(rememberScrollState())) {
                if (loaded && rows.isEmpty()) Text("Пока никто не прочитал", color = p.muted)
                rows.forEach { (u, d, e) ->
                    Row(Modifier.fillMaxWidth().clickable{onClose();AppModel.push(Screen.Person(u))}.padding(vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                        val pr = AppModel.profiles[u]
                        Avatar(AppModel.displayName(u), pr?.avatarUrl, pr?.color ?: 0, 42.dp)
                        Spacer(Modifier.width(12.dp))
                        Column(Modifier.weight(1f)) {
                            Text(AppModel.displayName(u), color = p.text, fontWeight = FontWeight.SemiBold, fontSize = 16.sp, maxLines = 1)
                            if (d != null) Text(whenText(d), color = p.muted, fontSize = 13.sp)
                        }
                        if (e != null) Text(e, fontSize = 24.sp)
                    }
                }
            }
        },
        confirmButton = { TextButton(onClose) { Text("Готово") } })
}


