package ru.volshebnymir.lumo.ui

import android.graphics.Bitmap
import android.view.View
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.ui.Alignment
import androidx.compose.ui.draw.clip
import androidx.compose.ui.unit.dp
import androidx.compose.ui.platform.LocalContext
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import android.os.VibrationEffect
import android.os.Vibrator
import kotlinx.coroutines.delay
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.ContentScale
import java.lang.ref.WeakReference

/** Переключение аккаунтов «как страница книги»: снимок старого экрана переворачивается вокруг левого края */
object AccountFlip {
    var root: WeakReference<View>? = null
    var page by mutableStateOf<Bitmap?>(null)
    /** номер «поворота страницы»: меняется — запускается анимация */
    var turnTick by mutableIntStateOf(0)

    var targetName by mutableStateOf("")
    var targetAvatar by mutableStateOf<String?>(null)
    fun capture(name: String = "", avatar: String? = null) {
        targetName = name; targetAvatar = avatar
        val v = root?.get() ?: return
        if (v.width <= 0 || v.height <= 0) return
        page = runCatching {
            Bitmap.createBitmap(v.width, v.height, Bitmap.Config.ARGB_8888).also { b -> v.draw(android.graphics.Canvas(b)) }
        }.getOrNull()
    }

    fun turn() { if (page != null) turnTick++ }

    @Composable
    fun Overlay() {
        val bm = page ?: return
        val progress = remember(bm) { Animatable(0f) }
        val context = LocalContext.current
        LaunchedEffect(bm, turnTick) {
            if (turnTick == 0) return@LaunchedEffect
            runCatching {
                val vibrator = context.getSystemService(android.content.Context.VIBRATOR_SERVICE) as Vibrator
                if (android.os.Build.VERSION.SDK_INT >= 26 && vibrator.hasVibrator()) {
                    vibrator.vibrate(VibrationEffect.createWaveform(longArrayOf(0,80,100,120,110,100),intArrayOf(0,35,75,125,180,35),-1))
                }
            }
            progress.animateTo(1f, tween(760,easing = CubicBezierEasing(0.25f,0.0f,0.20f,1f)))
            page = null; turnTick = 0
        }
        val t = progress.value
        val scale = if (t < 0.23f) 0.78f + t * 1.8f else 1.19f + ((t-0.23f)/0.77f)*17f
        Box(Modifier.fillMaxSize().clickable(remember { MutableInteractionSource() },null) {},contentAlignment = Alignment.Center) {
            Image(bm.asImageBitmap(),null,Modifier.fillMaxSize().graphicsLayer { alpha = (1f - (t-0.60f).coerceAtLeast(0f)/0.35f).coerceIn(0f,1f) },contentScale = ContentScale.FillBounds)
            Box(Modifier.size(86.dp).graphicsLayer {
                scaleX = scale; scaleY = scale; alpha = if(t < 0.72f) 1f else ((1f-t)/0.28f).coerceIn(0f,1f)
            }.clip(CircleShape).background(Brush.radialGradient(listOf(Color(0xFFE1D3FF),Color(0xFF9B80D4),Color(0xFF554078)))),contentAlignment = Alignment.Center) {
                if(t<0.24f) Avatar(targetName,targetAvatar,0,66.dp)
            }
        }
    }
}
