package ru.volshebnymir.lumo.core

import android.content.Context
import android.os.Build
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import okhttp3.OkHttpClient
import okhttp3.Request
import org.json.JSONArray
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.util.concurrent.TimeUnit

/** Проверка и загрузка обновлений Android из GitHub Releases. Установку подтверждает системный установщик Android. */
object AndroidUpdater {
    private const val REPO = "tymur44-hub/lumo-build"
    private val http = OkHttpClient.Builder()
        .connectTimeout(20, TimeUnit.SECONDS)
        .readTimeout(60, TimeUnit.SECONDS)
        .callTimeout(10, TimeUnit.MINUTES)
        .build()
    private lateinit var appContext: Context
    private var lastCheck = 0L

    var state by mutableStateOf("idle")
        private set
    var progress by mutableFloatStateOf(0f)
        private set
    var latestBuild by mutableIntStateOf(0)
        private set
    var latestUrl by mutableStateOf<String?>(null)
        private set
    var latestSize by mutableLongStateOf(0L)
        private set
    var error by mutableStateOf<String?>(null)
        private set

    @Suppress("DEPRECATION")
    val currentBuild: Int
        get() = if (!::appContext.isInitialized) 0 else runCatching {
            val p = appContext.packageManager.getPackageInfo(appContext.packageName, 0)
            if (Build.VERSION.SDK_INT >= 28) p.longVersionCode.toInt() else p.versionCode
        }.getOrDefault(0)

    val available: Boolean get() = latestBuild > currentBuild && !latestUrl.isNullOrBlank()

    fun init(context: Context) {
        if (::appContext.isInitialized) return
        appContext = context.applicationContext
        AppModel.scope.launch { check(force = true) }
    }

    suspend fun check(force: Boolean = false) {
        if (!::appContext.isInitialized) return
        val now = System.currentTimeMillis()
        if (!force && now - lastCheck < 20 * 60_000L) return
        try {
            val release = withContext(Dispatchers.IO) {
                val request = Request.Builder()
                    .url("https://api.github.com/repos/$REPO/releases?per_page=100")
                    .header("Accept", "application/vnd.github+json")
                    .header("User-Agent", "Lumo-Android")
                    .build()
                http.newCall(request).execute().use { response ->
                    if (!response.isSuccessful) throw IOException("GitHub: HTTP ${response.code}")
                    val arr = JSONArray(response.body?.string().orEmpty())
                    var bestBuild = 0
                    var bestUrl: String? = null
                    var bestSize = 0L
                    for (i in 0 until arr.length()) {
                        val rel = arr.optJSONObject(i) ?: continue
                        if (rel.optBoolean("draft") || rel.optBoolean("prerelease")) continue
                        val tag = rel.optString("tag_name")
                        val number = tag.removePrefix("android-").takeIf { tag.startsWith("android-") }?.toIntOrNull() ?: continue
                        if (number <= bestBuild) continue
                        val assets = rel.optJSONArray("assets") ?: continue
                        for (j in 0 until assets.length()) {
                            val asset = assets.optJSONObject(j) ?: continue
                            if (asset.optString("name") != "Lumo.apk") continue
                            val url = asset.optString("browser_download_url").takeIf { it.startsWith("https://") } ?: continue
                            bestBuild = number
                            bestUrl = url
                            bestSize = asset.optLong("size", 0L)
                            break
                        }
                    }
                    if (bestBuild > 0 && bestUrl != null) Triple(bestBuild, bestUrl, bestSize) else null
                }
            }
            lastCheck = System.currentTimeMillis()
            withContext(Dispatchers.Main) {
                if (release != null) {
                    latestBuild = release.first
                    latestUrl = release.second
                    latestSize = release.third
                    error = null
                    if (state != "downloading" && state != "installing" && state != "waiting_permission") {
                        state = if (available) "available" else "up_to_date"
                    }
                } else {
                    if (state != "downloading" && state != "installing") state = "up_to_date"
                }
            }
        } catch (e: Exception) {
            withContext(Dispatchers.Main) {
                error = e.message ?: "Не удалось проверить обновление"
                if (state != "downloading" && state != "installing") state = "error"
            }
        }
    }

    fun install(context: Context) {
        if (state == "downloading" || state == "installing") return
        AppModel.scope.launch { downloadAndInstall(context) }
    }

    private suspend fun downloadAndInstall(context: Context) {
        if (latestUrl.isNullOrBlank()) check(force = true)
        val url = latestUrl
        if (url.isNullOrBlank() || latestBuild <= 0) {
            state = "error"
            error = "Не удалось найти APK последней версии"
            return
        }
        val build = latestBuild
        val dir = File(appContext.cacheDir, "updates").apply { mkdirs() }
        val target = File(dir, "Lumo-$build.apk")
        val temp = File(dir, "Lumo-$build.apk.part")
        state = "downloading"
        progress = 0f
        error = null
        try {
            if (target.exists() && (latestSize <= 0L || target.length() == latestSize) && isApk(target)) {
                state = if (AndroidInstaller.install(context, target)) "installing" else "waiting_permission"
                return
            }
            withContext(Dispatchers.IO) {
                val request = Request.Builder().url(url).header("User-Agent", "Lumo-Android").build()
                http.newCall(request).execute().use { response ->
                    if (!response.isSuccessful) throw IOException("Не удалось скачать APK: HTTP ${response.code}")
                    val body = response.body ?: throw IOException("Пустой ответ сервера")
                    val total = body.contentLength().takeIf { it > 0 } ?: latestSize
                    body.byteStream().use { input ->
                        FileOutputStream(temp).use { output ->
                            val buffer = ByteArray(64 * 1024)
                            var done = 0L
                            var lastUi = 0L
                            while (true) {
                                val count = input.read(buffer)
                                if (count < 0) break
                                output.write(buffer, 0, count)
                                done += count
                                val now = System.currentTimeMillis()
                                if (now - lastUi > 200 && total > 0) {
                                    val value = (done.toFloat() / total).coerceIn(0f, 1f)
                                    withContext(Dispatchers.Main) { progress = value }
                                    lastUi = now
                                }
                            }
                            output.fd.sync()
                        }
                    }
                }
            }
            if (!temp.exists() || temp.length() < 1024 * 1024) throw IOException("Скачанный APK повреждён или слишком мал")
            if (latestSize > 0 && temp.length() != latestSize) throw IOException("Размер APK не совпадает с опубликованным файлом")
            val signature = ByteArray(2)
            temp.inputStream().use { if (it.read(signature) != 2 || signature[0] != 0x50.toByte() || signature[1] != 0x4B.toByte()) throw IOException("Файл не является APK-архивом") }
            if (target.exists()) target.delete()
            if (!temp.renameTo(target)) throw IOException("Не удалось сохранить APK")
            withContext(Dispatchers.Main) {
                progress = 1f
                state = if (AndroidInstaller.install(context, target)) "installing" else "waiting_permission"
            }
        } catch (e: Exception) {
            temp.delete()
            state = "error"
            error = e.message ?: "Ошибка обновления"
            AppModel.say("Не удалось обновить Lumo: ${error}")
        }
    }

    private fun isApk(file: File): Boolean = runCatching {
        file.inputStream().use { input -> input.read() == 0x50 && input.read() == 0x4B }
    }.getOrDefault(false)

    fun installerLaunched() { state = "installing" }

    fun onResume() {
        if (state == "installing" || state == "waiting_permission") {
            state = if (available) "available" else "up_to_date"
        }
    }
}
