package ru.volshebnymir.lumo.ui

import android.annotation.SuppressLint
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.webkit.JavascriptInterface
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.activity.compose.BackHandler
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.ui.draw.alpha
import android.webkit.WebResourceRequest
import android.webkit.WebResourceError
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Close
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import kotlinx.coroutines.launch
import org.json.JSONObject
import ru.volshebnymir.lumo.core.Api
import ru.volshebnymir.lumo.core.AppModel
import ru.volshebnymir.lumo.core.MiniAppReq
import ru.volshebnymir.lumo.core.jsonOf
import ru.volshebnymir.lumo.core.str

private fun hex(c: Color) = String.format("#%06x", c.toArgb() and 0xFFFFFF)

private class Loaded(val title: String, val bridge: String, val html: String?, val url: String?)

/** Мини-приложение бота на весь экран (как Web Apps в Telegram) */
@SuppressLint("SetJavaScriptEnabled")
@Composable
fun MiniAppScreen(req: MiniAppReq, active: Boolean = true, onClose: () -> Unit) {
    val p = P
    val ctx = LocalContext.current
    val view = LocalView.current
    val scope = rememberCoroutineScope()
    val currentClose by rememberUpdatedState(onClose)
    val currentActive by rememberUpdatedState(active)
    var loaded by remember { mutableStateOf<Loaded?>(null) }
    var error by remember { mutableStateOf<String?>(null) }
    var backVisible by remember { mutableStateOf(false) }
    var pageReady by remember { mutableStateOf(false) }
    var retry by remember { mutableIntStateOf(0) }
    val webAlpha by animateFloatAsState(if (pageReady && error == null) 1f else 0f, tween(240), label = "miniFade")
    var web by remember { mutableStateOf<WebView?>(null) }
    val title = loaded?.title ?: AppModel.profiles[req.botId]?.name ?: "Мини-приложение"

    val theme = remember(p) {
        JSONObject().put("bg_color", hex(p.bg)).put("text_color", hex(p.text)).put("hint_color", hex(p.muted))
            .put("link_color", hex(p.a1)).put("button_color", hex(p.a1)).put("button_text_color", "#ffffff").put("secondary_bg_color", hex(p.panel))
    }

    LaunchedEffect(req, retry) {
        loaded = null; error = null; pageReady = false; backVisible = false
        try {
            val body = JSONObject().put("bot_id", req.botId).put("theme", theme).put("scheme", if (p.dark) "dark" else "light").put("platform", "android")
            req.url?.let { body.put("url", it) }
            val r = Api.botFunction("/webapp/init", body) as? JSONObject
            if (r == null || r.optBoolean("ok") != true) { error = r?.str("error") ?: "Не удалось открыть"; return@LaunchedEffect }
            loaded = Loaded(r.str("title") ?: "Мини-приложение", r.str("bridge") ?: "", r.str("html"), r.str("url"))
        } catch (e: Exception) { error = e.message ?: "Не удалось открыть" }
    }

    val handler = remember { Handler(Looper.getMainLooper()) }
    val bridge = remember {
        object {
            @JavascriptInterface
            fun postEvent(event: String, json: String) {
                val d = runCatching { JSONObject(json) }.getOrDefault(JSONObject())
                handler.post {
                    if (!currentActive) return@post
                    when (event) {
                        "close" -> currentClose()
                        "sendData" -> scope.launch {
                            runCatching { Api.botFunction("/webapp/data", jsonOf("bot_id" to req.botId, "data" to (d.optString("data")))) }
                            currentClose()
                        }
                        "openLink" -> d.str("url")?.let { AppModel.openUrl?.invoke(it) }
                        "copy" -> {
                            val cm = ctx.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                            cm.setPrimaryClip(ClipData.newPlainText("Lumo", d.optString("text")))
                        }
                        "haptic" -> view.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
                        "backButton" -> backVisible = d.optBoolean("visible")
                    }
                }
            }
        }
    }

    fun goBack() {
        val w = web
        if (backVisible && w != null) w.evaluateJavascript("window.__lumoBack&&window.__lumoBack()", null)
        else if (w?.canGoBack() == true) w.goBack()
        else currentClose()
    }
    BackHandler { if (active) goBack() }

    Column(Modifier.fillMaxSize().background(p.bg).statusBarsPadding().navigationBarsPadding().imePadding()) {
        Row(Modifier.fillMaxWidth().background(p.panel).padding(horizontal = 6.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
            Box(Modifier.size(44.dp).bouncy { if (active) goBack() }, contentAlignment = Alignment.Center) {
                Icon(Icons.AutoMirrored.Filled.ArrowBack, "Назад", tint = p.text)
            }
            Text(title, color = p.text, fontWeight = FontWeight.Bold, fontSize = 17.sp, maxLines = 1, modifier = Modifier.weight(1f).padding(start = 4.dp))
            Box(Modifier.size(44.dp).bouncy { if (active) currentClose() }, contentAlignment = Alignment.Center) {
                Icon(Icons.Filled.Close, "Закрыть", tint = p.text)
            }
        }
        Box(Modifier.weight(1f).fillMaxWidth()) {
            val l = loaded
            if (l != null) {
                key(retry) {
                AndroidView(factory = { c ->
                    // Let the embedded page own its gesture stream. Consuming pointer
                    // changes in the Compose parent cancels WebView's drag/fling.
                    (object : WebView(c) {
                        override fun onTouchEvent(event: MotionEvent): Boolean {
                            when (event.actionMasked) {
                                MotionEvent.ACTION_DOWN, MotionEvent.ACTION_MOVE ->
                                    parent?.requestDisallowInterceptTouchEvent(true)
                            }
                            val handled = super.onTouchEvent(event)
                            if (event.actionMasked == MotionEvent.ACTION_UP ||
                                event.actionMasked == MotionEvent.ACTION_CANCEL ||
                                (event.actionMasked == MotionEvent.ACTION_DOWN && !handled)) {
                                parent?.requestDisallowInterceptTouchEvent(false)
                            }
                            return handled
                        }
                    }).apply {
                        isVerticalScrollBarEnabled = true
                        setBackgroundColor(p.bg.toArgb())
                        settings.javaScriptEnabled = true
                        settings.domStorageEnabled = true
                        settings.allowFileAccess = false
                        settings.allowContentAccess = false
                        addJavascriptInterface(bridge, "LumoNative")
                        val pre = "window.__lumoPost=function(e,d){LumoNative.postEvent(e,JSON.stringify(d||{}))};"
                        webViewClient = object : WebViewClient() {
                            override fun onPageStarted(v: WebView, url: String?, f: android.graphics.Bitmap?) {
                                if (l.html == null) v.evaluateJavascript(pre + l.bridge, null)
                            }
                            override fun onPageCommitVisible(v: WebView, url: String?) {
                                if (l.html == null) v.evaluateJavascript(pre + l.bridge, null)
                                if (error == null) pageReady = true
                            }
                            override fun onPageFinished(v: WebView, url: String?) {
                                if (error == null) pageReady = true
                            }
                            override fun onReceivedError(v: WebView, request: WebResourceRequest, failure: WebResourceError) {
                                if (request.isForMainFrame) { error = "Не удалось загрузить страницу"; pageReady = false }
                            }
                        }
                        if (l.html != null) {
                            val inject = "<script>$pre${l.bridge.replace("</script", "<\\/script")}</script>"
                            val h = l.html
                            val i = h.indexOf("<head>", ignoreCase = true)
                            val doc = if (i >= 0) h.substring(0, i + 6) + inject + h.substring(i + 6) else inject + h
                            loadDataWithBaseURL("https://miniapp.lumo.local/", doc, "text/html", "utf-8", null)
                        } else loadUrl(l.url ?: "about:blank")
                        web = this
                    }
                }, modifier = Modifier.fillMaxSize().alpha(webAlpha), onRelease = { v ->
                    v.stopLoading(); v.removeJavascriptInterface("LumoNative"); v.destroy()
                    if (web === v) web = null
                })
                }
            }
            if (error != null) {
                Column(Modifier.fillMaxSize().background(p.bg).padding(30.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
                    Text(error!!, color = p.muted, textAlign = TextAlign.Center)
                    Spacer(Modifier.height(14.dp))
                    androidx.compose.material3.TextButton(onClick = { retry++ }) { Text("Повторить", color = p.a1) }
                }
            } else if (!pageReady) {
                Column(Modifier.fillMaxSize().background(p.bg), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
                    CircularProgressIndicator(color = p.a1, modifier = Modifier.size(30.dp))
                    Spacer(Modifier.height(14.dp))
                    Text("Загрузка мини-приложения…", color = p.muted, fontSize = 13.sp)
                }
            }
        }
    }
}
