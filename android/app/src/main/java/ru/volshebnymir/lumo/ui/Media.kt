package ru.volshebnymir.lumo.ui

import ru.volshebnymir.lumo.core.askPremium
import ru.volshebnymir.lumo.core.AppModel
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.material.icons.filled.Share
import androidx.compose.material.icons.filled.Send
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.widthIn
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.net.Uri
import android.provider.OpenableColumns
import androidx.activity.compose.BackHandler
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.gestures.rememberTransformableState
import androidx.compose.foundation.gestures.transformable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowForward
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.Download
import androidx.compose.material.icons.filled.Pause
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material3.Icon
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.ui.PlayerView
import coil.compose.AsyncImage
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import ru.volshebnymir.lumo.core.Fmt
import ru.volshebnymir.lumo.core.Message
import java.io.ByteArrayOutputStream
import java.io.File

/** Работа с файлами: чтение выбранного, сжатие фото */
object MediaUtil {
    fun read(ctx: Context, uri: Uri): ByteArray? = runCatching { ctx.contentResolver.openInputStream(uri)?.use { it.readBytes() } }.getOrNull()

    /** Открыть полученный файл в Lumo; APK передаём системному установщику Android. */
    fun openInLumo(ctx: Context, f: java.io.File, displayName: String = f.name) {
        val ext = displayName.substringAfterLast('.', f.extension).lowercase()
        if (ext == "apk") {
            ru.volshebnymir.lumo.core.AndroidInstaller.install(ctx, f)
        } else {
            ru.volshebnymir.lumo.core.AppModel.push(ru.volshebnymir.lumo.core.Screen.DocumentViewer(f.absolutePath, displayName.ifBlank { f.name }))
        }
    }

    /** Открыть скачанный файл во внешнем приложении — резерв для неподдерживаемых форматов. */
    fun openLocal(ctx: Context, f: java.io.File) {
        runCatching {
            val u = androidx.core.content.FileProvider.getUriForFile(ctx, ctx.packageName + ".files", f)
            val type = android.webkit.MimeTypeMap.getSingleton().getMimeTypeFromExtension(f.extension.lowercase()) ?: "*/*"
            ctx.startActivity(Intent.createChooser(Intent(Intent.ACTION_VIEW).setDataAndType(u, type).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION), "Открыть").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
            .onFailure { ru.volshebnymir.lumo.core.AppModel.say("Нет приложения, чтобы открыть этот файл") }
    }

    fun size(ctx: Context, uri: Uri): Long {
        runCatching {
            ctx.contentResolver.query(uri, arrayOf(OpenableColumns.SIZE), null, null, null)?.use { c ->
                if (c.moveToFirst() && !c.isNull(0)) return c.getLong(0)
            }
        }
        return runCatching { ctx.contentResolver.openAssetFileDescriptor(uri, "r")?.use { it.length } }.getOrNull() ?: -1L
    }

    fun name(ctx: Context, uri: Uri): String {
        runCatching {
            ctx.contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
                if (c.moveToFirst()) return c.getString(0) ?: "file"
            }
        }
        return uri.lastPathSegment ?: "file"
    }

    /** Фото → JPEG не больше 1600 px */
    fun jpeg(bytes: ByteArray): Triple<ByteArray, Int, Int>? {
        val b0 = BitmapFactory.decodeByteArray(bytes, 0, bytes.size) ?: return null
        val s = minOf(1f, 1600f / maxOf(b0.width, b0.height))
        val b = if (s < 1f) Bitmap.createScaledBitmap(b0, (b0.width * s).toInt(), (b0.height * s).toInt(), true) else b0
        val out = ByteArrayOutputStream()
        b.compress(Bitmap.CompressFormat.JPEG, 85, out)
        return Triple(out.toByteArray(), b.width, b.height)
    }

    /** Снимок с камеры: поворачиваем по данным EXIF */
    fun fixRotation(file: File, bytes: ByteArray): ByteArray {
        val deg = runCatching {
            when (android.media.ExifInterface(file.absolutePath).getAttributeInt(android.media.ExifInterface.TAG_ORIENTATION, 1)) {
                android.media.ExifInterface.ORIENTATION_ROTATE_90 -> 90; android.media.ExifInterface.ORIENTATION_ROTATE_180 -> 180
                android.media.ExifInterface.ORIENTATION_ROTATE_270 -> 270; else -> 0
            }
        }.getOrDefault(0)
        if (deg == 0) return bytes
        val b = BitmapFactory.decodeByteArray(bytes, 0, bytes.size) ?: return bytes
        val r = Bitmap.createBitmap(b, 0, 0, b.width, b.height, android.graphics.Matrix().apply { postRotate(deg.toFloat()) }, true)
        val out = ByteArrayOutputStream(); r.compress(Bitmap.CompressFormat.JPEG, 92, out); return out.toByteArray()
    }

    /** Сохраняет фото, видео или файл прямо в галерею или «Загрузки», без перехода по ссылке */
    fun sharePhoto(ctx: Context, url: String) {
        AppModel.scope.launch {
            runCatching {
                val image = kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.IO) {
                    val dir = java.io.File(ctx.cacheDir,"share-photo").apply { mkdirs() }
                    dir.listFiles()?.filter { it.lastModified() < System.currentTimeMillis()-86400000L }?.forEach { it.delete() }
                    val src = java.io.File(url)
                    val target = java.io.File.createTempFile("photo-", ".jpg", dir)
                    if (src.isFile && src.canonicalPath.startsWith(ctx.cacheDir.canonicalPath + "/")) src.copyTo(target,true)
                    else {
                        val req = okhttp3.Request.Builder().url(ru.volshebnymir.lumo.core.Net.px(url) ?: url).build()
                        ru.volshebnymir.lumo.core.Api.http.newCall(req).execute().use { r ->
                            check(r.isSuccessful)
                            target.outputStream().use { out -> requireNotNull(r.body).byteStream().copyTo(out) }
                        }
                    }
                    val info = android.graphics.BitmapFactory.Options().apply { inJustDecodeBounds = true }
                    android.graphics.BitmapFactory.decodeFile(target.path,info)
                    check(info.outWidth > 0 && info.outHeight > 0)
                    val mime = info.outMimeType ?: "image/jpeg"
                    val ext = android.webkit.MimeTypeMap.getSingleton().getExtensionFromMimeType(mime) ?: "jpg"
                    val named = java.io.File(dir,target.nameWithoutExtension+"."+ext)
                    if (target != named) check(target.renameTo(named))
                    androidx.core.content.FileProvider.getUriForFile(ctx,ctx.packageName+".files",named) to mime
                }
                val intent = android.content.Intent(android.content.Intent.ACTION_SEND).setType(image.second)
                    .putExtra(android.content.Intent.EXTRA_STREAM,image.first).addFlags(android.content.Intent.FLAG_GRANT_READ_URI_PERMISSION)
                ctx.startActivity(android.content.Intent.createChooser(intent,"Поделиться фото").addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK))
            }.onFailure { AppModel.say("Не удалось отправить фото") }
        }
    }

    fun save(ctx: Context, url: String?, kind: String) {
        if (url.isNullOrEmpty()) return
        if (android.os.Build.VERSION.SDK_INT < 29) { open(ctx, url); return }
        ru.volshebnymir.lumo.core.AppModel.say("Сохраняю…")
        kotlinx.coroutines.CoroutineScope(kotlinx.coroutines.Dispatchers.Main).launch {
            val ok = kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.IO) {
                runCatching {
                    val req = okhttp3.Request.Builder().url(ru.volshebnymir.lumo.core.Net.px(url) ?: url).build()
                    ru.volshebnymir.lumo.core.Api.http.newCall(req).execute().use { r ->
                        if (!r.isSuccessful) error("http " + r.code)
                        var mime = r.header("Content-Type")?.substringBefore(';')?.trim().orEmpty()
                        if (mime.isEmpty() || mime == "application/octet-stream") mime = when (kind) { "video" -> "video/mp4"; "image" -> "image/jpeg"; else -> "application/octet-stream" }
                        val ext = android.webkit.MimeTypeMap.getSingleton().getExtensionFromMimeType(mime) ?: url.substringAfterLast('.', "bin").take(5)
                        val name = "Lumo_" + System.currentTimeMillis() + "." + ext
                        val (coll, dir) = when {
                            mime.startsWith("image/") -> android.provider.MediaStore.Images.Media.EXTERNAL_CONTENT_URI to "Pictures/Lumo"
                            mime.startsWith("video/") -> android.provider.MediaStore.Video.Media.EXTERNAL_CONTENT_URI to "Movies/Lumo"
                            else -> android.provider.MediaStore.Downloads.EXTERNAL_CONTENT_URI to "Download/Lumo"
                        }
                        val cv = android.content.ContentValues().apply {
                            put(android.provider.MediaStore.MediaColumns.DISPLAY_NAME, name)
                            put(android.provider.MediaStore.MediaColumns.MIME_TYPE, mime)
                            put(android.provider.MediaStore.MediaColumns.RELATIVE_PATH, dir)
                            put(android.provider.MediaStore.MediaColumns.IS_PENDING, 1)
                        }
                        val uri = ctx.contentResolver.insert(coll, cv) ?: error("insert")
                        ctx.contentResolver.openOutputStream(uri)!!.use { out -> r.body!!.byteStream().copyTo(out) }
                        cv.clear(); cv.put(android.provider.MediaStore.MediaColumns.IS_PENDING, 0)
                        ctx.contentResolver.update(uri, cv, null, null)
                    }
                }.isSuccess
            }
            ru.volshebnymir.lumo.core.AppModel.say(if (ok) "Сохранено в галерею" else "Не удалось сохранить")
        }
    }

    fun open(ctx: Context, url: String?) {
        if (url.isNullOrEmpty()) return
        runCatching { ctx.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(ru.volshebnymir.lumo.core.Net.px(url))).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
    }
}

/** Проигрыватель голосовых: один на всё приложение */
object Voice {
    var current by mutableStateOf<Int?>(null)
    var playing by mutableStateOf(false)
    var progress by mutableFloatStateOf(0f)
    var position by mutableFloatStateOf(0f)
    var speed by mutableFloatStateOf(1f)
    var chatId by mutableStateOf<String?>(null)
    var senderId by mutableStateOf<String?>(null)
    private var mp: MediaPlayer? = null
    private var ready = false
    private var generation = 0
    private var ticker: kotlinx.coroutines.Job? = null
    private fun prefs() = AppModel.ctx.getSharedPreferences("lumo_prefs", Context.MODE_PRIVATE)
    private fun speedKey() = "voice_speed_" + (AppModel.myId ?: "local")

    /** Общая скорость голосовых и видеосообщений. */
    fun cycleSpeed() {
        speed = nextMessageSpeed(speed)
        prefs().edit().putFloat(speedKey(), speed).apply()
        val p = mp ?: return
        if (ready) runCatching { val was = playing; p.playbackParams = p.playbackParams.setSpeed(speed); if (!was) p.pause() }
    }

    fun toggle(m: Message) {
        val src = m.localPath ?: m.mediaUrl ?: return
        if (Music.playing) Music.pause()   // голосовое — музыку на паузу
        if (current == m.id) { toggleCurrent(); return }
        stop(); FloatingNote.stop()
        speed = prefs().getFloat(speedKey(), 1f).takeIf { it in listOf(1f, 1.25f, 1.5f, 2f) } ?: 1f
        chatId = m.chatId; senderId = m.senderId; current = m.id; playing = true
        val request = generation
        ticker = AppModel.scope.launch { while (current != null) { if (playing) tick(); delay(250) } }
        progress = 0f
        // голосовое скачивается один раз и дальше играет с телефона
        if (m.localPath == null && src.startsWith("http")) {
            val id = m.id
            ru.volshebnymir.lumo.core.AppModel.scope.launch {
                val f = ru.volshebnymir.lumo.core.FileStore.fetch(src, ru.volshebnymir.lumo.core.DataKind.Voice)
                if (current == id && generation == request && mp == null) start(f?.path ?: src)
            }
            return
        }
        start(src)
    }

    private fun start(src: String) {
        val p = MediaPlayer()
        mp = p
        runCatching {
            p.setDataSource(if (src.startsWith("http")) ru.volshebnymir.lumo.core.Net.px(src) ?: src else src)
            p.setOnPreparedListener { if (mp === it) { ready = true; runCatching { it.playbackParams = it.playbackParams.setSpeed(speed) }; if (playing) it.start() else it.pause() } }
            p.setOnCompletionListener { if (mp === it) stop() }
            p.setOnErrorListener { player, _, _ -> if (mp === player) stop(); true }
            p.prepareAsync()
        }.onFailure { stop() }
    }

    fun toggleCurrent() {
        if (current == null) return
        playing = !playing
        if (playing) { FloatingNote.stop(); if (Music.playing) Music.pause() }
        if (ready) runCatching { if (playing) mp?.start() else mp?.pause() }
    }
    fun seek(fraction: Float) { if (ready) runCatching { mp?.let { it.seekTo((it.duration * fraction.coerceIn(0f,1f)).toInt()); tick() } } }

    fun tick() {
        val p = mp ?: return
        runCatching { if (p.duration > 0) { progress = p.currentPosition.toFloat() / p.duration; position = p.currentPosition / 1000f } }
    }

    fun stop() {
        generation++; ready = false; ticker?.cancel(); ticker = null
        runCatching { mp?.release() }
        mp = null; current = null; chatId = null; senderId = null; playing = false; progress = 0f; position = 0f
    }
}

/** Запись голосового (AAC в m4a) */
class VoiceRecorder(private val ctx: Context) {
    private var rec: MediaRecorder? = null
    var file: File? = null
    val levels = mutableListOf<Int>()
    var startedAt = 0L

    fun start(): Boolean {
        val f = File(ctx.cacheDir, "voice-${System.currentTimeMillis()}.m4a")
        val r = if (android.os.Build.VERSION.SDK_INT >= 31) MediaRecorder(ctx) else @Suppress("DEPRECATION") MediaRecorder()
        return try {
            r.setAudioSource(MediaRecorder.AudioSource.MIC)
            r.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            r.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            r.setAudioSamplingRate(44100)
            r.setAudioEncodingBitRate(64000)
            r.setOutputFile(f.absolutePath)
            r.prepare(); r.start()
            rec = r; file = f; levels.clear(); startedAt = System.currentTimeMillis()
            true
        } catch (e: Exception) { runCatching { r.release() }; false }
    }

    fun sample() {
        val a = runCatching { rec?.maxAmplitude ?: 0 }.getOrDefault(0)
        levels.add(minOf(31, (Math.sqrt(a / 32767.0) * 40).toInt()))
    }

    /** Остановить: возвращает файл, длительность (сек) и волну */
    fun stop(): Triple<File, Double, List<Int>>? {
        val r = rec ?: return null
        rec = null
        val dur = (System.currentTimeMillis() - startedAt) / 1000.0
        val ok = runCatching { r.stop() }.isSuccess
        runCatching { r.release() }
        val f = file ?: return null
        if (!ok) return null
        val src = if (levels.isEmpty()) listOf(4) else levels
        val wave = (0 until 40).map { i -> src[(i * src.size / 40).coerceIn(0, src.size - 1)] }
        return Triple(f, dur, wave)
    }

    fun cancel() { runCatching { rec?.stop() }; runCatching { rec?.release() }; rec = null; file?.delete() }
}

@Composable
fun WaveBars(wave: List<Int>, progress: Float, mine: Boolean, modifier: Modifier = Modifier) {
    val p = P
    val bars = wave.ifEmpty { List(40) { 6 } }
    Canvas(modifier.height(26.dp)) {
        val n = bars.size
        val step = size.width / n
        bars.forEachIndexed { i, v ->
            val done = i.toFloat() / n < progress
            val c = if (mine) (if (done) Color.White else Color.White.copy(alpha = 0.45f)) else (if (done) p.a1 else p.muted.copy(alpha = 0.45f))
            val h = (4 + v.coerceIn(0, 31) / 31f * 20).dp.toPx()
            val x = i * step + step / 2
            drawLine(c, Offset(x, size.height / 2 - h / 2), Offset(x, size.height / 2 + h / 2), strokeWidth = 2.5.dp.toPx(), cap = StrokeCap.Round)
        }
    }
}

@Composable
fun VoiceBubble(m: Message, mine: Boolean) {
    val p = P
    val unheard = Listened.unheard(m, mine)
    val cur = Voice.current == m.id
    Row(Modifier.width(252.dp).padding(vertical = 2.dp), verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(42.dp).clip(CircleShape).background(if (mine) Color.White.copy(alpha = 0.22f) else p.a1).bouncy { Voice.toggle(m); Listened.mark(m, mine) }, contentAlignment = Alignment.Center) {
            Icon(if (cur && Voice.playing) Icons.Filled.Pause else Icons.Filled.PlayArrow, null, tint = Color.White, modifier = Modifier.size(26.dp))
        }
        Spacer(Modifier.width(10.dp))
        Column(Modifier.weight(1f)) {
            WaveBars(m.wave, if (cur) Voice.progress else 0f, mine, Modifier.fillMaxWidth())
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(if (cur) Fmt.duration(Voice.position.toDouble()) else Fmt.duration(m.duration), fontSize = 12.sp,
                    color = if (mine) Color.White.copy(alpha = 0.8f) else p.muted)
                androidx.compose.animation.AnimatedVisibility(unheard, enter = androidx.compose.animation.scaleIn() + androidx.compose.animation.fadeIn(), exit = androidx.compose.animation.scaleOut() + androidx.compose.animation.fadeOut()) {
                    Box(Modifier.padding(start = 5.dp).size(7.dp).clip(CircleShape).background(if (mine) Color.White else p.a1))
                }
                if (cur) {
                    Spacer(Modifier.width(8.dp))
                    Text(messageSpeedLabel(Voice.speed), fontSize = 11.sp, fontWeight = FontWeight.Bold,
                        color = if (mine) Color.White else p.a1,
                        modifier = Modifier.popIn().clip(androidx.compose.foundation.shape.RoundedCornerShape(8.dp))
                            .background(if (mine) Color.White.copy(alpha = 0.2f) else p.a1.copy(alpha = 0.15f)).bouncy { Voice.cycleSpeed() }.padding(horizontal = 6.dp, vertical = 1.dp))
                }
            }
        }
        Spacer(Modifier.width(8.dp))
        TranscribeButton(mine)
    }
}

/** Кнопка расшифровки справа от голосового: со значком замка, пока нет Premium */
@OptIn(androidx.compose.material3.ExperimentalMaterial3Api::class)
@Composable
fun TranscribeButton(mine: Boolean) {
    val p = P
    val prem = ru.volshebnymir.lumo.core.AppModel.me?.premium == true
    var offer by remember { mutableStateOf(false) }
    if (offer) TranscriptionOffer(onClose = { offer = false }, onPremium = { offer = false; AppModel.askPremium() })
    val fg = if (mine) Color.White else p.a1
    Box(Modifier.size(width = 38.dp, height = 32.dp).clip(androidx.compose.foundation.shape.RoundedCornerShape(12.dp))
        .background(if (mine) Color.White.copy(alpha = 0.2f) else p.a1.copy(alpha = 0.14f))
        .bouncy {
            if (!prem) offer = true
            else ru.volshebnymir.lumo.core.AppModel.say("Расшифровка на Android пока в разработке")
        }, contentAlignment = Alignment.Center) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.AutoMirrored.Filled.ArrowForward, null, tint = fg, modifier = Modifier.size(13.dp))
            Text("A", color = fg, fontWeight = FontWeight.Black, fontSize = 15.sp)
        }
        if (!prem) Icon(Icons.Filled.Lock, null, tint = fg, modifier = Modifier.align(Alignment.BottomEnd).padding(end = 4.dp, bottom = 3.dp).size(11.dp))
    }
}

@OptIn(androidx.compose.material3.ExperimentalMaterial3Api::class)
@Composable
private fun TranscriptionOffer(onClose: () -> Unit, onPremium: () -> Unit) {
    val p = P
    var example by remember { mutableStateOf(false) }
    androidx.compose.material3.ModalBottomSheet(onDismissRequest = onClose, containerColor = p.panel, shape = RoundedCornerShape(topStart = 30.dp, topEnd = 30.dp)) {
        Column(Modifier.fillMaxWidth().padding(horizontal = 22.dp).padding(bottom = 26.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.CenterEnd) { RoundIcon(Icons.Filled.Close) { onClose() } }
            Box(Modifier.size(76.dp).clip(RoundedCornerShape(25.dp)).background(p.accent), contentAlignment = Alignment.Center) { Text("A✦", color = Color.White, fontWeight = FontWeight.Black, fontSize = 31.sp) }
            Text("✦ LUMO PREMIUM", color = p.a1, fontWeight = FontWeight.Bold, fontSize = 11.sp)
            Text("Голосовые. Теперь и текстом.", color = p.text, fontSize = 25.sp, fontWeight = FontWeight.Bold, textAlign = TextAlign.Center)
            Text("Читай голосовые сообщения, когда неудобно их слушать. Расшифровка доступна с Lumo Premium.", color = p.muted, fontSize = 14.sp, textAlign = TextAlign.Center)
            Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(p.bg).padding(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) { Text("▂▅▃▆▇▃▅▂▆▃▅▂", color = p.a1, modifier = Modifier.weight(1f)); Text("0:12", color = p.muted, fontSize = 12.sp) }
                if (example) { Text("ПРИМЕР РАСШИФРОВКИ", color = p.a1, fontSize = 10.sp, fontWeight = FontWeight.Bold); Text("Давай встретимся завтра вечером. Я как раз хотел кое-что тебе рассказать.", color = p.text, fontSize = 13.sp) }
                else Row(verticalAlignment = Alignment.CenterVertically) { Text("Расшифровка голосового сообщения", color = p.muted, fontSize = 12.sp, modifier = Modifier.weight(1f)); androidx.compose.material3.TextButton(onClick = { example = true }) { Text("Пример", color = p.a1) } }
            }
            GradientButton("✦ Открыть Premium", onClick = onPremium)
            androidx.compose.material3.TextButton(onClick = onClose) { Text("Не сейчас", color = p.muted) }
        }
    }
}

/** Видеокружок: по нажатию воспроизводится со звуком и плавно увеличивается */
@Composable
fun VideoNoteBubble(m: Message, mine: Boolean = false) {
    Row(verticalAlignment = Alignment.Bottom) {
        Box {
            VideoNoteCircle(m) { Listened.mark(m, mine) }
            if (Listened.unheard(m, mine)) Box(Modifier.align(Alignment.BottomEnd).padding(14.dp).size(13.dp).clip(CircleShape).background(P.bg).padding(2.5.dp).clip(CircleShape).background(P.a1))
        }
        Spacer(Modifier.width(8.dp))
        TranscribeButton(false)
    }
}

private fun nextMessageSpeed(speed: Float) = when (speed) { 1f -> 1.25f; 1.25f -> 1.5f; 1.5f -> 2f; else -> 1f }
private fun messageSpeedLabel(speed: Float) = when (speed) { 1.25f -> "1,25×"; 1.5f -> "1,5×"; 2f -> "2×"; else -> "1×" }

object FloatingNote {
    var player by mutableStateOf<ExoPlayer?>(null)
        private set
    var id by mutableStateOf<Int?>(null)
        private set
    var chatId by mutableStateOf<String?>(null)
        private set
    var senderId by mutableStateOf<String?>(null)
        private set
    var speed by mutableFloatStateOf(1f)
        private set
    private fun prefs() = AppModel.ctx.getSharedPreferences("lumo_prefs", Context.MODE_PRIVATE)
    private fun speedKey() = "voice_speed_" + (AppModel.myId ?: "local")
    var playing by mutableStateOf(false)
        private set
    var progress by mutableFloatStateOf(0f)
        private set
    private var ticker: kotlinx.coroutines.Job? = null

    fun play(ctx: Context, m: Message) {
        val src = m.localPath ?: m.mediaUrl ?: return
        if (id == m.id && player != null) { toggle(); return }
        stop(); Voice.stop(); if (Music.playing) Music.pause()
        id = m.id; chatId = m.chatId; senderId = m.senderId
        speed = prefs().getFloat(speedKey(), 1f).takeIf { it in listOf(1f, 1.25f, 1.5f, 2f) } ?: 1f
        val exo = ru.volshebnymir.lumo.core.LumoPlayer.build(ctx.applicationContext)
        player = exo
        exo.addListener(object : Player.Listener {
            override fun onPlaybackStateChanged(s: Int) { if (s == Player.STATE_ENDED && player === exo) stop() }
            override fun onPlayerError(error: androidx.media3.common.PlaybackException) { if (player === exo) stop() }
        })
        exo.setMediaItem(MediaItem.fromUri(ru.volshebnymir.lumo.core.Net.px(src) ?: src)); exo.prepare(); exo.setPlaybackSpeed(speed); exo.play()
        playing = true
        ticker = AppModel.scope.launch { while (player === exo) { if (exo.duration > 0) progress = (exo.currentPosition.toFloat()/exo.duration).coerceIn(0f,1f); delay(250) } }
    }
    fun toggle() { val exo = player ?: return; playing = !playing; if (playing) { Voice.stop(); if (Music.playing) Music.pause(); exo.play() } else exo.pause() }
    fun cycleSpeed() { speed = nextMessageSpeed(speed); prefs().edit().putFloat(speedKey(), speed).apply(); player?.setPlaybackSpeed(speed) }
    fun seek(fraction: Float) { val exo = player ?: return; if (exo.duration > 0) { progress = fraction.coerceIn(0f,1f); exo.seekTo((exo.duration * progress).toLong()) } }
    fun stop() { ticker?.cancel(); ticker = null; val exo = player; player = null; id = null; chatId = null; senderId = null; playing = false; progress = 0f; runCatching { exo?.release() } }
}

@Composable
private fun NoteSurface(exo: ExoPlayer) {
    // TextureView, unlike SurfaceView, is clipped by Compose to the circular mask.
    AndroidView(factory = { ctx ->
        android.view.TextureView(ctx).apply { exo.setVideoTextureView(this) }
    }, modifier = Modifier.fillMaxSize(), update = { exo.setVideoTextureView(it) }, onRelease = { exo.clearVideoTextureView(it) })
    Canvas(Modifier.fillMaxSize()) { drawArc(Color.White,-90f,360f*FloatingNote.progress,false,style=Stroke(3.dp.toPx(),cap=StrokeCap.Round)) }
}

@Composable
private fun VideoNoteCircle(m: Message, onPlay: () -> Unit = {}) {
    val p = P
    val ctx = LocalContext.current
    val active = FloatingNote.id == m.id
    val exo = if (active) FloatingNote.player else null
    val size by animateDpAsState(if (active) 270.dp else 210.dp,tween(280),label="vn")
    val src = m.localPath ?: m.mediaUrl
    Box(Modifier.size(size).clip(CircleShape).background(p.panel2).clickable { if(active) FloatingNote.toggle() else { FloatingNote.play(ctx,m); onPlay() } },contentAlignment=Alignment.Center) {
        if (exo != null && AppModel.openChatId == m.chatId && AppModel.stack.lastOrNull() == ru.volshebnymir.lumo.core.Screen.Chat(m.chatId)) NoteSurface(exo)
        else if(src != null) AsyncImage(src,null,Modifier.fillMaxSize().clip(CircleShape),contentScale=ContentScale.Crop)
        if (!active || !FloatingNote.playing) Box(Modifier.size(46.dp).clip(CircleShape).background(Color.Black.copy(alpha=0.45f)),contentAlignment=Alignment.Center) { Icon(Icons.Filled.PlayArrow,null,tint=Color.White,modifier=Modifier.size(28.dp)) }
    }
}

@Composable
fun FloatingNoteOverlay(modifier: Modifier = Modifier) {
    val exo = FloatingNote.player ?: return
    var drag by remember(exo) { mutableFloatStateOf(0f) }
    val density = androidx.compose.ui.platform.LocalDensity.current
    Box(modifier.offset(x=with(density){drag.toDp()}).size(112.dp).clip(CircleShape).background(Color.Black)
        .pointerInput(exo) { detectHorizontalDragGestures(onDragEnd={if(drag>65.dp.toPx()) FloatingNote.stop(); drag=0f},onDragCancel={drag=0f}) { c,dx -> c.consume(); drag=(drag+dx).coerceAtLeast(0f) } }
        .clickable { FloatingNote.toggle() }, contentAlignment=Alignment.Center) {
        NoteSurface(exo)
        if(!FloatingNote.playing) Box(Modifier.size(38.dp).clip(CircleShape).background(Color.Black.copy(alpha=.45f)),contentAlignment=Alignment.Center){ Icon(Icons.Filled.PlayArrow,"Продолжить",tint=Color.White) }
        Box(Modifier.align(Alignment.TopEnd).padding(9.dp).size(27.dp).clip(CircleShape).background(Color.Black.copy(alpha=.6f)).clickable { FloatingNote.stop() },contentAlignment=Alignment.Center) { Icon(Icons.Filled.Close,"Закрыть",tint=Color.White,modifier=Modifier.size(15.dp)) }
    }
}

@Composable
fun VoiceFlowBar(inFolders: Boolean = false, excludingChat: String? = null) {
    val p = P
    val isVideo = FloatingNote.id != null && FloatingNote.player != null
    val id = if(isVideo) FloatingNote.id else Voice.current
    val chat = if(isVideo) FloatingNote.chatId else Voice.chatId
    val sender = if(isVideo) FloatingNote.senderId else Voice.senderId
    val playing = if(isVideo) FloatingNote.playing else Voice.playing
    val speed = if(isVideo) FloatingNote.speed else Voice.speed
    val progress = if(isVideo) FloatingNote.progress else Voice.progress
    androidx.compose.animation.AnimatedVisibility(id != null && chat != null && chat != excludingChat,
        enter=androidx.compose.animation.expandVertically(tween(360))+androidx.compose.animation.fadeIn(tween(280))+androidx.compose.animation.scaleIn(tween(360),initialScale=.86f),exit=androidx.compose.animation.shrinkVertically(tween(420))+androidx.compose.animation.fadeOut(tween(420))+androidx.compose.animation.scaleOut(tween(420),targetScale=.18f)) {
        val shape = RoundedCornerShape(if(inFolders) 0.dp else 24.dp)
        Column(Modifier.fillMaxWidth().padding(horizontal=if(inFolders) 0.dp else 14.dp,vertical=if(inFolders) 0.dp else 4.dp)
            .clip(shape).then(if(inFolders) Modifier else Modifier.glassChip(shape))) {
            if(inFolders) Box(Modifier.fillMaxWidth().height(0.5.dp).background(p.muted.copy(alpha=.25f)))
            Row(Modifier.fillMaxWidth().height(48.dp).padding(horizontal=5.dp),verticalAlignment=Alignment.CenterVertically) {
                if (isVideo && AppModel.stack.lastOrNull() != ru.volshebnymir.lumo.core.Screen.Chat(chat ?: "")) {
                    FloatingNote.player?.let { exo -> Box(Modifier.padding(start=5.dp).size(34.dp).clip(CircleShape).background(Color.Black)) { NoteSurface(exo) } }
                }
                Box(Modifier.size(44.dp).clickable { if(isVideo) FloatingNote.toggle() else Voice.toggleCurrent() },contentAlignment=Alignment.Center) {
                    Icon(if(playing) Icons.Filled.Pause else Icons.Filled.PlayArrow,"Пауза / продолжить",tint=p.text,modifier=Modifier.size(24.dp))
                }
                Column(Modifier.weight(1f).clickable { if(chat!=null && id!=null){ AppModel.pendingJump=id; if(AppModel.stack.lastOrNull()!=ru.volshebnymir.lumo.core.Screen.Chat(chat)) AppModel.open(chat) } },horizontalAlignment=Alignment.CenterHorizontally) {
                    Text(AppModel.displayName(sender),fontSize=14.sp,color=p.text,fontWeight=FontWeight.Medium,maxLines=1,overflow=TextOverflow.Ellipsis)
                    Text(if(isVideo) "Видеосообщение" else "Голосовое сообщение",fontSize=12.sp,color=p.muted,maxLines=1)
                }
                Column(Modifier.size(width=38.dp,height=44.dp).clickable { if(isVideo) FloatingNote.cycleSpeed() else Voice.cycleSpeed() },horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.Center) {
                    Text("╌╌",fontSize=10.sp,color=p.muted)
                    Text(messageSpeedLabel(speed),fontSize=13.sp,color=p.muted)
                    Text("╌╌",fontSize=10.sp,color=p.muted)
                }
                Box(Modifier.size(38.dp).clickable { if(isVideo) FloatingNote.stop() else Voice.stop() },contentAlignment=Alignment.Center) { Icon(Icons.Filled.Close,"Закрыть плеер",tint=p.text,modifier=Modifier.size(21.dp)) }
            }
            Box(Modifier.fillMaxWidth().height(3.dp).pointerInput(isVideo){detectTapGestures { val f=it.x/size.width.coerceAtLeast(1); if(isVideo) FloatingNote.seek(f) else Voice.seek(f) } }) { Box(Modifier.fillMaxWidth(progress.coerceIn(0f,1f)).height(2.dp).background(p.text)) }
        }
    }
}

/** Масштабирование фотографии внутри рамки между панелями */
@Composable
fun MediaViewer(m: Message, allowExport: Boolean = !ru.volshebnymir.lumo.core.Prot.on(m.chatId) && AppModel.chat(m.chatId)?.isSystemLumo != true, onForward: (() -> Unit)? = null, onClose: () -> Unit) {
    val ctx = LocalContext.current
    BackHandler { onClose() }
    var scale by remember { mutableFloatStateOf(1f) }
    var off by remember { mutableStateOf(Offset.Zero) }
    val tr = rememberTransformableState { z, pan, _ -> scale = (scale * z).coerceIn(1f, 5f); off = if (scale > 1f) off + pan else Offset.Zero }
    val src = m.localPath ?: m.mediaUrl
    Box(Modifier.fillMaxSize().background(Color.Black).clickable(enabled = false) {}) {
        if (m.kind == "video" && src != null) {
            LumoVideoPlayer(ru.volshebnymir.lumo.core.Net.px(src) ?: src, onClose, onSave = if (allowExport) ({ MediaUtil.save(ctx, m.mediaUrl, m.kind) }) else null)
        } else {
            AsyncImage(src, null, Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().padding(horizontal=14.dp,vertical=78.dp).clipToBounds().transformable(tr)
                .pointerInput(Unit) { detectTapGestures(onDoubleTap = { if (scale > 1f) { scale = 1f; off = Offset.Zero } else scale = 2.5f }) }
                .graphicsLayer { scaleX = scale; scaleY = scale; translationX = off.x; translationY = off.y },
                contentScale = ContentScale.Fit, alignment = Alignment.Center)
        }
        if (m.kind != "video") Row(Modifier.statusBarsPadding().fillMaxWidth().padding(10.dp), horizontalArrangement = Arrangement.SpaceBetween) {
            RoundIcon(Icons.Filled.Close, tint = Color.White, bg = Color.Black.copy(alpha = 0.4f)) { onClose() }
            if (allowExport) RoundIcon(Icons.Filled.Download, tint = Color.White, bg = Color.White.copy(alpha=.16f)) { MediaUtil.save(ctx, m.mediaUrl, m.kind) }
        }
        if (m.kind != "video" && allowExport) Row(Modifier.align(Alignment.BottomCenter).navigationBarsPadding().padding(10.dp),horizontalArrangement=Arrangement.spacedBy(20.dp)) {
            if (onForward != null) RoundIcon(Icons.Filled.Send,tint=Color.White,bg=Color.White.copy(alpha=.16f)) { onForward() }
            if (src != null) RoundIcon(Icons.Filled.Share,tint=Color.White,bg=Color.White.copy(alpha=.16f)) { MediaUtil.sharePhoto(ctx,m.mediaUrl ?: src) }
        }
        if (m.kind != "video" && !m.body.isNullOrEmpty()) Text(m.body, color = Color.White, fontSize = 15.sp, fontWeight = FontWeight.Medium,
            maxLines=2, modifier = Modifier.align(Alignment.BottomCenter).navigationBarsPadding().padding(bottom=68.dp).fillMaxWidth().background(Color.Black.copy(alpha=.5f)).padding(8.dp))
    }
}


