package ru.volshebnymir.lumo.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.SystemUpdate
import androidx.compose.material3.Button
import androidx.compose.material3.Icon
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import ru.volshebnymir.lumo.core.AndroidUpdater

/** Встроенная плашка обновления — загрузка APK и запуск системной установки без перехода на сайт. */
@Composable
fun AndroidUpdateBanner(modifier: Modifier = Modifier) {
    val context = LocalContext.current
    val state = AndroidUpdater.state
    if (!AndroidUpdater.available && state != "error") return
    Row(
        modifier.fillMaxWidth().padding(horizontal = 10.dp, vertical = 7.dp)
            .clip(RoundedCornerShape(18.dp))
            .background(Brush.linearGradient(listOf(Color(0xFF6655D9), Color(0xFF168FC2))))
            .padding(horizontal = 13.dp, vertical = 10.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        Icon(Icons.Filled.SystemUpdate, null, tint = Color.White)
        Column(Modifier.weight(1f)) {
            Text(
                when (state) {
                    "downloading" -> "Скачиваем обновление Lumo…"
                    "installing" -> "Открываем установщик Android…"
                    "waiting_permission" -> "Разрешите установку Lumo"
                    "error" -> "Не удалось обновить Lumo"
                    else -> "Доступно обновление Lumo"
                },
                color = Color.White, fontWeight = FontWeight.Bold, fontSize = 13.sp
            )
            Text(
                if (state == "downloading") "${(AndroidUpdater.progress * 100).toInt()}% · сборка ${AndroidUpdater.latestBuild}"
                else "Новая сборка ${AndroidUpdater.latestBuild} · установится поверх текущей",
                color = Color.White.copy(alpha = 0.82f), fontSize = 11.sp
            )
            if (state == "downloading") {
                LinearProgressIndicator(
                    progress = { AndroidUpdater.progress },
                    modifier = Modifier.fillMaxWidth().padding(top = 5.dp),
                    color = Color.White,
                    trackColor = Color.White.copy(alpha = 0.22f)
                )
            }
        }
        if (state != "downloading" && state != "installing") {
            Button(
                onClick = { AndroidUpdater.install(context) },
                shape = RoundedCornerShape(13.dp)
            ) { Text(if (state == "waiting_permission") "Продолжить" else if (state == "error") "Повторить" else "Обновить") }
        }
    }
}
