package ru.volshebnymir.lumo.core

import android.app.Activity
import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import java.io.File

/** Безопасно передаёт APK системному установщику Android. Подтверждение установки остаётся за пользователем. */
object AndroidInstaller {
    private const val PREFS = "lumo_pending_install"
    private const val KEY_PATH = "path"

    fun install(context: Context, file: File): Boolean {
        if (!file.exists() || file.length() == 0L) {
            AppModel.say("Файл APK не найден или пуст")
            return false
        }
        if (Build.VERSION.SDK_INT >= 26 && !context.packageManager.canRequestPackageInstalls()) {
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString(KEY_PATH, file.absolutePath).apply()
            val settings = Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:${context.packageName}"))
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            runCatching { context.startActivity(settings) }
                .onFailure { AppModel.say("Не удалось открыть настройки разрешения установки APK") }
            AppModel.say("Разрешите установку приложений из Lumo. После возврата установщик откроется автоматически.")
            return false
        }
        return openInstaller(context, file)
    }

    /** Вызывается после возврата из системных настроек разрешения установки неизвестных приложений. */
    fun resumePending(activity: Activity): Boolean {
        val prefs = activity.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val path = prefs.getString(KEY_PATH, null) ?: return false
        if (Build.VERSION.SDK_INT >= 26 && !activity.packageManager.canRequestPackageInstalls()) return false
        prefs.edit().remove(KEY_PATH).apply()
        val file = File(path)
        if (!file.exists() || file.length() == 0L) {
            AppModel.say("Файл APK больше недоступен. Скачайте его ещё раз.")
            return false
        }
        if (file.name.startsWith("Lumo-")) AndroidUpdater.installerLaunched()
        return openInstaller(activity, file)
    }

    private fun openInstaller(context: Context, file: File): Boolean = runCatching {
        val uri = FileProvider.getUriForFile(context, context.packageName + ".files", file)
        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            clipData = ClipData.newUri(context.contentResolver, file.name, uri)
        }
        context.startActivity(intent)
        true
    }.getOrElse {
        AppModel.say("Не удалось открыть установщик Android: ${it.message ?: "ошибка"}")
        false
    }
}
