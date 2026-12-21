package ru.volshebnymir.lumo.ui

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import androidx.compose.animation.core.*
import androidx.compose.foundation.*
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.gestures.detectVerticalDragGestures
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.*
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import ru.volshebnymir.lumo.core.*
import java.math.BigInteger
import java.util.UUID
import kotlin.math.*

data class FlowBanner(val id:Int,val chatId:String,val title:String,val body:String,val avatar:String?,val color:Int)

@Composable
fun FlowNotificationHost(modifier:Modifier=Modifier) {
    val p=P
    val b=AppModel.flowBanner
    if(Extra.hasLock && Extra.locked) { LaunchedEffect(Unit) { AppModel.flowBanner=null;ChatPeekHost.clear();AppModel.peekChatId=null };return }
    var retained by remember { mutableStateOf<FlowBanner?>(null) }
    LaunchedEffect(b) { if (b != null) retained = b }
    androidx.compose.animation.AnimatedVisibility(visible = b != null && !ChatPeekHost.showing,
        enter = androidx.compose.animation.fadeIn(tween(190)) + androidx.compose.animation.slideInVertically(tween(320)) { -it } + androidx.compose.animation.scaleIn(spring(dampingRatio = .8f, stiffness = 280f), initialScale = .78f, transformOrigin = TransformOrigin(.5f, 0f)),
        exit = androidx.compose.animation.fadeOut(tween(160)) + androidx.compose.animation.slideOutVertically(tween(240)) { -it }) {
        val current = b ?: retained
        if (current != null) key(current.id) {
        val b = current
        var pull by remember { mutableFloatStateOf(0f) }
        var held by remember { mutableStateOf(false) }
        LaunchedEffect(held) { if(!held) { delay(4500);if(AppModel.flowBanner?.id==b.id) AppModel.flowBanner=null } }
        Row(modifier.fillMaxWidth().padding(10.dp).graphicsLayer {
            translationY=if(pull<0) pull else pull*0.35f
            scaleY=1f+(pull/180f).coerceIn(0f,0.65f)
            transformOrigin=TransformOrigin(0.5f,0f)
        }.glassChip(RoundedCornerShape(22.dp)).clickable {
            AppModel.flowBanner=null; if(LumoGames.open!=null) LumoGames.mini=true;AppModel.open(b.chatId)
        }.pointerInput(b.id) {
            detectVerticalDragGestures(onDragStart={held=true},onDragCancel={held=false;pull=0f},onDragEnd={
                if(pull>24.dp.toPx()) { AppModel.flowBanner=null;AppModel.chat(b.chatId)?.let { ChatPeekHost.show(it, fromBanner = true) };if(LumoGames.open!=null)LumoGames.mini=true }
                else if(pull < -20.dp.toPx()) AppModel.flowBanner=null
                pull=0f;held=false
            }) { change,dy -> change.consume();pull+=dy }
        }.padding(12.dp),verticalAlignment=Alignment.CenterVertically) {
            Avatar(b.title,b.avatar,b.color,42.dp)
            Column(Modifier.weight(1f).padding(start=12.dp)) {
                Text(b.title,color=p.text,fontWeight=FontWeight.Bold,maxLines=1)
                Text(b.body,color=p.muted,fontSize=14.sp,maxLines=2,overflow=TextOverflow.Ellipsis)
                Box(Modifier.align(Alignment.CenterHorizontally).padding(top=5.dp).size(27.dp,3.dp).clip(CircleShape).background(p.muted.copy(alpha=.45f)))
            }
        }
        }
    }
}

@Composable
fun Modifier.flowMessageDrop(mine:Boolean,id:Int,animateArrival:Boolean):Modifier {
    // Capture on first composition, so unrelated recompositions cannot restart the drop.
    val play=remember(id){animateArrival}
    val a=remember(id){ Animatable(if(play) 0f else 1f) }
    LaunchedEffect(id){if(play) a.animateTo(1f,spring(dampingRatio=.82f,stiffness=260f))}
    return graphicsLayer {
        val k=a.value
        alpha=(k*1.6f).coerceIn(0f,1f)
        scaleX=.38f+.62f*k
        scaleY=.30f+.70f*k
        translationY=(1f-k)*14.dp.toPx()
        transformOrigin=TransformOrigin(if(mine)1f else 0f,1f)
    }
}

object FlowRecents {
    private val pref get()=AppModel.ctx.getSharedPreferences("lm_flow_recent",Context.MODE_PRIVATE)
    fun list():List<String> = pref.getString(AppModel.myId.orEmpty(),"").orEmpty().split("|").filter{it.isNotBlank()}
    fun add(id:String) { val owner=AppModel.myId?:return;pref.edit().putString(owner,(listOf(id)+list().filter{it!=id}).take(12).joinToString("|")).apply() }
}
@Composable
fun FlowSearchHome(onClose:()->Unit) {
    val p=P
    val frequent=AppModel.chats.filter{it.isPrivate && !it.peerBot && it.peerId!=AppModel.myId}.sortedWith(compareByDescending<ChatItem>{AppModel.messages[it.id]?.size?:0}.thenByDescending{it.lastAt}).take(8)
    Column(Modifier.fillMaxWidth()) {
        Text("Частые контакты",color=p.muted,modifier=Modifier.padding(16.dp),fontWeight=FontWeight.SemiBold)
        LazyRow(contentPadding=PaddingValues(horizontal=14.dp),horizontalArrangement=Arrangement.spacedBy(12.dp)) {
            items(frequent,key={it.id}) { chat -> Column(Modifier.width(72.dp).clickable{onClose();AppModel.open(chat.id)},horizontalAlignment=Alignment.CenterHorizontally) { Avatar(chat.displayName,chat.displayAvatar,chat.displayColor,60.dp);Text(chat.displayName.substringBefore(" "),color=p.text,maxLines=1,fontSize=12.sp) } }
        }
        Text("Недавние",color=p.muted,modifier=Modifier.padding(16.dp),fontWeight=FontWeight.SemiBold)
        LazyColumn { items(FlowRecents.list().mapNotNull{AppModel.chat(it)},key={it.id}){chat -> ChatRow(chat)} }
    }
}
@Composable
fun FlowAddToFolder(chatId:String,onClose:()->Unit,onDone:()->Unit) {
    FlowFolders.sync()
    LumoAlert(onDismissRequest=onClose,title={Text("Добавить в папку")},text={
        Column {
            FlowFolders.items.forEach{f->TextButton({FlowFolders.add(f.id,chatId);onDone()}){Text(f.icon+" "+f.name)}}
            listOf("private" to "Личные","group" to "Группы","channel" to "Каналы").filter{FlowFolders.canRestore(it.first,chatId)}.forEach{(id,title)->TextButton({FlowFolders.restore(id,chatId);onDone()}){Text(title)}}
            if(FlowFolders.items.isEmpty()) Text("Создайте папку через плюс в списке чатов")
        }
    },confirmButton={TextButton(onClose){Text("Закрыть")}})
}
@Composable
fun FlowPersonMenu(userId:String,chat:ChatItem?,open:Boolean,onClose:()->Unit,onLumens:()->Unit,onGift:()->Unit,onReport:()->Unit,onBlock:()->Unit) {
    val p=P
    var page by remember(open){mutableStateOf("main")}
    var style by remember{mutableStateOf(0)}
    var confirmClear by remember{mutableStateOf(false)}
    var confirmDelete by remember{mutableStateOf(false)}
    if(chat!=null && style==1) BubbleColorDialog(chat.id){style=0}
    if(chat!=null && style==2) ChatWallDialog(chat.id,chat.peerName,chat.isPrivate){style=0}
    if(chat!=null && confirmClear) LumoAlert(onDismissRequest={confirmClear=false},title={Text("Очистить историю?")},text={Text("Сообщения исчезнут только у вас")},confirmButton={TextButton({confirmClear=false;AppModel.scope.launch{AppModel.clearChat(chat.id)}}){Text("Очистить",color=p.danger)}},dismissButton={TextButton({confirmClear=false}){Text("Отмена")}})
    if(chat!=null && confirmDelete) ChatDeleteFlow(chat){confirmDelete=false}
    val scope=rememberCoroutineScope()
    val bot=AppModel.profiles[userId]?.isBot==true || chat?.peerBot==true
    LumoMenu(open,onClose) {
        @Composable fun item(title:String,ic:androidx.compose.ui.graphics.vector.ImageVector,danger:Boolean=false,go:()->Unit) { LumoMenuItem(text={Text(title,color=if(danger)p.danger else p.text)},leadingIcon={Icon(ic,null,tint=if(danger)p.danger else p.text)},onClick=go) }
        if(page=="main") {
            if(chat!=null) {
                item(if(chat.isChannel) "Поиск по каналу" else "Поиск по переписке",Icons.Filled.Search){onClose();AppModel.inlineSearchFor=chat.id;AppModel.open(chat.id)}
                item(if(chat.muted)"Включить уведомления" else "Без звука",Icons.Filled.NotificationsOff){onClose();scope.launch{AppModel.setMuted(chat.id,!chat.muted)}}
            }
            if(!bot) item("Контакт",Icons.Filled.Person){page="contact"}
            if(!bot && userId!=AppModel.myId) item("Люмены и подарки",Icons.Filled.CardGiftcard){page="gifts"}
            if(chat!=null && AppModel.isPremium) item("Оформление",Icons.Filled.Palette){page="style"}
            item("Управление чатом",Icons.Filled.Shield){page="manage"}
        } else {
            item("Назад",Icons.Filled.KeyboardArrowLeft){page="main"}
            when(page) {
                "contact" -> item(if(AppModel.isContact(userId))"Удалить из контактов" else "Добавить в контакты",Icons.Filled.Person){onClose();scope.launch{if(AppModel.isContact(userId)) AppModel.removeContact(userId) else AppModel.addContact(userId)}}
                "gifts" -> { item("Отправить люмены",Icons.Filled.Diamond){onClose();onLumens()};item("Подарить подарок",Icons.Filled.CardGiftcard){onClose();onGift()} }
                "style" -> if(chat!=null && AppModel.isPremium) {
                    item("Цвет сообщений",Icons.Filled.Palette){onClose();style=1}
                    if(!chat.isChannel) item("Обои чата",Icons.Filled.Wallpaper){onClose();style=2}
                }
                "manage" -> {
                    if(chat!=null && AppModel.isPremium && !chat.isChannel && !bot) { val protected=Prot.on(chat.id);item(if(protected)"Разрешить копирование" else "Защита от копирования",Icons.Filled.Lock){onClose();scope.launch{Prot.set(chat.id,!protected)}} }
                    if(chat!=null) item("Очистить историю",Icons.Filled.CleaningServices){onClose();confirmClear=true}
                    if(chat!=null) item("Удалить чат",Icons.Filled.Delete,true){onClose();confirmDelete=true}
                    if(chat!=null) item(if(chat.pinned)"Открепить" else "Закрепить",Icons.Filled.PushPin){onClose();scope.launch{AppModel.setPinned(chat.id,!chat.pinned)}}
                    item(if(bot)"Остановить / запустить бота" else if(userId in AppModel.blockedByMe)"Разблокировать" else "Заблокировать",Icons.Filled.Block,true){onClose();if(bot)scope.launch{AppModel.setBotStopped(userId,chat?.id,userId !in AppModel.blockedByMe)} else if(userId in AppModel.blockedByMe)scope.launch{AppModel.setBlocked(userId,false)} else onBlock()}
                    item("Пожаловаться",Icons.Filled.Flag,true){onClose();onReport()}
                }
            }
        }
    }
}

@Composable
fun FlowRecipientPicker(premium:Boolean,onClose:()->Unit,onPick:(String)->Unit) {
    val p=P
    var query by remember{mutableStateOf("")}
    var selected by remember{mutableStateOf<String?>(null)}
    var remote by remember{mutableStateOf<List<SearchResult>>(emptyList())}
    LaunchedEffect(query){remote=emptyList();if(query.trim().length>=2){delay(280);remote=AppModel.search(query.trim().removePrefix("@")).filter{it.kind=="user" && it.id!=AppModel.myId}}}
    val local=AppModel.chats.filter{it.isPrivate && it.peerId!=null && it.peerId!=AppModel.myId && !it.peerBot && (query.isBlank() || it.displayName.contains(query,true))}.sortedWith(compareByDescending<ChatItem>{AppModel.messages[it.id]?.size?:0}.thenByDescending{it.lastAt})
    DialogRecipientFrame(onClose) {
        Text(if(premium)"Подарить Premium" else "Отправить люмены",color=p.text,fontSize=22.sp,fontWeight=FontWeight.Bold)
        SearchBox(query,{query=it},Modifier.fillMaxWidth())
        LazyColumn(Modifier.weight(1f,fill=false)) {
            items(local,key={it.id}){c->RecipientRow(c.peerId!!,c.displayName,c.displayAvatar,c.displayColor,selected){selected=it}}
            items(remote.filter{r->local.none{it.peerId==r.id} && AppModel.profiles[r.id]?.isBot!=true},key={it.id}){r->RecipientRow(r.id,r.name,r.avatarUrl,r.color,selected){selected=it}}
        }
        Button({selected?.let(onPick)},enabled=selected!=null,modifier=Modifier.fillMaxWidth()){Text("Продолжить")}
    }
}
@Composable
private fun DialogRecipientFrame(onClose:()->Unit,content:@Composable ColumnScope.()->Unit){
    androidx.compose.ui.window.Dialog(onDismissRequest=onClose,properties=androidx.compose.ui.window.DialogProperties(usePlatformDefaultWidth=false)){
        Column(Modifier.fillMaxWidth().padding(14.dp).heightIn(max=620.dp).clip(RoundedCornerShape(28.dp)).background(P.panel).padding(16.dp),verticalArrangement=Arrangement.spacedBy(10.dp)){
            Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.End){RoundIcon(Icons.Filled.Close){onClose()}}
            content()
        }
    }
}
@Composable
private fun RecipientRow(id:String,name:String,url:String?,color:Int,selected:String?,onPick:(String)->Unit){
    val p=P
    Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(if(selected==id)p.a1.copy(alpha=.14f) else Color.Transparent).clickable{onPick(id)}.padding(9.dp),verticalAlignment=Alignment.CenterVertically){
        Avatar(name,url,color,44.dp);Text(name,Modifier.weight(1f).padding(start=12.dp),color=p.text,maxLines=1)
        RadioButton(selected==id,{onPick(id)})
    }
}

// Unit quaternion; rotation stays normalized and can be accumulated in all directions.
private data class Q(val w:Float,val x:Float,val y:Float,val z:Float){
    operator fun times(b:Q)=Q(w*b.w-x*b.x-y*b.y-z*b.z,w*b.x+x*b.w+y*b.z-z*b.y,w*b.y-x*b.z+y*b.w+z*b.x,w*b.z+x*b.y-y*b.x+z*b.w).norm()
    fun norm():Q {val n=sqrt(w*w+x*x+y*y+z*z).coerceAtLeast(.0001f);return Q(w/n,x/n,y/n,z/n)}
    fun lerp(b:Q,t:Float):Q {val dot=w*b.w+x*b.x+y*b.y+z*b.z;val sign=if(dot<0)-1 else 1;return Q(w+(b.w*sign-w)*t,x+(b.x*sign-x)*t,y+(b.y*sign-y)*t,z+(b.z*sign-z)*t).norm()}
    fun angles():Triple<Float,Float,Float> {val k=180f/PI.toFloat();return Triple(atan2(2*(w*x+y*z),1-2*(x*x+y*y))*k,asin((2*(w*y-z*x)).coerceIn(-1f,1f))*k,atan2(2*(w*z+x*y),1-2*(y*y+z*z))*k)}
    fun front()=1-2*(x*x+y*y)>=0
    companion object {val I=Q(1f,0f,0f,0f);fun axis(x:Float,y:Float,z:Float,a:Float):Q{val n=sqrt(x*x+y*y+z*z);if(n<.0001f)return I;val s=sin(a/2)/n;return Q(cos(a/2),x*s,y*s,z*s)}}
}
@Composable
fun FlowWalletCard(){
    val ctx=LocalContext.current
    val scope=rememberCoroutineScope()
    val uid=AppModel.myId.orEmpty()
    val name=AppModel.me?.name.orEmpty()
    val number=remember(uid){runCatching{BigInteger(UUID.fromString(uid).toString().replace("-",""),16).toString(36).uppercase().padStart(25,'0').chunked(5).joinToString("-","LM-")}.getOrDefault("—")}
    var yaw by remember(uid){mutableFloatStateOf(0f)}
    var tiltX by remember{mutableFloatStateOf(0f)}
    var tiltY by remember{mutableFloatStateOf(0f)}
    var dragging by remember{mutableStateOf(false)}
    var job by remember{mutableStateOf<kotlinx.coroutines.Job?>(null)}
    DisposableEffect(ctx){
        val manager=ctx.getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val sensor=manager.getDefaultSensor(Sensor.TYPE_GAME_ROTATION_VECTOR)?:manager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        val listener=object:SensorEventListener{
            var reference:FloatArray?=null
            override fun onAccuracyChanged(s:Sensor?,a:Int){}
            override fun onSensorChanged(e:SensorEvent){val matrix=FloatArray(9);SensorManager.getRotationMatrixFromVector(matrix,e.values);val orientation=FloatArray(3);SensorManager.getOrientation(matrix,orientation);val base=reference?:orientation.clone().also{reference=it};tiltX=(tiltX*.8f+(orientation[1]-base[1]).coerceIn(-.25f,.25f)*.2f);tiltY=tiltY*.8f+(orientation[2]-base[2]).coerceIn(-.25f,.25f)*.2f}
        }
        sensor?.let{manager.registerListener(listener,it,33333)}
        onDispose{manager.unregisterListener(listener);job?.cancel()}
    }
    fun settle(goal:Float) {
        dragging=false
        job?.cancel()
        job=scope.launch {
            val start=yaw
            repeat(22) { i ->
                val t=(i+1)/22f
                yaw=start+(goal-start)*(1f-(1-t)*(1-t)*(1-t))
                delay(16)
            }
            yaw=goal%360f
        }
    }
    val ry=yaw+if(dragging) 0f else tiltY*35f
    val rx=if(dragging) 0f else tiltX*35f
    val front=cos(ry*PI/180)>=0.0
    Box(Modifier.fillMaxWidth().height(195.dp).pointerInput(uid){
        detectHorizontalDragGestures(
            onDragStart={job?.cancel();dragging=true},
            onDragCancel={settle(round(yaw/180)*180)},
            onDragEnd={settle(round(yaw/180)*180)}
        ){change,dx->change.consume();yaw+=dx*240f/size.width.coerceAtLeast(1)}
    }.clickable{settle(round(yaw/180)*180+180f)}.graphicsLayer{rotationX=rx;rotationY=ry;cameraDistance=18f*density}.clip(RoundedCornerShape(28.dp)).background(Brush.linearGradient(listOf(Color(0xFF514DE3),Color(0xFF7759E9),Color(0xFF9388FF)))).border(1.dp,Color.White.copy(alpha=.36f),RoundedCornerShape(28.dp)).padding(20.dp)){
        if(front) {
            Column(Modifier.fillMaxSize()){
                Row(verticalAlignment=Alignment.CenterVertically){Text("Lumo Wallet",color=Color.White,fontWeight=FontWeight.SemiBold,fontSize=16.sp);Spacer(Modifier.weight(1f));Icon(Icons.Filled.AutoAwesome,null,tint=Color.White)}
                Spacer(Modifier.weight(1f));Text("Доступно сейчас",color=Color.White.copy(alpha=.75f),fontSize=12.sp)
                Row(verticalAlignment=Alignment.CenterVertically){Text(Lumens.balance.toString(),color=Color.White,fontWeight=FontWeight.Black,fontSize=39.sp);Text(" люменов",color=Color.White,fontSize=13.sp);Spacer(Modifier.weight(1f));LumenIcon(60.dp, interactive = true)}
                Text("Внутренний баланс Lumo",color=Color.White.copy(alpha=.75f),fontSize=12.sp)
            }
        }else Column(Modifier.fillMaxSize().graphicsLayer{rotationY=180f}){
            Box(Modifier.fillMaxWidth().height(37.dp).background(Color.Black.copy(alpha=.4f)))
            Spacer(Modifier.weight(1f));Text("LUMO · "+name,color=Color.White,fontWeight=FontWeight.Bold);Text(number,color=Color.White,fontSize=13.sp,maxLines=2)
        }
    }
}
