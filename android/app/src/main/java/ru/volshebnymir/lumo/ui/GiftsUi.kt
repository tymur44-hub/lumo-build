package ru.volshebnymir.lumo.ui

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageDecoder
import android.graphics.drawable.AnimatedImageDrawable
import android.graphics.drawable.Drawable
import android.os.Build
import android.util.LruCache
import android.view.MotionEvent
import android.view.View
import android.webkit.WebView
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebViewClient
import android.widget.ImageView
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.CardGiftcard
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.Star
import androidx.compose.material.icons.automirrored.filled.Send
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.TextButton
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import androidx.compose.animation.core.animateFloat
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import org.json.JSONArray
import ru.volshebnymir.lumo.core.*
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.navigationBarsPadding

data class Gift(val id: String, val name: String, val rarity: String, val price: Int, val supply: Int, val sold: Int) {
    val left get() = (supply - sold).coerceAtLeast(0)
}
data class OwnedGift(val id: Long, val giftId: String, val name: String, val rarity: String, val serial: Int, val supply: Int, val from: String?, val at: String? = null, val to: String? = null, val hidden: Boolean = false, val price: Int? = null)

fun isoUtc(d: java.util.Date): String = java.text.SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss", java.util.Locale.US).apply { timeZone = java.util.TimeZone.getTimeZone("UTC") }.format(d)

fun rarityName(r: String) = when (r) { "rare" -> "Редкий"; "epic" -> "Эпический"; "legendary" -> "Легендарный"; "mythic" -> "Мифический"; "ultra" -> "Божественный"; else -> r }
fun rarityColor(r: String) = when (r) { "rare" -> Color(0xFF22C7E0); "epic" -> Color(0xFFFF8A3D); "legendary" -> Color(0xFFB069FF); "mythic" -> Color(0xFFFFC247); "ultra" -> Color(0xFFFF2EC4); else -> Color.Gray }

object Gifts {
    val catalog = mutableStateListOf<Gift>()
    val mine = mutableStateListOf<OwnedGift>()
    val of = mutableStateMapOf<String, List<OwnedGift>>()
    /** Рисунки подарков с сервера (SVG): новые подарки появляются без обновления приложения */
    val art = mutableStateMapOf<String, String>()

    private fun parse(a: JSONArray?, owner: String?) = a.objects().map {
        OwnedGift(it.optLong("id"), it.optString("gift_id"), it.optString("name"), it.optString("rarity"), it.optInt("serial"), it.optInt("supply"), it.str("from_user"), it.str("at"), owner, it.optBoolean("hidden"), if (it.has("price")) it.optInt("price") else null)
    }

    suspend fun load() {
        if (AppModel.demoId != null) {
            localGiftSvg(AppModel.ctx, "aurora_star")?.let { art["aurora_star"] = it }
            localGiftSvg(AppModel.ctx, "vicesun")?.let { art["vicesun"] = it }
            catalog.clear()
            catalog.addAll(listOf(
                Gift("aurora_star", "Северная звезда", "legendary", 100, 100, 0),
                Gift("vicesun", "Неоновый закат", "legendary", 100, 100, 4)
            ))
            return
        }
        val a = runCatching { Api.rpc("lm_gift_list") as? JSONArray }.getOrNull() ?: return
        val l = a.objects().map { Gift(it.optString("id"), it.optString("name"), it.optString("rarity"), it.optInt("price"), it.optInt("supply"), it.optInt("sold")) }
        catalog.clear(); catalog.addAll(l)
        ensureArt()
        loadUser(null)
    }

    private val artMutex = Mutex()
    private var artLoadedAt = 0L
    /** Рисунки подарков с сервера — повторяем запрос, если предыдущая загрузка не удалась */
    private fun applyArt(o: org.json.JSONObject?): Int {
        if (o == null) return 0
        var count = 0
        o.keys().forEach { k ->
            val svg = giftSvgDocument(o.optString(k)) ?: return@forEach
            art[k] = svg
            count++
        }
        return count
    }

    suspend fun ensureArt(force: Boolean = false) {
        artMutex.withLock {
            val now = System.currentTimeMillis()
            if (!force && now - artLoadedAt < 60_000) return@withLock
            try {
                val loaded = applyArt(Api.rpc("lm_gift_art") as? org.json.JSONObject)
                // Даже пустой успешный ответ кешируем: карточки не должны запускать параллельные RPC.
                artLoadedAt = System.currentTimeMillis()
                if (loaded > 0) android.util.Log.d("LumoGifts", "gift art loaded: $loaded")
                else android.util.Log.w("LumoGifts", "gift art returned no SVG")
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                artLoadedAt = System.currentTimeMillis() - 55_000
                android.util.Log.w("LumoGifts", "gift art request failed", e)
            }
        }
    }

    suspend fun loadUser(user: String?) {
        val a = runCatching { Api.rpc("lm_gift_mine", if (user == null) jsonOf() else jsonOf("p_user" to user)) as? JSONArray }.getOrNull() ?: return
        val l = parse(a, user ?: AppModel.myId)
        if (user == null || user == AppModel.myId) { mine.clear(); mine.addAll(l) }
        of[user ?: AppModel.myId ?: ""] = l
    }

    suspend fun buy(giftId: String, to: String?): String {
        val r = Api.rpc("lm_gift_buy", if (to == null) jsonOf("p_gift" to giftId) else jsonOf("p_gift" to giftId, "p_to" to to))
        Lumens.load(); load()
        if (to != null) loadUser(to)
        return (r as? org.json.JSONObject)?.optInt("serial")?.toString() ?: ""
    }

    suspend fun hide(id: Long, hidden: Boolean) {
        Api.rpc("lm_gift_hide", jsonOf("p_owned_id" to id, "p_hidden" to hidden))
        loadUser(null)
    }

    suspend fun sell(id: Long): Int {
        val r = Api.rpc("lm_gift_sell", jsonOf("p_owned_id" to id)) as? org.json.JSONObject
        Lumens.load(); loadUser(null)
        return r?.optInt("refund") ?: 0
    }
}

private val giftSvgProlog = Regex("""(?s)\A[\s\uFEFF]*(?:(?:<\?xml\s.*?\?>|<!--.*?-->)[\s\uFEFF]*)*(?=<svg[\s>/])""")
private fun giftSvgDocument(raw: String): String? =
    giftSvgProlog.find(raw)?.let { raw.substring(it.value.length) }

private fun localGiftSvg(ctx: Context, id: String): String? =
    runCatching { ctx.assets.open("gifts/$id.svg").bufferedReader().use { it.readText() } }.getOrNull()
        ?.let(::giftSvgDocument)

/** Кэш декодированных миниатюр: ограничен по памяти и общий для всех карточек. */
private object GiftArtworkCache {
    private val bitmaps = object : LruCache<String, Bitmap>(12 * 1024) {
        override fun sizeOf(key: String, value: Bitmap): Int = (value.byteCount / 1024).coerceAtLeast(1)
    }

    fun load(context: Context, id: String): Bitmap? {
        bitmaps.get(id)?.let { return it }
        val png = runCatching {
            context.assets.open("gifts/$id.png").use { stream ->
                BitmapFactory.decodeStream(stream, null, BitmapFactory.Options().apply {
                    inSampleSize = 2
                    inPreferredConfig = Bitmap.Config.ARGB_8888
                })
            }
        }.getOrNull()
        if (png != null) bitmaps.put(id, png)
        return png
    }
}

private data class GiftArtLoad(val bitmap: Bitmap?)

private const val giftArtworkHost = "appassets.androidplatform.net"
private const val giftArtworkHtml = """<!doctype html><meta name="viewport" content="width=device-width,initial-scale=1">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; img-src 'self'; style-src 'unsafe-inline'; script-src 'unsafe-inline'">
<style>html,body{width:100%;height:100%;margin:0;overflow:hidden}
#gift{position:absolute;inset:0;width:100%;height:100%;object-fit:contain}
#fallback{position:absolute;inset:0;display:grid;place-items:center;background:linear-gradient(140deg,#35345f,#20243f);color:#fff;font:32px sans-serif}</style>
<div id="fallback" aria-hidden="true">🎁</div>
<img id="gift" alt="">
<script>
const gift=document.getElementById('gift');
let tryingFallback=false;
gift.onload=()=>document.getElementById('fallback').remove();
gift.onerror=()=>{
    if(tryingFallback){gift.remove();return}
    tryingFallback=true;
    gift.src='/fallback.png'+location.search;
};
gift.src='/gift.svg'+location.search;
</script>"""

/** Режим изображения сохраняет CSS и анимацию SVG, а скрипты внутри файла не выполняются. */
@Composable
private fun GiftSvg(id: String, svg: String, modifier: Modifier, animated: Boolean) {
    val image = remember(svg, animated) {
        val end = if (animated) -1 else svg.lastIndexOf("</svg>")
        val source = if (end < 0) svg else svg.substring(0, end) +
            "<style>svg,svg *{animation-play-state:paused!important;animation-delay:-.8s!important;animation-fill-mode:both!important}</style>" +
            svg.substring(end)
        source.toByteArray(Charsets.UTF_8)
    }
    val identity = remember(id, image) { java.util.UUID.randomUUID().toString() }
    AndroidView(factory = { c ->
        object : WebView(c) {
            override fun onTouchEvent(event: MotionEvent): Boolean = false
        }.apply {
            setBackgroundColor(android.graphics.Color.TRANSPARENT)
            overScrollMode = View.OVER_SCROLL_NEVER
            isVerticalScrollBarEnabled = false
            isHorizontalScrollBarEnabled = false
            isClickable = false
            // Скрипт страницы переключает картинку на PNG, если SVG не декодируется.
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = false
            settings.allowFileAccess = false
            settings.allowContentAccess = false
        }
    }, onRelease = { it.destroy() }, modifier = modifier, update = { web ->
        if (web.tag != identity) {
            web.tag = identity
            val assets = web.context.assets
            web.webViewClient = object : WebViewClient() {
                override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest) = true

                override fun shouldInterceptRequest(view: WebView, request: WebResourceRequest): WebResourceResponse {
                    if (request.url.scheme == "https" && request.url.host == giftArtworkHost) {
                        when (request.url.path) {
                            "/gift.html" -> return WebResourceResponse("text/html", "UTF-8", giftArtworkHtml.byteInputStream())
                            "/gift.svg" -> return WebResourceResponse("image/svg+xml", "UTF-8", 200, "OK",
                                mapOf(
                                    "Cache-Control" to "no-store",
                                    "Content-Security-Policy" to "default-src 'none'; style-src 'unsafe-inline'; img-src data:"
                                ),
                                image.inputStream())
                            "/fallback.png" -> runCatching { assets.open("gifts/$id.png") }.getOrNull()?.let {
                                return WebResourceResponse("image/png", null, it)
                            }
                        }
                    }
                    return WebResourceResponse("text/plain", "UTF-8", 404, "Not Found", emptyMap(), "".byteInputStream())
                }
            }
            web.loadUrl("https://$giftArtworkHost/gift.html?v=$identity")
        }
    })
}

@Composable
private fun GiftArtworkPlaceholder(modifier: Modifier) {
    Box(
        modifier.clip(RoundedCornerShape(20.dp)).background(Brush.linearGradient(listOf(Color(0xFF35345F), Color(0xFF20243F)))),
        contentAlignment = Alignment.Center
    ) {
        androidx.compose.material3.Icon(
            androidx.compose.material.icons.Icons.Filled.CardGiftcard,
            contentDescription = null,
            tint = Color.White.copy(alpha = 0.72f),
            modifier = Modifier.size(42.dp)
        )
    }
}

@Composable
fun GiftThumb(id: String, modifier: Modifier = Modifier) {
    val ctx = LocalContext.current
    val localSvg = remember(id) { localGiftSvg(ctx, id) }
    val svg = Gifts.art[id] ?: localSvg
    if (Gifts.art[id] == null && localSvg == null) LaunchedEffect(id) { Gifts.ensureArt() }
    val loaded by produceState<GiftArtLoad?>(initialValue = null, id) {
        value = GiftArtLoad(withContext(Dispatchers.IO) { GiftArtworkCache.load(ctx, id) })
    }
    when {
        loaded?.bitmap != null -> Image(
            loaded!!.bitmap!!.asImageBitmap(),
            null,
            modifier.clip(RoundedCornerShape(20.dp)),
            contentScale = ContentScale.Fit
        )
        loaded != null && svg != null -> GiftSvg(id, svg, modifier, animated = false)
        else -> GiftArtworkPlaceholder(modifier)
    }
}

@Composable
fun GiftAnimated(id: String, modifier: Modifier = Modifier) {
    val ctx = LocalContext.current
    val localSvg = remember(id) { localGiftSvg(ctx, id) }
    val serverSvg = Gifts.art[id]
    val useBundled = localSvg != null && (serverSvg == null || serverSvg == localSvg)
    val svg = serverSvg ?: localSvg
    val decoded by produceState<Pair<String, Drawable?>?>(null, id, useBundled) {
        value = id to if (useBundled && Build.VERSION.SDK_INT >= 28) withContext(Dispatchers.IO) {
            runCatching {
                ImageDecoder.decodeDrawable(ImageDecoder.createSource(ctx.assets, "gifts/$id.webp")) { decoder, info, _ ->
                    val side = maxOf(info.size.width, info.size.height)
                    if (side > 280) {
                        decoder.setTargetSize((info.size.width * 280 / side).coerceAtLeast(1),
                            (info.size.height * 280 / side).coerceAtLeast(1))
                    }
                }
            }.getOrNull()
        } else null
    }
    val bundled = decoded?.takeIf { it.first == id }?.second
    when {
        useBundled && bundled != null -> AndroidView(
            factory = { context -> ImageView(context).apply { scaleType = ImageView.ScaleType.FIT_CENTER } },
            modifier = modifier.clip(RoundedCornerShape(26.dp)),
            onRelease = { (it.drawable as? AnimatedImageDrawable)?.stop() },
            update = { image ->
                if (image.drawable !== bundled) {
                    (image.drawable as? AnimatedImageDrawable)?.stop()
                    image.setImageDrawable(bundled)
                    (bundled as? AnimatedImageDrawable)?.apply { repeatCount = AnimatedImageDrawable.REPEAT_INFINITE; start() }
                }
            }
        )
        svg != null && (!useBundled || decoded?.first == id) ->
            GiftSvg(id, svg, modifier.clip(RoundedCornerShape(26.dp)), animated = true)
        else -> GiftThumb(id, modifier)
    }
}

@Composable
private fun RarityBadge(r: String) {
    val c = rarityColor(r)
    Box(Modifier.clip(RoundedCornerShape(10.dp)).background(c.copy(alpha = 0.18f)).border(1.dp, c.copy(alpha = 0.6f), RoundedCornerShape(10.dp)).padding(horizontal = 8.dp, vertical = 3.dp)) {
        Text(rarityName(r).uppercase(), color = c, fontSize = 10.5.sp, fontWeight = FontWeight.Bold)
    }
}

@Composable
private fun GiftCard(g: Gift, modifier: Modifier = Modifier, onClick: () -> Unit) {
    val p = P
    Column(modifier.clip(RoundedCornerShape(24.dp)).background(p.panel).bouncy(onClick).padding(10.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        GiftAnimated(g.id, Modifier.fillMaxWidth().aspectRatio(1f))
        Spacer(Modifier.height(8.dp))
        Text(g.name, color = p.text, fontWeight = FontWeight.Bold, fontSize = 15.sp, textAlign = TextAlign.Center)
        Spacer(Modifier.height(4.dp))
        RarityBadge(g.rarity)
        Spacer(Modifier.height(6.dp))
        Row(verticalAlignment = Alignment.CenterVertically) {
            LumenIcon(16.dp); Spacer(Modifier.width(4.dp))
            Text(if (g.left > 0) "${g.price}" else "Раскуплено", color = p.text, fontWeight = FontWeight.Black, fontSize = 15.sp)
        }
        Text("${g.left} из ${g.supply}", color = p.muted, fontSize = 12.sp)
    }
}

/** Карточка подарка с анимацией; to — получатель (null = купить себе) */
@Composable
fun GiftDetailDialog(g: Gift, to: String?, onClose: () -> Unit) {
    val p = P
    val scope = rememberCoroutineScope()
    var busy by remember { mutableStateOf(false) }
    var done by remember { mutableStateOf<String?>(null) }
    val owner = AppModel.staffRole == "owner"
    if (done != null) { GiftCelebration(g.id, to, g.name, done!!.toIntOrNull() ?: 0, g.supply, onClose); return }
    Dialog(onDismissRequest = { if (!busy) onClose() }, properties = DialogProperties(usePlatformDefaultWidth = false)) {
        Box(Modifier.fillMaxSize().background(Color.Black.copy(alpha = 0.6f)).clickable(remember { androidx.compose.foundation.interaction.MutableInteractionSource() }, null) { if (!busy) onClose() }, contentAlignment = Alignment.Center) {
            GlassCard(Modifier.padding(18.dp).widthIn(max = 380.dp).clickable(remember { androidx.compose.foundation.interaction.MutableInteractionSource() }, null) {}) {
                Column(Modifier.padding(16.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                    GiftAnimated(g.id, Modifier.fillMaxWidth().aspectRatio(1f))
                    Spacer(Modifier.height(12.dp))
                    if (done != null) {
                        Text("Готово!", color = Color.White, fontSize = 24.sp, fontWeight = FontWeight.Black)
                        Text(if (to != null) "${g.name} №$done подарен: ${AppModel.displayName(to)}" else "${g.name} №$done теперь у вас",
                            color = Color.White.copy(alpha = 0.85f), fontSize = 15.sp, textAlign = TextAlign.Center)
                        LaunchedEffect(Unit) { delay(1900); onClose() }
                    } else {
                        RarityBadge(g.rarity)
                        Spacer(Modifier.height(6.dp))
                        Text("Осталось ${g.left} из ${g.supply}", color = Color.White.copy(alpha = 0.75f), fontSize = 13.sp)
                        if (to != null) Text("Получатель: ${AppModel.displayName(to)}", color = Color.White.copy(alpha = 0.75f), fontSize = 13.sp)
                        Spacer(Modifier.height(12.dp))
                        Box(Modifier.fillMaxWidth().height(54.dp).clip(RoundedCornerShape(20.dp)).background(if (g.left > 0) p.accent else Brush.linearGradient(listOf(Color.Gray, Color.DarkGray)))
                            .border(1.dp, Color.White.copy(alpha = 0.5f), RoundedCornerShape(20.dp)).bouncy {
                                if (busy || g.left <= 0) return@bouncy
                                busy = true
                                scope.launch {
                                    try { done = Gifts.buy(g.id, to) } catch (e: Exception) { AppModel.say(e.message ?: "Ошибка"); busy = false }
                                }
                            }, contentAlignment = Alignment.Center) {
                            if (busy) androidx.compose.material3.CircularProgressIndicator(Modifier.size(22.dp), color = Color.White, strokeWidth = 2.5.dp)
                            else Row(verticalAlignment = Alignment.CenterVertically) {
                                Text(if (g.left <= 0) "Раскуплено" else if (to != null) "Подарить за " else "Купить за ", color = Color.White, fontWeight = FontWeight.Bold, fontSize = 17.sp)
                                if (g.left > 0) { if (owner) Text("0", color = Color.White, fontWeight = FontWeight.Black, fontSize = 17.sp) else Text("${g.price}", color = Color.White, fontWeight = FontWeight.Black, fontSize = 17.sp); Spacer(Modifier.width(5.dp)); LumenIcon(20.dp) }
                            }
                        }
                        Spacer(Modifier.height(6.dp))
                        Text(if (owner) "Вы владелец: подарки не списывают люмены" else "На вашем счёте: ${Lumens.balance} ${lumenWord(Lumens.balance)}", color = Color.White.copy(alpha = 0.7f), fontSize = 12.sp)
                    }
                    Spacer(Modifier.height(4.dp))
                }
            }
        }
    }
}

/** Просмотр полученного подарка: нижняя шторка с данными */
@Composable
fun OwnedGiftDialog(o0: OwnedGift, onClose: () -> Unit) {
    val p = P
    val scope = rememberCoroutineScope()
    var o by remember { mutableStateOf(o0) }
    var busy by remember { mutableStateOf(false) }
    var confirmSell by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) { if (Gifts.catalog.isEmpty()) Gifts.load() }
    val price = o.price ?: Gifts.catalog.firstOrNull { it.id == o.giftId }?.price
    val refund = ((price ?: 0) * 0.5).toInt().coerceAtLeast(1)
    val me = AppModel.myId
    val toId = o.to ?: me
    val fromId = o.from ?: toId
    val canManage = o.id > 0 && toId == me
    val title = if (toId == me) (if (fromId == me) "Ваш подарок" else "Подарок Вам") else "Подарок для " + AppModel.displayName(toId)
    val sub = if (toId == me) "Подарок хранится в вашем профиле." else "Подарок хранится в профиле получателя."
    val date = remember(o.at) {
        runCatching {
            val d = java.text.SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss", java.util.Locale.US).apply { timeZone = java.util.TimeZone.getTimeZone("UTC") }.parse(o.at!!.take(19))!!
            java.text.SimpleDateFormat("dd.MM.yyyy 'в' HH:mm", java.util.Locale("ru")).format(d)
        }.getOrDefault("—")
    }
    Dialog(onDismissRequest = onClose, properties = DialogProperties(usePlatformDefaultWidth = false)) {
        Box(Modifier.fillMaxSize().background(Color.Black.copy(alpha = 0.55f)).clickable(remember { androidx.compose.foundation.interaction.MutableInteractionSource() }, null) { onClose() }, contentAlignment = Alignment.BottomCenter) {
            Column(Modifier.widthIn(max = 520.dp).fillMaxWidth().clip(RoundedCornerShape(topStart = 30.dp, topEnd = 30.dp)).background(p.panel)
                .clickable(remember { androidx.compose.foundation.interaction.MutableInteractionSource() }, null) {}.navigationBarsPadding().padding(18.dp),
                horizontalAlignment = Alignment.CenterHorizontally) {
                Box(Modifier.fillMaxWidth()) {
                    Box(Modifier.size(42.dp).clip(CircleShape).background(p.panel2).bouncy { onClose() }, contentAlignment = Alignment.Center) {
                        androidx.compose.material3.Icon(androidx.compose.material.icons.Icons.Filled.Close, null, tint = p.text)
                    }
                }
                GiftAnimated(o.giftId, Modifier.size(230.dp))
                Spacer(Modifier.height(8.dp))
                Text(title, color = p.text, fontSize = 24.sp, fontWeight = FontWeight.Black)
                Spacer(Modifier.height(6.dp))
                Text("${o.name} №${o.serial} из ${o.supply} · ${rarityName(o.rarity)}", color = rarityColor(o.rarity), fontSize = 15.sp, fontWeight = FontWeight.SemiBold, textAlign = TextAlign.Center)
                Text(sub, color = p.muted, fontSize = 14.sp)
                Spacer(Modifier.height(14.dp))
                Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(18.dp)).border(1.dp, p.line, RoundedCornerShape(18.dp))) {
                    SheetRow("От") {
                        if (fromId != me) {
                            val pr = AppModel.profiles[fromId]
                            Avatar(pr?.name ?: AppModel.displayName(fromId), pr?.avatarUrl, pr?.color ?: 0, 30.dp)
                            Spacer(Modifier.width(8.dp))
                            Text(AppModel.displayName(fromId), color = p.a1, fontWeight = FontWeight.SemiBold, fontSize = 16.sp, maxLines = 1)
                        } else Text("Вы", color = p.text, fontSize = 16.sp)
                    }
                    Divider()
                    SheetRow("Дата") { Text(date, color = p.text, fontSize = 16.sp) }
                    Divider()
                    SheetRow("Стоимость") {
                        if (price != null) { Text("$price", color = p.text, fontSize = 16.sp); Spacer(Modifier.width(5.dp)); LumenIcon(18.dp); Spacer(Modifier.width(5.dp)); Text(lumenWord(price.toLong()), color = p.text, fontSize = 16.sp) }
                        else Text("—", color = p.text, fontSize = 16.sp)
                    }
                }
                if (o.hidden) { Spacer(Modifier.height(6.dp)); Text("Скрыт из профиля", color = p.muted, fontSize = 13.sp) }
                Spacer(Modifier.height(14.dp))
                if (canManage) {
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        Box(Modifier.weight(1f).height(48.dp).clip(RoundedCornerShape(18.dp)).background(p.panel2).bouncy {
                            if (busy) return@bouncy; busy = true
                            scope.launch { try { Gifts.hide(o.id, !o.hidden); o = o.copy(hidden = !o.hidden) } catch (e: Exception) { AppModel.say(e.message ?: "Ошибка") }; busy = false }
                        }, contentAlignment = Alignment.Center) {
                            Text(if (o.hidden) "Показать" else "Скрыть", color = p.text, fontWeight = FontWeight.SemiBold, fontSize = 14.sp)
                        }
                        Box(Modifier.weight(1f).height(48.dp).clip(RoundedCornerShape(18.dp)).background(p.panel2).bouncy { if (!busy) confirmSell = true }, contentAlignment = Alignment.Center) {
                            Text("Обменять", color = p.danger, fontWeight = FontWeight.SemiBold, fontSize = 14.sp)
                        }
                    }
                    Spacer(Modifier.height(10.dp))
                }
                Box(Modifier.fillMaxWidth().height(54.dp).clip(RoundedCornerShape(20.dp)).background(p.accent).bouncy { onClose() }, contentAlignment = Alignment.Center) {
                    Text("OK", color = Color.White, fontWeight = FontWeight.Black, fontSize = 17.sp)
                }
            }
        }
    }
    if (confirmSell) AlertDialog(onDismissRequest = { confirmSell = false }, title = { Text("Обменять подарок?") },
        text = { Text("«${o.name}» пропадёт из профиля. Вы получите $refund ${lumenWord(refund.toLong())} — это меньше цены подарка.") },
        confirmButton = { TextButton({ confirmSell = false; busy = true; scope.launch { try { val r = Gifts.sell(o.id); AppModel.say("Получено: $r ${lumenWord(r.toLong())}"); onClose() } catch (e: Exception) { AppModel.say(e.message ?: "Ошибка"); busy = false } } }) { Text("Обменять", color = p.danger) } },
        dismissButton = { TextButton({ confirmSell = false }) { Text("Отмена") } })
}

@Composable
private fun SheetRow(label: String, content: @Composable RowScope.() -> Unit) {
    val p = P
    Row(Modifier.fillMaxWidth().height(IntrinsicSize.Min)) {
        Box(Modifier.weight(0.34f).fillMaxHeight().background(p.panel2).padding(14.dp), contentAlignment = Alignment.CenterStart) { Text(label, color = p.text, fontWeight = FontWeight.SemiBold, fontSize = 16.sp) }
        Row(Modifier.weight(0.66f).padding(14.dp), verticalAlignment = Alignment.CenterVertically, content = content)
    }
}

@Composable
fun OwnedGrid(list: List<OwnedGift>, onTap: (OwnedGift) -> Unit) {
    val p = P
    list.chunked(3).forEach { row ->
        Row(Modifier.fillMaxWidth().padding(horizontal = 14.dp, vertical = 5.dp), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            row.forEach { o ->
                Column(Modifier.weight(1f).clip(RoundedCornerShape(20.dp)).background(p.panel).bouncy { onTap(o) }.padding(6.dp).let { if (o.hidden) it.alpha(0.5f) else it }, horizontalAlignment = Alignment.CenterHorizontally) {
                    GiftThumb(o.giftId, Modifier.fillMaxWidth().aspectRatio(1f))
                    Text("№${o.serial}", color = rarityColor(o.rarity), fontWeight = FontWeight.Bold, fontSize = 12.sp, modifier = Modifier.padding(top = 4.dp))
                    if (o.hidden) Text("Скрыт", color = p.muted, fontSize = 10.sp)
                }
            }
            repeat(3 - row.size) { Spacer(Modifier.weight(1f)) }
        }
    }
}

private fun LazyListScope.catalogRows(catalog: List<Gift>, onPick: (Gift) -> Unit) {
    items(catalog.chunked(2), key = { "gift-" + it.first().id }) { row ->
        Row(Modifier.fillMaxWidth().padding(horizontal = 14.dp, vertical = 6.dp), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            row.forEach { g -> GiftCard(g, Modifier.weight(1f)) { onPick(g) } }
            if (row.size == 1) Spacer(Modifier.weight(1f))
        }
    }
}

/** Раздел «Подарки»: каталог и мои подарки */
@Composable
fun GiftsScreen() {
    val p = P
    var pick by remember { mutableStateOf<Gift?>(null) }
    var view by remember { mutableStateOf<OwnedGift?>(null) }
    LaunchedEffect(Unit) { Gifts.load(); Lumens.load() }
    pick?.let { GiftDetailDialog(it, null) { pick = null } }
    view?.let { OwnedGiftDialog(it) { view = null } }
    LazyColumn(Modifier.fillMaxSize().background(p.bg)) {
        item {
            TopBar("Подарки")
            Row(Modifier.padding(horizontal = 18.dp, vertical = 4.dp), verticalAlignment = Alignment.CenterVertically) {
                LumenIcon(22.dp); Spacer(Modifier.width(8.dp))
                Text("${Lumens.balance} ${lumenWord(Lumens.balance)}", color = p.text, fontWeight = FontWeight.Bold, fontSize = 16.sp)
            }
            Text("Редкие подарки с ограниченным тиражом. Купите себе или подарите другу из его профиля.", color = p.muted, fontSize = 14.sp, modifier = Modifier.padding(horizontal = 18.dp, vertical = 6.dp))
        }
        catalogRows(Gifts.catalog.toList()) { pick = it }
        val owned = Gifts.mine.toList()
        if (owned.isNotEmpty()) item {
            Text("МОИ ПОДАРКИ", color = p.muted, fontSize = 12.sp, fontWeight = FontWeight.Bold, modifier = Modifier.padding(start = 20.dp, top = 18.dp, bottom = 6.dp))
            OwnedGrid(owned) { view = it }
        }
        item { Spacer(Modifier.height(30.dp)) }
    }
}

/** Выбор подарка для человека: Premium в подарок и каталог подарков */
@Composable
fun GiftShopDialog(to: String, onClose: () -> Unit) {
    val p = P
    var pick by remember { mutableStateOf<Gift?>(null) }
    var info by remember { mutableStateOf(false) }
    var rare by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) { Gifts.load(); Lumens.load() }
    pick?.let { GiftDetailDialog(it, to) { pick = null; onClose() } }
    if (info) LumenInfoDialog { info = false }
    val name = AppModel.displayName(to)
    val pr = AppModel.profiles[to]
    Dialog(onDismissRequest = onClose, properties = DialogProperties(usePlatformDefaultWidth = false)) {
        Box(Modifier.fillMaxSize().background(p.bg)) {
            LazyColumn(Modifier.fillMaxSize(), horizontalAlignment = Alignment.CenterHorizontally) {
                item { Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Spacer(Modifier.statusBarsPadding().height(64.dp))
                Box(contentAlignment = Alignment.Center) {
                    StarSparkles(Modifier.size(300.dp, 170.dp))
                    Avatar(name, pr?.avatarUrl, pr?.color ?: 0, 104.dp)
                }
                Text("Подарить Premium", color = p.text, fontWeight = FontWeight.Black, fontSize = 28.sp, modifier = Modifier.padding(top = 8.dp))
                Text("Подарите $name доступ к дополнительным функциям Lumo.", color = p.muted, fontSize = 15.sp, textAlign = TextAlign.Center, modifier = Modifier.padding(horizontal = 28.dp, vertical = 8.dp))
                Row(Modifier.fillMaxWidth().padding(horizontal = 14.dp, vertical = 10.dp), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    listOf(Triple("1 месяц", "199 ₽", null as String?), Triple("6 месяцев", "1 490 ₽", "-38%"), Triple("1 год", "2 490 ₽", "-58%")).forEachIndexed { i, (t, price, badge) ->
                        val tint = listOf(Color(0xFF4CAF50), Color(0xFF22A6FF), Color(0xFFFF5B5B))[i]
                        Box(Modifier.weight(1f).clip(RoundedCornerShape(22.dp)).background(p.panel).bouncy { Pay.showPlans(to, listOf(1, 6, 12)[i]) }) {
                            Column(Modifier.fillMaxWidth().padding(vertical = 14.dp, horizontal = 6.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                                Box(Modifier.size(64.dp).clip(RoundedCornerShape(16.dp)).background(tint.copy(alpha = 0.22f)), contentAlignment = Alignment.Center) { androidx.compose.material3.Icon(androidx.compose.material.icons.Icons.Filled.CardGiftcard, null, tint = tint, modifier = Modifier.size(32.dp)) }
                                Text(t, color = p.text, fontWeight = FontWeight.Black, fontSize = 15.sp, modifier = Modifier.padding(top = 8.dp))
                                Text("Premium", color = p.muted, fontSize = 13.sp)
                                Box(Modifier.padding(top = 8.dp).clip(RoundedCornerShape(14.dp)).background(p.a1.copy(alpha = 0.15f)).padding(horizontal = 12.dp, vertical = 5.dp)) {
                                    Text(price, color = p.a1, fontWeight = FontWeight.Bold, fontSize = 13.sp)
                                }
                            }
                            if (badge != null) Box(Modifier.align(Alignment.TopEnd).padding(6.dp).clip(RoundedCornerShape(8.dp)).background(Brush.horizontalGradient(listOf(p.a1, Color(0xFFB069FF)))).padding(horizontal = 6.dp, vertical = 2.dp)) {
                                Text(badge, color = Color.White, fontSize = 10.5.sp, fontWeight = FontWeight.Black)
                            }
                        }
                    }
                }
                Text("Оплата картой через ЮMoney прямо в Lumo. Premium включится у получателя сразу после оплаты.", color = p.muted, fontSize = 12.sp, textAlign = TextAlign.Center, modifier = Modifier.padding(horizontal = 24.dp))
                Spacer(Modifier.height(26.dp))
                Text("Отправить подарок", color = p.text, fontWeight = FontWeight.Black, fontSize = 26.sp)
                Text("Дарите $name подарки, которые можно хранить в профиле.", color = p.muted, fontSize = 15.sp, textAlign = TextAlign.Center, modifier = Modifier.padding(horizontal = 28.dp, vertical = 6.dp))
                Text("Подробнее о люменах ›", color = p.a1, fontSize = 15.sp, fontWeight = FontWeight.SemiBold, modifier = Modifier.bouncy { info = true }.padding(6.dp))
                Row(Modifier.padding(vertical = 8.dp), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Pill("Все", !rare) { rare = false }
                    Pill("Коллекционные", rare) { rare = true }
                }
                } }
                catalogRows(Gifts.catalog.filter { !rare || it.rarity != "common" }) { pick = it }
                item { Spacer(Modifier.navigationBarsPadding().height(30.dp)) }
            }
            RoundIcon(androidx.compose.material.icons.Icons.Filled.Close, bg = p.panel, modifier = Modifier.statusBarsPadding().padding(10.dp)) { onClose() }
            // баланс — кнопка: открывает люмены
            Row(Modifier.align(Alignment.TopEnd).statusBarsPadding().padding(12.dp).clip(RoundedCornerShape(14.dp)).background(p.panel)
                .bouncy { onClose(); AppModel.push(Screen.Wallet) }.padding(horizontal = 12.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                Column(horizontalAlignment = Alignment.End) {
                    Text("Баланс", color = p.muted, fontSize = 13.sp)
                    Row(verticalAlignment = Alignment.CenterVertically) { LumenIcon(18.dp); Spacer(Modifier.width(4.dp)); Text("${Lumens.balance}", color = p.text, fontWeight = FontWeight.Black, fontSize = 16.sp) }
                }
                androidx.compose.material3.Icon(androidx.compose.material.icons.Icons.AutoMirrored.Filled.KeyboardArrowRight, null, tint = p.muted, modifier = Modifier.size(18.dp))
            }
        }
    }
}

/** Мерцающие звёздочки за аватаром */
@Composable
private fun StarSparkles(modifier: Modifier) {
    val t = androidx.compose.animation.core.rememberInfiniteTransition(label = "sp")
    val ph by t.animateFloat(0f, 1f, androidx.compose.animation.core.infiniteRepeatable(androidx.compose.animation.core.tween(2600, easing = androidx.compose.animation.core.LinearEasing)), label = "ph")
    androidx.compose.foundation.Canvas(modifier) {
        val rnd = java.util.Random(7)
        repeat(34) { i ->
            val x = rnd.nextFloat() * size.width; val y = rnd.nextFloat() * size.height
            val s = (3f + rnd.nextFloat() * 7f) * density
            val a = ((kotlin.math.sin(((ph + i * 0.13f) * 6.283f).toDouble()).toFloat() + 1f) / 2f) * 0.8f + 0.1f
            val col = Color(0xFFFFB020).copy(alpha = a)
            drawLine(col, androidx.compose.ui.geometry.Offset(x - s, y), androidx.compose.ui.geometry.Offset(x + s, y), 2f)
            drawLine(col, androidx.compose.ui.geometry.Offset(x, y - s), androidx.compose.ui.geometry.Offset(x, y + s), 2f)
        }
    }
}

/** «Для чего нужны люмены?» */
@Composable
fun LumenInfoDialog(onClose: () -> Unit) {
    val p = P
    Dialog(onDismissRequest = onClose, properties = DialogProperties(usePlatformDefaultWidth = false)) {
        Column(Modifier.padding(14.dp).clip(RoundedCornerShape(30.dp)).background(p.panel).padding(22.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            Box(contentAlignment = Alignment.Center) { StarSparkles(Modifier.size(260.dp, 130.dp)); LumenIcon(84.dp) }
            Text("Для чего нужны люмены?", color = p.text, fontWeight = FontWeight.Black, fontSize = 22.sp, modifier = Modifier.padding(top = 8.dp))
            Text("Возможности люменов Lumo:", color = p.muted, fontSize = 14.sp, modifier = Modifier.padding(top = 6.dp, bottom = 10.dp))
            listOf(
                Triple(androidx.compose.material.icons.Icons.Filled.CardGiftcard, "Подарки друзьям", "Дарите друзьям подарки, которые они смогут добавить в профиль."),
                Triple(androidx.compose.material.icons.Icons.AutoMirrored.Filled.Send, "Переводы в чате", "Отправляйте люмены другу прямо в переписке."),
                Triple(androidx.compose.material.icons.Icons.Filled.Lock, "Платные сообщения", "Установите цену, и незнакомцы смогут написать вам только за люмены."),
                Triple(androidx.compose.material.icons.Icons.Filled.Star, "Ежедневный бонус", "Заходите каждый день и получайте люмены, серия увеличивает награду."),
            ).forEach { (ic, t, d) ->
                Row(Modifier.fillMaxWidth().padding(vertical = 8.dp), verticalAlignment = Alignment.Top) {
                    androidx.compose.material3.Icon(ic, null, tint = p.a1, modifier = Modifier.size(28.dp).padding(top = 2.dp))
                    Column(Modifier.padding(start = 14.dp)) {
                        Text(t, color = p.text, fontWeight = FontWeight.Bold, fontSize = 16.sp)
                        Text(d, color = p.muted, fontSize = 14.sp)
                    }
                }
            }
            Spacer(Modifier.height(8.dp))
            Box(Modifier.fillMaxWidth().clip(RoundedCornerShape(18.dp)).background(Brush.horizontalGradient(listOf(p.a1, p.a2))).bouncy { onClose() }.padding(vertical = 14.dp), contentAlignment = Alignment.Center) {
                Text("OK", color = Color.White, fontWeight = FontWeight.Black, fontSize = 17.sp)
            }
        }
    }
}

/** Подарки человека на его профиле */
@Composable
fun ProfileGifts(userId: String) {
    val p = P
    var view by remember { mutableStateOf<OwnedGift?>(null) }
    LaunchedEffect(userId) { Gifts.loadUser(userId) }
    val l = Gifts.of[userId].orEmpty()
    view?.let { OwnedGiftDialog(it) { view = null } }
    if (l.isEmpty()) return
    Text("ПОДАРКИ · ${l.size}", color = p.muted, fontSize = 12.sp, fontWeight = FontWeight.Bold, modifier = Modifier.padding(start = 20.dp, top = 14.dp, bottom = 6.dp))
    OwnedGrid(l.take(6)) { view = it }
}

/** Подарок в переписке: плашка «кто отправил» и карточка с подарком */
@Composable
fun GiftMessageCard(m: Message, chat: ChatItem?) {
    val p = P
    var open by remember { mutableStateOf(false) }
    val mine = m.senderId == AppModel.myId
    val gid = m.meta.optString("gift_id")
    val name = m.meta.optString("name")
    val rarity = m.meta.optString("rarity")
    val serial = m.meta.optInt("serial")
    val supply = m.meta.optInt("supply")
    val price = m.meta.optInt("price")
    val c = rarityColor(rarity)
    val who = if (mine) "Вы отправили подарок: ${AppModel.displayName(chat?.peerId)}" else "${AppModel.displayName(m.senderId)} отправил(а) Вам подарок"
    if (open) OwnedGiftDialog(OwnedGift(0, gid, name, rarity, serial, supply, m.senderId, isoUtc(m.createdAt), if (mine) chat?.peerId else AppModel.myId, price = price)) { open = false }
    Column(Modifier.fillMaxWidth().padding(vertical = 8.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        Text("$who стоимостью $price ${lumenWord(price.toLong())}", color = p.text, fontSize = 14.sp, fontWeight = FontWeight.SemiBold, textAlign = TextAlign.Center,
            modifier = Modifier.padding(horizontal = 24.dp).clip(RoundedCornerShape(16.dp)).background(p.panel.copy(alpha = 0.85f)).padding(horizontal = 14.dp, vertical = 6.dp))
        Spacer(Modifier.height(10.dp))
        Column(Modifier.width(250.dp).clip(RoundedCornerShape(28.dp))
            .background(Brush.verticalGradient(listOf(c.copy(alpha = 0.35f), p.panel)))
            .border(1.dp, c.copy(alpha = 0.45f), RoundedCornerShape(28.dp)).padding(16.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            GiftThumb(gid, Modifier.size(150.dp))
            Spacer(Modifier.height(10.dp))
            Text("Подарок", color = p.text, fontWeight = FontWeight.Black, fontSize = 18.sp)
            Text("$name №$serial из $supply", color = c, fontWeight = FontWeight.Bold, fontSize = 14.sp, textAlign = TextAlign.Center)
            Text(if (mine) "Подарок появится в профиле получателя." else "Подарок добавлен в ваш профиль.", color = p.muted, fontSize = 13.sp, textAlign = TextAlign.Center, modifier = Modifier.padding(top = 4.dp))
            Spacer(Modifier.height(12.dp))
            Box(Modifier.clip(RoundedCornerShape(18.dp)).background(c.copy(alpha = 0.3f)).bouncy { open = true }.padding(horizontal = 26.dp, vertical = 10.dp)) {
                Text("Посмотреть", color = p.text, fontWeight = FontWeight.Bold, fontSize = 16.sp)
            }
        }
    }
}
