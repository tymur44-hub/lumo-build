package ru.volshebnymir.lumo.core

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.media.ToneGenerator
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import ru.volshebnymir.lumo.MainActivity
import ru.volshebnymir.lumo.R

/** Системные уведомления Android */
object Notifier {
    const val CH_MSG = "messages"
    const val CH_SERVICE = "service"
    const val CH_CALL = "calls_ring"

    fun setup(ctx: Context) {
        val nm = ctx.getSystemService(NotificationManager::class.java)
        nm.createNotificationChannel(NotificationChannel(CH_MSG, "Сообщения", NotificationManager.IMPORTANCE_HIGH).apply { description = "Новые сообщения" })
        nm.deleteNotificationChannel("calls")
        nm.createNotificationChannel(NotificationChannel(CH_QUIET, "Без звука («Не беспокоить»)", NotificationManager.IMPORTANCE_LOW).apply { description = "Сообщения, пока включён режим «Не беспокоить»" })
        nm.createNotificationChannel(NotificationChannel(CH_URGENT, "Срочные сообщения", NotificationManager.IMPORTANCE_HIGH).apply {
            description = "Сообщения с пометкой «Срочно» — приходят со звуком даже в режиме «Не беспокоить»"
            enableVibration(true); vibrationPattern = longArrayOf(0, 120, 80, 120, 80, 220)
        })
        nm.createNotificationChannel(NotificationChannel(CH_CALL, "Входящие звонки", NotificationManager.IMPORTANCE_HIGH).apply {
            description = "Экран звонка, даже когда телефон заблокирован"
            setSound(null, null); enableVibration(false)
            lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
        })
        nm.createNotificationChannel(NotificationChannel(CH_SERVICE, "Работа в фоне", NotificationManager.IMPORTANCE_MIN).apply {
            description = "Чтобы сообщения и звонки приходили, когда Lumo свёрнут"; setShowBadge(false)
        })
    }

    fun openIntent(ctx: Context, chatId: String?, req: Int): PendingIntent {
        val i = Intent(ctx, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            chatId?.let { putExtra("chat", it) }
        }
        return PendingIntent.getActivity(ctx, req, i, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    const val CH_QUIET = "messages_quiet"
    const val CH_URGENT = "messages_urgent"

    /** вибрация для срочного сообщения */
    fun urgentBuzz(ctx: Context) {
        runCatching {
            val v = ctx.getSystemService(android.os.Vibrator::class.java)
            v?.vibrate(android.os.VibrationEffect.createWaveform(longArrayOf(0, 120, 80, 120, 80, 220), -1))
        }
    }

    private val faces = java.util.concurrent.ConcurrentHashMap<String, android.graphics.Bitmap>()

    /** Круглое фото профиля для уведомления: скачанное фото или буква на цветном круге */
    fun face(url: String?, name: String, color: Int): android.graphics.Bitmap {
        val key = url ?: "l:$name:$color"
        faces[key]?.let { return it }
        var src: android.graphics.Bitmap? = null
        if (!url.isNullOrBlank()) runCatching {
            val c = java.net.URL(url).openConnection() as java.net.HttpURLConnection
            c.connectTimeout = 4000; c.readTimeout = 5000
            c.inputStream.use { src = android.graphics.BitmapFactory.decodeStream(it) }
        }
        val side = 192
        val out = android.graphics.Bitmap.createBitmap(side, side, android.graphics.Bitmap.Config.ARGB_8888)
        val cv = android.graphics.Canvas(out)
        val paint = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG)
        val s0 = src
        if (s0 != null) {
            val sc = maxOf(side.toFloat() / s0.width, side.toFloat() / s0.height)
            val w = s0.width * sc; val h = s0.height * sc
            val shader = android.graphics.BitmapShader(s0, android.graphics.Shader.TileMode.CLAMP, android.graphics.Shader.TileMode.CLAMP)
            shader.setLocalMatrix(android.graphics.Matrix().apply { setScale(sc, sc); postTranslate((side - w) / 2, (side - h) / 2) })
            paint.shader = shader
            cv.drawCircle(side / 2f, side / 2f, side / 2f, paint)
        } else {
            val pal = intArrayOf(0xFFFF7A6B.toInt(), 0xFFA48BFF.toInt(), 0xFF36B8FF.toInt(), 0xFF25C99A.toInt(), 0xFFFFB347.toInt(), 0xFFFF6BB5.toInt(), 0xFF5BC0FF.toInt(), 0xFF9CCC65.toInt())
            paint.color = pal[((color % 8) + 8) % 8]
            cv.drawCircle(side / 2f, side / 2f, side / 2f, paint)
            paint.color = android.graphics.Color.WHITE; paint.textSize = 86f; paint.typeface = android.graphics.Typeface.DEFAULT_BOLD; paint.textAlign = android.graphics.Paint.Align.CENTER
            val t = name.trim().take(1).uppercase().ifEmpty { "?" }
            cv.drawText(t, side / 2f, side / 2f - (paint.descent() + paint.ascent()) / 2, paint)
        }
        if (s0 != null) faces[key] = out
        return out
    }

    /** Уведомление о сообщении с фото отправителя (или группы/канала). Фото качается в фоне. */
    fun message(ctx: Context, id: Int, title: String, body: String, chatId: String, quiet: Boolean = false, urgent: Boolean = false,
                avatar: String? = null, color: Int = 0, faceName: String? = null, sender: String? = null) {
        Thread {
            val pic = runCatching { face(avatar, faceName ?: title, color) }.getOrNull()
            build(ctx, id, title, body, chatId, quiet, urgent, pic, sender)
        }.start()
    }

    private fun build(ctx: Context, id: Int, title: String, body: String, chatId: String, quiet: Boolean, urgent: Boolean,
                      pic: android.graphics.Bitmap?, sender: String?) {
        val b0 = NotificationCompat.Builder(ctx, if (urgent) CH_URGENT else if (quiet) CH_QUIET else CH_MSG)
        if (pic != null) {
            b0.setLargeIcon(pic)
            // стиль переписки: фото собеседника слева от текста
            val who = androidx.core.app.Person.Builder().setName(sender ?: title).setKey(chatId + ":" + (sender ?: title))
                .setIcon(androidx.core.graphics.drawable.IconCompat.createWithBitmap(pic)).build()
            val me = androidx.core.app.Person.Builder().setName("Вы").build()
            val text = if (sender != null && body.startsWith("$sender: ")) body.removePrefix("$sender: ") else body
            val st = NotificationCompat.MessagingStyle(me).addMessage(text, System.currentTimeMillis(), who)
            if (sender != null) { st.conversationTitle = title; st.isGroupConversation = true }
            b0.setStyle(st)
        } else b0.setStyle(NotificationCompat.BigTextStyle().bigText(body))
        val n = b0
            .setSilent(quiet && !urgent)
            .setSmallIcon(R.drawable.ic_stat)
            .setContentTitle(title).setContentText(body)
            .setAutoCancel(true)
            .setOnlyAlertOnce(true)
            .setGroup(chatId)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_MESSAGE)
            .setContentIntent(openIntent(ctx, chatId, chatId.hashCode()))
            .build()
        runCatching { NotificationManagerCompat.from(ctx).notify(chatId, id, n) }
    }

    /** «Ответить позже»: открывает чат на нужном сообщении */
    fun remind(ctx: Context, msgId: Int, title: String, body: String, chatId: String) {
        val i = Intent(ctx, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra("chat", chatId); putExtra("msg", msgId)
        }
        val pi = PendingIntent.getActivity(ctx, 50_000 + (msgId % 1_000_000), i, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val n = NotificationCompat.Builder(ctx, CH_MSG)
            .setSmallIcon(R.drawable.ic_stat)
            .setContentTitle(title).setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setAutoCancel(true)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setContentIntent(pi)
            .build()
        runCatching { NotificationManagerCompat.from(ctx).notify("remind", msgId, n) }
    }

    fun clearChat(ctx: Context, chatId: String) {
        val nm = ctx.getSystemService(NotificationManager::class.java)
        nm.activeNotifications.filter { it.tag == chatId }.forEach { nm.cancel(it.tag, it.id) }
    }

    fun clearAll(ctx: Context) {
        val nm = ctx.getSystemService(NotificationManager::class.java)
        nm.activeNotifications.filter { it.notification.channelId == CH_MSG }.forEach { nm.cancel(it.tag, it.id) }
    }


    const val CALL_ID = 77
    /** Входящий звонок: всплывающее окно на весь экран (и на заблокированном экране) */
    fun incomingCall(ctx: Context, name: String, video: Boolean, chatId: String) {
        val open = Intent(ctx, MainActivity::class.java).apply { flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP; putExtra("call", true) }
        val full = PendingIntent.getActivity(ctx, 701, open, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val ans = PendingIntent.getActivity(ctx, 702, Intent(open).putExtra("answer", true), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val dec = PendingIntent.getBroadcast(ctx, 703, Intent(ctx, CallActionReceiver::class.java).setAction("decline"), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val person = androidx.core.app.Person.Builder().setName(name).setImportant(true).build()
        val b = NotificationCompat.Builder(ctx, CH_CALL)
            .setSmallIcon(R.drawable.ic_stat)
            .setContentTitle(name)
            .setContentText(if (video) "Входящий видеозвонок" else "Входящий звонок")
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_CALL)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true).setAutoCancel(false)
            .setFullScreenIntent(full, true)
            .setContentIntent(full)
        runCatching { b.setStyle(NotificationCompat.CallStyle.forIncomingCall(person, dec, ans).setIsVideo(video)) }
            .onFailure { b.addAction(0, "Отклонить", dec).addAction(0, "Ответить", ans) }
        val n = b.build()
        runCatching { NotificationManagerCompat.from(ctx).notify(CALL_ID, n) }
            .onFailure { runCatching { NotificationManagerCompat.from(ctx).notify(CALL_ID, NotificationCompat.Builder(ctx, CH_CALL).setSmallIcon(R.drawable.ic_stat)
                .setContentTitle(name).setContentText("Входящий звонок").setCategory(NotificationCompat.CATEGORY_CALL).setPriority(NotificationCompat.PRIORITY_MAX)
                .setOngoing(true).setFullScreenIntent(full, true).setContentIntent(full).addAction(0, "Отклонить", dec).addAction(0, "Ответить", ans).build()) } }
        wakeScreen(ctx)
    }

    /** Включить экран, когда звонят (телефон заблокирован или экран погас) */
    @Suppress("DEPRECATION")
    fun wakeScreen(ctx: Context) {
        runCatching {
            val pm = ctx.getSystemService(android.os.PowerManager::class.java)
            if (!pm.isInteractive) pm.newWakeLock(android.os.PowerManager.SCREEN_BRIGHT_WAKE_LOCK or android.os.PowerManager.ACQUIRE_CAUSES_WAKEUP or android.os.PowerManager.ON_AFTER_RELEASE, "lumo:ring").acquire(15_000)
        }
    }

    /** Разрешено ли показывать звонок на весь экран поверх блокировки (Android 14+) */
    fun canFullScreen(ctx: Context): Boolean =
        if (android.os.Build.VERSION.SDK_INT >= 34) ctx.getSystemService(NotificationManager::class.java).canUseFullScreenIntent() else true

    fun cancelCall(ctx: Context) { runCatching { NotificationManagerCompat.from(ctx).cancel(CALL_ID) } }

    private var lastBeep = 0L
    /** Короткий звук нового сообщения, когда Lumo открыт (в беззвучном режиме не звучит) */
    fun soft(link: Boolean) {
        runCatching {
            val pcm=ShortArray(if(link) 7560 else 3840) { i ->
                val j=if(link && i>=3840) i-3840 else i
                val freq=if(!link) 349.23 else if(i<3840) 330.0 else 440.0
                val gain=if(link) 0.18*minOf(1.0,j/432.0,(3400-j).coerceAtLeast(0)/432.0)
                    else 0.42*minOf(1.0,j/432.0)*(1.0-j/3840.0)*(1.0-j/3840.0)
                (32767*gain*kotlin.math.sin(2*Math.PI*freq*j/24000)).toInt().toShort()
            }
            @Suppress("DEPRECATION")
            val t=android.media.AudioTrack(if(link) AudioManager.STREAM_VOICE_CALL else AudioManager.STREAM_NOTIFICATION,
                24000,android.media.AudioFormat.CHANNEL_OUT_MONO,android.media.AudioFormat.ENCODING_PCM_16BIT,
                pcm.size*2,android.media.AudioTrack.MODE_STATIC)
            android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({t.release()},500)
            t.write(pcm,0,pcm.size); t.play()
        }
    }
    fun beep() {
        val now = System.currentTimeMillis()
        if (now - lastBeep < 800) return
        lastBeep = now
        val am = AppModel.ctx.getSystemService(AudioManager::class.java)
        if (am.ringerMode != AudioManager.RINGER_MODE_NORMAL) return
        runCatching {
            soft(false)

        }
    }
}

class CallActionReceiver : android.content.BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == "decline") Calls.endTapped()
    }
}
