package ru.volshebnymir.lumo.ui

import androidx.compose.animation.core.*
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import kotlinx.coroutines.launch
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

/** First Flow: native pager, static background, lightweight transitions. */
@Composable
fun WelcomeScreen(onContinue: () -> Unit) {
    val p = P
    val pager = androidx.compose.foundation.pager.rememberPagerState(pageCount = { 3 })
    val scope = rememberCoroutineScope()
    val titles = listOf("Общение.\nПо-новому.", "Моменты,\nкоторые рядом.", "Личное.\nОстаётся личным.")
    val details = listOf("Ближе к тем, кто важен. Откройте новый мир общения.", "Истории, звонки, голосовые и подарки. Всё в одном месте.", "Управляйте приватностью и общайтесь в своём пространстве.")
    val icons = listOf(Icons.Filled.ChatBubble, Icons.Filled.Star, Icons.Filled.Shield)
    val cards = listOf("Привет! ✨" to "Голосовое · 0:12", "Новая история" to "Подарок · 100 люменов", "Приватность" to "Ваши настройки")
    var agree by remember { mutableStateOf(false) }
    var policy by remember { mutableStateOf(false) }
    var warn by remember { mutableStateOf(false) }
    fun advance(toPhone: Boolean) {
        if (toPhone && agree) onContinue()
        else if (toPhone) { warn = true; scope.launch { pager.animateScrollToPage(2) } }
        else scope.launch { pager.animateScrollToPage((pager.currentPage + 1).coerceAtMost(2)) }
    }
    if (policy) PolicyDialog { policy = false }
    Column(Modifier.fillMaxSize().background(p.bg).statusBarsPadding().navigationBarsPadding().padding(horizontal = 24.dp),
        horizontalAlignment = Alignment.CenterHorizontally) {
        Row(Modifier.fillMaxWidth().padding(top = 12.dp), verticalAlignment = Alignment.CenterVertically) {
            Text("Lumo ✦", color = p.text, fontSize = 23.sp, fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f))
            androidx.compose.material3.TextButton(onClick = { advance(true) }) { Text("Пропустить", color = p.a1) }
        }
        androidx.compose.foundation.pager.HorizontalPager(state = pager, modifier = Modifier.weight(1f).fillMaxWidth()) { i ->
            Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).padding(vertical = 14.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
                Box(Modifier.fillMaxWidth().height(226.dp), contentAlignment = Alignment.Center) {
                    Box(Modifier.size(212.dp).border(1.dp, p.a1.copy(alpha = 0.2f), CircleShape))
                    Box(Modifier.size(174.dp).clip(CircleShape).background(p.a1.copy(alpha = 0.09f)))
                    Box(Modifier.size(126.dp).clip(RoundedCornerShape(38.dp)).background(p.accent).border(1.dp, Color.White.copy(alpha = 0.25f), RoundedCornerShape(38.dp)), contentAlignment = Alignment.Center) {
                        Icon(icons[i], null, tint = Color.White, modifier = Modifier.size(58.dp))
                    }
                    Text(cards[i].first, color = p.text, fontSize = 12.sp, fontWeight = FontWeight.Bold, modifier = Modifier.offset(x = 66.dp, y = (-77).dp).clip(RoundedCornerShape(22.dp)).background(p.panel).border(1.dp, p.a1.copy(alpha = 0.2f), RoundedCornerShape(22.dp)).padding(12.dp))
                    Text(cards[i].second, color = p.text, fontSize = 12.sp, modifier = Modifier.offset(x = (-52).dp, y = 76.dp).clip(RoundedCornerShape(22.dp)).background(p.panel).border(1.dp, p.a1.copy(alpha = 0.2f), RoundedCornerShape(22.dp)).padding(12.dp))
                }
                Text("ДОБРО ПОЖАЛОВАТЬ", color = p.a1, fontSize = 11.sp, letterSpacing = 2.sp, fontWeight = FontWeight.SemiBold)
                Spacer(Modifier.height(12.dp))
                Text(titles[i], color = p.text, fontSize = 32.sp, fontWeight = FontWeight.Black, textAlign = TextAlign.Center)
                Spacer(Modifier.height(10.dp))
                Text(details[i], color = p.muted, fontSize = 15.sp, textAlign = TextAlign.Center)
            }
        }
        Row(horizontalArrangement = Arrangement.spacedBy(6.dp), modifier = Modifier.padding(vertical = 10.dp)) {
            repeat(3) { i -> Box(Modifier.width(if (pager.currentPage == i) 24.dp else 6.dp).height(6.dp).clip(CircleShape).background(if (pager.currentPage == i) p.a1 else p.muted.copy(alpha = 0.3f))) }
        }
        if (pager.currentPage == 2 || warn) ConsentRow(agree, { agree = it; warn = false }) { policy = true }
        if (warn && !agree) Text("Примите Политику конфиденциальности", color = p.danger, fontSize = 12.sp)
        GradientButton(if (pager.currentPage == 2) "Начать общение" else "Продолжить") { advance(pager.currentPage == 2) }
        androidx.compose.material3.TextButton(onClick = { advance(true) }) { Text("У меня уже есть аккаунт", color = p.a1) }
        Spacer(Modifier.height(12.dp))
    }
}
