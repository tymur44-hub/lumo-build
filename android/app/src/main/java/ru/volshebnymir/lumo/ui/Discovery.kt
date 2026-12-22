package ru.volshebnymir.lumo.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Bookmark
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import ru.volshebnymir.lumo.core.*

@Composable
fun RecipientAvatar(chat: ChatItem?, side: Int) {
    if (chat == null || chat.isPrivate && chat.peerId == AppModel.myId) {
        Box(Modifier.size(side.dp).background(Color(0xff259ded), CircleShape), contentAlignment = Alignment.Center) {
            Icon(Icons.Filled.Bookmark, "Избранное", tint = Color.White, modifier = Modifier.size((side * 0.5f).dp))
        }
    } else Avatar(chat.displayName, chat.displayAvatar, chat.displayColor, side.dp)
}

@Composable
fun Discovery(query: String, results: List<SearchResult>, close: () -> Unit) {
    val p = P
    val owner = AppModel.myId ?: return
    val prefs = LocalContext.current.getSharedPreferences("search.history", 0)
    var recent by remember(owner) { mutableStateOf(prefs.getString(owner,"").orEmpty().split(",").filter { it.isNotBlank() }) }
    var counts by remember(owner) { mutableStateOf(emptyMap<String,Int>()) }
    var category by remember { mutableStateOf("Чаты") }
    fun save(ids: List<String>) {
        recent = ids.distinct().take(40)
        prefs.edit().putString(owner, recent.joinToString(",")).apply()
    }
    fun choose(chat: ChatItem) {
        save(listOf(chat.id) + recent.filter { it != chat.peerId })
        close()
        AppModel.open(chat.id)
    }
    LaunchedEffect(owner) {
        runCatching {
            Api.select("lm_messages", mapOf("select" to "chat_id", "sender_id" to "eq.$owner", "order" to "id.desc", "limit" to "1000"))
        }.onSuccess { rows -> counts = rows.groupingBy { it.optString("chat_id") }.eachCount() }
    }
    val q = query.trim().removePrefix("@")
    val history = q.isEmpty() && category == "Чаты"
    val local = if (history) recent.mapNotNull { id -> AppModel.chats.firstOrNull { it.id == id || it.peerId == id } }.distinctBy { it.id }
        else AppModel.chats.filter { c ->
            when (category) {
                "Каналы" -> c.isChannel && c.displayName.contains(q,true)
                "Приложения" -> c.peerBot && c.displayName.contains(q,true)
                "Посты" -> c.isChannel && c.lastBody?.contains(q,true) == true
                else -> c.displayName.contains(q,true) || c.peerUsername?.contains(q,true) == true
            }
        }
    Column(Modifier.fillMaxSize().imePadding().navigationBarsPadding()) {
        LazyColumn(Modifier.weight(1f)) {
            if (history) {
                item {
                    LazyRow(Modifier.padding(vertical = 10.dp)) {
                        items(AppModel.chats.filter { it.isPrivate && !it.peerBot && it.peerId != owner && it.lastId != null }
                            .sortedByDescending { counts[it.id] ?: 0 }.take(20)) { chat ->
                            Column(Modifier.width(80.dp).bouncy { choose(chat) }, horizontalAlignment = Alignment.CenterHorizontally) {
                                RecipientAvatar(chat, 60)
                                Text(chat.displayName, fontSize = 12.sp, maxLines = 1, overflow = TextOverflow.Ellipsis, color = p.text)
                            }
                        }
                    }
                    Row(Modifier.fillMaxWidth().padding(14.dp)) {
                        Text("НЕДАВНИЕ", color = p.muted, fontSize = 13.sp)
                        Spacer(Modifier.weight(1f))
                        Text("Очистить", color = p.muted, modifier = Modifier.bouncy { save(emptyList()) })
                    }
                }
            }
            items(local) { chat ->
                Row(Modifier.fillMaxWidth().bouncy { choose(chat) }.padding(horizontal = 14.dp, vertical = 6.dp),
                    verticalAlignment = Alignment.CenterVertically) {
                    Box(Modifier.bouncy{close();AppModel.push(Screen.Info(chat.id))}){RecipientAvatar(chat,42)}
                    Column(Modifier.padding(start = 12.dp)) {
                        Text(if (chat.isPrivate && chat.peerId == owner) "Избранное" else chat.displayName, color = p.text, maxLines = 1)
                        Text(when {
                            category == "Посты" -> chat.lastBody.orEmpty()
                            chat.peerBot -> "Бот"
                            chat.isPrivate -> AppModel.lastSeenText(chat.peerId)
                            else -> "${chat.membersCount} уч."
                        }, color = p.muted, fontSize = 13.sp, maxLines = 1)
                    }
                }
            }
            if (q.isNotEmpty()) items(results.filter { r ->
                (category == "Чаты" || category == "Каналы" && r.kind == "channel") &&
                    local.none { it.peerId == r.id || it.id == r.id }
            }) { r -> ResultRow(r) { save(listOf(r.id) + recent); close() } }
        }
        LazyRow(Modifier.fillMaxWidth().padding(8.dp).glassChip(CircleShape).padding(4.dp)) {
            items(listOf("Чаты","Каналы","Приложения","Посты")) { tab -> Pill(tab, tab == category) { category = tab } }
        }
    }
}
