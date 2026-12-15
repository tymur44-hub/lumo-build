package ru.volshebnymir.lumo.ui

import ru.volshebnymir.lumo.core.askPremium
import android.os.Build
import android.view.WindowManager
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.animation.core.Animatable
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.VideoCameraFront
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.AutoAwesome
import androidx.compose.material.icons.filled.Celebration
import androidx.compose.material.icons.filled.EmojiEmotions
import androidx.compose.material.icons.filled.Favorite
import androidx.compose.material.icons.filled.Description
import androidx.compose.material.icons.filled.Wallpaper
import androidx.compose.material.icons.filled.Timer
import androidx.compose.material.icons.filled.BarChart
import androidx.compose.material.icons.filled.SmartToy
import androidx.compose.material.icons.filled.Mic
import androidx.compose.material.icons.filled.Apps
import androidx.compose.material.icons.filled.Fingerprint
import androidx.compose.material.icons.filled.Mail
import androidx.compose.material.icons.filled.Palette
import androidx.compose.material.icons.filled.Shield
import androidx.compose.material.icons.filled.Groups
import androidx.compose.material.icons.filled.BlurOn
import androidx.compose.material.icons.filled.FiberManualRecord
import androidx.compose.material.icons.filled.Check
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.material.icons.filled.Star
import androidx.compose.material.icons.filled.WorkspacePremium
import androidx.compose.material.icons.filled.GiftCard
import androidx.compose.material.icons.filled.ChevronRight
import androidx.compose.material.icons.filled.RadioButtonUnchecked
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.material.icons.filled.KeyboardArrowDown
import androidx.compose.material.icons.filled.NotificationsOff
import androidx.compose.material.icons.filled.Schedule
import androidx.compose.material.icons.filled.FormatListBulleted
import androidx.compose.material.icons.automirrored.filled.Send
import androidx.compose.material3.Icon
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import androidx.compose.ui.window.DialogWindowProvider
import kotlinx.coroutines.launch
import org.json.JSONArray
import org.json.JSONObject
import ru.volshebnymir.lumo.core.Api
import ru.volshebnymir.lumo.core.AppModel
import ru.volshebnymir.lumo.core.PREMIUM_SOON
import ru.volshebnymir.lumo.core.isPremium
import ru.volshebnymir.lumo.core.premium
import ru.volshebnymir.lumo.core.setEmojiStatus
import kotlin.random.Random

// ---------------- анимированные смайлик-статусы ----------------

/** Анимированные значки: ключ хранится в профиле как «a:ключ», у остальных клиентов он показывается как обычный эмодзи */
val ANIM_EMOJI = listOf("fire" to "🔥", "heart" to "❤️", "star" to "⭐", "rocket" to "🚀", "crown" to "👑", "gem" to "💎",
    "bolt" to "⚡", "ghost" to "👻", "sun" to "☀️", "moon" to "🌙", "clover" to "🍀", "note" to "🎵",
    "snow" to "❄️", "trophy" to "🏆", "skull" to "💀", "pumpkin" to "🎃", "confetti" to "🎊", "witch" to "🧙")

fun emojiGlyph(s: String): String = if (s.startsWith("a:")) ANIM_EMOJI.firstOrNull { it.first == s.removePrefix("a:") }?.second ?: "⭐" else s

/** Значок статуса: анимированный нарисованный значок или обычный эмодзи */
@Composable
fun StatusEmoji(s: String, size: TextUnit = 16.sp, modifier: Modifier = Modifier) {
    if (!s.startsWith("a:")) { Text(emojiGlyph(s), fontSize = size, modifier = modifier); return }
    val dp = with(LocalDensity.current) { size.toDp() } * 1.15f
    DrawnStatus(s.removePrefix("a:"), dp, modifier)
}

/** Выбор смайлик-статуса: анимированные и обычные */
@Composable
fun EmojiPickerDialog(onPick: ((String) -> Unit)? = null, onClose: () -> Unit) {
    val p = P
    val scope = rememberCoroutineScope()
    fun choose(e: String) { if (onPick != null) { onPick(e); onClose() } else scope.launch { AppModel.setEmojiStatus(e); onClose() } }
    Dialog(onDismissRequest = onClose) {
        Column(Modifier.clip(RoundedCornerShape(26.dp)).background(p.panel).padding(18.dp)) {
            Text("Смайлик-статус", color = p.text, fontWeight = FontWeight.Black, fontSize = 20.sp)
            Text("Значок показывается рядом с вашим именем. Анимированные двигаются у всех, кто пользуется Lumo.", color = p.muted, fontSize = 13.sp, modifier = Modifier.padding(top = 4.dp, bottom = 10.dp))
            Column(Modifier.verticalScroll(rememberScrollState()).height(300.dp)) {
                Text("Анимированные", color = p.muted, fontWeight = FontWeight.Bold, fontSize = 12.sp, modifier = Modifier.padding(vertical = 4.dp))
                ANIM_EMOJI.chunked(4).forEach { row ->
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceEvenly) {
                        row.forEach { (k, _) ->
                            Box(Modifier.size(60.dp).clip(RoundedCornerShape(16.dp)).bouncy { choose("a:$k") }, contentAlignment = Alignment.Center) {
                                StatusEmoji("a:$k", 32.sp)
                            }
                        }
                    }
                }
            }
            Row(Modifier.fillMaxWidth().padding(top = 10.dp), horizontalArrangement = Arrangement.SpaceBetween) {
                Text("Убрать статус", color = p.danger, fontWeight = FontWeight.Bold, modifier = Modifier.bouncy { choose("") }.padding(8.dp))
                Text("Закрыть", color = p.a1, fontWeight = FontWeight.Bold, modifier = Modifier.bouncy { onClose() }.padding(8.dp))
            }
        }
    }
}

// ---------------- страница Lumo Premium ----------------

private data class Plan(val id: String, val title: String, val price: String, val note: String)

private val PLANS = listOf(
    Plan("year", "12 месяцев", "2 490 ₽", "около 207 ₽ в месяц · выгода 48%"),
    Plan("half", "6 месяцев", "1 490 ₽", "около 248 ₽ в месяц"),
    Plan("month", "1 месяц", "199 ₽", "без скидки"),
)

class Feat(val icon: androidx.compose.ui.graphics.vector.ImageVector, val color: Color, val title: String, val desc: String, val soon: Boolean = false)

val FEATURES = listOf(
    Feat(Icons.Filled.AutoAwesome, Color(0xFFFF9F0A), "Анимированные смайлик-статусы", "Двигающийся значок рядом с именем"),
    Feat(Icons.Filled.Celebration, Color(0xFFFF5B7A), "Анимированные эффекты сообщений", "Удерживайте кнопку отправки и выберите эффект"),
    Feat(Icons.Filled.EmojiEmotions, Color(0xFFFFB020), "Анимированные эмодзи", "Вкладка «Анимации» в панели эмодзи: оживающие эмодзи в любом чате"),
    Feat(Icons.Filled.Favorite, Color(0xFFFF5B7A), "До 3 реакций на сообщение", "Без Premium — одна реакция"),
    Feat(Icons.Filled.Description, Color(0xFF2B8CFF), "Файлы до 200 МБ", "Без Premium — до 100 МБ на файл или видео"),
    Feat(Icons.Filled.Wallpaper, Color(0xFF2B8CFF), "Обои для вас и собеседника", "Свои обои в личном чате — только для вас или сразу для двоих"),
    Feat(Icons.Filled.Timer, Color(0xFF1FB6A6), "Исчезающие сообщения", "Автоудаление в чате через час, день, неделю или месяц"),
    Feat(Icons.Filled.BarChart, Color(0xFF22A6FF), "Статистика каналов", "Подписчики и посты по дням"),
    Feat(Icons.Filled.SmartToy, Color(0xFFFF8A3D), "Создание своих ботов", "Через @botfather командой /newbot"),
    Feat(Icons.Filled.Mic, Color(0xFFA35BFF), "Расшифровка голосовых и кружков", "Текст под голосовым. На iPhone работает, на Android — в разработке"),
    Feat(Icons.Filled.Apps, Color(0xFF5B6CFF), "Иконки приложения", "Шесть оформлений иконки с премиум-значком"),
    Feat(Icons.Filled.Fingerprint, Color(0xFF5B6CFF), "Блокировка и биометрия", "Код, отпечаток пальца или Face ID при входе"),
    Feat(Icons.Filled.Mail, Color(0xFFFFB020), "Писать мне только Premium", "Ограничьте входящие сообщения в «Конфиденциальности»"),
    Feat(Icons.Filled.Palette, Color(0xFFE05BFF), "Свои цвета и фоны чатов", "Цвет сообщений, обои и акценты оформления"),
    Feat(Icons.Filled.Shield, Color(0xFF2B8CFF), "Запрет пересылки и скриншотов", "Защищённый чат: на Android скриншоты блокируются, на iPhone экран скрывается при записи"),
    Feat(Icons.Filled.Groups, Color(0xFF34C759), "Групповые голосовые и видеозвонки", "Звонок с несколькими участниками"),
    Feat(Icons.Filled.VideoCameraFront, Color(0xFFFF5E8A), "Видео-аватарка", "Видео до 10 секунд вместо фото — играет по кругу у всех в списке чатов (установка — в приложении для iPhone)"),
    Feat(Icons.Filled.BlurOn, Color(0xFF64D2FF), "Размытие и замена фона в звонке", "Скройте комнату за спиной", soon = true),
    Feat(Icons.Filled.FiberManualRecord, Color(0xFFFF453A), "Запись звонка с согласия собеседника", "Собеседник должен подтвердить запись", soon = true),
    Feat(Icons.Filled.Star, Color(0xFFFFB020), "Значок Premium", "Звезда рядом с именем в чатах и профиле"),
)

private val ABOUT = listOf(
    "Что это" to "Lumo Premium — необязательная подписка с дополнительными возможностями для общения. Основные функции мессенджера остаются бесплатными.",
    "Где работает" to "Подписка привязана к вашему аккаунту и действует на всех устройствах: сайт, iOS, Android и Windows.",
    "Как оформить" to "Нажмите «Оформить Premium» и оплатите банковской картой через ЮMoney прямо в Lumo. После оплаты значок и функции включаются сами, обычно за минуту.",
    "Безопасность" to "Шифрование медиа остаётся бесплатным для всех. Premium не даёт доступа к чужим перепискам.",
    "Скоро" to "Функции с пометкой «в разработке» появятся в следующих обновлениях.",
)

/** Кнопка с градиентом и бегущим бликом */
@Composable
fun ShimmerButton(text: String, modifier: Modifier = Modifier, onClick: () -> Unit) {
    val tr = rememberInfiniteTransition(label = "shim")
    val x by tr.animateFloat(-0.4f, 1.4f, infiniteRepeatable(tween(2200, easing = LinearEasing), RepeatMode.Restart), label = "x")
    val base = Brush.horizontalGradient(listOf(Color(0xFF5B8CFF), Color(0xFFA066FF), Color(0xFFD86BFF)))
    Box(modifier.fillMaxWidth().clip(RoundedCornerShape(26.dp)).background(base).bouncy { onClick() }
        .drawWithContent {
            drawContent()
            val w = size.width
            val cx = w * x
            drawRect(Brush.horizontalGradient(listOf(Color.Transparent, Color.White.copy(alpha = 0.38f), Color.Transparent), cx - w * 0.18f, cx + w * 0.18f))
        }.padding(vertical = 15.dp), contentAlignment = Alignment.Center) {
        Text(text, color = Color.White, fontWeight = FontWeight.Black, fontSize = 17.sp, textAlign = TextAlign.Center)
    }
}

@Composable
fun PremiumScreen() {
    val p = P
    var plan by remember { mutableStateOf("year") }
    var until by remember { mutableStateOf<String?>(null) }
    var owner by remember { mutableStateOf(false) }
    var emo by remember { mutableStateOf(false) }
    var detail by remember { mutableStateOf<Int?>(null) }
    var recipient by remember { mutableStateOf(false) }
    val months = when(plan) { "year" -> 12; "half" -> 6; else -> 1 }
    val heroFeatures = listOf(0,4,13,9)
    LaunchedEffect(Unit) {
        AppModel.loadMe()
        val r = runCatching { Api.rpc("lm_my_premium") }.getOrNull()
        val o = (r as? JSONObject) ?: (r as? JSONArray)?.optJSONObject(0)
        if (o != null) { owner = o.optBoolean("owner"); until = o.optString("until").takeIf { it.isNotEmpty() && it != "null" } }
    }
    if (emo) EmojiPickerDialog { emo = false }
    if (recipient) FlowRecipientPicker(true,{recipient=false},{recipient=false;Pay.showPlans(it, months)})
    detail?.let { i -> PremiumDetailDialog(i, owner, onClose = { detail = null }) { detail=null; Pay.showPlans(months=months) } }
    Column(Modifier.fillMaxSize().background(p.bg)) {
        TopBar("Premium")
        Column(Modifier.weight(1f).verticalScroll(rememberScrollState()).padding(horizontal = 16.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
            Box(Modifier.fillMaxWidth().height(153.dp).clip(RoundedCornerShape(26.dp))
                .background(Brush.linearGradient(if (p.dark) listOf(Color(0xFF161422),Color(0xFF36234C),Color(0xFF6949A3)) else listOf(Color(0xFFEBE1FF),Color(0xFFCDBBFF),Color(0xFFA99AF8))))
                .border(1.dp,Color.White.copy(alpha=.28f),RoundedCornerShape(26.dp))) {
                val ink = if (p.dark) Color.White else Color(0xFF302254)
                androidx.compose.foundation.Canvas(Modifier.align(Alignment.CenterEnd).size(145.dp,116.dp)) {
                    drawOval(Color.White.copy(alpha=.25f), style=androidx.compose.ui.graphics.drawscope.Stroke(1.dp.toPx()))
                }
                androidx.compose.foundation.Canvas(Modifier.align(Alignment.CenterEnd).padding(end=20.dp).size(83.dp)) {
                    val w=size.width; val h=size.height
                    val path=androidx.compose.ui.graphics.Path().apply {
                        moveTo(w*.07f,h*.24f); lineTo(w*.31f,h*.47f); lineTo(w*.5f,h*.08f); lineTo(w*.69f,h*.47f); lineTo(w*.93f,h*.24f); lineTo(w*.81f,h*.82f); lineTo(w*.19f,h*.82f); close()
                    }
                    drawPath(path,Brush.linearGradient(listOf(Color(0xFFFFF0AE),Color(0xFFB98BFF),Color(0xFF6E55DA))))
                }
                Column(Modifier.align(Alignment.CenterStart).padding(start=18.dp,end=103.dp),verticalArrangement=Arrangement.spacedBy(9.dp)) {
                    Text("Lumo Premium",color=ink,fontWeight=FontWeight.Bold,fontSize=21.sp,maxLines=1)
                    Text(if (AppModel.isPremium) (if(owner) "Активен бессрочно" else until?.let{"До "+it.take(10)} ?: "Подписка активна") else "Не активен",
                        color=ink,fontWeight=FontWeight.SemiBold,fontSize=12.sp,modifier=Modifier.clip(RoundedCornerShape(20.dp)).background(Color.White.copy(alpha=.22f)).padding(horizontal=11.dp,vertical=7.dp))
                    Text("Больше свободы в общении",color=ink.copy(alpha=.78f),fontSize=12.sp)
                }
            }
            PremiumFlowPurchase(months)
            if (AppModel.isPremium) Row(Modifier.fillMaxWidth().glassChip(RoundedCornerShape(18.dp)).bouncy{emo=true}.padding(14.dp),verticalAlignment=Alignment.CenterVertically) {
                Icon(Icons.Filled.EmojiEmotions,null,tint=p.a1)
                Text("Мой эмодзи-статус",color=p.text,modifier=Modifier.weight(1f).padding(start=10.dp))
                AppModel.me?.emojiStatus?.let { StatusEmoji(it,23.sp) }
                Icon(Icons.Filled.ChevronRight,null,tint=p.muted)
            }
            Text("Преимущества Premium",color=p.text,fontWeight=FontWeight.Bold,fontSize=21.sp)
            PremiumFlowGrid(heroFeatures) { detail=it }
            Text("Тарифы",color=p.text,fontWeight=FontWeight.Bold,fontSize=21.sp)
            Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(8.dp)) {
                PLANS.reversed().forEach { pl ->
                    val selected=plan==pl.id
                    val period=when(pl.id) {"year"->"207,50 ₽/мес";"half"->"248,33 ₽/мес";else->"За месяц"}
                    val outline by androidx.compose.animation.animateColorAsState(if(selected)p.a1 else p.line,label="plan")
                    Column(Modifier.weight(1f).height(126.dp).clip(RoundedCornerShape(18.dp)).background(if(selected)p.a1.copy(alpha=.12f) else p.panel)
                        .border(if(selected)1.5.dp else .7.dp,outline,RoundedCornerShape(18.dp)).bouncy{plan=pl.id}.padding(10.dp),verticalArrangement=Arrangement.spacedBy(6.dp)) {
                        Text(pl.title,color=p.text,fontSize=12.sp,fontWeight=FontWeight.SemiBold,maxLines=1)
                        Text(pl.price,color=p.text,fontSize=17.sp,fontWeight=FontWeight.Bold,maxLines=1)
                        Text(period,color=p.muted,fontSize=10.sp,maxLines=1)
                        Spacer(Modifier.weight(1f))
                        Icon(if(selected)Icons.Filled.CheckCircle else Icons.Filled.RadioButtonUnchecked,null,tint=outline,modifier=Modifier.size(20.dp))
                    }
                }
            }
            PremiumFlowPurchase(months)
            Row(Modifier.fillMaxWidth().glassChip(RoundedCornerShape(22.dp)).bouncy{recipient=true}.padding(13.dp),verticalAlignment=Alignment.CenterVertically) {
                Box(Modifier.size(48.dp).clip(RoundedCornerShape(15.dp)).background(p.a1.copy(alpha=.12f)),contentAlignment=Alignment.Center){ Icon(Icons.Filled.GiftCard,null,tint=p.a1,modifier=Modifier.size(25.dp)) }
                Column(Modifier.weight(1f).padding(horizontal=12.dp)){ Text("Подарить Premium",color=p.text,fontWeight=FontWeight.Bold,fontSize=16.sp); Text("Подарите подписку другу",color=p.muted,fontSize=12.sp) }
                Icon(Icons.Filled.ChevronRight,null,tint=p.muted)
            }
            Text("Все возможности",color=p.text,fontWeight=FontWeight.Bold,fontSize=21.sp)
            PremiumFlowGrid(FEATURES.indices.filter{it !in heroFeatures}) {detail=it}
            Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(22.dp)).background(p.panel).padding(16.dp)) {
                Text("О Lumo Premium",color=p.text,fontWeight=FontWeight.Bold,fontSize=18.sp)
                ABOUT.forEach { (h,d) -> Text(h,color=p.a1,fontWeight=FontWeight.Bold,fontSize=13.sp,modifier=Modifier.padding(top=12.dp)); Text(d,color=p.muted,fontSize=14.sp) }
            }
            Spacer(Modifier.height(40.dp).navigationBarsPadding())
        }
    }
}
@Composable
private fun PremiumFlowPurchase(months:Int) {
    val p=P
    Box(Modifier.fillMaxWidth().height(51.dp).clip(RoundedCornerShape(30.dp)).background(Brush.linearGradient(listOf(Color(0xFF9573EF),Color(0xFF7653DB)))).border(1.dp,Color.White.copy(alpha=.27f),RoundedCornerShape(30.dp)).bouncy { Pay.showPlans(months=months) },contentAlignment=Alignment.Center) {
        Text(if(AppModel.isPremium)"Продлить Premium" else "Подключить Premium",color=Color.White,fontWeight=FontWeight.Bold,fontSize=16.sp)
    }
}
@Composable
private fun PremiumFlowGrid(indices:List<Int>,onOpen:(Int)->Unit) {
    val p=P
    Column(verticalArrangement=Arrangement.spacedBy(10.dp)) {
        indices.chunked(2).forEach { pair ->
            Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(10.dp)) {
                pair.forEach { i ->
                    val f=FEATURES[i]
                    Column(Modifier.weight(1f).height(140.dp).clip(RoundedCornerShape(18.dp)).background(p.panel).bouncy{onOpen(i)}.padding(11.dp),verticalArrangement=Arrangement.spacedBy(6.dp)) {
                        Box(Modifier.size(35.dp).clip(RoundedCornerShape(10.dp)).background(p.a1.copy(alpha=.12f)),contentAlignment=Alignment.Center){Icon(f.icon,null,tint=p.a1,modifier=Modifier.size(20.dp))}
                        Text(f.title,color=p.text,fontWeight=FontWeight.SemiBold,fontSize=13.sp,maxLines=2,overflow=TextOverflow.Ellipsis)
                        Text(if(f.soon)"В разработке" else f.desc,color=p.muted,fontSize=11.sp,maxLines=2,overflow=TextOverflow.Ellipsis)
                    }
                }
                if(pair.size==1) Spacer(Modifier.weight(1f))
            }
        }
    }
}


// ---------------- эффекты сообщений ----------------

val FX_LIST = listOf("👍", "👎", "❤️", "🔥", "🎉", "💩", "😍", "🤩", "🥳", "💯", "👏", "😂", "😢", "😡")

private class Particle(val x: Float, val delay: Float, val size: Float, val dx: Float, val dy: Float, val rot: Float)

/** Облако эмодзи, летящее по экрану */
@Composable
fun FxOverlay(emoji: String, onDone: () -> Unit) {
    val up = emoji == "🔥" || emoji == "❤️" || emoji == "😍"
    val down = emoji == "💩"
    val parts = remember(emoji) {
        List(28) {
            Particle(0.08f + Random.nextFloat() * 0.84f, Random.nextFloat() * 0.35f, 22f + Random.nextFloat() * 32f,
                (Random.nextFloat() - 0.5f) * (if (up || down) 0.3f else 0.9f),
                if (up) -(0.4f + Random.nextFloat() * 0.35f) else if (down) (0.5f + Random.nextFloat() * 0.3f) else (Random.nextFloat() - 0.5f) * 0.6f,
                (Random.nextFloat() - 0.5f) * 120f)
        }
    }
    val prog = remember(emoji) { Animatable(0f) }
    LaunchedEffect(emoji) { prog.animateTo(1f, tween(2800, easing = LinearEasing)); onDone() }
    BoxWithConstraints(Modifier.fillMaxSize()) {
        val w = with(LocalDensity.current) { maxWidth.toPx() }
        val h = with(LocalDensity.current) { maxHeight.toPx() }
        parts.forEach { q ->
            val t = ((prog.value - q.delay) / (1f - q.delay)).coerceIn(0f, 1f)
            val alpha = if (t < 0.15f) t / 0.15f else 1f - (t - 0.15f) / 0.85f
            val y0 = if (up) h * (0.7f + q.delay * 0.7f) else if (down) h * 0.05f else h * 0.5f
            Text(emoji, fontSize = q.size.sp, modifier = Modifier.graphicsLayer {
                translationX = w * q.x + q.dx * w * t
                translationY = y0 + q.dy * h * t
                this.alpha = alpha.coerceIn(0f, 1f)
                val s = 0.3f + 0.9f * t; scaleX = s; scaleY = s; rotationZ = q.rot * t
            })
        }
    }
}

/** Меню долгого нажатия на кнопку отправки: эффекты и действия */
@Composable
fun SendMenuDialog(text: String, onClose: () -> Unit, onFx: (String) -> Unit, onAction: (Int) -> Unit, onSend: () -> Unit) {
    val p = P
    val prem = AppModel.isPremium
    var more by remember { mutableStateOf(false) }
    Dialog(onDismissRequest = onClose, properties = DialogProperties(usePlatformDefaultWidth = false)) {
        val w = (LocalView.current.parent as? DialogWindowProvider)?.window
        SideEffect {
            try {
                w?.setDimAmount(0.3f)
                if (Build.VERSION.SDK_INT >= 31 && w != null) {
                    w.addFlags(WindowManager.LayoutParams.FLAG_BLUR_BEHIND)
                    val lp = w.attributes; lp.blurBehindRadius = 40; w.attributes = lp
                }
            } catch (_: Throwable) {}
        }
        Box(Modifier.fillMaxSize().clickable(indication = null, interactionSource = remember { androidx.compose.foundation.interaction.MutableInteractionSource() }) { onClose() }.padding(14.dp), contentAlignment = Alignment.BottomEnd) {
            Column(Modifier.navigationBarsPadding().padding(bottom = 70.dp), horizontalAlignment = Alignment.End, verticalArrangement = Arrangement.spacedBy(10.dp)) {
                if(prem) Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(28.dp)).background(p.panel2.copy(alpha = 0.94f)).padding(horizontal = 10.dp, vertical = 10.dp)) {
                    Text("Добавить анимированный эффект", color = p.muted, fontSize = 14.sp, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth().padding(bottom = 6.dp))
                    val first = FX_LIST.take(7)
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                        first.forEach { e -> FxCell(e, prem) { onFx(e) } }
                    }
                    if (more) Row(Modifier.fillMaxWidth().padding(top = 4.dp), horizontalArrangement = Arrangement.SpaceBetween) {
                        FX_LIST.drop(7).forEach { e -> FxCell(e, prem) { onFx(e) } }
                    } else Box(Modifier.align(Alignment.End).padding(top = 2.dp).size(32.dp).clip(CircleShape).background(p.a1.copy(alpha = 0.35f)).bouncy { more = true }, contentAlignment = Alignment.Center) {
                        Icon(Icons.Filled.KeyboardArrowDown, null, tint = Color.White, modifier = Modifier.size(20.dp))
                    }
                }
                Row(verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    Text(text.take(400), color = Color.White, fontSize = 16.sp, modifier = Modifier.weight(1f, fill = false)
                        .clip(RoundedCornerShape(20.dp, 20.dp, 6.dp, 20.dp)).background(p.accent).padding(horizontal = 14.dp, vertical = 9.dp))
                    Box(Modifier.size(48.dp).clip(CircleShape).background(p.accent).bouncy { onSend() }, contentAlignment = Alignment.Center) {
                        Icon(Icons.AutoMirrored.Filled.Send, null, tint = Color.White)
                    }
                }
                Column(Modifier.width(260.dp).clip(RoundedCornerShape(26.dp)).background(p.panel2.copy(alpha = 0.94f)).padding(6.dp)) {
                    MenuRow(Icons.Filled.NotificationsOff, "Отправить без звука") { onAction(0) }
                    MenuRow(Icons.Filled.Schedule, "Отложить отправку") { onAction(1) }
                    MenuRow(Icons.Filled.FormatListBulleted, "Запланированные") { onAction(2) }
                }
            }
        }
    }
}

@Composable
private fun FxCell(e: String, prem: Boolean, onClick: () -> Unit) {
    val p = P
    Box(Modifier.size(42.dp).clip(CircleShape).bouncy { onClick() }, contentAlignment = Alignment.Center) {
        Text(e, fontSize = 28.sp)
        if (!prem) Box(Modifier.align(Alignment.BottomEnd).size(15.dp).clip(CircleShape).background(p.muted), contentAlignment = Alignment.Center) {
            Icon(Icons.Filled.Lock, null, tint = Color.White, modifier = Modifier.size(9.dp))
        }
    }
}

@Composable
private fun MenuRow(icon: androidx.compose.ui.graphics.vector.ImageVector, t: String, onClick: () -> Unit) {
    val p = P
    Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(20.dp)).bouncy { onClick() }.padding(horizontal = 14.dp, vertical = 13.dp), verticalAlignment = Alignment.CenterVertically) {
        Icon(icon, null, tint = p.text, modifier = Modifier.size(22.dp))
        Spacer(Modifier.width(14.dp))
        Text(t, color = p.text, fontSize = 16.sp)
    }
}


// ---------------- иконка приложения ----------------

private val ICONS = listOf(
    Triple("Classic", "Классика", ru.volshebnymir.lumo.R.drawable.ic_alt_classic),
    Triple("Gold", "Золото", ru.volshebnymir.lumo.R.drawable.ic_alt_gold),
    Triple("Aurora", "Аврора", ru.volshebnymir.lumo.R.drawable.ic_alt_aurora),
    Triple("Midnight", "Полночь", ru.volshebnymir.lumo.R.drawable.ic_alt_midnight),
    Triple("Sakura", "Сакура", ru.volshebnymir.lumo.R.drawable.ic_alt_sakura),
    Triple("Neon", "Неон", ru.volshebnymir.lumo.R.drawable.ic_alt_neon),
    Triple("Vice", "Vice Nights", ru.volshebnymir.lumo.R.drawable.ic_alt_vice),
)

private fun iconComponent(ctx: android.content.Context, k: String) = android.content.ComponentName(ctx.packageName, "ru.volshebnymir.lumo.Icon$k")

private fun currentIcon(ctx: android.content.Context): String {
    val pm = ctx.packageManager
    for ((k, _, _) in ICONS) {
        val st = pm.getComponentEnabledSetting(iconComponent(ctx, k))
        if (st == android.content.pm.PackageManager.COMPONENT_ENABLED_STATE_ENABLED) return k
    }
    return "Classic"
}

private fun applyIcon(ctx: android.content.Context, key: String) {
    val pm = ctx.packageManager
    pm.setComponentEnabledSetting(iconComponent(ctx, key), android.content.pm.PackageManager.COMPONENT_ENABLED_STATE_ENABLED, android.content.pm.PackageManager.DONT_KILL_APP)
    for ((k, _, _) in ICONS) if (k != key)
        pm.setComponentEnabledSetting(iconComponent(ctx, k), android.content.pm.PackageManager.COMPONENT_ENABLED_STATE_DISABLED, android.content.pm.PackageManager.DONT_KILL_APP)
}

@Composable
fun AppIconDialog(onClose: () -> Unit) {
    val p = P
    val ctx = androidx.compose.ui.platform.LocalContext.current
    var cur by remember { mutableStateOf(currentIcon(ctx)) }
    Dialog(onDismissRequest = onClose) {
        Column(Modifier.clip(RoundedCornerShape(26.dp)).background(p.panel).padding(18.dp)) {
            Text("Иконка приложения", color = p.text, fontWeight = FontWeight.Black, fontSize = 20.sp)
            Text("Иконка на экране телефона поменяется. Лаунчер может обновить её через несколько секунд.", color = p.muted, fontSize = 13.sp, modifier = Modifier.padding(top = 4.dp, bottom = 12.dp))
            ICONS.filter { it.first != "Vice" || Vice.available || cur == "Vice" }.chunked(3).forEach { row ->
                Row(Modifier.fillMaxWidth().padding(bottom = 10.dp), horizontalArrangement = Arrangement.SpaceEvenly) {
                    row.forEach { (k, title, res) ->
                        Column(Modifier.clip(RoundedCornerShape(16.dp)).bouncy {
                            if (k != "Classic" && k != "Vice" && !AppModel.isPremium) AppModel.askPremium()
                            else { applyIcon(ctx, k); cur = k }
                        }.padding(6.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                            androidx.compose.foundation.Image(androidx.compose.ui.res.painterResource(res), null,
                                Modifier.size(70.dp).clip(RoundedCornerShape(16.dp)).then(if (cur == k) Modifier.border(3.dp, p.a1, RoundedCornerShape(16.dp)) else Modifier))
                            Text(title, color = if (cur == k) p.a1 else p.text, fontSize = 13.sp, fontWeight = FontWeight.SemiBold, modifier = Modifier.padding(top = 4.dp))
                        }
                    }
                }
            }
            Text("Закрыть", color = p.a1, fontWeight = FontWeight.Bold, modifier = Modifier.align(Alignment.End).bouncy { onClose() }.padding(8.dp))
        }
    }
}
