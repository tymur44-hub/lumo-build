package ru.volshebnymir.lumo.ui

import androidx.compose.material.icons.filled.Groups

import ru.volshebnymir.lumo.core.askPremium
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.CallMade
import androidx.compose.material.icons.automirrored.filled.CallReceived
import androidx.compose.material.icons.automirrored.filled.Logout
import androidx.compose.material.icons.filled.*
import androidx.compose.material.icons.outlined.Info
import androidx.compose.material.icons.automirrored.filled.ArrowBack

import androidx.compose.material3.Icon
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.TextButton
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.OutlinedTextField
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import ru.volshebnymir.lumo.core.AppModel
import ru.volshebnymir.lumo.core.Api
import ru.volshebnymir.lumo.core.jsonOf
import androidx.compose.foundation.horizontalScroll
import ru.volshebnymir.lumo.core.premium
import ru.volshebnymir.lumo.core.PREMIUM_SOON
import ru.volshebnymir.lumo.core.isPremium
import ru.volshebnymir.lumo.core.Fmt
import ru.volshebnymir.lumo.core.Message
import ru.volshebnymir.lumo.core.ChatItem
import ru.volshebnymir.lumo.core.Screen
import ru.volshebnymir.lumo.core.PhoneStore
import ru.volshebnymir.lumo.core.Lumens

private fun share(ctx: android.content.Context, text: String) {
    runCatching { ctx.startActivity(Intent.createChooser(Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text), "Поделиться").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
}

@Composable
fun SectionTitle(t: String) {
    val p = P
    Text(t.uppercase(), color = p.muted, fontSize = 12.5.sp, fontWeight = FontWeight.Bold, modifier = Modifier.padding(start = 30.dp, top = 6.dp))
}

@Composable
fun SettingsScreen(bottomPadding: androidx.compose.ui.unit.Dp = 12.dp) {
    val p=P; val ctx=LocalContext.current; val scope=rememberCoroutineScope();val me=AppModel.me
    var query by remember{mutableStateOf("")};var accounts by remember{mutableStateOf(false)};var invite by remember{mutableStateOf(false)};var logout by remember{mutableStateOf(false)}
    LaunchedEffect(Unit){AppModel.loadExtras();Lumens.load()}
    if(invite)InviteDialog{invite=false}
    if(logout)LumoAlert(onDismissRequest={logout=false},title={Text("Выйти из аккаунта?")},confirmButton={TextButton({logout=false;AppModel.logout()}){Text("Выйти",color=p.danger)}},dismissButton={TextButton({logout=false}){Text("Отмена")}})
    if(accounts)androidx.compose.ui.window.Dialog(onDismissRequest={accounts=false},properties=androidx.compose.ui.window.DialogProperties(usePlatformDefaultWidth=false)){
        Column(Modifier.fillMaxWidth().padding(20.dp).clip(RoundedCornerShape(26.dp)).background(p.panel).heightIn(max=540.dp).verticalScroll(rememberScrollState()).padding(16.dp)){
            Row(verticalAlignment=Alignment.CenterVertically){Text("Аккаунты",fontSize=22.sp,fontWeight=FontWeight.Bold,color=p.text,modifier=Modifier.weight(1f));RoundIcon(Icons.Filled.Close){accounts=false}}
            ru.volshebnymir.lumo.core.Accounts.list.forEach{a->Row(Modifier.fillMaxWidth().bouncy{accounts=false;AppModel.switchAccount(a.id)}.padding(9.dp),verticalAlignment=Alignment.CenterVertically){Avatar(a.name,a.avatar,0,44.dp);Text(a.name,Modifier.weight(1f).padding(start=12.dp),color=p.text);if(a.id==AppModel.myId)Icon(Icons.Filled.Check,null,tint=p.a1)}}
            SettingsRow(Icons.Filled.Add,p.a1,"Добавить аккаунт"){accounts=false;if(!AppModel.addAccount())AppModel.say("Достигнут лимит аккаунтов")}
            SettingsRow(Icons.AutoMirrored.Filled.Logout,p.danger,"Выйти",titleColor=p.danger){accounts=false;logout=true}
        }
    }
    val scroll=rememberScrollState()
    val main=listOf(Triple(Icons.Filled.Palette,"Оформление",Screen.Appearance),Triple(Icons.Filled.Notifications,"Уведомления и звуки",Screen.Notifications),Triple(Icons.Filled.Lock,"Конфиденциальность",Screen.Privacy),Triple(Icons.Filled.Storage,"Данные и память",Screen.DataStorage),Triple(Icons.Filled.Devices,"Устройства",Screen.Devices),Triple(Icons.Filled.Language,"Язык",Screen.Language))
    val colors=listOf(0xFF9276E5,0xFFE48B95,0xFF649DE6,0xFF61BEA2,0xFFE9AD68,0xFFA08BDE)
    Box(Modifier.fillMaxSize().background(p.bg)){
        Column(Modifier.fillMaxSize().verticalScroll(scroll).statusBarsPadding(),verticalArrangement=Arrangement.spacedBy(12.dp)){
            Spacer(Modifier.height(56.dp))
            Column(Modifier.padding(horizontal=14.dp).fillMaxWidth().clip(RoundedCornerShape(24.dp)).background(Brush.linearGradient(listOf(p.a1.copy(alpha=.18f),p.a2.copy(alpha=.09f),p.panel))).padding(16.dp),verticalArrangement=Arrangement.spacedBy(14.dp)){
                Row(verticalAlignment=Alignment.CenterVertically){Box(Modifier.bouncy{AppModel.push(Screen.MyProfile)}){Avatar(me?.name.orEmpty(),me?.avatarUrl,me?.color?:0,74.dp)};Column(Modifier.weight(1f).padding(start=15.dp)){Text(me?.name.orEmpty(),color=p.text,fontSize=24.sp,fontWeight=FontWeight.Bold,maxLines=1);Text("@"+me?.username.orEmpty(),color=p.muted,fontSize=14.sp)}}
                Row(horizontalArrangement=Arrangement.spacedBy(8.dp)){
                    listOf(Triple(Icons.Filled.Person,"Мой профиль",{AppModel.push(Screen.MyProfile)}),Triple(Icons.Filled.QrCode,"QR-код",{Ui.qrMine=true}),Triple(Icons.Filled.Groups,"Аккаунты",{accounts=true})).forEach{(icon,title,action)->Column(Modifier.weight(1f).height(52.dp).glassChip(RoundedCornerShape(17.dp)).bouncy{action()},horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.Center){Icon(icon,null,tint=p.text,modifier=Modifier.size(19.dp));Text(title,color=p.text,fontSize=11.sp,maxLines=1)}}
                }
            }
            Row(Modifier.fillMaxWidth().padding(horizontal=14.dp),horizontalArrangement=Arrangement.spacedBy(10.dp)){
                Column(Modifier.weight(1f).height(100.dp).clip(RoundedCornerShape(23.dp)).background(p.accent).bouncy{AppModel.push(Screen.Wallet)}.padding(13.dp)){Text("КОШЕЛЁК",color=Color.White.copy(alpha=.8f),fontSize=11.sp);Text("${Lumens.balance}",color=Color.White,fontSize=25.sp,fontWeight=FontWeight.Bold);Text("люмены",color=Color.White,fontSize=12.sp)}
                Column(Modifier.weight(1f).height(100.dp).glassChip(RoundedCornerShape(23.dp)).bouncy{AppModel.push(Screen.Premium)}.padding(13.dp)){Text("ПОДПИСКА",color=p.muted,fontSize=11.sp);Text("Premium",color=p.text,fontSize=23.sp,fontWeight=FontWeight.Bold);Text(if(AppModel.isPremium)"Активна" else "Подробнее",color=p.muted,fontSize=12.sp)}
            }
            SearchBox(query,{query=it},Modifier.fillMaxWidth().padding(horizontal=14.dp))
            if(query.isBlank()){
                AppModel.staffRole?.let{Card{SettingsRow(Icons.Filled.Shield,Color(0xFFFF8A3D),"Админ-панель"){runCatching{ctx.startActivity(Intent(Intent.ACTION_VIEW,Uri.parse(ru.volshebnymir.lumo.core.Config.SITE)))}}}}
                SectionTitle("Основное")
            }
            Card{main.forEachIndexed{i,(ic,title,dest)->if(title.contains(query,true)){SettingsRow(ic,Color(colors[i]),title){AppModel.push(dest)};Divider()}}}
            if(query.isBlank())SectionTitle("Возможности Lumo")
            Card{
                if("Избранное".contains(query,true))SettingsRow(Icons.Filled.Bookmark,Color(0xFF729BE5),"Избранное"){scope.launch{AppModel.myId?.let{AppModel.openDM(it)}}}
                if("Мои подарки".contains(query,true)&&ru.volshebnymir.lumo.core.RemoteConfig.on("gifts")){Divider();SettingsRow(Icons.Filled.CardGiftcard,Color(0xFFB185EA),"Мои подарки"){AppModel.push(Screen.Gifts)}}
                if("Огоньки".contains(query,true)){Divider();SettingsRow(Icons.Filled.LocalFireDepartment,Color(0xFFEE9D64),"Огоньки"){AppModel.push(Screen.Streaks)}}
                if("Капсулы времени".contains(query,true)){Divider();SettingsRow(Icons.Filled.HourglassTop,Color(0xFF86B8C2),"Капсулы времени"){AppModel.push(Screen.Capsules)}}
            }
            if(query.isBlank()){
                Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.Center){TextButton({invite=true}){Text("Пригласить друзей")};TextButton({AppModel.push(Screen.About)}){Text("О Lumo")}}
                TextButton({AppModel.push(Screen.Reminders)},modifier=Modifier.fillMaxWidth()){Text("Ждут ответа")}
                Text("Проверить обновления",color=p.a1,modifier=Modifier.fillMaxWidth().bouncy{scope.launch{val updater=ru.volshebnymir.lumo.core.AndroidUpdater;updater.check(force=true);if(updater.available)updater.install(ctx)else AppModel.say("Установлена последняя версия Lumo")}}.padding(10.dp),textAlign=TextAlign.Center)
                Text("Lumo · Android",color=p.muted,fontSize=12.sp,modifier=Modifier.fillMaxWidth(),textAlign=TextAlign.Center)
            }
            Spacer(Modifier.height(bottomPadding))
        }
        val blend=(scroll.value/140f).coerceIn(0f,1f)
        Row(Modifier.fillMaxWidth().background(p.bg.copy(alpha=blend)).statusBarsPadding().padding(horizontal=10.dp,vertical=6.dp),verticalAlignment=Alignment.CenterVertically){
            RoundIcon(Icons.Filled.QrCode){Ui.qrMine=true};Text(me?.name.orEmpty(),color=p.text.copy(alpha=blend),modifier=Modifier.weight(1f),fontWeight=FontWeight.Bold,textAlign=TextAlign.Center,maxLines=1);RoundIcon(Icons.Filled.Edit){AppModel.push(Screen.EditProfile)}
        }
    }
}

@Composable
private fun Chip(icon: ImageVector, t: String, onClick: () -> Unit) {
    val p = P
    Row(Modifier.clip(RoundedCornerShape(20.dp)).background(p.panel2).bouncy(onClick).padding(horizontal = 12.dp, vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
        Icon(icon, null, tint = p.text, modifier = Modifier.size(17.dp))
        Spacer(Modifier.width(6.dp))
        Text(t, color = p.text, fontWeight = FontWeight.Bold, fontSize = 14.sp, maxLines = 1, softWrap = false)
    }
}

// ---------------- звонки ----------------

@Composable
fun CallsHistoryScreen(tab: Boolean = false, bottomPadding: androidx.compose.ui.unit.Dp = 8.dp) {
    val p = P
    val call = rememberCallStarter()
    var loading by remember { mutableStateOf(true) }
    var onlyMissed by remember { mutableStateOf(false) }
    var editing by remember { mutableStateOf(false) }
    var showNew by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) { AppModel.loadCalls(); loading = false }
    fun kind(m: Message): String {
        val out = m.senderId == AppModel.myId; val st = m.metaStatus ?: ""; val ok = st == "ended"
        return when { out -> if (ok) "Исходящий" else "Отменённый"; ok -> "Входящий"; st == "rejected" -> "Отклонённый"; else -> "Пропущенный" }
    }
    fun isMissed(m: Message): Boolean { val st = m.metaStatus ?: ""; return m.senderId != AppModel.myId && st != "ended" && st != "rejected" }
    val rows = AppModel.calls.mapNotNull { m -> AppModel.chat(m.chatId)?.takeIf { it.isPrivate && !it.peerBot && !AppModel.isBotUser(it.peerId) && it.peerId != AppModel.myId }?.let { m to it } }
        .filter { !onlyMissed || isMissed(it.first) }
    // подряд идущие звонки одному человеку за день сливаем в одну строку
    val groups = ArrayList<MutableList<Pair<Message, ChatItem>>>()
    val cal = java.util.Calendar.getInstance()
    fun day(d: java.util.Date?): Int { cal.time = d ?: java.util.Date(0); return cal.get(java.util.Calendar.YEAR) * 400 + cal.get(java.util.Calendar.DAY_OF_YEAR) }
    for (r in rows) {
        val last = groups.lastOrNull()
        if (last != null && last[0].second.id == r.second.id && day(last[0].first.createdAt) == day(r.first.createdAt)) last.add(r) else groups.add(mutableListOf(r))
    }
    Column(Modifier.fillMaxSize().background(p.bg).then(if (tab && Vice.on) Modifier.viceSky(250.dp) else Modifier)) {
        if (tab) {
            Row(Modifier.fillMaxWidth().statusBarsPadding().padding(horizontal = 14.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                Box(Modifier.clip(RoundedCornerShape(22.dp)).background(p.panel).bouncy { editing = !editing }.padding(horizontal = 18.dp, vertical = 11.dp)) {
                    Text(if (editing) "Готово" else "Изм.", color = p.text, fontWeight = FontWeight.SemiBold, fontSize = 16.sp)
                }
                Spacer(Modifier.weight(1f))
                Row(Modifier.clip(RoundedCornerShape(22.dp)).background(p.panel).padding(4.dp)) {
                    for ((t, on) in listOf("Все" to !onlyMissed, "Пропущ." to onlyMissed)) {
                        Box(Modifier.clip(RoundedCornerShape(18.dp)).background(if (on) p.panel2 else Color.Transparent).bouncy { onlyMissed = t != "Все" }.padding(horizontal = 16.dp, vertical = 8.dp)) {
                            Text(t, color = p.text, fontWeight = FontWeight.SemiBold, fontSize = 15.sp)
                        }
                    }
                }
                Spacer(Modifier.weight(1f))
                RoundIcon(Icons.Filled.AddIcCall, 44.dp, tint = p.text, bg = p.panel) { showNew = true }
            }
            if (Vice.on) Text("ЗВОНКИ", style = viceTitleStyle, fontSize = 32.sp, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth().padding(bottom = 6.dp))
        } else TopBar("Звонки")
        LazyColumn(Modifier.fillMaxSize(), contentPadding = PaddingValues(bottom = if (tab) bottomPadding else 0.dp)) {
            item {
                Text("Звонки Люмо в приложении «Телефон»",color=p.a1,modifier=Modifier.fillMaxWidth().bouncy {
                    ru.volshebnymir.lumo.core.LumoPhoneService.configure(AppModel.ctx)
                }.padding(16.dp))
            }
            if (tab) item {
                Row(Modifier.fillMaxWidth().bouncy { showNew = true }.padding(horizontal = 18.dp, vertical = 12.dp), verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Filled.AddIcCall, null, tint = p.a1, modifier = Modifier.size(26.dp))
                    Spacer(Modifier.width(16.dp))
                    Text("Новый звонок", color = p.a1, fontSize = 19.sp)
                }
            }
            if (!loading && groups.isEmpty()) item {
                Text(if (onlyMissed) "Пропущенных звонков нет" else "Звонков пока нет.\nПозвонить можно из чата или из контактов", color = p.muted, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth().padding(40.dp))
            }
            items(groups, key = { it[0].first.id }) { g ->
                val (m, c) = g[0]
                val out = m.senderId == AppModel.myId
                val missed = isMissed(m)
                var label = g.map { kind(it.first) }.distinct().joinToString(", ")
                if (g.size > 1) label += " (${g.size})"
                else {
                    if (m.isVideoCall) label += " видео"
                    if (m.metaStatus == "ended" && m.duration > 0) label += " · " + Fmt.duration(m.duration)
                }
                Row(Modifier.fillMaxWidth().bouncy { if(!editing) AppModel.push(Screen.Info(c.id)) }.padding(horizontal = 14.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                    if (editing) {
                        val sc = rememberCoroutineScope()
                        RoundIcon(Icons.Filled.RemoveCircle, 34.dp, tint = p.danger, bg = Color.Transparent) { sc.launch { runCatching { AppModel.delete(g.map { it.first }, false) }; AppModel.loadCalls() } }
                    } else Box(Modifier.width(20.dp)) {
                        if (out) Icon(Icons.AutoMirrored.Filled.CallMade, null, tint = p.muted, modifier = Modifier.size(14.dp))
                    }
                    Avatar(c.displayName, c.displayAvatar, c.displayColor, 54.dp, online = AppModel.isOnline(c.peerId))
                    Spacer(Modifier.width(12.dp))
                    Column(Modifier.weight(1f)) {
                        Text(c.displayName, color = if (missed) p.danger else p.text, fontWeight = FontWeight.SemiBold, fontSize = 18.sp, maxLines = 1)
                        Text(label, color = p.muted, fontSize = 14.sp, maxLines = 1)
                    }
                    Text(Fmt.listTime(m.createdAt), color = p.muted, fontSize = 14.sp)
                    Spacer(Modifier.width(6.dp))
                    RoundIcon(if(m.isVideoCall)Icons.Filled.Videocam else Icons.Filled.Call, 38.dp, tint = p.a1, bg = Color.Transparent) { if(!editing)call(c, m.isVideoCall) }
                }
            }
        }
    }
    if (showNew) NewCallSheet({ showNew = false }) { c, v -> showNew = false; call(c, v) }
}

@Composable
private fun NewCallSheet(onClose: () -> Unit, onPick: (ChatItem, Boolean) -> Unit) {
    val p = P
    var q by remember { mutableStateOf("") }
    val list = AppModel.chats.filter { it.isPrivate && it.peerId != null && it.peerId != AppModel.myId && !it.peerBot && !AppModel.isBotUser(it.peerId) && (q.isBlank() || it.displayName.contains(q, ignoreCase = true)) }
    androidx.compose.ui.window.Dialog(onDismissRequest = onClose, properties = androidx.compose.ui.window.DialogProperties(usePlatformDefaultWidth = false)) {
        Column(Modifier.fillMaxSize().background(p.bg).statusBarsPadding()) {
            Row(Modifier.fillMaxWidth().padding(horizontal = 4.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                RoundIcon(Icons.AutoMirrored.Filled.ArrowBack) { onClose() }
                Text("Новый звонок", color = p.text, fontWeight = FontWeight.Bold, fontSize = 18.sp, modifier = Modifier.padding(start = 4.dp))
            }
            androidx.compose.material3.OutlinedTextField(q, { q = it }, placeholder = { Text("Поиск") }, singleLine = true, modifier = Modifier.fillMaxWidth().padding(horizontal = 14.dp))
            LazyColumn(Modifier.fillMaxSize()) {
                items(list, key = { it.id }) { c ->
                    Row(Modifier.fillMaxWidth().padding(horizontal = 14.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                        Avatar(c.displayName, c.displayAvatar, c.displayColor, 46.dp, online = AppModel.isOnline(c.peerId))
                        Spacer(Modifier.width(12.dp))
                        Text(c.displayName, color = p.text, fontWeight = FontWeight.SemiBold, fontSize = 17.sp, modifier = Modifier.weight(1f), maxLines = 1)
                        RoundIcon(Icons.Filled.Call, 40.dp, tint = p.a1, bg = p.panel2) { onPick(c, false) }
                        Spacer(Modifier.width(8.dp))
                        RoundIcon(Icons.Filled.Videocam, 40.dp, tint = p.a1, bg = p.panel2) { onPick(c, true) }
                    }
                }
            }
        }
    }
}

// ---------------- уведомления ----------------

@Composable
fun NotificationsScreen() {
    val p = P
    val ctx = LocalContext.current
    val scope = rememberCoroutineScope()
    var keep by remember { mutableStateOf(AppModel.keepAlive) }
    LaunchedEffect(Unit) { AppModel.loadExtras() }
    Column(Modifier.fillMaxSize().background(p.bg).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        TopBar("Уведомления и звуки")
        Card { SettingsRow(Icons.Filled.Bedtime,Color(0xFF9276E5),"Не беспокоить"){AppModel.push(Screen.Dnd)} }
        Card {
            Row(Modifier.fillMaxWidth().padding(vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
                Box(Modifier.size(34.dp).clip(RoundedCornerShape(10.dp)).background(Color(0xFFFF5B5B)), contentAlignment = Alignment.Center) {
                    Icon(Icons.Filled.NotificationsActive, null, tint = Color.White, modifier = Modifier.size(19.dp))
                }
                Spacer(Modifier.width(14.dp))
                Column(Modifier.weight(1f)) {
                    Text("Уведомления, когда Lumo свёрнут", color = p.text, fontWeight = FontWeight.SemiBold, fontSize = 16.sp)
                    Text("Сообщения и звонки приходят сразу. Расходует больше батареи", color = p.muted, fontSize = 12.5.sp)
                }
                Switch(keep, { keep = it; AppModel.keepAlive = it }, colors = SwitchDefaults.colors(checkedTrackColor = p.a1))
            }
            Divider()
            SettingsRow(Icons.Filled.Settings, Color(0xFF8E8EA8), "Настройки уведомлений Android", "Звук, баннеры, значок на иконке") {
                runCatching { ctx.startActivity(Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, ctx.packageName).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
            }
            Divider()
            SettingsRow(Icons.Filled.PhoneInTalk, Color(0xFF7C5CFF), "Звонки на заблокированном экране",
                if (ru.volshebnymir.lumo.core.Notifier.canFullScreen(ctx)) "Разрешено — экран включится, когда звонят" else "Не разрешено — нажмите, чтобы включить") { openFullScreenSettings(ctx) }
            Divider()
            SettingsRow(Icons.Filled.Layers, Color(0xFFFF8A3D), "Поверх других приложений",
                if (Settings.canDrawOverlays(ctx)) "Разрешено — звонок откроется сразу" else "Нужно, чтобы звонок открывался, когда Lumo свёрнут") { openOverlaySettings(ctx) }
            Divider()
            SettingsRow(Icons.Filled.BatteryChargingFull, Color(0xFF2BD67B), "Работа в фоне", "Отключите экономию батареи для Lumo, чтобы звонки не пропадали") {
                runCatching { ctx.startActivity(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.parse("package:" + ctx.packageName)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
                    .onFailure { runCatching { ctx.startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) } }
            }
            Divider()
            SettingsRow(Icons.Filled.RestartAlt, Color(0xFF3D8BFF), "Автозапуск", "Xiaomi, Huawei, Honor, Oppo, Vivo, Realme: разрешите автозапуск, иначе система закрывает Lumo") {
                openAutostartSettings(ctx)
            }
        }
        Text("Если уведомления пропадают после того, как вы смахнули Lumo из недавних приложений, включите «Автозапуск» и отключите экономию батареи. На Xiaomi также можно закрепить Lumo в недавних — потяните карточку вниз и нажмите на замок.",
            color = p.muted, fontSize = 12.5.sp, modifier = Modifier.padding(horizontal = 30.dp))
        SectionTitle("Telegram")
        Card {
            if (AppModel.tgLinked) {
                SettingsRow(Icons.Filled.Send, Color(0xFF2AABEE), "Уведомления в Telegram", "Подключено" + (AppModel.botName?.let { " · @$it" } ?: "")) {}
                Divider()
                SettingsRow(Icons.Filled.NotificationsOff, p.danger, "Отключить", titleColor = p.danger) { scope.launch { AppModel.telegramOff() } }
            } else {
                SettingsRow(Icons.Filled.Send, Color(0xFF2AABEE), "Подключить Telegram", "Бот пришлёт сообщения и звонки, даже когда Lumo закрыт") {
                    scope.launch {
                        val u = AppModel.telegramLink()
                        if (u == null) AppModel.say("Бот уведомлений ещё не подключён")
                        else runCatching { ctx.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(u)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
                    }
                }
            }
        }
    }
}

// ---------------- конфиденциальность ----------------

/** Пункты конфиденциальности: ключ, название, вопрос, пояснение */
data class PrivItem(val key: String, val title: String, val question: String, val hint: String, val noneAllowed: Boolean = true)

val PRIVACY_ITEMS = listOf(
    PrivItem("seen", "Время захода", "Кто видит время моего последнего входа?", "Если вы скрываете время захода, вы тоже не увидите его у других. Вместо времени будет «был(а) недавно»."),
    PrivItem("photo", "Фотографии профиля", "Кто видит фотографию моего профиля?", "Те, кому фото недоступно, увидят цветной кружок с инициалами."),
    PrivItem("bio", "Раздел «О себе»", "Кто видит раздел «О себе»?", "Текст из раздела «О себе» в вашем профиле."),
    PrivItem("birthday", "День рождения", "Кто видит мой день рождения?", "Дата рождения в вашем профиле."),
    PrivItem("calls", "Звонки", "Кто может мне звонить?", "Остальные не смогут вам позвонить."),
    PrivItem("voice", "Голосовые сообщения", "Кто может присылать мне голосовые и видеосообщения?", "Остальные смогут писать только текстом."),
    PrivItem("messages", "Сообщения", "Кто может писать мне первым?", "Тем, с кем вы уже переписываетесь, ограничение не помешает ответить.", noneAllowed = false),
    PrivItem("phone", "Номер телефона", "Кто видит мой номер телефона?", "Если выбрать «Никто», друзья не найдут вас по номеру в записной книжке."),
    PrivItem("invites", "Приглашения", "Кто может приглашать меня в группы и каналы?", "Вы можете выбрать, кому разрешаете приглашать Вас в группы и каналы."),
)

fun privLabel(v: String) = when (v) { "contacts" -> "Контакты"; "none" -> "Никто"; else -> "Все" }

@Composable
fun PrivacyScreen() {
    val scope = rememberCoroutineScope()
    val p = P
    val me = AppModel.me
    var lockDlg by remember { mutableStateOf(false) }
    var policyDlg by remember { mutableStateOf(false) }
    if (lockDlg) LockSettingsDialog { lockDlg = false }
    if (policyDlg) PolicyDialog { policyDlg = false }
    LaunchedEffect(Unit) { AppModel.loadBlocks(); AppModel.loadMe(); PhoneStore.load() }
    Column(Modifier.fillMaxSize().background(p.bg).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        TopBar("Конфиденциальность")
        SectionTitle("Конфиденциальность")
        Card {
            PRIVACY_ITEMS.forEach { it ->
                val icon = when (it.key) {
                    "phone", "calls" -> Icons.Filled.Call
                    "seen" -> Icons.Filled.Schedule
                    "photo" -> Icons.Filled.Photo
                    "voice" -> Icons.Filled.Mic
                    "birthday" -> Icons.Filled.Cake
                    "invites" -> Icons.Filled.People
                    "messages" -> Icons.Filled.ChatBubble
                    else -> Icons.Filled.Person
                }
                val value = if (it.key == "messages") (if (me?.privacy?.optString("msg_prem") == "premium") "Контакты и Premium" else "Все")
                    else privLabel(if (it.key == "phone") (me?.privacy?.optString("phone")?.takeIf { v -> v.isNotBlank() } ?: "contacts") else (me?.priv(it.key) ?: "all"))
                PrivacyFlowRow(icon, p.a1, it.title, value) { AppModel.push(if (it.key == "messages") Screen.MsgPrivacy else Screen.PrivacyKey(it.key)) }
                PrivacyFlowDivider()
            }
            PrivacyFlowRow(Icons.Filled.Block, p.danger, "Заблокированные", if (AppModel.blockedByMe.isEmpty()) "Никого" else "${AppModel.blockedByMe.size}") { AppModel.push(Screen.Blocked) }
        }
        SectionTitle("Безопасность")
        Card {
            PrivacyFlowRow(Icons.Filled.Lock, p.a1, "Блокировка приложения", if (Extra.hasLock) "Включена" else "Код при входе") { lockDlg = true }
            PrivacyFlowDivider()
            PrivacyFlowRow(Icons.Filled.Shield, Color(0xFFFF8A3D), "Двухэтапная защита", if (PhoneStore.tfa) "Включена" else "Выключена") { AppModel.push(Screen.TwoFa) }
            PrivacyFlowDivider()
            PrivacyFlowRow(Icons.Filled.Lock, p.a1, "Сквозное шифрование",
                if (ru.volshebnymir.lumo.core.E2E.status == ru.volshebnymir.lumo.core.E2E.Status.Ready)
                    (if (ru.volshebnymir.lumo.core.E2E.backedUp) "Копия сохранена" else "Автоматически") else "Восстановить ключ") {
                if (ru.volshebnymir.lumo.core.E2E.status == ru.volshebnymir.lumo.core.E2E.Status.Ready)
                    scope.launch { AppModel.say(if (ru.volshebnymir.lumo.core.E2E.autoBackup()) "Ключи сохранены автоматически" else "Не удалось сохранить ключи, попробуйте позже") }
                else if (ru.volshebnymir.lumo.core.E2E.status == ru.volshebnymir.lumo.core.E2E.Status.NeedRestore) ru.volshebnymir.lumo.core.E2E.promptBackup = true
            }
            PrivacyFlowDivider()
            PrivacyFlowRow(Icons.Filled.Devices, p.a1, "Активные сеансы", "") { AppModel.push(Screen.Devices) }
        }
        Text("Настройки видимости применяются к вашему аккаунту.", color = p.muted, fontSize = 13.sp, modifier = Modifier.padding(horizontal = 24.dp))
        Card { PrivacyFlowRow(Icons.Filled.Description, Color(0xFF13B0A5), "Политика конфиденциальности", "") { policyDlg = true } }
        Spacer(Modifier.height(32.dp))
    }
}
@Composable
private fun PrivacyFlowDivider() {
    Box(Modifier.padding(start = 48.dp).fillMaxWidth().height(0.7.dp).background(P.line))
}
@Composable
private fun PrivacyFlowRow(icon: ImageVector, tint: Color, title: String, value: String, onClick: () -> Unit) {
    val p = P
    Row(Modifier.fillMaxWidth().bouncy(onClick).padding(vertical = 12.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        Box(Modifier.size(34.dp).clip(RoundedCornerShape(10.dp)).background(tint.copy(alpha=0.13f)), contentAlignment = Alignment.Center) {
            Icon(icon, null, tint = tint, modifier = Modifier.size(19.dp))
        }
        Text(title, color = p.text, fontSize = 15.sp, fontWeight = FontWeight.SemiBold, modifier = Modifier.weight(1f))
        if (value.isNotEmpty()) Text(value, color = p.muted, fontSize = 12.sp, maxLines = 2, modifier = Modifier.weight(0.74f), textAlign = TextAlign.End)
        Icon(Icons.Filled.ChevronRight, null, tint = p.muted, modifier = Modifier.size(17.dp))
    }
}

@Composable
fun PrivacyKeyScreen(key: String) {
    val p = P
    val scope = rememberCoroutineScope()
    val item = PRIVACY_ITEMS.firstOrNull { it.key == key } ?: return
    val cur = AppModel.me?.priv(key) ?: "all"
    Column(Modifier.fillMaxSize().background(p.bg).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        TopBar(item.title)
        SectionTitle(item.question)
        Column(Modifier.padding(horizontal = 14.dp).fillMaxWidth().clip(RoundedCornerShape(26.dp)).background(p.panel).padding(horizontal = 6.dp)) {
            val opts = listOfNotNull("all", "contacts", "none".takeIf { item.noneAllowed })
            opts.forEachIndexed { i, v ->
                Radio(if (v == "contacts") "Мои контакты" else privLabel(v), null, cur == v) { scope.launch { AppModel.setPrivacyKey(key, v) } }
                if (i < opts.size - 1) Divider()
            }
        }
        Text(item.hint, color = p.muted, fontSize = 13.sp, modifier = Modifier.padding(horizontal = 30.dp))
    }
}

@Composable
private fun Radio(title: String, subtitle: String?, on: Boolean, onClick: () -> Unit) {
    val p = P
    Row(Modifier.fillMaxWidth().clickable(onClick = onClick).padding(vertical = 12.dp, horizontal = 4.dp), verticalAlignment = Alignment.CenterVertically) {
        Column(Modifier.weight(1f)) {
            Text(title, color = p.text, fontWeight = FontWeight.SemiBold, fontSize = 16.sp)
            if (subtitle != null) Text(subtitle, color = p.muted, fontSize = 12.5.sp)
        }
        Icon(if (on) Icons.Filled.CheckCircle else Icons.Filled.RadioButtonUnchecked, null, tint = if (on) p.a1 else p.muted)
    }
}

@Composable
fun BlockedScreen() {
    val p = P
    val scope = rememberCoroutineScope()
    LaunchedEffect(Unit) { AppModel.loadBlocks(); AppModel.loadProfiles(AppModel.blockedByMe.toList()) }
    Column(Modifier.fillMaxSize().background(p.bg)) {
        TopBar("Заблокированные")
        LazyColumn(Modifier.fillMaxSize()) {
            if (AppModel.blockedByMe.isEmpty()) item { Text("Вы никого не заблокировали", color = p.muted, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth().padding(40.dp)) }
            items(AppModel.blockedByMe.toList(), key = { it }) { id ->
                val pr = AppModel.profiles[id]
                Row(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                    Avatar(AppModel.displayName(id), pr?.avatarUrl, pr?.color ?: 0, 46.dp)
                    Spacer(Modifier.width(12.dp))
                    Text(AppModel.displayName(id), color = p.text, fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f))
                    Text("Разблокировать", color = p.a1, fontWeight = FontWeight.Bold, modifier = Modifier.bouncy { scope.launch { AppModel.setBlocked(id, false) } }.padding(8.dp))
                }
            }
        }
    }
}

// ---------------- жалоба ----------------

@Composable
fun ReportDialog(user: String?, chat: String?, message: Int?, onClose: () -> Unit) {
    val p = P
    val scope = rememberCoroutineScope()
    var reason by remember { mutableStateOf(ru.volshebnymir.lumo.core.ReportReason.spam) }
    var comment by remember { mutableStateOf("") }
    LumoAlert(onDismissRequest = onClose, title = { Text("Пожаловаться") },
        text = {
            Column(Modifier.verticalScroll(rememberScrollState())) {
                Text("Жалобу увидит только администрация Lumo.", color = p.muted, fontSize = 13.sp)
                ru.volshebnymir.lumo.core.ReportReason.entries.forEach { r -> Radio(r.title, null, reason == r) { reason = r } }
                LumoField(comment, { comment = it.take(500) }, "Комментарий (необязательно)", singleLine = false)
            }
        },
        confirmButton = { TextButton({ scope.launch { if (AppModel.report(user, chat, message, reason, comment.trim())) onClose() } }) { Text("Отправить", color = p.danger) } },
        dismissButton = { TextButton(onClose) { Text("Отмена") } })
}


fun openOverlaySettings(ctx: android.content.Context) {
    runCatching { ctx.startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:" + ctx.packageName)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
}

fun openFullScreenSettings(ctx: android.content.Context) {
    val i = if (android.os.Build.VERSION.SDK_INT >= 34) Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, Uri.parse("package:" + ctx.packageName))
    else Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, ctx.packageName)
    runCatching { ctx.startActivity(i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
        .onFailure { runCatching { ctx.startActivity(Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, ctx.packageName).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) } }
}

/** Попросить разрешения, без которых звонок не откроется на заблокированном экране */
@Composable
fun FullScreenPrompt() {
    val ctx = LocalContext.current
    val prefs = remember { ctx.getSharedPreferences("lumo_prefs", android.content.Context.MODE_PRIVATE) }
    var step by remember { mutableStateOf(0) }
    val owner = androidx.compose.ui.platform.LocalLifecycleOwner.current
    // проверяем при каждом возвращении в приложение
    DisposableEffect(owner) {
        val obs = androidx.lifecycle.LifecycleEventObserver { _, e ->
            if (e == androidx.lifecycle.Lifecycle.Event.ON_RESUME) {
                step = when {
                    !ru.volshebnymir.lumo.core.Notifier.canFullScreen(ctx) && !prefs.getBoolean("fsi_asked2", false) -> 1
                    !Settings.canDrawOverlays(ctx) && !prefs.getBoolean("ovl_asked", false) -> 2
                    else -> 0
                }
            }
        }
        owner.lifecycle.addObserver(obs)
        onDispose { owner.lifecycle.removeObserver(obs) }
    }
    if (step == 1) LumoAlert(onDismissRequest = { step = 0; prefs.edit().putBoolean("fsi_asked2", true).apply() },
        title = { Text("Звонки на заблокированном экране") },
        text = { Text("Разрешите Lumo показывать входящий звонок на весь экран — тогда экран включится, и можно будет сразу ответить или отклонить.") },
        confirmButton = { TextButton({ step = 0; prefs.edit().putBoolean("fsi_asked2", true).apply(); openFullScreenSettings(ctx) }) { Text("Разрешить") } },
        dismissButton = { TextButton({ step = 0; prefs.edit().putBoolean("fsi_asked2", true).apply() }) { Text("Позже") } })
    if (step == 2) LumoAlert(onDismissRequest = { step = 0; prefs.edit().putBoolean("ovl_asked", true).apply() },
        title = { Text("Звонок поверх других приложений") },
        text = { Text("Включите для Lumo «Поверх других приложений» — тогда экран звонка откроется сразу, даже если Lumo свёрнут или телефон заблокирован.") },
        confirmButton = { TextButton({ step = 0; prefs.edit().putBoolean("ovl_asked", true).apply(); openOverlaySettings(ctx) }) { Text("Открыть настройки") } },
        dismissButton = { TextButton({ step = 0; prefs.edit().putBoolean("ovl_asked", true).apply() }) { Text("Позже") } })
}


/** «Кто может отправлять мне сообщения»: все или контакты и подписчики Premium */
@Composable
fun MsgPrivacyScreen() {
    val p = P
    val scope = rememberCoroutineScope()
    val cur = if (AppModel.me?.privacy?.optString("msg_prem") == "premium") "premium" else "all"
    LaunchedEffect(Unit) { AppModel.loadMe() }
    Column(Modifier.fillMaxSize().background(p.bg).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        TopBar("Сообщения")
        SectionTitle("Кто может отправлять мне сообщения")
        Column(Modifier.padding(horizontal = 14.dp).fillMaxWidth().clip(RoundedCornerShape(26.dp)).background(p.panel)) {
            listOf("all" to "Все", "premium" to "Контакты и Premium-подписчики").filter { AppModel.isPremium || it.first == "all" }.forEachIndexed { i, (v, t) ->
                val locked = v == "premium" && !AppModel.isPremium
                Row(Modifier.fillMaxWidth().bouncy {
                    if (locked) AppModel.askPremium() else scope.launch { AppModel.setPrivacyKey("msg_prem", v) }
                }.padding(horizontal = 20.dp, vertical = 17.dp), verticalAlignment = Alignment.CenterVertically) {
                    Box(Modifier.width(34.dp)) {
                        if (cur == v) Icon(Icons.Filled.Check, null, tint = p.a1, modifier = Modifier.size(22.dp))
                        else if (locked) Icon(Icons.Filled.Lock, null, tint = p.muted, modifier = Modifier.size(20.dp))
                    }
                    Text(t, color = p.text, fontSize = 17.sp)
                }
                if (i == 0) Box(Modifier.padding(start = 54.dp).fillMaxWidth().height(1.dp).background(p.line))
            }
        }
        Text("Вы можете запретить входящие сообщения от пользователей, которых нет в Вашем списке контактов и которым Вы не писали сами.", color = p.muted, fontSize = 13.sp, modifier = Modifier.padding(horizontal = 30.dp))
        if (AppModel.isPremium) Text("Подробнее о Lumo Premium", color = p.a1, fontSize = 16.sp, modifier = Modifier.padding(horizontal = 30.dp, vertical = 8.dp).bouncy { AppModel.push(Screen.Premium) })
        if (AppModel.isPremium) PaidPriceSection()
    }
}

/** Цена за сообщение от незнакомых: контакты и те, с кем уже есть переписка, пишут бесплатно */
@Composable
private fun PaidPriceSection() {
    val p = P
    val scope = rememberCoroutineScope()
    var price by remember { mutableStateOf(0) }
    LaunchedEffect(Unit) {
        val r = runCatching { Api.rpc("lm_paid_get") }.getOrNull()
        price = (r as? Number)?.toInt() ?: r?.toString()?.toIntOrNull() ?: 0
    }
    SectionTitle("Платные сообщения")
    Row(Modifier.padding(horizontal = 14.dp).fillMaxWidth().horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        listOf(0 to "Бесплатно", 5 to "5", 10 to "10", 25 to "25", 50 to "50", 100 to "100").forEach { (v, t) ->
            Pill(t, price == v) {
                if (v > 0 && !AppModel.isPremium) AppModel.askPremium()
                else scope.launch { runCatching { Api.rpc("lm_paid_set", jsonOf("p_price" to v)) }.onSuccess { price = v; AppModel.say(if (v == 0) "Платные сообщения выключены" else "Цена сообщения: $v") }.onFailure { AppModel.say(it.message ?: "Ошибка") } }
            }
        }
    }
    Text("Незнакомые люди смогут написать вам только за люмены, а вы получите оплату. Контакты и те, с кем вы уже переписываетесь, пишут бесплатно. Отключить для конкретного человека можно в его чате.", color = p.muted, fontSize = 13.sp, modifier = Modifier.padding(horizontal = 30.dp))
}


/** Приглашение друзей: ссылка, сколько пришло, и «Кто вас пригласил?» для новичков */
@Composable
fun InviteDialog(onClose: () -> Unit) {
    val p = P
    val ctx = androidx.compose.ui.platform.LocalContext.current
    val scope = rememberCoroutineScope()
    var invited by remember { mutableStateOf(0) }
    var earned by remember { mutableStateOf(0) }
    var invitedBy by remember { mutableStateOf<String?>(null) }
    var canClaim by remember { mutableStateOf(false) }
    var who by remember { mutableStateOf("") }
    var busy by remember { mutableStateOf(false) }
    val link = "https://lumomess.ru/#ref=" + (AppModel.me?.username ?: "")
    suspend fun load() {
        val j = runCatching { ru.volshebnymir.lumo.core.Api.rpc("lm_my_referrals") as? org.json.JSONObject }.getOrNull() ?: return
        invited = j.optInt("invited"); earned = j.optInt("earned")
        invitedBy = if (j.isNull("invited_by")) null else j.optString("invited_by")
        canClaim = j.optBoolean("can_claim")
    }
    LaunchedEffect(Unit) { load() }
    LumoAlert(onDismissRequest = onClose, containerColor = p.panel,
        title = { Text("Пригласить друзей", color = p.text, fontWeight = FontWeight.Bold) },
        text = {
            Column {
                Text("Друг укажет вас как пригласившего — и вы оба получите по 25 люменов.", color = p.muted, fontSize = 14.sp)
                Spacer(Modifier.height(12.dp))
                Row {
                    Column(Modifier.weight(1f)) { Text("$invited", color = p.text, fontSize = 22.sp, fontWeight = FontWeight.Bold); Text("пришло", color = p.muted, fontSize = 13.sp) }
                    Column(Modifier.weight(1f)) { Text("$earned", color = p.text, fontSize = 22.sp, fontWeight = FontWeight.Bold); Text("люменов", color = p.muted, fontSize = 13.sp) }
                }
                Spacer(Modifier.height(12.dp))
                Text(link, color = p.a1, fontSize = 13.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
                Spacer(Modifier.height(8.dp))
                Button(onClick = { share(ctx, "Я в Lumo — переходи по ссылке и укажи меня как пригласившего, получим по 25 люменов: $link") },
                    colors = ButtonDefaults.buttonColors(containerColor = p.a1), modifier = Modifier.fillMaxWidth()) { Text("Поделиться ссылкой", color = Color.White) }
                if (invitedBy != null) {
                    Spacer(Modifier.height(10.dp)); Text("Вас пригласил @$invitedBy", color = p.a1, fontWeight = FontWeight.SemiBold)
                } else if (canClaim) {
                    Spacer(Modifier.height(14.dp))
                    Text("Кто вас пригласил?", color = p.text, fontWeight = FontWeight.Bold)
                    Spacer(Modifier.height(6.dp))
                    OutlinedTextField(who, { who = it }, placeholder = { Text("@юзернейм") }, singleLine = true, modifier = Modifier.fillMaxWidth())
                    Spacer(Modifier.height(6.dp))
                    Button(onClick = {
                        if (busy || who.isBlank()) return@Button
                        busy = true
                        scope.launch {
                            val j = runCatching { ru.volshebnymir.lumo.core.Api.rpc("lm_claim_referral", org.json.JSONObject().put("p_username", who)) as? org.json.JSONObject }.getOrNull()
                            busy = false
                            if (j?.optBoolean("ok") == true) { AppModel.say("Готово! Вам начислено 25 люменов"); load() }
                            else AppModel.say(j?.optString("error")?.takeIf { it.isNotEmpty() } ?: "Не получилось")
                        }
                    }, colors = ButtonDefaults.buttonColors(containerColor = p.panel2), modifier = Modifier.fillMaxWidth()) {
                        Text(if (busy) "Проверяем…" else "Указать", color = p.text)
                    }
                }
            }
        },
        confirmButton = { TextButton(onClick = onClose) { Text("Закрыть", color = p.a1) } })
}


/** Настройки автозапуска у разных производителей: у каждого свой экран; если ни один не найден — карточка приложения */
fun openAutostartSettings(ctx: android.content.Context) {
    val comps = listOf(
        "com.miui.securitycenter" to "com.miui.permcenter.autostart.AutoStartManagementActivity",
        "com.huawei.systemmanager" to "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
        "com.huawei.systemmanager" to "com.huawei.systemmanager.optimize.process.ProtectActivity",
        "com.hihonor.systemmanager" to "com.hihonor.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
        "com.coloros.safecenter" to "com.coloros.safecenter.permission.startup.StartupAppListActivity",
        "com.coloros.safecenter" to "com.coloros.safecenter.startupapp.StartupAppListActivity",
        "com.oplus.safecenter" to "com.oplus.safecenter.startupapp.StartupAppListActivity",
        "com.oppo.safe" to "com.oppo.safe.permission.startup.StartupAppListActivity",
        "com.vivo.permissionmanager" to "com.vivo.permissionmanager.activity.BgStartUpManagerActivity",
        "com.iqoo.secure" to "com.iqoo.secure.ui.phoneoptimize.AddWhiteListActivity",
        "com.letv.android.letvsafe" to "com.letv.android.letvsafe.AutobootManageActivity",
        "com.asus.mobilemanager" to "com.asus.mobilemanager.entry.FunctionActivity",
        "com.samsung.android.lool" to "com.samsung.android.sm.battery.ui.BatteryActivity",
    )
    for ((pkg, cls) in comps) {
        val i = Intent().setComponent(android.content.ComponentName(pkg, cls)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        if (runCatching { ctx.startActivity(i) }.isSuccess) return
    }
    runCatching { ctx.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:" + ctx.packageName)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
}
