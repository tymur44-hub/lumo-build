package ru.volshebnymir.lumo.ui

import androidx.compose.foundation.clickable
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

// Inactive compatibility symbols for old conditional layouts. No seasonal
// animation, timers, remote art, or configuration is retained.
object Vice {
    const val available = false
    const val on = false
    const val generic = false
    const val off = true
    const val title = ""
    const val description = ""
    val pink = Color(0xFF7C5CFF)
    val orange = Color(0xFF22C1FF)
    val sun = pink
    val teal = orange
    val night = Color(0xFF0C0D1A)
    val outBrush get() = Brush.linearGradient(listOf(pink, orange))
    val titleFont = FontFamily.Default
    fun color(key: String, fallback: Long) = Color(fallback)
    fun changeOff(v: Boolean) {}
}
fun Modifier.viceSky(height: Dp = 240.dp): Modifier = this
@Composable fun ViceNightWall() {}
@Composable fun EventArt(slot: String) {}
@Composable fun VicePlaque(text: String) { Text(text) }
val viceTitleStyle get() = TextStyle(fontWeight = FontWeight.SemiBold)
@Composable fun VicePill(text: String, on: Boolean, onClick: () -> Unit) { Text(text, modifier = Modifier.clickable(onClick = onClick)) }
@Composable fun ViceStars(n: Int) {}
@Composable fun ViceCallSunset() {}
@Composable fun ViceIntro(onDone: () -> Unit) { LaunchedEffect(Unit) { onDone() } }
@Composable fun VicePalms() {}
