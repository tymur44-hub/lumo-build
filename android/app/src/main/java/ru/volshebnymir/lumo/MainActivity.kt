package ru.volshebnymir.lumo

import androidx.compose.runtime.getValue
import androidx.compose.runtime.setValue
import kotlinx.coroutines.launch
import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import androidx.fragment.app.FragmentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.core.content.ContextCompat
import ru.volshebnymir.lumo.core.AppModel
import ru.volshebnymir.lumo.core.Screen
import ru.volshebnymir.lumo.ui.LumoTheme
import ru.volshebnymir.lumo.ui.Root

class MainActivity : FragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge(statusBarStyle = SystemBarStyle.dark(0), navigationBarStyle = SystemBarStyle.dark(0))
        super.onCreate(savedInstanceState)
        AppModel.init(applicationContext)
        ru.volshebnymir.lumo.core.AndroidUpdater.init(applicationContext)
        ru.volshebnymir.lumo.core.RemoteConfig.init(applicationContext)
        AppModel.openUrl = { u -> ru.volshebnymir.lumo.ui.Browser.open(u) }
        if (Build.VERSION.SDK_INT >= 33 && ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED)
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1)
        if (intent?.getBooleanExtra("demo", false) == true && !AppModel.loggedIn) ru.volshebnymir.lumo.core.Demo.load()
        intent?.getStringExtra("screen")?.let { sc ->
            when (sc) {
                "chat" -> AppModel.push(Screen.Chat("c1"))
                "menu" -> { ru.volshebnymir.lumo.core.Demo.openMenu = true; AppModel.push(Screen.Chat("c1")) }
                "settings" -> AppModel.tab = ru.volshebnymir.lumo.core.Tab.Settings
                "profile" -> AppModel.push(Screen.MyProfile)
                "gifts" -> if (AppModel.demoId != null) AppModel.push(Screen.Gifts)
                "edit" -> { AppModel.tab = ru.volshebnymir.lumo.core.Tab.Settings; AppModel.push(Screen.EditProfile) }
                "privacy" -> { AppModel.tab = ru.volshebnymir.lumo.core.Tab.Settings; AppModel.push(Screen.Privacy) }
                "person" -> AppModel.push(Screen.Person("u1"))
                "call" -> ru.volshebnymir.lumo.core.Calls.demoIncoming("Лилия")
                "ring" -> ru.volshebnymir.lumo.core.Calls.demoRing("Лилия")
                "qr" -> ru.volshebnymir.lumo.ui.Ui.qrMine = true
                "selftest" -> ru.volshebnymir.lumo.core.Calls.selfTest()
            }
        }
        handle(intent)
        ru.volshebnymir.lumo.ui.AccountFlip.root = java.lang.ref.WeakReference(window.decorView)
        setContent {
            LumoTheme {
                // ссылки из сообщений — во встроенный браузер
                androidx.compose.runtime.CompositionLocalProvider(androidx.compose.ui.platform.LocalUriHandler provides ru.volshebnymir.lumo.ui.Browser.handler) { Root() }
                ru.volshebnymir.lumo.ui.BrowserHost()
                ru.volshebnymir.lumo.ui.PayHost()
                // временная тема: комикс-вступление при запуске
                var viceIntro by androidx.compose.runtime.remember { androidx.compose.runtime.mutableStateOf(ru.volshebnymir.lumo.ui.Vice.on) }
                val event = ru.volshebnymir.lumo.core.RemoteConfig.eventTheme
                var shownEvent by androidx.compose.runtime.remember { androidx.compose.runtime.mutableStateOf(if (viceIntro) event else null) }
                androidx.compose.runtime.LaunchedEffect(event) {
                    if (event != shownEvent && ru.volshebnymir.lumo.ui.Vice.on) { shownEvent = event; viceIntro = true }
                    if (event == null) viceIntro = false
                }
                androidx.compose.runtime.LaunchedEffect(Unit) {
                    while (true) { kotlinx.coroutines.delay(60000); if (lifecycle.currentState.isAtLeast(androidx.lifecycle.Lifecycle.State.RESUMED)) ru.volshebnymir.lumo.core.RemoteConfig.refresh() }
                }
                if (viceIntro) ru.volshebnymir.lumo.ui.ViceIntro { viceIntro = false }
            }
            ru.volshebnymir.lumo.ui.AccountFlip.Overlay()
            // во время звонка окно Lumo показывается поверх экрана блокировки и включает экран
            val inCall = ru.volshebnymir.lumo.core.Calls.state != ru.volshebnymir.lumo.core.Calls.State.Idle
            val pipOk = ru.volshebnymir.lumo.core.Calls.state == ru.volshebnymir.lumo.core.Calls.State.Active && ru.volshebnymir.lumo.core.Calls.video
            androidx.compose.runtime.LaunchedEffect(pipOk) { if (Build.VERSION.SDK_INT >= 31) runCatching { pipParams()?.let { setPictureInPictureParams(it) } } }
            androidx.compose.runtime.LaunchedEffect(inCall) {
                setShowWhenLocked(inCall); setTurnScreenOn(inCall)
                if (inCall) window.addFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                else window.clearFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
            }
        }
    }

    /** свернули Lumo во время видеозвонка — собеседник остаётся в окошке поверх других приложений */
    private fun pipParams(): android.app.PictureInPictureParams? {
        if (Build.VERSION.SDK_INT < 26) return null
        val C = ru.volshebnymir.lumo.core.Calls
        val b = android.app.PictureInPictureParams.Builder().setAspectRatio(android.util.Rational(9, 16))
        if (Build.VERSION.SDK_INT >= 31) b.setAutoEnterEnabled(C.state == ru.volshebnymir.lumo.core.Calls.State.Active && C.video).setSeamlessResizeEnabled(true)
        return b.build()
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        val C = ru.volshebnymir.lumo.core.Calls
        if (Build.VERSION.SDK_INT in 26..30 && C.state == ru.volshebnymir.lumo.core.Calls.State.Active && C.video &&
            packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)) runCatching { pipParams()?.let { enterPictureInPictureMode(it) } }
    }

    override fun onPictureInPictureModeChanged(isInPictureInPictureMode: Boolean, newConfig: android.content.res.Configuration) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        ru.volshebnymir.lumo.ui.CallsUi.pip = isInPictureInPictureMode
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handle(intent)
    }

    private fun handle(i: Intent?) {
        if (i?.getBooleanExtra("call", false) == true || i?.getBooleanExtra("answer", false) == true) { setShowWhenLocked(true); setTurnScreenOn(true) }
        if (i?.getBooleanExtra("answer", false) == true) {
            i.removeExtra("answer")
            val C = ru.volshebnymir.lumo.core.Calls
            val need = listOfNotNull(Manifest.permission.RECORD_AUDIO.takeIf { !C.has(it) }, Manifest.permission.CAMERA.takeIf { C.video && !C.has(it) })
            if (need.isEmpty()) C.answer() else requestPermissions(need.toTypedArray(), 2)
        }
        // ссылка на профиль: lumo://open#@username или https://lumomess.ru/#@username
        i?.dataString?.let { d ->
            Regex("#@([A-Za-z0-9_]{3,32})").find(d)?.groupValues?.get(1)?.let { u ->
                i.data = null
                AppModel.scope.launch {
                    var n = 0
                    while (!AppModel.loggedIn && n++ < 60) kotlinx.coroutines.delay(500)
                    if (AppModel.loggedIn) { AppModel.tab = ru.volshebnymir.lumo.core.Tab.Chats; AppModel.openByUsername(u) }
                }
            }
        }
        val chat = i?.getStringExtra("chat") ?: return
        i.removeExtra("chat")
        if (!AppModel.loggedIn) return
        val msg = i.getIntExtra("msg", 0)
        if (msg > 0) { i.removeExtra("msg"); AppModel.pendingReply = chat to msg }
        AppModel.tab = ru.volshebnymir.lumo.core.Tab.Chats
        if ((AppModel.stack.lastOrNull() as? Screen.Chat)?.id != chat) {
            AppModel.stack.clear(); AppModel.push(Screen.Chat(chat))
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 2) ru.volshebnymir.lumo.core.Calls.answer()
    }

    override fun onResume() {
        super.onResume()
        AppModel.foreground(true)
        val pendingInstaller = ru.volshebnymir.lumo.core.AndroidInstaller.resumePending(this)
        if (!pendingInstaller) ru.volshebnymir.lumo.core.AndroidUpdater.onResume()
        AppModel.scope.launch {
            ru.volshebnymir.lumo.core.RemoteConfig.refresh()
            ru.volshebnymir.lumo.core.AndroidUpdater.check()
        }
    }
    override fun onPause() { super.onPause(); AppModel.foreground(false) }
}
