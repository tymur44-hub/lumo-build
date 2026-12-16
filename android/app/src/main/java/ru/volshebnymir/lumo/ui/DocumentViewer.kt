package ru.volshebnymir.lumo.ui

import android.graphics.Bitmap
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.withContext
import org.w3c.dom.Node
import org.xml.sax.InputSource
import ru.volshebnymir.lumo.core.AppModel
import java.io.File
import java.io.StringReader
import java.util.zip.ZipFile
import javax.xml.parsers.DocumentBuilderFactory

/** Встроенный просмотрщик документов: PDF, DOCX и текстовые форматы. */
@Composable
fun DocumentViewerScreen(path: String, name: String) {
    val file = remember(path) { File(path) }
    val ext = remember(path, name) { name.substringAfterLast('.', file.extension).lowercase() }
    BackHandler { AppModel.pop() }
    Column(Modifier.fillMaxSize().background(P.bg)) {
        TopBar(name)
        when (ext) {
            "pdf" -> PdfDocumentPreview(file)
            "docx" -> WordDocumentPreview(file)
            "txt", "md", "csv", "json", "xml", "log", "yaml", "yml", "ini", "conf" -> PlainTextDocumentPreview(file)
            else -> UnsupportedDocumentPreview(file, name)
        }
    }
}

@Composable
private fun PdfDocumentPreview(file: File) {
    val path = file.absolutePath
    var pageCount by remember(path) { mutableStateOf<Int?>(null) }
    var error by remember(path) { mutableStateOf<String?>(null) }
    LaunchedEffect(path) {
        try {
            pageCount = withContext(Dispatchers.IO) { withPdf(file) { it.pageCount } }
        } catch (e: CancellationException) { throw e }
        catch (e: Exception) { error = "Не удалось открыть PDF" }
    }
    val count = pageCount
    when {
        error != null -> Text(error.orEmpty(), color = P.text, modifier = Modifier.padding(20.dp))
        count == null -> Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) { CircularProgressIndicator(color = P.a1) }
        count == 0 -> Text("В PDF нет страниц", color = P.text, modifier = Modifier.padding(20.dp))
        else -> BoxWithConstraints(Modifier.fillMaxSize()) {
            val density = androidx.compose.ui.platform.LocalDensity.current
            val widthPx = with(density) { (maxWidth - 20.dp).roundToPx() }.coerceIn(320, 1800)
            LazyColumn(Modifier.fillMaxSize(), contentPadding = PaddingValues(bottom = 24.dp)) {
                items(count) { index ->
                    var bitmap by remember(path, index, widthPx) { mutableStateOf<androidx.compose.ui.graphics.ImageBitmap?>(null) }
                    var failed by remember(path, index, widthPx) { mutableStateOf(false) }
                    LaunchedEffect(path, index, widthPx) {
                        try {
                            bitmap = withContext(Dispatchers.IO) {
                                withPdf(file) { renderer ->
                                    renderer.openPage(index).use { page ->
                                        require(page.width > 0 && page.height > 0)
                                        // Bound both dimensions, including unusually tall pages.
                                        val scale = minOf(widthPx.toFloat() / page.width, 2400f / page.height, 3f)
                                        val width = (page.width * scale).toInt().coerceAtLeast(1)
                                        val height = (page.height * scale).toInt().coerceAtLeast(1)
                                        val image = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                                        image.eraseColor(android.graphics.Color.WHITE)
                                        try {
                                            page.render(image, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                                            image.asImageBitmap()
                                        } catch (e: Exception) {
                                            image.recycle()
                                            throw e
                                        }
                                    }
                                }
                            }
                        } catch (e: CancellationException) { throw e }
                        catch (e: Exception) { failed = true }
                    }
                    val rendered = bitmap
                    when {
                        failed -> Text("Не удалось открыть страницу ${index + 1}", color = P.text, modifier = Modifier.padding(20.dp))
                        rendered == null -> Box(Modifier.fillMaxWidth().height(220.dp), contentAlignment = Alignment.Center) {
                            CircularProgressIndicator(color = P.a1)
                        }
                        else -> Image(rendered, null, Modifier.fillMaxWidth().padding(horizontal = 10.dp, vertical = 6.dp), contentScale = ContentScale.FillWidth)
                    }
                }
            }
        }
    }
}

// Each IO operation owns its renderer: screen disposal cannot close a renderer
// while a lazy list is measuring or a background page render is in progress.
private inline fun <T> withPdf(file: File, block: (PdfRenderer) -> T): T {
    val descriptor = ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
    val renderer = try { PdfRenderer(descriptor) }
    catch (e: Exception) { runCatching { descriptor.close() }; throw e }
    return try { block(renderer) } finally { renderer.close() }
}

@Composable
private fun WordDocumentPreview(file: File) {
    val path = file.absolutePath
    var html by remember(path) { mutableStateOf<String?>(null) }
    var error by remember(path) { mutableStateOf<String?>(null) }
    LaunchedEffect(path) {
        try { html = withContext(Dispatchers.IO) { docxToHtml(file) } }
        catch (e: Exception) { error = e.message ?: "Не удалось прочитать документ Word" }
    }
    when {
        html == null && error == null -> Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) { CircularProgressIndicator(color = P.a1) }
        error != null -> Text(error ?: "Ошибка Word", color = P.text, modifier = Modifier.padding(20.dp))
        else -> AndroidView(
            factory = { context ->
                WebView(context).apply {
                    setBackgroundColor(android.graphics.Color.WHITE)
                    settings.javaScriptEnabled = false
                    settings.domStorageEnabled = false
                    settings.allowFileAccess = false
                    settings.allowContentAccess = false
                    webViewClient = WebViewClient()
                }
            },
            update = { web ->
                if (web.tag != html) {
                    web.tag = html
                    web.loadDataWithBaseURL("https://lumo-doc.local/", html!!, "text/html", "UTF-8", null)
                }
            },
            modifier = Modifier.fillMaxSize()
        )
    }
}

private fun docxToHtml(file: File): String {
    val xml = ZipFile(file).use { zip ->
        val entry = zip.getEntry("word/document.xml") ?: throw IllegalArgumentException("В документе Word не найден основной текст")
        zip.getInputStream(entry).bufferedReader(Charsets.UTF_8).use { it.readText() }
    }
    val factory = DocumentBuilderFactory.newInstance().apply {
        isNamespaceAware = true
        isXIncludeAware = false
        isExpandEntityReferences = false
        runCatching { setFeature("http://apache.org/xml/features/disallow-doctype-decl", true) }
        runCatching { setFeature("http://xml.org/sax/features/external-general-entities", false) }
        runCatching { setFeature("http://xml.org/sax/features/external-parameter-entities", false) }
    }
    val document = factory.newDocumentBuilder().parse(InputSource(StringReader(xml)))
    val body = document.getElementsByTagNameNS("*", "body").item(0) ?: document.documentElement
    val rendered = renderDocxNode(body)
    return """<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><style>
        *{box-sizing:border-box}body{margin:0;padding:24px 20px 40px;background:#fff;color:#202124;font-family:Arial,sans-serif;font-size:16px;line-height:1.55}
        p{margin:0 0 11px;min-height:1em}h1{font-size:26px;margin:18px 0 12px}h2{font-size:21px;margin:16px 0 10px}
        table{border-collapse:collapse;width:100%;margin:12px 0}td{border:1px solid #c9cdd5;padding:7px;vertical-align:top}
        img{max-width:100%;height:auto}strong{font-weight:700}u{text-decoration:underline}
        </style></head><body>$rendered</body></html>"""
}

private fun nodeLocalName(node: Node): String = node.localName ?: node.nodeName.substringAfter(':')
private fun elementChildren(node: Node): List<Node> {
    val out = ArrayList<Node>()
    val list = node.childNodes
    for (i in 0 until list.length) {
        val child = list.item(i)
        if (child.nodeType == Node.ELEMENT_NODE) out += child
    }
    return out
}
private fun childNamed(node: Node?, name: String): Node? = node?.let { elementChildren(it).firstOrNull { c -> nodeLocalName(c) == name } }
private fun wordAttr(node: Node?, key: String): String? {
    val attrs = node?.attributes ?: return null
    return attrs.getNamedItem("w:$key")?.nodeValue ?: attrs.getNamedItem(key)?.nodeValue
}
private fun wordFlag(props: Node?, name: String): Boolean {
    val n = childNamed(props, name) ?: return false
    return wordAttr(n, "val") !in setOf("0", "false", "off")
}
private fun htmlEscape(value: String): String = value.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;")

private fun renderDocxNode(node: Node): String {
    return when (nodeLocalName(node)) {
        "t" -> htmlEscape(node.textContent ?: "")
        "tab" -> "&emsp;"
        "br", "cr" -> "<br/>"
        "p" -> {
            val pPr = childNamed(node, "pPr")
            val style = childNamed(pPr, "pStyle")?.let { wordAttr(it, "val") }.orEmpty().lowercase()
            val align = when (childNamed(pPr, "jc")?.let { wordAttr(it, "val") }) {
                "center" -> "center"; "right" -> "right"; "both" -> "justify"; else -> "left"
            }
            val content = elementChildren(node).filter { nodeLocalName(it) != "pPr" }.joinToString("") { renderDocxNode(it) }
            val tag = when { style.contains("heading1") || style == "title" -> "h1"; style.contains("heading2") -> "h2"; else -> "p" }
            "<$tag style=\"text-align:$align\">$content</$tag>"
        }
        "r" -> {
            val props = childNamed(node, "rPr")
            var value = elementChildren(node).filter { nodeLocalName(it) != "rPr" }.joinToString("") { renderDocxNode(it) }
            if (wordFlag(props, "b")) value = "<strong>$value</strong>"
            if (wordFlag(props, "i")) value = "<em>$value</em>"
            if (wordFlag(props, "u")) value = "<u>$value</u>"
            val color = childNamed(props, "color")?.let { wordAttr(it, "val") }?.takeIf { it.matches(Regex("[0-9A-Fa-f]{6}")) }
            if (color != null) value = "<span style=\"color:#$color\">$value</span>"
            val size = childNamed(props, "sz")?.let { wordAttr(it, "val")?.toIntOrNull() }
            if (size != null && size in 12..96) value = "<span style=\"font-size:${size / 2}pt\">$value</span>"
            value
        }
        "tbl" -> "<table><tbody>${elementChildren(node).joinToString("") { renderDocxNode(it) }}</tbody></table>"
        "tr" -> "<tr>${elementChildren(node).joinToString("") { renderDocxNode(it) }}</tr>"
        "tc" -> "<td>${elementChildren(node).filter { nodeLocalName(it) != "tcPr" }.joinToString("") { renderDocxNode(it) }}</td>"
        "body" -> elementChildren(node).filter { nodeLocalName(it) != "sectPr" }.joinToString("") { renderDocxNode(it) }
        "hyperlink" -> elementChildren(node).joinToString("") { renderDocxNode(it) }
        else -> if (node.nodeType == Node.ELEMENT_NODE) elementChildren(node).joinToString("") { renderDocxNode(it) } else ""
    }
}

@Composable
private fun PlainTextDocumentPreview(file: File) {
    val path = file.absolutePath
    var content by remember(path) { mutableStateOf<String?>(null) }
    var error by remember(path) { mutableStateOf<String?>(null) }
    LaunchedEffect(path) {
        try {
            content = withContext(Dispatchers.IO) {
                if (file.length() > 8L * 1024 * 1024) throw IllegalArgumentException("Файл слишком большой для текстового предпросмотра")
                file.readText(Charsets.UTF_8).take(2_000_000)
            }
        } catch (e: Exception) { error = e.message ?: "Не удалось прочитать файл" }
    }
    when {
        content == null && error == null -> Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) { CircularProgressIndicator(color = P.a1) }
        error != null -> Text(error ?: "Ошибка чтения", color = P.text, modifier = Modifier.padding(20.dp))
        else -> Text(
            content.orEmpty(),
            color = P.text,
            fontFamily = FontFamily.Monospace,
            fontSize = 13.sp,
            modifier = Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp)
        )
    }
}

@Composable
private fun UnsupportedDocumentPreview(file: File, name: String) {
    val context = LocalContext.current
    Column(
        Modifier.fillMaxSize().padding(24.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center
    ) {
        Text(name, color = P.text, fontSize = 18.sp)
        Spacer(Modifier.height(8.dp))
        Text("Файл загружен. Предпросмотр этого формата пока не встроен в Lumo.", color = P.muted, fontSize = 14.sp)
        Spacer(Modifier.height(18.dp))
        Button(onClick = { MediaUtil.openLocal(context, file) }) { Text("Открыть в другом приложении") }
    }
}
