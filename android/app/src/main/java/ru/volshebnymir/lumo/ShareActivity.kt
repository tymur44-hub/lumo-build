package ru.volshebnymir.lumo

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.OpenableColumns
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.grid.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.Close
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.fragment.app.FragmentActivity
import kotlinx.coroutines.*
import org.json.JSONArray
import org.json.JSONObject
import ru.volshebnymir.lumo.core.*
import ru.volshebnymir.lumo.ui.*

class ShareActivity : FragmentActivity() {
    private val owner = AppModel.myId
    private val deliveries = mutableSetOf<Pair<String, Int>>()
    private val attachments = mutableListOf<Upload>()
    private var progress by mutableStateOf("")
    private var busy by mutableStateOf(false)
    private var sent by mutableStateOf(false)
    private var error by mutableStateOf("")
    private data class Upload(val kind: String, val url: String, val meta: JSONObject)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            LumoTheme {
                Box(Modifier.fillMaxSize().background(Color.Black.copy(alpha = 0.25f)).statusBarsPadding().navigationBarsPadding().imePadding()) {
                    Column(Modifier.fillMaxSize().padding(top = 24.dp).background(P.bg, RoundedCornerShape(32.dp)).padding(14.dp),
                        horizontalAlignment = Alignment.CenterHorizontally) {
                        if (owner == null || owner != AppModel.myId || !AppModel.loggedIn) Text("Сначала войдите в Lumo")
                        else if (AppModel.myBan != null) Text("Отправка ограничена")
                        else if (!Extra.locked) picker()
                    }
                    LockOverlay()
                }
            }
        }
    }

    @Composable
    private fun ColumnScope.picker() {
        var query by remember { mutableStateOf("") }
        var caption by remember { mutableStateOf("") }
        val selected = remember { mutableStateListOf<String>() }
        val scope = rememberCoroutineScope()
        var ready by remember { mutableStateOf(false) }
        LaunchedEffect(owner) {
            AppModel.checkBan()
            AppModel.loadBlocks()
            AppModel.loadChats()
            if (owner == AppModel.myId && owner != null) E2E.setup(owner)
            ready = true
        }
        val chats = AppModel.chats.filter { it.canPost && (!it.isPrivate || AppModel.peerBlockText(it.peerId) == null) }
        val saved = chats.firstOrNull { it.isPrivate && it.peerId == owner }
        val targets = listOf(saved) + chats.filter { it != saved }
        fun title(c: ChatItem?) = if (c == saved) "Избранное" else c?.displayName.orEmpty()
        BackHandler(busy) {}
        Box(Modifier.fillMaxWidth()) {
            if (!busy) RoundIcon(Icons.Filled.Close) { finish() }
            Column(Modifier.align(Alignment.Center).padding(horizontal = 46.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                Text("Поделиться", fontSize = 18.sp, color = P.text)
                Text(targets.filter { (it?.id ?: "saved") in selected }.joinToString { title(it) }.ifBlank { "Выберите чаты" },
                    maxLines = 1, color = P.muted, fontSize = 13.sp)
            }
        }
        SearchBox(query, { query = it }, Modifier.fillMaxWidth().padding(vertical = 12.dp))
        LazyVerticalGrid(GridCells.Fixed(5), Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            items(targets.filter { title(it).contains(query,true) }) { chat ->
                val key = chat?.id ?: "saved"
                val chosen = key in selected
                Column(Modifier.bouncy {
                    if (!busy && deliveries.isEmpty() && ready) {
                        if (chosen) selected.remove(key) else selected.add(key)
                    }
                }, horizontalAlignment = Alignment.CenterHorizontally) {
                    Box(Modifier.border(2.dp, if (chosen) P.a1 else Color.Transparent, CircleShape).padding(4.dp)) {
                        RecipientAvatar(chat, 52)
                        if (chosen) Icon(Icons.Filled.CheckCircle, null, Modifier.size(19.dp).align(Alignment.BottomEnd).background(Color.White,CircleShape), tint = P.a1)
                    }
                    Text(title(chat), color = if (chosen) P.a1 else P.text, fontSize = 12.sp, maxLines = 2,
                        lineHeight = 14.sp, textAlign = TextAlign.Center, overflow = TextOverflow.Ellipsis)
                }
            }
        }
        if (error.isNotEmpty()) Text(error, color = P.danger)
        if (!ready) Text("Загрузка чатов…", color = P.muted)
        if (busy) {
            androidx.compose.animation.AnimatedVisibility(sent) {
                Icon(Icons.Filled.CheckCircle, null, Modifier.size(42.dp), tint = Color(0xff32b86c))
            }
            Text(progress, color = P.text, modifier = Modifier.padding(12.dp))
        } else if (selected.isNotEmpty()) {
            androidx.compose.material3.OutlinedTextField(caption, { caption = it }, Modifier.fillMaxWidth().padding(vertical = 8.dp),
                enabled = deliveries.isEmpty(), placeholder = { Text("Подпись…") }, shape = CircleShape)
            GradientButton("Отправить · ${selected.size}") {
                if (!busy) {
                    busy = true
                    error = ""
                    scope.launch {
                        try {
                            send(selected.toList(), caption)
                            sent = true
                            progress = "Отправлено"
                            delay(900)
                            finish()
                        } catch (e: Exception) {
                            if (e is CancellationException) throw e
                            error = e.localizedMessage ?: "Не удалось отправить"
                            busy = false
                        }
                    }
                }
            }
        }
    }

    @Suppress("DEPRECATION")
    private suspend fun send(ids: List<String>, caption: String) {
        val uris = if (intent.action == Intent.ACTION_SEND_MULTIPLE)
            intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM).orEmpty()
        else listOfNotNull(intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM))
        val text = listOfNotNull(intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString(), caption)
            .filter { it.isNotBlank() }.joinToString("\n")
        check(uris.isNotEmpty() || text.isNotBlank()) { "Нет вложений" }
        for ((i, uri) in uris.withIndex()) {
            if (i < attachments.size) continue
            check(uri.scheme == "content" && checkUriPermission(uri, android.os.Process.myPid(), android.os.Process.myUid(),
                Intent.FLAG_GRANT_READ_URI_PERMISSION) == android.content.pm.PackageManager.PERMISSION_GRANTED) { "Нет доступа к файлу" }
            check(owner == AppModel.myId && !Extra.locked)
            progress = "Загрузка ${i+1} из ${uris.size}"
            attachments.add(upload(uri))
        }
        progress = "Отправка…"
        for (id in ids) {
            val chat = if (id == "saved") {
                val found = Api.rpc("lm_open_dm", jsonOf("p_other" to owner)) as? String ?: error("Избранное недоступно")
                AppModel.loadChats()
                found
            } else id
            check(AppModel.chat(chat)?.canPost == true) { "Чат недоступен" }
            for (i in 0 until maxOf(1, attachments.size)) {
                if ((chat to i) in deliveries) continue
                check(owner == AppModel.myId && !Extra.locked && AppModel.myBan == null)
                val file = attachments.getOrNull(i)
                val body = text.takeIf { i == 0 && it.isNotBlank() }
                check(AppModel.send(chat, file?.kind ?: "text", body, file?.url, file?.meta ?: JSONObject(), queueOffline = false)) { "Отправка не подтверждена" }
                deliveries.add(chat to i)
            }
        }
    }

    private suspend fun upload(uri: Uri): Upload = withContext(Dispatchers.IO) {
        val type = contentResolver.getType(uri) ?: "application/octet-stream"
        var name = "file"
        var size = 0L
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE), null, null, null)?.use {
            if (it.moveToFirst()) {
                name = it.getString(0) ?: name
                size = it.getLong(1)
            }
        }
        val ext = name.substringAfterLast('.', "bin").filter { it.isLetterOrDigit() }.take(12).ifBlank { "bin" }
        val parts = mutableListOf<String>()
        val limit = AppModel.uploadLimit()
        val block = 8 * 1024 * 1024
        var offset = 0L
        check(size <= limit) { "Файл слишком большой" }
        val input = contentResolver.openInputStream(uri) ?: error("Не удалось открыть файл")
        input.use {
            val buffer = ByteArray(block)
            while (true) {
                var count = 0
                while (count < block) {
                    val read = input.read(buffer,count,block-count)
                    if (read <= 0) break
                    count += read
                }
                if (count == 0) break
                check(offset + count <= limit) { "Файл слишком большой" }
                check(owner == AppModel.myId && !Extra.locked)
                val start = offset
                parts.add(Api.upload(if (count == block) buffer else buffer.copyOf(count), ext, type) { fraction ->
                    val bytes = start + (count * fraction).toLong()
                    progress = if (size > 0) "$name · ${bytes*100/size} %" else "$name · ${bytes/1024} КБ"
                })
                offset += count
            }
        }
        check(parts.isNotEmpty() && (size <= 0 || size == offset)) { "Файл прочитан не полностью" }
        val meta = jsonOf("name" to name, "size" to offset)
        if (parts.size > 1) meta.put("parts", JSONArray(parts))
        val kind = when {
            type.startsWith("image/") && parts.size == 1 -> "image"
            type.startsWith("video/") -> "video"
            else -> "file"
        }
        Upload(kind,parts.first(),meta)
    }
}
