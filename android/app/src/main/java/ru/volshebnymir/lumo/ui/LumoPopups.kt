package ru.volshebnymir.lumo.ui

import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import java.util.Calendar
import java.util.Date
import java.util.TimeZone

@Composable
internal fun LumoMenu(expanded: Boolean, onDismissRequest: () -> Unit, content: @Composable ColumnScope.() -> Unit) {
    val p = P
    val shape = RoundedCornerShape(24.dp)
    // Keep platform anchor positioning, focus, back handling and edge avoidance.
    DropdownMenu(
        expanded = expanded, onDismissRequest = onDismissRequest,
        shape = shape, containerColor = p.panel.copy(alpha = 0.97f),
        tonalElevation = 0.dp, shadowElevation = 10.dp,
        border = BorderStroke(1.dp, Brush.verticalGradient(listOf(
            Color.White.copy(alpha = if (p.dark) 0.22f else 0.95f), p.line))),
        modifier = Modifier.background(Brush.verticalGradient(listOf(
            p.a2.copy(alpha = 0.07f), Color.Transparent, p.a1.copy(alpha = 0.035f))), shape),
        content = content
    )
}

@Composable
internal fun LumoMenuItem(text: @Composable () -> Unit, onClick: () -> Unit, leadingIcon: (@Composable () -> Unit)? = null) {
    val p = P
    CompositionLocalProvider(LocalContentColor provides p.text) {
        Row(Modifier.widthIn(min = 176.dp, max = 312.dp).fillMaxWidth().padding(horizontal = 6.dp)
            .clip(RoundedCornerShape(16.dp)).clickable(onClick = onClick)
            .heightIn(min = 48.dp).padding(horizontal = 12.dp, vertical = 7.dp),
            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(11.dp)) {
            if (leadingIcon != null) {
                Box(Modifier.size(32.dp).background(p.a1.copy(alpha = 0.11f), RoundedCornerShape(11.dp)),
                    contentAlignment = Alignment.Center) {
                    CompositionLocalProvider(LocalContentColor provides p.a1) { Box(Modifier.size(20.dp)) { leadingIcon() } }
                }
            }
            ProvideTextStyle(MaterialTheme.typography.bodyLarge.copy(fontSize = 15.sp, fontWeight = FontWeight.Medium)) { text() }
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun LumoAlert(
    onDismissRequest: () -> Unit, confirmButton: @Composable () -> Unit,
    dismissButton: (@Composable () -> Unit)? = null, title: (@Composable () -> Unit)? = null,
    text: (@Composable () -> Unit)? = null, containerColor: Color = P.panel,
    titleContentColor: Color = P.text, textContentColor: Color = P.text,
    properties: DialogProperties = DialogProperties()
) {
    val p = P
    Dialog(onDismissRequest = onDismissRequest, properties = properties) {
        val shape = RoundedCornerShape(28.dp)
        Column(Modifier.widthIn(max = 440.dp).fillMaxWidth().glassChip(shape)
            .background(containerColor.copy(alpha = 0.94f))
            .background(Brush.verticalGradient(listOf(p.a2.copy(alpha = 0.07f), Color.Transparent)))
            .padding(18.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            if (title != null) CompositionLocalProvider(LocalContentColor provides titleContentColor) {
                ProvideTextStyle(MaterialTheme.typography.titleLarge.copy(fontWeight = FontWeight.Bold, fontSize = 20.sp)) { title() }
            }
            if (text != null) Box(Modifier.weight(1f, fill = false)) {
                CompositionLocalProvider(LocalContentColor provides textContentColor) {
                    ProvideTextStyle(MaterialTheme.typography.bodyMedium.copy(fontSize = 15.sp, lineHeight = 21.sp)) { text() }
                }
            }
            FlowRow(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp, Alignment.End),
                verticalArrangement = Arrangement.spacedBy(6.dp)) {
                if (dismissButton != null) Box(Modifier.background(p.muted.copy(alpha = 0.09f), RoundedCornerShape(22.dp))) { dismissButton() }
                Box(Modifier.background(p.a1.copy(alpha = 0.12f), RoundedCornerShape(22.dp))) { confirmButton() }
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun rememberLumoSchedulePicker(): ((Date) -> Unit) -> Unit {
    var callback by remember { mutableStateOf<((Date) -> Unit)?>(null) }
    callback?.let { complete ->
        val initial = remember { Calendar.getInstance().apply { add(Calendar.HOUR_OF_DAY, 1) } }
        val utc = remember { TimeZone.getTimeZone("UTC") }
        val day = rememberDatePickerState(initialSelectedDateMillis = Calendar.getInstance(utc).apply {
            clear()
            set(initial.get(Calendar.YEAR), initial.get(Calendar.MONTH), initial.get(Calendar.DAY_OF_MONTH))
        }.timeInMillis)
        val time = rememberTimePickerState(initial.get(Calendar.HOUR_OF_DAY), initial.get(Calendar.MINUTE), true)
        var clock by remember { mutableStateOf(false) }
        var invalid by remember { mutableStateOf(false) }
        LumoAlert(onDismissRequest = { callback = null },
            title = { Text(if (clock) "Время" else "Дата") },
            text = {
                Column(Modifier.verticalScroll(rememberScrollState())) {
                    if (clock) TimeInput(state = time)
                    else DatePicker(day, title = null, headline = null, showModeToggle = false,
                        colors = DatePickerDefaults.colors(containerColor = Color.Transparent))
                    if (invalid) Text("Выберите время в будущем", color = P.danger)
                }
            },
            dismissButton = { TextButton({ if (clock) { clock = false; invalid = false } else callback = null }) {
                Text(if (clock) "Назад" else "Отмена")
            } },
            confirmButton = { TextButton(enabled = day.selectedDateMillis != null, onClick = {
                val date = Calendar.getInstance(utc).apply { timeInMillis = day.selectedDateMillis ?: return@TextButton }
                val result = Calendar.getInstance().apply {
                    clear()
                    set(date.get(Calendar.YEAR), date.get(Calendar.MONTH), date.get(Calendar.DAY_OF_MONTH), time.hour, time.minute)
                }
                if (!clock) clock = true
                else if (result.timeInMillis < System.currentTimeMillis() + 15_000) invalid = true
                else { callback = null; complete(result.time) }
            }) { Text(if (clock) "Готово" else "Далее") } })
    }
    return { callback = it }
}
