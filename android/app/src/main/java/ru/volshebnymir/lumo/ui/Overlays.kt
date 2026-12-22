package ru.volshebnymir.lumo.ui

import androidx.compose.ui.draw.clipToBounds

import androidx.compose.ui.graphics.nativeCanvas

import android.graphics.Bitmap
import android.graphics.Color as AColor
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.camera.core.CameraSelector
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.ui.geometry.Offset
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.gestures.detectTransformGestures
import androidx.compose.ui.draw.blur
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.core.Animatable
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.ColorMatrix
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.Send
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.VolumeOff
import androidx.compose.material.icons.automirrored.filled.VolumeUp
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.foundation.combinedClickable
import androidx.compose.material.icons.filled.*

import androidx.compose.material3.Checkbox
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.Icon
import androidx.compose.material3.TextButton
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.toArgb
import androidx.compose.animation.core.animateFloat
import androidx.compose.foundation.gestures.detectVerticalDragGestures
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLifecycleOwner
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.core.content.ContextCompat
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.ui.PlayerView
import coil.compose.AsyncImage
import androidx.compose.ui.graphics.rememberGraphicsLayer
import androidx.compose.ui.graphics.layer.drawLayer
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.graphics.asAndroidBitmap
import ru.volshebnymir.lumo.core.Screen
import com.google.zxing.BarcodeFormat
import com.google.zxing.BinaryBitmap
import com.google.zxing.EncodeHintType
import com.google.zxing.PlanarYUVLuminanceSource
import com.google.zxing.common.HybridBinarizer
import com.google.zxing.qrcode.QRCodeReader
import com.google.zxing.qrcode.QRCodeWriter
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONObject
import ru.volshebnymir.lumo.core.AppModel
import ru.volshebnymir.lumo.core.Fmt
import ru.volshebnymir.lumo.core.StoryItem
import ru.volshebnymir.lumo.core.jsonOf
import java.util.concurrent.Executors

/** Окна поверх всего приложения: истории, QR-коды */
object Ui {
    var storyUser by mutableStateOf<String?>(null)
    var storyId by mutableStateOf<Int?>(null)
    fun openStory(user:String,id:Int){storyId=id;storyUser=user}
    var addStory by mutableStateOf(false)
    var qrMine by mutableStateOf(false)
    var qrScan by mutableStateOf(false)
    /** "posts" — опубликованные в профиле, "archive" — архив историй */
    var storyArchive by mutableStateOf<String?>(null)

    @Composable
    fun Overlays() {
        storyUser?.let { user -> key(user,storyId){StoryViewer(user,storyId){storyUser=null;storyId=null}} }
        androidx.compose.animation.AnimatedVisibility(addStory,enter=androidx.compose.animation.scaleIn(initialScale=.18f,transformOrigin=androidx.compose.ui.graphics.TransformOrigin(.16f,.2f),animationSpec=androidx.compose.animation.core.spring(dampingRatio=.83f,stiffness=300f))+androidx.compose.animation.fadeIn(),exit=androidx.compose.animation.scaleOut(targetScale=.18f,transformOrigin=androidx.compose.ui.graphics.TransformOrigin(.16f,.2f))+androidx.compose.animation.fadeOut()) { AddStoryScreen { addStory=false } }
        val archiveMode = storyArchive
        var lastArchiveMode by remember { mutableStateOf("posts") }
        LaunchedEffect(archiveMode) { if (archiveMode != null) lastArchiveMode = archiveMode }
        androidx.compose.animation.AnimatedVisibility(
            visible = archiveMode != null,
            enter = androidx.compose.animation.scaleIn(initialScale = .2f, transformOrigin = androidx.compose.ui.graphics.TransformOrigin(.16f, .20f), animationSpec = spring(dampingRatio = .84f, stiffness = 285f)) + androidx.compose.animation.fadeIn(tween(190)),
            exit = androidx.compose.animation.scaleOut(targetScale = .2f, transformOrigin = androidx.compose.ui.graphics.TransformOrigin(.16f, .20f), animationSpec = tween(260)) + androidx.compose.animation.fadeOut(tween(210))
        ) {
            StoryArchiveScreen((archiveMode ?: lastArchiveMode) == "posts") { storyArchive = null }
        }
        androidx.compose.animation.AnimatedVisibility(qrMine, enter = androidx.compose.animation.fadeIn(androidx.compose.animation.core.tween(380)) + androidx.compose.animation.scaleIn(androidx.compose.animation.core.tween(420), initialScale = 0.88f), exit = androidx.compose.animation.fadeOut(androidx.compose.animation.core.tween(220)) + androidx.compose.animation.scaleOut(androidx.compose.animation.core.tween(220), targetScale = 0.92f)) { MyQRScreen { qrMine = false } }
        if (qrScan) QRScanScreen { qrScan = false }
        // Keep the WebView alive until the closing transition finishes.
        val miniRequest = AppModel.miniApp
        var lastMiniRequest by remember { mutableStateOf<ru.volshebnymir.lumo.core.MiniAppReq?>(null) }
        SideEffect { if (miniRequest != null) lastMiniRequest = miniRequest }
        val miniAnchor = androidx.compose.ui.graphics.TransformOrigin(.13f, .94f)
        androidx.compose.animation.AnimatedVisibility(
            visible = miniRequest != null,
            modifier = Modifier.fillMaxSize(),
            enter = androidx.compose.animation.scaleIn(initialScale = .16f, transformOrigin = miniAnchor,
                animationSpec = spring(dampingRatio = .84f, stiffness = 260f)) +
                androidx.compose.animation.slideInVertically(animationSpec = spring(dampingRatio = .86f, stiffness = 300f)) { it / 12 } +
                androidx.compose.animation.fadeIn(tween(190)),
            exit = androidx.compose.animation.scaleOut(targetScale = .16f, transformOrigin = miniAnchor, animationSpec = tween(320)) +
                androidx.compose.animation.slideOutVertically(animationSpec = tween(320)) { it / 12 } +
                androidx.compose.animation.fadeOut(tween(250, delayMillis = 70))
        ) {
            val request = miniRequest ?: lastMiniRequest
            val radius by transition.animateFloat(label = "miniDropRadius") {
                if (it == androidx.compose.animation.EnterExitState.Visible) 0f else 46f
            }
            if (request != null) key(request) {
                Box(Modifier.fillMaxSize().graphicsLayer {
                    shape = RoundedCornerShape(radius.coerceIn(0f, 46f).dp)
                    clip = true
                }) {
                    MiniAppScreen(request, active = miniRequest == request) {
                        if (AppModel.miniApp == request) AppModel.miniApp = null
                    }
                }
            }
        }
    }
}

// ---------------- истории ----------------

@Composable
private fun Ring(unseen: Boolean, mine: Boolean, content: @Composable () -> Unit) {
    val p = P
    val b = when {
        mine -> Brush.sweepGradient(listOf(p.a1, p.a2, p.a1))
        unseen -> Brush.sweepGradient(listOf(Color(0xFFFF9F1A), Color(0xFFFF3B8A), p.a1, p.a2, Color(0xFFFF9F1A)))
        else -> SolidColor(p.line)
    }
    Box(Modifier.border(3.dp, b, CircleShape).padding(5.dp)) { content() }
}

@OptIn(androidx.compose.foundation.ExperimentalFoundationApi::class)
@Composable
fun StoriesBar() {
    val p = P
    val me = AppModel.me
    val mine = AppModel.stories.firstOrNull { it.userId == AppModel.myId }
    val others = AppModel.stories.filter { it.userId != AppModel.myId }.sortedByDescending { it.unseen }
    Row(Modifier.horizontalScroll(rememberScrollState()).padding(horizontal = 8.dp, vertical = 6.dp), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        var myMenu by remember { mutableStateOf(false) }
        Column(Modifier.width(78.dp).combinedClickable(onClick = { if (mine != null) Ui.storyUser = AppModel.myId else Ui.addStory = true }, onLongClick = { myMenu = true }), horizontalAlignment = Alignment.CenterHorizontally) {
            LumoMenu(myMenu, { myMenu = false }) {
                LumoMenuItem(text = { Text("Добавить историю") }, leadingIcon = { Icon(Icons.Filled.Add, null) }, onClick = { myMenu = false; Ui.addStory = true })
                LumoMenuItem(text = { Text("Опубликованные истории") }, leadingIcon = { Icon(Icons.Filled.GridOn, null) }, onClick = { myMenu = false; Ui.storyArchive = "posts" })
                LumoMenuItem(text = { Text("Архив историй") }, leadingIcon = { Icon(Icons.Filled.Archive, null) }, onClick = { myMenu = false; Ui.storyArchive = "archive" })
            }
            Box {
                if (activeDecor()?.stories == true) Canvas(Modifier.matchParentSize()) { drawCircle(Color(0xFFD5B16B), radius=size.minDimension/2-1.dp.toPx(), style=androidx.compose.ui.graphics.drawscope.Stroke(1.5.dp.toPx())) }
                if (mine != null) Ring(false, true) { Avatar(me?.name ?: "", me?.avatarUrl, me?.color ?: 0, 54.dp) }
                else Box(Modifier.padding(8.dp)) { Avatar(me?.name ?: "", me?.avatarUrl, me?.color ?: 0, 54.dp) }
                Box(Modifier.align(Alignment.BottomEnd).size(22.dp).clip(CircleShape).background(p.bg).padding(2.dp).clip(CircleShape).background(p.a1)
                    .bouncy { Ui.addStory = true }, contentAlignment = Alignment.Center) {
                    Icon(Icons.Filled.Add, null, tint = Color.White, modifier = Modifier.size(14.dp))
                }
            }
            Text("Мои истории", color = p.text, fontSize = 11.sp, fontWeight = FontWeight.SemiBold, maxLines = 1, softWrap = false)
            Text(if(mine==null) "Добавить" else "Посмотреть",color=p.a1,fontSize=10.sp)
        }
        others.forEach { g ->
            Column(Modifier.width(72.dp).bouncy { Ui.storyUser = g.userId }, horizontalAlignment = Alignment.CenterHorizontally) {
                Ring(g.unseen, false) { Avatar(g.name, g.avatarUrl, g.color, 54.dp) }
                Text(g.name.split(" ").first(), color = p.text, fontSize = 12.sp, fontWeight = FontWeight.SemiBold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                Text(if(g.unseen) "Новое" else "Просмотрено",color=if(g.unseen) p.a1 else p.muted,fontSize=10.sp,maxLines=1)
            }
        }
    }
}

@Composable
fun StoryViewer(startUser: String, startId:Int?=null, onClose: () -> Unit) {
    val p = P
    val ctx = LocalContext.current
    val scope = rememberCoroutineScope()
    val order=remember { AppModel.stories.map{it.userId} }
    val groups=order.mapNotNull{uid->AppModel.stories.firstOrNull{it.userId==uid}}
    var shareStory by remember { mutableStateOf<StoryItem?>(null) }
    var sendingReply by remember { mutableStateOf(false) }
    var gi by remember { mutableIntStateOf(groups.indexOfFirst { it.userId == startUser }.coerceAtLeast(0)) }
    var ii by remember { mutableIntStateOf(groups.getOrNull(gi)?.items?.indexOfFirst { it.id==startId }?.takeIf{it>=0} ?: 0) }
    var progress by remember { mutableFloatStateOf(0f) }
    var paused by remember { mutableStateOf(false) }
    var manualPause by remember { mutableStateOf(false) }
    var closing by remember { mutableStateOf(false) }
    val entrance = remember { Animatable(0f) }
    LaunchedEffect(Unit) { entrance.animateTo(1f, spring(dampingRatio=.86f, stiffness=350f)) }
    fun closeFlow() { if (!closing) { closing=true; scope.launch { entrance.animateTo(0f,tween(220)); onClose() } } }
    var reply by remember { mutableStateOf("") }
    var viewers by remember { mutableStateOf<List<JSONObject>?>(null) }
    var confirmDelete by remember { mutableStateOf(false) }
    BackHandler { closeFlow() }
    if (groups.isEmpty()) { LaunchedEffect(Unit) { onClose() }; return }
    val g = groups.getOrNull(gi) ?: run { LaunchedEffect(Unit) { onClose() }; return }
    // начинаем с первой непросмотренной
    var initial by remember { mutableStateOf(true) }
    LaunchedEffect(gi) { if(initial && startId!=null){initial=false;if(g.items.none{it.id==startId}){AppModel.say("История больше недоступна");onClose()}}else{initial=false;ii=g.items.indexOfFirst { !it.seen && g.userId != AppModel.myId }.takeIf { it >= 0 } ?: 0} }
    val s = g.items.getOrNull(ii) ?: g.items.first()
    val mine = g.userId == AppModel.myId
    fun next() {
        if (ii < g.items.size - 1) ii++ else if (gi < groups.size - 1) { gi++ } else closeFlow()
        progress = 0f
    }
    fun prev() { if (ii > 0) ii-- else if (gi > 0) gi--; progress = 0f }
    var videoDur by remember(s.id) { mutableLongStateOf(0L) }
    LaunchedEffect(s.id) { AppModel.viewStory(s); progress = 0f }
    var postMenu by remember(s.id){mutableStateOf(false)}
    var joining by remember(s.id){mutableStateOf(false)}
    fun profile(id:String){onClose();AppModel.push(Screen.Person(id))}
    fun go(src:JSONObject){
        val id=src.optString("chat")
        if(AppModel.chat(id)?.isChannel!=true){AppModel.say("Пост недоступен");return}
        onClose();AppModel.open(id);AppModel.pendingJump=src.optInt("message")
    }
    val isPaused = postMenu || joining || paused || manualPause || closing || reply.isNotEmpty() || viewers != null || confirmDelete || shareStory!=null || sendingReply
    LaunchedEffect(s.id, isPaused) {
        if (isPaused || s.kind == "video") return@LaunchedEffect
        while (progress < 1f) { delay(50); progress += 50f / 5000f }
        next()
    }
    var dragY by remember { mutableFloatStateOf(0f) }
    val dy by androidx.compose.animation.core.animateFloatAsState(dragY, spring(dampingRatio=.87f,stiffness=450f), label = "dy")
    // автор запретил снимки экрана — включаем защиту окна, пока история на экране
    val act = ctx as? android.app.Activity
    DisposableEffect(s.id, s.noShot) {
        if (s.noShot && !mine) act?.window?.addFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE)
        onDispose { if (s.noShot && !mine) act?.window?.clearFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE) }
    }
    Box(Modifier.fillMaxSize().graphicsLayer { translationY = dy; val k = (1f - (dy / 2200f).coerceIn(0f, 0.18f))*(.91f+.09f*entrance.value); scaleX = k; scaleY = k; alpha=entrance.value.coerceIn(0f,1f)
            shape = RoundedCornerShape(if (dy > 1f) 28.dp else 0.dp); clip = dy > 1f }
        .background(Color.Black).clickable(remember { MutableInteractionSource() }, null) {}
        .pointerInput(Unit) {
            // смахнуть вниз — закрыть
            detectVerticalDragGestures(
                onDragEnd = { if (dragY > 160f) closeFlow() else { dragY = 0f; paused = false } },
                onDragCancel = { dragY = 0f; paused = false },
            ) { _, d -> dragY = (dragY + d).coerceAtLeast(0f); paused = true }
        }) {
        Column(Modifier.fillMaxSize().statusBarsPadding().navigationBarsPadding().imePadding()){
        Box(Modifier.weight(1f).fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(Color(0xFF131313))){
        Box(Modifier.fillMaxSize().pointerInput(s.id) {
            detectTapGestures(
                onPress = { paused = true; tryAwaitRelease(); paused = false },
                onTap = { o ->
                    val r=s.repost
                    if(postMenu)postMenu=false
                    else if(r!=null && run {
                        val w=minOf(size.width.toDouble(),size.height*9.0/16);val h=w*16/9
                        val x=o.x-size.width/2.0-(r.optDouble("x",.5)-.5)*w
                        val y=o.y-size.height/2.0-(r.optDouble("y",.5)-.5)*h
                        val a=Math.toRadians(r.optDouble("angle",0.0))
                        kotlin.math.abs(x*Math.cos(a)+y*Math.sin(a))<=w*r.optDouble("w",.76)/2 && kotlin.math.abs(y*Math.cos(a)-x*Math.sin(a))<=h*r.optDouble("h",.5)/2
                    })postMenu=true
                    else if(o.x<size.width/3)prev() else next()
                },
            )
        }) {
            if (s.kind == "video") {
                val player = remember(s.id) {
                    ru.volshebnymir.lumo.core.LumoPlayer.build(ctx).apply {
                        setMediaItem(MediaItem.fromUri(ru.volshebnymir.lumo.core.Net.px(s.mediaUrl) ?: s.mediaUrl)); prepare(); playWhenReady = true
                        addListener(object : Player.Listener {
                            override fun onPlaybackStateChanged(st: Int) { if (st == Player.STATE_READY && duration > 0) videoDur = duration }
                        })
                    }
                }
                LaunchedEffect(s.id,isPaused) {
                    player.playWhenReady = !isPaused
                    if (!isPaused) {
                        while (true) {
                            if (player.playbackState == Player.STATE_ENDED) { next(); break }
                            if (player.duration > 0) progress=(player.currentPosition.toFloat()/player.duration.toFloat()).coerceIn(0f,1f)
                            delay(50)
                        }
                    }
                }
                DisposableEffect(s.id) { onDispose { player.release() } }
                AndroidView({ PlayerView(it).apply { useController = false; this.player = player } }, Modifier.fillMaxSize(), update = { it.player = player })
            } else AsyncImage(coil.request.ImageRequest.Builder(ctx).data(s.mediaUrl).crossfade(180).build(), null, Modifier.fillMaxSize(), contentScale = ContentScale.Fit)
        }
        Column(Modifier.padding(horizontal = 10.dp, vertical = 6.dp)) {
            Row(horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                g.items.forEachIndexed { i, _ ->
                    val f = if (i < ii) 1f else if (i == ii) progress.coerceIn(0f, 1f) else 0f
                    Box(Modifier.weight(1f).height(3.dp).clip(RoundedCornerShape(2.dp)).background(Color.White.copy(alpha = 0.3f))) {
                        Box(Modifier.fillMaxHeight().fillMaxWidth(f).background(Color.White))
                    }
                }
            }
            Row(Modifier.padding(top = 10.dp).clip(RoundedCornerShape(22.dp)).background(Color.Black.copy(alpha=.28f)).padding(8.dp), verticalAlignment = Alignment.CenterVertically) {
                Avatar(g.name, g.avatarUrl, g.color, 36.dp,modifier=Modifier.clickable{profile(g.userId)})
                Spacer(Modifier.width(8.dp))
                Column(Modifier.weight(1f).clickable{profile(g.userId)}) {
                    Text(if (mine) "Моя история" else g.name, color = Color.White, fontWeight = FontWeight.Bold)
                    Text(storyAgo(s.createdAt), color = Color.White.copy(alpha = 0.7f), fontSize = 12.sp)
                }
                RoundIcon(if(manualPause)Icons.Filled.PlayArrow else Icons.Filled.Pause, size=40.dp, tint=Color.White,bg=Color.White.copy(alpha=.14f)) { manualPause=!manualPause }
                Spacer(Modifier.width(6.dp))
                RoundIcon(Icons.Filled.Close, size=40.dp, tint = Color.White,bg=Color.White.copy(alpha=.14f)) { closeFlow() }
            }
        }
        s.repost?.let{src->
            if(postMenu) Row(Modifier.align(Alignment.Center).glassChip(CircleShape).background(P.panel.copy(alpha=.94f),CircleShape).clickable{
                if(AppModel.chat(src.optString("chat"))==null)joining=true else go(src)
            }.padding(16.dp),verticalAlignment=Alignment.CenterVertically){
                Icon(Icons.Filled.ArrowForward,null,tint=P.a1);Text("Перейти к сообщению",color=P.text,fontWeight=FontWeight.Bold)
            }
            if(joining)LumoAlert(onDismissRequest={joining=false},title={Text("Подписаться и перейти?")},confirmButton={TextButton({scope.launch{AppModel.join(src.optString("chat"));joining=false;go(src)}}){Text("Подписаться")}},dismissButton={TextButton({joining=false}){Text("Отмена")}})
        }
        if (s.caption.isNotEmpty()) Text(s.caption, color = Color.White, fontSize = 16.sp, textAlign = TextAlign.Center,
            modifier = Modifier.align(Alignment.BottomCenter).fillMaxWidth().background(Color.Black.copy(alpha = 0.45f)).padding(10.dp))
        }
        Column(Modifier.fillMaxWidth().background(Color.Black).padding(horizontal=10.dp,vertical=12.dp)) {
            if (mine) Row(verticalAlignment = Alignment.CenterVertically) {
                Row(Modifier.clip(RoundedCornerShape(20.dp)).background(Color.White.copy(alpha = 0.15f)).bouncy {
                    scope.launch { viewers = AppModel.storyViewers(s) }
                }.padding(horizontal = 14.dp, vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Filled.Visibility, null, tint = Color.White, modifier = Modifier.size(18.dp))
                    Spacer(Modifier.width(6.dp))
                    Text("${s.views} просмотров", color = Color.White, fontWeight = FontWeight.SemiBold)
                }
                Spacer(Modifier.weight(1f))
                if(!s.noShot)RoundIcon(Icons.Filled.Shortcut,tint=Color.White,bg=Color.White.copy(alpha=.14f)){shareStory=s}
                RoundIcon(Icons.Filled.Add,tint=Color.White,bg=Color.White.copy(alpha=.14f)){onClose();Ui.addStory=true}
                RoundIcon(Icons.Filled.MoreHoriz,tint=Color.White,bg=Color.White.copy(alpha=.14f)){confirmDelete=true}
            } else Row(verticalAlignment = Alignment.CenterVertically) {
                Box(Modifier.weight(1f).clip(RoundedCornerShape(24.dp)).background(Color(0xFF222222)).padding(horizontal = 14.dp, vertical = 12.dp)) {
                    if (reply.isEmpty()) Text("Ответить сообщением…", color = Color.White.copy(alpha = 0.6f))
                    BasicTextField(reply, { reply = it; paused = it.isNotEmpty() }, textStyle = TextStyle(color = Color.White, fontSize = 16.sp), cursorBrush = SolidColor(Color.White), modifier = Modifier.fillMaxWidth())
                }
                Spacer(Modifier.width(8.dp))
                if (reply.isNotBlank()) RoundIcon(Icons.AutoMirrored.Filled.Send, tint = Color.White, bg = p.a1) {
                    if(!sendingReply){sendingReply=true; val t=reply.trim();scope.launch{if(AppModel.replyStory(s,t)){reply="";paused=false};sendingReply=false}}
                } else if(!s.noShot) RoundIcon(Icons.Filled.Shortcut,tint=Color.White,bg=Color.Transparent){shareStory=s}
                RoundIcon(if (s.liked) Icons.Filled.Favorite else Icons.Filled.FavoriteBorder, tint = if (s.liked) Color(0xFFFF3B5C) else Color.White,bg=Color.Transparent) { scope.launch { AppModel.reactStory(s) } }
            }
        }
        }
    }
    shareStory?.let { item -> StoryForwardPicker(item){shareStory=null} }
    viewers?.let { list ->
        LumoAlert(onDismissRequest = { viewers = null }, title = { Text("Просмотры") }, confirmButton = { TextButton({ viewers = null }) { Text("Закрыть") } },
            text = {
                Column(Modifier.heightIn(max = 400.dp).verticalScroll(rememberScrollState())) {
                    if (list.isEmpty()) Text("Пока никто не посмотрел")
                    list.forEach { v ->
                        Row(Modifier.clickable{v.optString("user_id").ifBlank{v.optString("viewer_id")}.ifBlank{v.optString("id")}.takeIf{it.isNotBlank()}?.let{profile(it)}}.padding(vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                            Avatar(v.optString("name"), v.optString("avatar_url").ifEmpty { null }, v.optInt("color"), 40.dp)
                            Spacer(Modifier.width(10.dp))
                            Text(v.optString("name"), fontWeight = FontWeight.SemiBold, modifier = Modifier.weight(1f))
                            if (!v.isNull("reaction") && v.optString("reaction").isNotEmpty()) Text(v.optString("reaction"), fontSize = 20.sp)
                        }
                    }
                }
            })
    }
    if (confirmDelete) LumoAlert(onDismissRequest = { confirmDelete = false }, title = { Text("Удалить историю?") },
        confirmButton = { TextButton({ confirmDelete = false; scope.launch { AppModel.deleteStory(s); if (AppModel.stories.none { it.userId == AppModel.myId }) onClose() } }) { Text("Удалить", color = p.danger) } },
        dismissButton = { TextButton({ confirmDelete = false }) { Text("Отмена") } })
}

@Composable
fun AddStoryScreen(onClose: () -> Unit) {
    val ctx=LocalContext.current
    var uri by remember { mutableStateOf<android.net.Uri?>(null) }
    var isVideo by remember { mutableStateOf(false) }
    var camera by remember { mutableStateOf(false) }
    var videoMode by remember { mutableStateOf(false) }
    var textOnly by remember { mutableStateOf(false) }
    var restoredDraft by remember { mutableStateOf<StoryVideoDraft?>(null) }
    var gallery by remember { mutableStateOf<List<GalItem>>(emptyList()) }
    var granted by remember { mutableStateOf(galPerms().any{ContextCompatCheck(ctx,it)}) }
    val permission=rememberLauncherForActivityResult(ActivityResultContracts.RequestMultiplePermissions()){result->granted=result.values.any{it}||galPerms().any{ContextCompatCheck(ctx,it)}}
    LaunchedEffect(granted){if(granted)gallery=withContext(Dispatchers.IO){loadGallery(ctx)}}
    LaunchedEffect(Unit){if(!granted)permission.launch(galPerms())}
    val pick = rememberLauncherForActivityResult(ActivityResultContracts.PickVisualMedia()) { u ->
        if (u != null) { uri=u; isVideo=ctx.contentResolver.getType(u)?.startsWith("video")==true; textOnly=false }
    }
    val u=uri
    if (u != null) StoryEdit(u,isVideo,onClose,{uri=null;camera=false;restoredDraft=null},textOnly,restoredDraft)
    else if (camera) StoryCamera({camera=false},videoMode) { x,v -> uri=x;isVideo=v;textOnly=false }
    else {
        BackHandler { onClose() }
        Column(Modifier.fillMaxSize().background(Color(0xFF14141C)).statusBarsPadding().navigationBarsPadding().padding(20.dp),verticalArrangement=Arrangement.spacedBy(18.dp)) {
            Row(verticalAlignment=Alignment.CenterVertically) { RoundIcon(Icons.Filled.CameraAlt,tint=Color.White,bg=Color.White.copy(alpha=.12f)){videoMode=false;camera=true}; Text("Новая история",color=Color.White,fontWeight=FontWeight.Bold,modifier=Modifier.weight(1f),textAlign=TextAlign.Center); RoundIcon(Icons.Filled.Close,tint=Color.White,bg=Color.White.copy(alpha=.12f)){onClose()} }
            Row(verticalAlignment=Alignment.CenterVertically){Text("Недавние",color=Color.White,fontWeight=FontWeight.Bold,modifier=Modifier.weight(1f));TextButton(onClick={pick.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageAndVideo))}){Text("Альбомы")}}
            if(gallery.isEmpty())Column(Modifier.weight(1f).fillMaxWidth(),horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.Center){TextButton(onClick={pick.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageAndVideo))}){Text("Выбрать фото или видео")}}
            else androidx.compose.foundation.lazy.grid.LazyVerticalGrid(androidx.compose.foundation.lazy.grid.GridCells.Fixed(3),modifier=Modifier.weight(1f),horizontalArrangement=Arrangement.spacedBy(2.dp),verticalArrangement=Arrangement.spacedBy(2.dp)){
                items(gallery.size){index->val g=gallery[index];Box(Modifier.aspectRatio(1f).bouncy{uri=g.uri;isVideo=g.video;textOnly=false;restoredDraft=null}){AsyncImage(g.uri,null,Modifier.fillMaxSize(),contentScale=ContentScale.Crop);if(g.video)Text(Fmt.duration(g.dur/1000.0),color=Color.White,fontSize=11.sp,modifier=Modifier.align(Alignment.BottomEnd).background(Color.Black.copy(alpha=.5f)).padding(3.dp))}}
            }
            if(StoryVideoDraft.exists(ctx,AppModel.myId)) {
                Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(18.dp)).background(Color(0xFF242432)).bouncy{
                    val d=StoryVideoDraft.load(ctx,AppModel.myId)
                    if(d!=null){restoredDraft=d;uri=d.source;isVideo=true;textOnly=false}else AppModel.say("Не удалось открыть черновик")
                }.padding(16.dp),verticalAlignment=Alignment.CenterVertically){Icon(Icons.Filled.History,null,tint=Color.White);Spacer(Modifier.width(10.dp));Text("Продолжить черновик видео",color=Color.White,fontWeight=FontWeight.Bold)}
            }
            Box(Modifier.fillMaxWidth().clip(RoundedCornerShape(30.dp)).background(Brush.linearGradient(listOf(Color(0xFF9573EF),Color(0xFF7653DB)))).bouncy {
                val bitmap=Bitmap.createBitmap(720,1280,Bitmap.Config.ARGB_8888)
                val c=android.graphics.Canvas(bitmap)
                val paint=android.graphics.Paint().apply { shader=android.graphics.LinearGradient(0f,0f,720f,1280f,intArrayOf(0xFF2E1F66.toInt(),0xFF824FD6.toInt()),null,android.graphics.Shader.TileMode.CLAMP) }
                c.drawRect(0f,0f,720f,1280f,paint)
                val file=java.io.File(ctx.cacheDir,"story-text-${System.currentTimeMillis()}.jpg")
                file.outputStream().use{bitmap.compress(Bitmap.CompressFormat.JPEG,90,it)};bitmap.recycle()
                uri=android.net.Uri.fromFile(file);isVideo=false;textOnly=true
            }.padding(17.dp),contentAlignment=Alignment.Center){Text("Aa   Создать текстовую историю",color=Color.White,fontWeight=FontWeight.Bold)}
        }
    }
}
@Composable
private fun StoryStartTile(icon:androidx.compose.ui.graphics.vector.ImageVector,title:String,modifier:Modifier,onClick:()->Unit) {
    Column(modifier.height(110.dp).clip(RoundedCornerShape(23.dp)).background(Color(0xFF242432)).border(1.dp,Color.White.copy(alpha=.12f),RoundedCornerShape(23.dp)).bouncy(onClick),horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.Center) {
        Icon(icon,null,tint=Color.White,modifier=Modifier.size(28.dp));Spacer(Modifier.height(12.dp));Text(title,color=Color.White,fontSize=12.sp,fontWeight=FontWeight.SemiBold)
    }
}

/** Камера для историй: сетка, вспышка, переключение ФОТО/ВИДЕО, галерея слева, переворот справа */
@android.annotation.SuppressLint("MissingPermission")
@Composable
private fun StoryCamera(onClose: () -> Unit, initialVideo:Boolean, onPicked: (android.net.Uri, Boolean) -> Unit) {
    val ctx = LocalContext.current
    val owner = androidx.compose.ui.platform.LocalLifecycleOwner.current
    var granted by remember { mutableStateOf(androidx.core.content.ContextCompat.checkSelfPermission(ctx, android.Manifest.permission.CAMERA) == android.content.pm.PackageManager.PERMISSION_GRANTED) }
    val perm = rememberLauncherForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) { r -> granted = r[android.Manifest.permission.CAMERA] == true }
    LaunchedEffect(Unit) { if (!granted) perm.launch(arrayOf(android.Manifest.permission.CAMERA, android.Manifest.permission.RECORD_AUDIO)) }
    val pick = rememberLauncherForActivityResult(ActivityResultContracts.PickVisualMedia()) { u ->
        if (u != null) onPicked(u, ctx.contentResolver.getType(u)?.startsWith("video") == true)
    }
    var front by remember { mutableStateOf(false) }
    var video by remember { mutableStateOf(initialVideo) }
    var grid by remember { mutableStateOf(false) }
    var flash by remember { mutableStateOf(false) }
    var camera by remember { mutableStateOf<androidx.camera.core.Camera?>(null) }
    var imageCap by remember { mutableStateOf<androidx.camera.core.ImageCapture?>(null) }
    var videoCap by remember { mutableStateOf<androidx.camera.video.VideoCapture<androidx.camera.video.Recorder>?>(null) }
    var rec by remember { mutableStateOf<androidx.camera.video.Recording?>(null) }
    var sec by remember { mutableStateOf(0) }
    val previewView = remember { androidx.camera.view.PreviewView(ctx).apply { scaleType = androidx.camera.view.PreviewView.ScaleType.FILL_CENTER; implementationMode = androidx.camera.view.PreviewView.ImplementationMode.COMPATIBLE } }
    BackHandler { rec?.stop(); onClose() }
    LaunchedEffect(front, granted) {
        if (!granted) return@LaunchedEffect
        val provider = runCatching { androidx.camera.lifecycle.ProcessCameraProvider.getInstance(ctx).get() }.getOrNull() ?: run { AppModel.say("Камера недоступна"); return@LaunchedEffect }
        val preview = androidx.camera.core.Preview.Builder().build().also { it.setSurfaceProvider(previewView.surfaceProvider) }
        val ic = androidx.camera.core.ImageCapture.Builder().setCaptureMode(androidx.camera.core.ImageCapture.CAPTURE_MODE_MINIMIZE_LATENCY).build()
        val recorder = androidx.camera.video.Recorder.Builder().setQualitySelector(androidx.camera.video.QualitySelector.from(androidx.camera.video.Quality.HD, androidx.camera.video.FallbackStrategy.lowerQualityOrHigherThan(androidx.camera.video.Quality.SD))).build()
        val vc = androidx.camera.video.VideoCapture.withOutput(recorder)
        runCatching {
            provider.unbindAll()
            camera = provider.bindToLifecycle(owner, if (front) androidx.camera.core.CameraSelector.DEFAULT_FRONT_CAMERA else androidx.camera.core.CameraSelector.DEFAULT_BACK_CAMERA, preview, ic, vc)
            imageCap = ic; videoCap = vc
        }.onFailure { AppModel.say("Не удалось включить камеру") }
    }
    LaunchedEffect(flash, camera, front) {
        runCatching { camera?.cameraControl?.enableTorch(flash && video && !front) }
        imageCap?.flashMode = if (flash) androidx.camera.core.ImageCapture.FLASH_MODE_ON else androidx.camera.core.ImageCapture.FLASH_MODE_OFF
    }
    LaunchedEffect(rec) { val r = rec ?: return@LaunchedEffect; sec = 0; while (rec === r) { delay(1000); sec++; if (sec >= 60) r.stop() } }
    DisposableEffect(Unit) { onDispose { runCatching { rec?.stop(); ProcessCameraProvider.getInstance(ctx).takeIf { it.isDone }?.get()?.unbindAll() } } }

    fun shoot() {
        if (!video) {
            val ic = imageCap ?: return
            val f = java.io.File(ctx.cacheDir, "story-${System.currentTimeMillis()}.jpg")
            ic.takePicture(androidx.camera.core.ImageCapture.OutputFileOptions.Builder(f).build(), androidx.core.content.ContextCompat.getMainExecutor(ctx),
                object : androidx.camera.core.ImageCapture.OnImageSavedCallback {
                    override fun onImageSaved(r: androidx.camera.core.ImageCapture.OutputFileResults) { onPicked(android.net.Uri.fromFile(f), false) }
                    override fun onError(e: androidx.camera.core.ImageCaptureException) { AppModel.say("Не удалось сделать снимок") }
                })
        } else {
            val cur = rec
            if (cur != null) { cur.stop(); return }
            val vc = videoCap ?: return
            val f = java.io.File(ctx.cacheDir, "story-${System.currentTimeMillis()}.mp4")
            rec = vc.output.prepareRecording(ctx, androidx.camera.video.FileOutputOptions.Builder(f).build()).withAudioEnabled()
                .start(androidx.core.content.ContextCompat.getMainExecutor(ctx)) { e ->
                    if (e is androidx.camera.video.VideoRecordEvent.Finalize) { rec = null; if (f.length() > 0) onPicked(android.net.Uri.fromFile(f), true) }
                }
        }
    }

    Box(Modifier.fillMaxSize().background(Color.Black).clickable(remember { MutableInteractionSource() }, null) {}) {
        Box(Modifier.fillMaxSize().statusBarsPadding().padding(bottom = 150.dp).clip(RoundedCornerShape(28.dp)).background(Color(0xFF1B1B1F))) {
            if (granted) androidx.compose.ui.viewinterop.AndroidView({ previewView }, Modifier.fillMaxSize())
            else Column(Modifier.align(Alignment.Center).padding(30.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                Text("Нужен доступ к камере", color = Color.White, fontWeight = FontWeight.Bold, fontSize = 17.sp)
                Text("Или выберите фото из галереи", color = Color.White.copy(alpha = 0.7f), fontSize = 14.sp)
            }
            if (grid) Canvas(Modifier.fillMaxSize()) {
                val c = Color.White.copy(alpha = 0.45f)
                for (i in 1..2) {
                    drawLine(c, Offset(size.width * i / 3f, 0f), Offset(size.width * i / 3f, size.height), 1.5f)
                    drawLine(c, Offset(0f, size.height * i / 3f), Offset(size.width, size.height * i / 3f), 1.5f)
                }
            }
            Row(Modifier.align(Alignment.TopEnd).padding(10.dp), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                RoundIcon(Icons.Filled.GridOn, tint = Color.White, bg = if (grid) Color.White.copy(alpha = 0.35f) else Color.Black.copy(alpha = 0.3f)) { grid = !grid }
                RoundIcon(if (flash) Icons.Filled.FlashOn else Icons.Filled.FlashOff, tint = Color.White, bg = if (flash) Color.White.copy(alpha = 0.35f) else Color.Black.copy(alpha = 0.3f)) { flash = !flash }
                RoundIcon(Icons.Filled.Close, tint = Color.White, bg = Color.Black.copy(alpha = 0.3f)) { rec?.stop(); onClose() }
            }
            if (rec != null) Text("%d:%02d".format(sec / 60, sec % 60), color = Color.White, fontWeight = FontWeight.Bold, fontSize = 16.sp,
                modifier = Modifier.align(Alignment.TopStart).padding(16.dp).clip(RoundedCornerShape(10.dp)).background(Color(0xFFFF3B30)).padding(horizontal = 10.dp, vertical = 3.dp))
        }
        Column(Modifier.align(Alignment.BottomCenter).navigationBarsPadding().padding(bottom = 10.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            Box(Modifier.size(78.dp).clip(CircleShape).border(4.dp, Color.White.copy(alpha = 0.55f), CircleShape).padding(6.dp).clip(CircleShape)
                .background(if (video) Color(0xFFFF3B30) else Color.White).bouncy { shoot() }, contentAlignment = Alignment.Center) {
                if (rec != null) Box(Modifier.size(24.dp).clip(RoundedCornerShape(5.dp)).background(Color.White))
            }
            Spacer(Modifier.height(14.dp))
            Row(Modifier.fillMaxWidth().padding(horizontal = 14.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.SpaceBetween) {
                Box(Modifier.size(54.dp).clip(RoundedCornerShape(14.dp)).background(Color.White.copy(alpha = 0.18f))
                    .bouncy { pick.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageAndVideo)) }, contentAlignment = Alignment.Center) {
                    Icon(Icons.Filled.PhotoLibrary, null, tint = Color.White, modifier = Modifier.size(26.dp))
                }
                Row(Modifier.clip(RoundedCornerShape(28.dp)).background(Color.White.copy(alpha = 0.16f)).padding(4.dp)) {
                    listOf(true to "ВИДЕО", false to "ФОТО").forEach { (v, t) ->
                        Text(t, color = if (video == v) Color(0xFFFFD60A) else Color.White, fontWeight = FontWeight.Bold, fontSize = 15.sp,
                            modifier = Modifier.clip(RoundedCornerShape(24.dp)).background(if (video == v) Color.White.copy(alpha = 0.18f) else Color.Transparent)
                                .bouncy { if (rec == null) video = v }.padding(horizontal = 22.dp, vertical = 12.dp))
                    }
                }
                Box(Modifier.size(54.dp).clip(CircleShape).background(Color.White.copy(alpha = 0.18f)).bouncy { if (rec == null) front = !front }, contentAlignment = Alignment.Center) {
                    Icon(Icons.Filled.Cameraswitch, null, tint = Color.White, modifier = Modifier.size(26.dp))
                }
            }
        }
    }
}

private fun storyAgo(d: java.util.Date): String {
    val m = ((System.currentTimeMillis() - d.time) / 60000).toInt()
    return when {
        m < 1 -> "только что"
        m < 60 -> "$m мин назад"
        m < 60 * 24 -> "${m / 60} ч назад"
        m < 60 * 48 -> "вчера"
        else -> "${m / (60 * 24)} дн. назад"
    }
}

/** Подготовка истории как в Telegram: полноэкранный предпросмотр, подпись, «Далее» → «Поделиться историей» */
@Composable
internal fun StoryEdit(first: android.net.Uri, firstVideo: Boolean, onClose: () -> Unit, onRetake: () -> Unit, textOnly:Boolean=false, restoredDraft:StoryVideoDraft?=null, initialCaption:String="",post:PostDraft?=null) {
    val ctx = LocalContext.current
    val scope = rememberCoroutineScope()
    val uri = first
    val isVideo = firstVideo
    var caption by remember { mutableStateOf(restoredDraft?.caption ?: initialCaption) }
    var busy by remember { mutableStateOf(false) }
    var share by remember { mutableStateOf(false) }
    var muted by remember { mutableStateOf(restoredDraft?.muted ?: false) }
    val videoOptions=remember(uri){restoredDraft?.options ?: StoryVideoOptions()}
    var duration by remember(uri){mutableFloatStateOf(0f)}
    LaunchedEffect(uri){if(isVideo){duration=withContext(Dispatchers.IO){storyDuration(ctx,uri).toFloat()};if(restoredDraft==null)videoOptions.end=minOf(duration,60f)}}
    val st = remember { StoryShareState() }
    val wall=rememberGraphicsLayer()
    val design = remember(uri) { StoryPhotoDesign() }
    DisposableEffect(post){onDispose{post?.uri?.path?.let{java.io.File(it).delete()}}}
    val layers=remember(uri){StoryLayerState(restoredDraft?.options?.resolvedLayers() ?: emptyList()).apply{if(textOnly)add("Мой момент")}}
    var tool by remember { mutableStateOf("") }
    var drawing by remember { mutableStateOf(false) }
    var creative by remember { mutableStateOf(false) }
    var cleanPreview by remember { mutableStateOf(false) }
    var heldPreview by remember { mutableStateOf(false) }
    fun toggleFrame(){if(isVideo)videoOptions.fillFrame=!videoOptions.fillFrame else {design.fillFrame=!design.fillFrame;design.zoom=1f;design.angle=0f;design.offset=Offset.Zero}}
    var musicRequest by remember { mutableIntStateOf(0) }
    val musicPicker=rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()){u->if(u!=null){runCatching{ctx.contentResolver.takePersistableUriPermission(u,android.content.Intent.FLAG_GRANT_READ_URI_PERMISSION)};videoOptions.music=u}}
    BackHandler(!share) { if(layers.selected!=null)layers.clear() else onRetake() }
    val player = remember(uri) {
        if (!isVideo) null else ExoPlayer.Builder(ctx).build().apply { setMediaItem(MediaItem.fromUri(uri)); repeatMode = Player.REPEAT_MODE_ALL; prepare(); playWhenReady = true }
    }
    DisposableEffect(uri) { onDispose { player?.release() } }
    LaunchedEffect(share,busy) { player?.playWhenReady = !share && !busy }
    LaunchedEffect(muted,videoOptions.volume) { player?.volume = if (muted) 0f else videoOptions.volume }
    LaunchedEffect(videoOptions.speed) { player?.setPlaybackSpeed(videoOptions.speed) }
    Column(Modifier.fillMaxSize().background(Color.Black).statusBarsPadding().navigationBarsPadding().imePadding().padding(horizontal=6.dp,vertical=4.dp),verticalArrangement=Arrangement.spacedBy(5.dp)) {
        Box(Modifier.weight(1f).fillMaxWidth().clip(RoundedCornerShape(22.dp)).background(Color(0xFF141414))) {
            Box(Modifier.fillMaxSize(),contentAlignment=Alignment.Center){
                BoxWithConstraints(Modifier.fillMaxSize(),contentAlignment=Alignment.Center){
                    val canvasWidth=minOf(maxWidth,maxHeight*9f/16f)
                    Box(Modifier.width(canvasWidth).aspectRatio(9f/16f).clip(RoundedCornerShape(20.dp))
                        .pointerInput(uri){detectTransformGestures{_,pan,zoom,rotation->if(!isVideo&&layers.selected==null&&!drawing&&!cleanPreview&&!heldPreview){design.zoom=(design.zoom*zoom).coerceIn(.35f,5f);design.angle+=rotation;design.offset=Offset((design.offset.x+pan.x/size.width.coerceAtLeast(1)).coerceIn(-1f,1f),(design.offset.y+pan.y/size.height.coerceAtLeast(1)).coerceIn(-1f,1f))}}}
                        .pointerInput(uri,cleanPreview,drawing){detectTapGestures(onDoubleTap={if(layers.selected==null&&!drawing)toggleFrame()},onPress={if(layers.selected==null&&!drawing){val job=scope.launch{delay(450);heldPreview=true};try{tryAwaitRelease()}finally{job.cancel();heldPreview=false}}})}){
                        if(player!=null)AndroidView({ PlayerView(it).apply { useController=false;this.player=player;resizeMode=if(videoOptions.fillFrame)androidx.media3.ui.AspectRatioFrameLayout.RESIZE_MODE_ZOOM else androidx.media3.ui.AspectRatioFrameLayout.RESIZE_MODE_FIT } },Modifier.fillMaxSize(),update={it.resizeMode=if(videoOptions.fillFrame)androidx.media3.ui.AspectRatioFrameLayout.RESIZE_MODE_ZOOM else androidx.media3.ui.AspectRatioFrameLayout.RESIZE_MODE_FIT})
                        else {
                            if(post!=null) Box(Modifier.fillMaxSize().drawWithContent{
                                wall.record{this@drawWithContent.drawContent()};drawLayer(wall)
                            }.background(P.chatBg)){ChatWallBackground(post.chat)}
                            StoryPhotoCanvas(uri,design,drawing,Modifier.fillMaxSize(),post!=null)
                        }
                        StoryLayerCanvas(layers,!drawing&&!cleanPreview&&!heldPreview,Modifier.fillMaxSize())
                    }
                }
            }
            if(!heldPreview)Row(Modifier.align(Alignment.TopEnd).padding(8.dp),horizontalArrangement=Arrangement.spacedBy(5.dp)){RoundIcon(if(cleanPreview)Icons.Filled.VisibilityOff else Icons.Filled.Visibility,size=36.dp,tint=Color.White,bg=Color.Black.copy(alpha=.45f)){layers.clear();cleanPreview=!cleanPreview};if(!cleanPreview)RoundIcon(Icons.Filled.Close,size=36.dp,tint=Color.White,bg=Color.Black.copy(alpha=.45f)){onRetake()}}
            if (!cleanPreview&&!heldPreview&&isVideo) RoundIcon(if (muted) Icons.AutoMirrored.Filled.VolumeOff else Icons.AutoMirrored.Filled.VolumeUp, tint = Color.White, bg = Color.Black.copy(alpha = 0.4f),
                modifier = Modifier.align(Alignment.TopStart).padding(10.dp)) { muted = !muted }
        }
        if(!cleanPreview&&!heldPreview)Column(Modifier.fillMaxWidth().padding(horizontal=6.dp),verticalArrangement=Arrangement.spacedBy(4.dp)){
        if(layers.selected!=null)StoryLayerToolbar(layers)
        else if(layers.editing==null){
        if (isVideo) {
            StoryVideoTools(videoOptions,duration,uri,onSeek={s->player?.seekTo((s*1000).toLong())},onSave={
                if(!busy){busy=true;scope.launch{
                    videoOptions.layers.clear();videoOptions.layers.addAll(layers.layers);videoOptions.title="";videoOptions.sticker=""
                    val saved=withContext(Dispatchers.IO){StoryVideoDraft.save(ctx,AppModel.myId,uri,videoOptions,caption,muted)}
                    busy=false
                    if(saved){AppModel.say("Черновик сохранён");onClose()}else AppModel.say("Не удалось сохранить черновик")
                }}
            })
        }
        Row(Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()),horizontalArrangement=Arrangement.spacedBy(7.dp),verticalAlignment=Alignment.CenterVertically){
            StoryEditorTool(Icons.Filled.AspectRatio,"Кадр",Modifier.width(58.dp)){toggleFrame()}
            StoryEditorTool(Icons.Filled.TextFields,"Текст",Modifier.width(58.dp)){layers.add();drawing=false}
            StoryEditorTool(Icons.Filled.EmojiEmotions,"Стикеры",Modifier.width(58.dp)){tool="stickers";drawing=false}
            if(isVideo) StoryEditorTool(Icons.Filled.MusicNote,"Музыка",Modifier.width(58.dp)){musicPicker.launch(arrayOf("audio/*"))}
            if(!isVideo){
                StoryEditorTool(Icons.Filled.Filter,"Фильтры",Modifier.width(58.dp)){tool="filters"}
                StoryEditorTool(if(drawing)Icons.Filled.Check else Icons.Filled.Edit,if(drawing)"Готово" else "Рисовать",Modifier.width(58.dp)){layers.clear();drawing=!drawing}
                if(drawing) StoryEditorTool(Icons.Filled.Undo,"Отменить",Modifier.width(58.dp)){if(design.strokes.isNotEmpty())design.strokes.removeAt(design.strokes.lastIndex)}
                StoryEditorTool(Icons.Filled.Refresh,"Сброс",Modifier.width(58.dp)){design.zoom=1f;design.angle=0f;design.offset=Offset.Zero}
            }
        }
        Spacer(Modifier.height(4.dp))
        Box(Modifier.fillMaxWidth().clip(RoundedCornerShape(22.dp)).background(Color(0xFF292929)).border(1.dp,Color.White.copy(alpha=.12f),RoundedCornerShape(22.dp)).padding(horizontal=15.dp,vertical=9.dp)) {
            if (caption.isEmpty()) Text("Добавить подпись…", color = Color.White.copy(alpha = 0.70f))
            BasicTextField(caption, { caption = it.take(300) }, textStyle = TextStyle(color = Color.White, fontSize = 16.sp), cursorBrush = SolidColor(Color.White), maxLines = 2, modifier = Modifier.fillMaxWidth())
        }
        Row(verticalAlignment = Alignment.CenterVertically) {
            Spacer(Modifier.weight(1f))
            Row(Modifier.clip(RoundedCornerShape(22.dp)).background(Brush.linearGradient(listOf(Color(0xFF9573EF),Color(0xFF7653DB)))).bouncy { layers.clear();drawing=false;share = true }.padding(horizontal = 20.dp, vertical = 12.dp), verticalAlignment = Alignment.CenterVertically) {
                Text("ДАЛЕЕ", color = Color.White, fontWeight = FontWeight.Bold)
                Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, null, tint = Color.White, modifier = Modifier.size(20.dp))
            }
        }
        }
        }
    }
    if(creative)LumoAlert(onDismissRequest={creative=false},title={Text("Добавить на историю")},text={Row(horizontalArrangement=Arrangement.spacedBy(8.dp)){StoryEditorTool(Icons.Filled.TextFields,"Текст",Modifier.weight(1f)){creative=false;layers.add();drawing=false};StoryEditorTool(Icons.Filled.EmojiEmotions,"Стикеры",Modifier.weight(1f)){creative=false;tool="stickers"};if(isVideo)StoryEditorTool(Icons.Filled.MusicNote,"Музыка",Modifier.weight(1f)){creative=false;musicPicker.launch(arrayOf("audio/*"))}}},confirmButton={TextButton(onClick={creative=false}){Text("Закрыть")}})
    if(tool.isNotEmpty()) StoryToolDialog(tool,design,onSticker={e->if(e!="×"){layers.add(e,true);drawing=false}}){tool=""}
    androidx.compose.animation.AnimatedVisibility(share, enter = androidx.compose.animation.slideInVertically { it / 3 } + androidx.compose.animation.fadeIn(),
        exit = androidx.compose.animation.slideOutVertically { it } + androidx.compose.animation.fadeOut()) {
        StoryShareScreen(st, busy, onBack = { share = false }) {
            busy = true
            scope.launch {
                if(post!=null && (kotlin.math.abs(design.offset.x)>=.5f||kotlin.math.abs(design.offset.y)>=.5f)){
                    AppModel.say("Переместите пост ближе к центру");busy=false;share=false;return@launch
                }
                val wallpaper=if(post==null)null else try{wall.toImageBitmap().asAndroidBitmap().copy(Bitmap.Config.ARGB_8888,false)}catch(e:Exception){AppModel.say("Не удалось подготовить фон");busy=false;return@launch}
                var exported:java.io.File?=null
                var thumb:ByteArray?=null
                val ok = if(isVideo) {
                    try{
                        videoOptions.layers.clear();videoOptions.layers.addAll(layers.layers);videoOptions.title="";videoOptions.sticker=""
                        exported=StoryVideoExport.render(ctx,uri,videoOptions,muted)
                        val file=exported ?: error("Экспорт не завершён")
                        val result=withContext(Dispatchers.IO){
                            val seconds=storyDuration(ctx,android.net.Uri.fromFile(file))
                            if(file.length()>50L*1024*1024 || seconds>60.5 || seconds<=0) error("Итоговая история должна быть до 60 секунд и 50 МБ")
                            thumb=storyVideoCover(ctx,android.net.Uri.fromFile(file),videoOptions.cover)
                            Triple(file.readBytes(),"mp4","video/mp4") to jsonOf("dur" to seconds)
                        }
                        result
                    }catch(e:Exception){AppModel.say(e.message ?: "Не удалось подготовить видео");busy=false;exported?.delete();return@launch}
                    finally{exported?.delete()}
                } else withContext(Dispatchers.IO){
                    val raw=MediaUtil.read(ctx,uri) ?: return@withContext null
                    (if(post!=null)raw else MediaUtil.jpeg(raw)?.first)?.let{
                        val rendered=design.render(it,layers.layers.toList(),wallpaper) ?: return@withContext null
                        Triple(rendered,"jpg","image/jpeg") to jsonOf("w" to 720,"h" to 1280)
                    }
                }
                if(ok==null){AppModel.say("Не удалось открыть файл");busy=false;return@launch}
                if(ok.first.first.size>50*1024*1024){AppModel.say("Файл больше 50 МБ");busy=false;return@launch}
                val meta=ok.second
                if(post!=null)meta.put("repost",jsonOf("chat" to post.chat,"message" to post.mid,"x" to .5f+design.offset.x,"y" to .5f+design.offset.y,"w" to (556f/720)*design.zoom,"h" to post.height*design.zoom,"angle" to design.angle))
                if(!st.shots)meta.put("noshot",true)
                val (aud, allow) = st.resolve()
                val done = AppModel.addStory(if (isVideo) "video" else "image", ok.first.first, ok.first.second, ok.first.third, caption.trim(), meta, st.hours, aud, allow, st.pinned, thumb)
                busy = false
                if (done) { if(restoredDraft!=null)StoryVideoDraft.remove(ctx,AppModel.myId);onClose() }
            }
        }
    }
}

// ---------------- QR-коды ----------------

fun qrBitmap(text: String, size: Int = 720): Bitmap {
    val m = QRCodeWriter().encode(text, BarcodeFormat.QR_CODE, size, size, mapOf(EncodeHintType.MARGIN to 2, EncodeHintType.ERROR_CORRECTION to com.google.zxing.qrcode.decoder.ErrorCorrectionLevel.H))
    val px = IntArray(size * size) { i -> if (m.get(i % size, i / size)) AColor.BLACK else AColor.WHITE }
    return Bitmap.createBitmap(px, size, size, Bitmap.Config.ARGB_8888)
}

private val QR_BG: List<List<Color>> = listOf(
    listOf(Color(0xFF6C5CE7), Color(0xFFA66CFF)),
    listOf(Color(0xFF0FB9B1), Color(0xFF2D98DA)),
    listOf(Color(0xFFFF6B9D), Color(0xFFFF9A5A)),
    listOf(Color(0xFF20BF6B), Color(0xFF0FB9B1)),
    listOf(Color(0xFF1E1F3B), Color(0xFF3B3F7A)),
    listOf(Color(0xFFF7B731), Color(0xFFFA8231)),
    listOf(Color(0xFFEB3B5A), Color(0xFF8854D0)),
    listOf(Color(0xFF45AAF2), Color(0xFFA5B1FF)),
    listOf(Color(0xFF26282a), Color(0xFF1c1e1f)),
    listOf(Color(0xFF35434b), Color(0xFF273238)),
    listOf(Color(0xFF545e73), Color(0xFF3f4656)),
    listOf(Color(0xFF70778a), Color(0xFF545967)),
    listOf(Color(0xFF868993), Color(0xFF64666e)),
    listOf(Color(0xFF999ba3), Color(0xFF72747a)),
    listOf(Color(0xFFa43d60), Color(0xFF7b2d48)),
    listOf(Color(0xFFc13e64), Color(0xFF902e4b)),
    listOf(Color(0xFFbc424a), Color(0xFF8d3137)),
    listOf(Color(0xFFc75441), Color(0xFF953f30)),
    listOf(Color(0xFFb65a41), Color(0xFF884330)),
    listOf(Color(0xFFae673a), Color(0xFF824d2b)),
    listOf(Color(0xFFa25a30), Color(0xFF794324)),
    listOf(Color(0xFFac5035), Color(0xFF813c27)),
    listOf(Color(0xFFa96d20), Color(0xFF7e5118)),
    listOf(Color(0xFFa18024), Color(0xFF78601b)),
    listOf(Color(0xFF89812e), Color(0xFF666022)),
    listOf(Color(0xFF6d8134), Color(0xFF516027)),
    listOf(Color(0xFF5d873b), Color(0xFF45652c)),
    listOf(Color(0xFF4c8c42), Color(0xFF396931)),
    listOf(Color(0xFF358754), Color(0xFF27653f)),
    listOf(Color(0xFF368879), Color(0xFF28665a)),
    listOf(Color(0xFF317888), Color(0xFF245a66)),
    listOf(Color(0xFF34678c), Color(0xFF274d69)),
    listOf(Color(0xFF435b88), Color(0xFF324466)),
    listOf(Color(0xFF505781), Color(0xFF3c4160)),
    listOf(Color(0xFF635687), Color(0xFF4a4065)),
    listOf(Color(0xFF79578a), Color(0xFF5a4167)),
    listOf(Color(0xFF8e5985), Color(0xFF6a4263)),
    listOf(Color(0xFF975073), Color(0xFF713c56)),
)
private val QR_EMOJI = listOf("", "😘","😇","🥰","🤭","✨","🎉","😎","🔥","🥳","💜","🌟","😂","🤩","😍","🫶", "\u2764\uFE0F", "\uD83D\uDD25", "\u2B50", "\uD83D\uDE0E", "\uD83C\uDF89", "\uD83D\uDE80", "\uD83C\uDF08", "\uD83D\uDC8E", "\uD83C\uDF38", "\uD83D\uDC7E", "\uD83C\uDFA7", "\uD83D\uDC31", "\uD83C\uDF40", "\u26A1", "\uD83E\uDD84")

private fun qrCardBitmap(link: String, name: String, user: String, bg: List<Color>, emoji: String): Bitmap {
    val w = 1080; val h = 1440
    val out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
    val c = android.graphics.Canvas(out)
    val paint = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG)
    paint.shader = android.graphics.LinearGradient(0f, 0f, w.toFloat(), h.toFloat(), bg[0].toArgb(), bg[1].toArgb(), android.graphics.Shader.TileMode.CLAMP)
    c.drawRect(0f, 0f, w.toFloat(), h.toFloat(), paint)
    paint.shader = null
    val symbols = emoji.split("|").filter { it.isNotBlank() }
    if (symbols.isNotEmpty()) {
        paint.textAlign = android.graphics.Paint.Align.CENTER
        for (row in 0..8) for (col in 0..5) {
            val n = row * 7 + col * 3
            paint.textSize = (42 + n % 3 * 12).toFloat()
            c.drawText(symbols[n % symbols.size], 65f + col * 200f, 60f + row * 185f, paint)
        }
    }
    paint.color = AColor.WHITE
    val card = android.graphics.RectF(140f, 300f, w - 140f, 1140f)
    c.drawRoundRect(card, 96f, 96f, paint)
    val qr = qrBitmap(link, 640)
    c.drawBitmap(qr, (w - 640) / 2f, 360f, null)
    paint.color = 0xFF14163A.toInt(); paint.textAlign = android.graphics.Paint.Align.CENTER
    paint.textSize = 48f; paint.typeface = android.graphics.Typeface.create(android.graphics.Typeface.DEFAULT, android.graphics.Typeface.BOLD)
    val label = "@${user.uppercase()}"
    if (paint.measureText(label) > 660f) paint.textSize *= 660f / paint.measureText(label)
    c.drawText(label, w / 2f, 1080f, paint)
    return out
}

@Composable
fun MyQRScreen(peer:ru.volshebnymir.lumo.core.Profile?=null, onClose: () -> Unit) {
    val p = P
    val ctx = LocalContext.current
    val me = peer ?: AppModel.me
    val link = if(peer==null) AppModel.profileLink else "https://lumomess.ru/#@" + peer.username
    val bmp = remember(link) { qrBitmap(link) }
    val pref = remember { ctx.getSharedPreferences("lumo_qr", 0) }
    var bg by remember { mutableIntStateOf(if(peer!=null) peer.color.coerceIn(0,QR_BG.lastIndex) else pref.getInt("bg", 8).coerceIn(0, QR_BG.size - 1)) }
    var emoji by remember { mutableStateOf(if(peer!=null) "✨" else pref.getString("emoji", "😘") ?: "") }
    val symbols = emoji.split("|").filter { it.isNotBlank() }
    fun toggleEmoji(item: String) {
        if (item.isEmpty()) { emoji = ""; return }
        val next = symbols.toMutableList()
        if (!next.remove(item)) { if (next.size >= 6) next.removeAt(0); next.add(item) }
        emoji = next.joinToString("|")
    }
    val winter = listOf("🎄","🍬","☕️","🎁","⛄️","🧸","🎅","🦌","🔔","🧦","⭐️","🕯️")
    var driftX by remember { mutableFloatStateOf(0f) }
    var driftY by remember { mutableFloatStateOf(0f) }
    val animatedX by androidx.compose.animation.core.animateFloatAsState(driftX, androidx.compose.animation.core.spring(0.78f, 180f), label = "qrX")
    val animatedY by androidx.compose.animation.core.animateFloatAsState(driftY, androidx.compose.animation.core.spring(0.78f, 180f), label = "qrY")
    LaunchedEffect(bg, emoji) { if(peer==null) pref.edit().putInt("bg", bg).putString("emoji", emoji).apply() }
    val c0 by androidx.compose.animation.animateColorAsState(QR_BG[bg][0], androidx.compose.animation.core.tween(450), label = "c0")
    val c1 by androidx.compose.animation.animateColorAsState(QR_BG[bg][1], androidx.compose.animation.core.tween(450), label = "c1")
    val saveScope = rememberCoroutineScope()
    var pendingSave by remember { mutableStateOf<Bitmap?>(null) }
    val saveDocument = rememberLauncherForActivityResult(ActivityResultContracts.CreateDocument("image/png")) { uri ->
        val bitmap = pendingSave
        pendingSave = null
        if (uri != null && bitmap != null) saveScope.launch {
            val ok = withContext(Dispatchers.IO) {
                runCatching { ctx.contentResolver.openOutputStream(uri)?.use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) } == true }.getOrDefault(false)
            }
            AppModel.say(if (ok) "QR-код сохранён" else "Не удалось сохранить QR-код")
        }
    }
    fun saveImage() {
        if (android.os.Build.VERSION.SDK_INT < 29) {
            pendingSave = qrCardBitmap(link, me?.name ?: "", me?.username ?: "", QR_BG[bg], emoji)
            saveDocument.launch("Lumo-QR.png")
            return
        }
        val palette = QR_BG[bg]; val chosen = emoji
        saveScope.launch {
            val ok = withContext(Dispatchers.IO) {
                val store = android.provider.MediaStore.Images.Media.EXTERNAL_CONTENT_URI
                val resolver = ctx.contentResolver
                var uri: android.net.Uri? = null
                try {
                    val values = android.content.ContentValues().apply {
                        put(android.provider.MediaStore.MediaColumns.DISPLAY_NAME, "Lumo-QR-${System.currentTimeMillis()}.png")
                        put(android.provider.MediaStore.MediaColumns.MIME_TYPE, "image/png")
                        put(android.provider.MediaStore.MediaColumns.RELATIVE_PATH, "Pictures/Lumo")
                        put(android.provider.MediaStore.MediaColumns.IS_PENDING, 1)
                    }
                    val target = resolver.insert(store, values) ?: error("No image destination")
                    uri = target
                    val bitmap = qrCardBitmap(link, me?.name ?: "", me?.username ?: "", palette, chosen)
                    check(resolver.openOutputStream(target)?.use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) } == true)
                    resolver.update(target, android.content.ContentValues().apply { put(android.provider.MediaStore.MediaColumns.IS_PENDING, 0) }, null, null)
                    true
                } catch (_: Exception) {
                    uri?.let { runCatching { resolver.delete(it, null, null) } }
                    false
                }
            }
            AppModel.say(if (ok) "QR-код сохранён" else "Не удалось сохранить QR-код")
        }
    }
    fun shareImage() {
        runCatching {
            val f = java.io.File(ctx.cacheDir, "lumo-qr.png")
            f.outputStream().use { qrCardBitmap(link, me?.name ?: "", me?.username ?: "", QR_BG[bg], emoji).compress(Bitmap.CompressFormat.PNG, 100, it) }
            val u = androidx.core.content.FileProvider.getUriForFile(ctx, ctx.packageName + ".files", f)
            ctx.startActivity(android.content.Intent.createChooser(android.content.Intent(android.content.Intent.ACTION_SEND).setType("image/png")
                .putExtra(android.content.Intent.EXTRA_STREAM, u).addFlags(android.content.Intent.FLAG_GRANT_READ_URI_PERMISSION), "Поделиться QR-кодом").addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK))
        }.onFailure { AppModel.say("Не удалось подготовить картинку") }
    }
    var panel by remember { mutableStateOf("") }
    var drag by remember { mutableStateOf(0f) }
    val amount by androidx.compose.animation.core.animateFloatAsState(if (panel.isEmpty()) 0f else 1f,
        androidx.compose.animation.core.spring(0.86f, 450f), label = "tray")
    val phase by androidx.compose.animation.core.rememberInfiniteTransition(label = "pattern").animateFloat(
        0f, 6.283185f, androidx.compose.animation.core.infiniteRepeatable(androidx.compose.animation.core.tween(8500,
            easing = androidx.compose.animation.core.LinearEasing)), label = "drift")
    BackHandler { if (panel.isNotEmpty()) panel = "" else onClose() }
    BoxWithConstraints(Modifier.fillMaxSize().background(Brush.linearGradient(listOf(c0,c1)))) {
        val width = maxWidth
        val height = maxHeight
        val tray = height * 0.39f
        val travel = with(androidx.compose.ui.platform.LocalDensity.current) { tray.toPx() }
        val progress = (amount - drag / travel).coerceIn(0f,1f)
        val card = minOf(width * 0.74f, height * 0.45f, 360.dp)
        Box(Modifier.fillMaxSize().clipToBounds()
            .clickable(remember { MutableInteractionSource() }, null) { panel = "" }
            .pointerInput(panel) {
                if (panel.isEmpty()) detectDragGestures(
                    onDragEnd = { driftX = 0f; driftY = 0f },
                    onDragCancel = { driftX = 0f; driftY = 0f }
                ) { change, delta ->
                    change.consume()
                    driftX = (driftX + delta.x * .55f).coerceIn(-100.dp.toPx(), 100.dp.toPx())
                    driftY = (driftY + delta.y * .55f).coerceIn(-100.dp.toPx(), 100.dp.toPx())
                }
            }) {
            if (symbols.isNotEmpty()) {
                val paint = remember { android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply { textAlign = android.graphics.Paint.Align.CENTER } }
                androidx.compose.foundation.Canvas(Modifier.fillMaxSize()) {
                    val step = (size.width / 5f).coerceAtLeast(43.dp.toPx())
                    val native = drawContext.canvas.nativeCanvas
                    for (row in -2..(size.height / step).toInt()+2) for (col in -2..6) {
                        val n = kotlin.math.abs(row * 7 + col * 3)
                        val shift = kotlin.math.sin(phase + row + col) * 4.dp.toPx()
                        val x = step * (col + .25f) + shift + animatedX * .75f
                        val y = step * (row + .22f) + shift + animatedY * .75f
                        paint.textSize = step * (.28f + (n % 3) * .07f)
                        native.drawText(symbols[n % symbols.size], x, y, paint)
                        paint.textSize = step * .20f
                        native.drawText(symbols[(n+1) % symbols.size], x + step/2 - animatedX*.28f, y + step/2 - animatedY*.28f, paint)
                    }
                }
            }
        }
        Column(Modifier.align(Alignment.Center).offset(y = -height * (0.035f + 0.125f * progress))
            .width(card).clip(RoundedCornerShape(34.dp)).background(Color.White).padding(card * 0.1f),
            horizontalAlignment = Alignment.CenterHorizontally) {
            Box(Modifier.fillMaxWidth().aspectRatio(1f), contentAlignment = Alignment.Center) {
                Image(bmp.asImageBitmap(), "QR", Modifier.fillMaxSize())
                val pulse = remember { androidx.compose.animation.core.Animatable(0.9f) }
                LaunchedEffect(pulse) {
                    pulse.animateTo(1f, androidx.compose.animation.core.infiniteRepeatable(
                        androidx.compose.animation.core.tween<Float>(1150), androidx.compose.animation.core.RepeatMode.Reverse))
                }
                Box(Modifier.fillMaxWidth(0.16f).aspectRatio(1f).background(Color.White, CircleShape).padding(2.dp)) {
                    Image(androidx.compose.ui.res.painterResource(ru.volshebnymir.lumo.R.drawable.ic_launcher_fg), null,
                        Modifier.fillMaxSize().graphicsLayer { scaleX = pulse.value; scaleY = pulse.value }
                            .background(c0, CircleShape))
                }
            }
            Text("@" + me?.username.orEmpty().uppercase(), fontWeight = FontWeight.Bold, maxLines = 1,
                fontSize = 18.sp, color = Color(0xff27334c))
        }
        Row(Modifier.fillMaxWidth().statusBarsPadding().padding(12.dp), verticalAlignment = Alignment.CenterVertically) {
            RoundIcon(Icons.Filled.Close) { onClose() }
            Spacer(Modifier.weight(1f))
            if(peer!=null) Text(peer.name,color=Color.White,maxLines=1) else Text("Сканировать QR-код", color = p.text, modifier = Modifier.glassChip(CircleShape)
                .bouncy { onClose(); Ui.qrScan = true }.padding(14.dp))
        }
        if (panel.isEmpty()) {
            Row(Modifier.align(Alignment.BottomCenter).fillMaxWidth().navigationBarsPadding().padding(14.dp),
                horizontalArrangement = Arrangement.SpaceBetween) {
                RoundIcon(Icons.Filled.Share) { shareImage() }
                Row(Modifier.glassChip(CircleShape)) {
                    if(peer==null) Icon(Icons.Filled.Palette, "Цвета", tint = p.text, modifier = Modifier.size(48.dp).bouncy { panel = "Цвета" }.padding(12.dp))
                    if(peer==null) Icon(Icons.Filled.EmojiEmotions, "Эмодзи", tint = p.text, modifier = Modifier.size(48.dp).bouncy { panel = "Эмодзи" }.padding(12.dp))
                    Icon(Icons.Filled.Link, "Скопировать ссылку", tint = p.text, modifier = Modifier.size(44.dp).bouncy { copy(ctx,link); AppModel.say("Ссылка скопирована") }.padding(12.dp))
                }
                RoundIcon(Icons.Filled.FileDownload) { saveImage() }
            }
        }
        var shown by remember { mutableStateOf("Цвета") }
        LaunchedEffect(panel) { if (panel.isNotEmpty()) shown = panel }
        if (amount > 0.001f) {
            Column(Modifier.align(Alignment.BottomCenter).height(tray).fillMaxWidth().padding(horizontal = 6.dp)
                .graphicsLayer {
                    transformOrigin = androidx.compose.ui.graphics.TransformOrigin(0.5f,1f)
                    scaleX = 0.27f + 0.73f * progress
                    scaleY = 0.12f + 0.88f * progress
                    alpha = (progress * 4).coerceAtMost(1f)
                }.clip(RoundedCornerShape(26.dp)).background(p.panel).navigationBarsPadding()) {
                Text(shown, color = p.muted, textAlign = androidx.compose.ui.text.style.TextAlign.Center,
                    modifier = Modifier.fillMaxWidth().pointerInput(travel) {
                        detectVerticalDragGestures(onDragCancel = { drag = 0f }, onDragEnd = {
                            if (drag > travel * 0.25f) panel = ""
                            drag = 0f
                        }) { change, delta -> change.consume(); drag = (drag + delta).coerceIn(0f,travel) }
                    }.padding(12.dp))
                val colors = shown == "Цвета"
                val choices = (QR_EMOJI + winter).distinct()
                Column(Modifier.verticalScroll(rememberScrollState()).padding(8.dp)) {
                    val count = if (colors) QR_BG.size else choices.size
                    for (line in (0 until count).chunked(6)) {
                        Row {
                            for (i in line) {
                                Box(Modifier.size((width - 30.dp) / 6).padding(5.dp).clip(CircleShape)
                                    .then(if (colors) Modifier.background(Brush.linearGradient(QR_BG[i])) else Modifier)
                                    .border(2.dp, if (if (colors) i == bg else choices[i] in symbols || (choices[i].isEmpty() && symbols.isEmpty())) p.a1 else Color.Transparent,CircleShape)
                                    .bouncy { if (colors) bg = i else toggleEmoji(choices[i]) }, contentAlignment = Alignment.Center) {
                                    if (!colors) Text(choices[i].ifEmpty { "∅" }, color = p.text, fontSize = 24.sp)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
fun QRScanScreen(onClose: () -> Unit) {
    val ctx = LocalContext.current
    val owner = LocalLifecycleOwner.current
    val scope = rememberCoroutineScope()
    var granted by remember { mutableStateOf(ContextCompat.checkSelfPermission(ctx, android.Manifest.permission.CAMERA) == android.content.pm.PackageManager.PERMISSION_GRANTED) }
    val perm = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted = it; if (!it) { AppModel.say("Нужен доступ к камере"); onClose() } }
    LaunchedEffect(Unit) { if (!granted) perm.launch(android.Manifest.permission.CAMERA) }
    var done by remember { mutableStateOf(false) }
    BackHandler { onClose() }
    fun handle(code: String) {
        if (done) return
        val login = Regex("lmqr=([A-Za-z0-9_-]{16,64})").find(code)?.groupValues?.get(1)
        val user = Regex("#@([A-Za-z0-9_]{3,32})").find(code)?.groupValues?.get(1)
        if (login == null && user == null) return
        done = true
        onClose()
        // The scanner composition is disposed immediately on close.
        AppModel.scope.launch {
            if (login != null) { AppModel.say("Входим на компьютере…"); AppModel.approveQR(login) } else if (user != null) AppModel.openByUsername(user)
        }
    }
    Box(Modifier.fillMaxSize().background(Color.Black).clickable(remember { MutableInteractionSource() }, null) {}) {
        if (granted) {
            val exec = remember { Executors.newSingleThreadExecutor() }
            val pv = remember { PreviewView(ctx) }
            AndroidView({ pv }, Modifier.fillMaxSize())
            DisposableEffect(Unit) {
                val f = ProcessCameraProvider.getInstance(ctx)
                f.addListener({
                    val provider = f.get()
                    val preview = Preview.Builder().build().also { it.setSurfaceProvider(pv.surfaceProvider) }
                    val reader = QRCodeReader()
                    val an = ImageAnalysis.Builder().setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST).build()
                    an.setAnalyzer(exec) { img ->
                        try {
                            val pl = img.planes[0]
                            val buf = pl.buffer
                            val bytes = ByteArray(buf.remaining()).also { buf.get(it) }
                            val src = PlanarYUVLuminanceSource(bytes, pl.rowStride, img.height, 0, 0, img.width, img.height, false)
                            val r = runCatching { reader.decode(BinaryBitmap(HybridBinarizer(src))) }.getOrNull()
                            if (r != null) scope.launch { handle(r.text) }
                        } finally { img.close() }
                    }
                    runCatching { provider.unbindAll(); provider.bindToLifecycle(owner, CameraSelector.DEFAULT_BACK_CAMERA, preview, an) }
                }, ContextCompat.getMainExecutor(ctx))
                onDispose { runCatching { f.get().unbindAll() }; exec.shutdown() }
            }
        }
        Box(Modifier.align(Alignment.Center).size(250.dp).border(3.dp, Color.White, RoundedCornerShape(28.dp)))
        Column(Modifier.statusBarsPadding().fillMaxWidth().padding(10.dp)) {
            RoundIcon(Icons.Filled.Close, tint = Color.White, bg = Color.Black.copy(alpha = 0.4f)) { onClose() }
        }
        Text("Наведите на QR-код профиля или на код входа на сайте Lumo (на компьютере)", color = Color.White, textAlign = TextAlign.Center, fontWeight = FontWeight.SemiBold,
            modifier = Modifier.align(Alignment.BottomCenter).navigationBarsPadding().padding(30.dp))
    }
}


/** Кто увидит историю: все, только контакты, выбранные люди или все, кроме выбранных */
@Composable
fun StoryAudiencePicker(aud: String, allow: List<String>, onAud: (String) -> Unit, onAllow: (List<String>) -> Unit) {
    val p = P
    var dlg by remember { mutableStateOf(false) }
    Text("Кто увидит историю", color = p.muted, fontSize = 12.5.sp, modifier = Modifier.padding(top = 2.dp, bottom = 4.dp))
    Row(Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
        listOf("all" to "Все", "contacts" to "Контакты", "only" to "Выбранные", "except" to "Все, кроме…").forEach { (k, t) ->
            Pill(t, aud == k) { onAud(k); if ((k == "only" || k == "except")) dlg = true }
        }
    }
    val hint = when (aud) {
        "contacts" -> "Только люди из ваших контактов"
        "only" -> if (allow.isEmpty()) "Выберите, кто увидит историю" else "Увидят ${allow.size} чел. · нажмите, чтобы изменить"
        "except" -> if (allow.isEmpty()) "Выберите, от кого скрыть" else "Скрыто от ${allow.size} чел. · нажмите, чтобы изменить"
        else -> "Контакты и те, с кем у вас есть чат"
    }
    Text(hint, color = p.muted, fontSize = 12.5.sp, modifier = Modifier.padding(top = 6.dp).clickable(enabled = aud == "only" || aud == "except") { dlg = true })
    if (dlg) {
        var sel by remember { mutableStateOf(allow.toSet()) }
        val people = AppModel.contacts.toList()
        LumoAlert(
            onDismissRequest = { dlg = false },
            containerColor = p.panel,
            title = { Text(if (aud == "only") "Кто увидит" else "Скрыть от", color = p.text) },
            text = {
                if (people.isEmpty()) Text("В контактах пока никого", color = p.muted)
                else LazyColumn(Modifier.heightIn(max = 380.dp)) {
                    items(people) { id ->
                        val pr = AppModel.profiles[id]
                        Row(Modifier.fillMaxWidth().bouncy { sel = if (id in sel) sel - id else sel + id }.padding(vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                            Avatar(AppModel.displayName(id), pr?.avatarUrl, pr?.color ?: 0, 38.dp)
                            Text(AppModel.displayName(id), color = p.text, modifier = Modifier.weight(1f).padding(start = 10.dp), maxLines = 1, overflow = TextOverflow.Ellipsis)
                            Checkbox(id in sel, { sel = if (id in sel) sel - id else sel + id })
                        }
                    }
                }
            },
            confirmButton = { TextButton({ onAllow(sel.toList()); dlg = false }) { Text("Готово", color = p.a1) } },
            dismissButton = { TextButton({ dlg = false }) { Text("Отмена", color = p.muted) } },
        )
    }
}


private class StoryPhotoDesign {
    var text by mutableStateOf("")
    var sticker by mutableStateOf("")
    var textSize by mutableFloatStateOf(.065f)
    var textColor by mutableIntStateOf(0)
    var align by mutableIntStateOf(1)
    var filter by mutableIntStateOf(0)
    var fillFrame by mutableStateOf(true)
    var zoom by mutableFloatStateOf(1f)
    var angle by mutableFloatStateOf(0f)
    var offset by mutableStateOf(Offset.Zero)
    var textPos by mutableStateOf(Offset(.5f,.55f))
    var stickerPos by mutableStateOf(Offset(.5f,.30f))
    val strokes=mutableStateListOf<List<Offset>>()
    companion object {
        val colors=listOf(Color.White,Color.Black,Color(0xFFE6ADFF),Color(0xFFFFCC8C),Color(0xFFA6FFE6))
        fun saturation(i:Int)=listOf(1f,1.45f,0f,.65f)[i.coerceIn(0,3)]
    }
    fun render(data:ByteArray,layers:List<StoryLayer> = emptyList(),wallpaper:Bitmap?=null):ByteArray? {
        val src=if(android.os.Build.VERSION.SDK_INT>=28)runCatching{android.graphics.ImageDecoder.decodeBitmap(android.graphics.ImageDecoder.createSource(java.nio.ByteBuffer.wrap(data))){decoder,_,_->decoder.allocator=android.graphics.ImageDecoder.ALLOCATOR_SOFTWARE}}.getOrNull() ?: android.graphics.BitmapFactory.decodeByteArray(data,0,data.size) else android.graphics.BitmapFactory.decodeByteArray(data,0,data.size)
        if(src==null)return null
        val out=Bitmap.createBitmap(720,1280,Bitmap.Config.ARGB_8888)
        try {
            val c=android.graphics.Canvas(out);c.drawColor(AColor.BLACK)
            val sx=720f/src.width;val sy=1280f/src.height;val k=(if(fillFrame)maxOf(sx,sy)else minOf(sx,sy))*zoom;val w=src.width*k;val h=src.height*k
            val paint=android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG or android.graphics.Paint.FILTER_BITMAP_FLAG)
            paint.colorFilter=android.graphics.ColorMatrixColorFilter(android.graphics.ColorMatrix().apply{setSaturation(saturation(filter))})
            val soft=Bitmap.createBitmap(18,32,Bitmap.Config.ARGB_8888);val bg=android.graphics.Canvas(soft);val bk=maxOf(18f/src.width,32f/src.height);val bw=src.width*bk;val bh=src.height*bk
            bg.drawBitmap(src,null,android.graphics.RectF((18-bw)/2,(32-bh)/2,(18+bw)/2,(32+bh)/2),paint)
            paint.colorFilter=null;c.drawBitmap(soft,null,android.graphics.RectF(0f,0f,720f,1280f),paint);soft.recycle();c.drawColor(0x47000000)
            wallpaper?.let{c.drawBitmap(it,null,android.graphics.RectF(0f,0f,720f,1280f),paint)}
            paint.colorFilter=android.graphics.ColorMatrixColorFilter(android.graphics.ColorMatrix().apply{setSaturation(saturation(filter))})
            c.save();c.translate(720*(.5f+offset.x),1280*(.5f+offset.y));c.rotate(angle);c.drawBitmap(src,null,android.graphics.RectF(-w/2,-h/2,w/2,h/2),paint);c.restore()
            paint.colorFilter=null;paint.color=AColor.WHITE;paint.style=android.graphics.Paint.Style.STROKE;paint.strokeWidth=7f;paint.strokeCap=android.graphics.Paint.Cap.ROUND;paint.strokeJoin=android.graphics.Paint.Join.ROUND
            strokes.toList().forEach { line -> if(line.size>1){val path=android.graphics.Path().apply{moveTo(line[0].x*720,line[0].y*1280);line.drop(1).forEach{lineTo(it.x*720,it.y*1280)}};c.drawPath(path,paint)} }
            if(text.isNotBlank()){
                val tp=android.text.TextPaint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply { color=colors[textColor].toArgb();textSize=this@StoryPhotoDesign.textSize*720;typeface=android.graphics.Typeface.create("sans-serif",android.graphics.Typeface.BOLD);setShadowLayer(6f,0f,2f,0x99000000.toInt()) }
                val t=text.take(300);val tw=619
                val layout=android.text.StaticLayout.Builder.obtain(t,0,t.length,tp,tw).setAlignment(listOf(android.text.Layout.Alignment.ALIGN_NORMAL,android.text.Layout.Alignment.ALIGN_CENTER,android.text.Layout.Alignment.ALIGN_OPPOSITE)[align]).setMaxLines(12).build()
                c.save();c.translate((textPos.x*720-tw/2f).coerceIn(0f,720f-tw),(textPos.y*1280-layout.height/2f).coerceIn(0f,(1280f-layout.height).coerceAtLeast(0f)));layout.draw(c);c.restore()
            }
            if(sticker.isNotBlank()){
                val e=android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply{textSize=100f;textAlign=android.graphics.Paint.Align.CENTER}
                c.drawText(sticker,stickerPos.x*720,stickerPos.y*1280-(e.ascent()+e.descent())/2,e)
            }
            val overlay=StoryLayer.composite(layers)
            c.drawBitmap(overlay,0f,0f,null);overlay.recycle()
            return java.io.ByteArrayOutputStream().use{out.compress(Bitmap.CompressFormat.JPEG,88,it);it.toByteArray()}
        } finally {src.recycle();out.recycle()}
    }
}
@Composable
private fun StoryPhotoCanvas(uri:android.net.Uri,design:StoryPhotoDesign,drawing:Boolean,modifier:Modifier,repost:Boolean) {
    BoxWithConstraints(modifier.clip(RoundedCornerShape(20.dp)).background(if(repost)Color.Transparent else Color.Black)) {
        val w=maxWidth;val h=maxHeight
        val matrix=remember(design.filter){ColorMatrix().apply{setToSaturation(StoryPhotoDesign.saturation(design.filter))}}
        if(!repost) AsyncImage(uri,null,Modifier.fillMaxSize().blur(24.dp),contentScale=ContentScale.Crop,colorFilter=ColorFilter.colorMatrix(matrix))
        if(!repost) Box(Modifier.fillMaxSize().background(Color.Black.copy(alpha=.28f)))
        AsyncImage(uri,null,Modifier.fillMaxSize().graphicsLayer{scaleX=design.zoom;scaleY=design.zoom;rotationZ=design.angle;translationX=design.offset.x*size.width;translationY=design.offset.y*size.height},contentScale=if(design.fillFrame)ContentScale.Crop else ContentScale.Fit,colorFilter=ColorFilter.colorMatrix(matrix))
        Canvas(Modifier.fillMaxSize()){
            design.strokes.forEach{line->line.zipWithNext().forEach{(p,q)->drawLine(Color.White,Offset(p.x*size.width,p.y*size.height),Offset(q.x*size.width,q.y*size.height),strokeWidth=size.width*7/720,cap=StrokeCap.Round)}}
        }
        if(design.text.isNotBlank()){
            Text(design.text.take(300),color=StoryPhotoDesign.colors[design.textColor],fontSize=(w.value*design.textSize).sp,fontWeight=FontWeight.Bold,textAlign=listOf(TextAlign.Start,TextAlign.Center,TextAlign.End)[design.align],
                modifier=Modifier.align(Alignment.TopStart).offset(x=(w.value*(design.textPos.x-.43f)).coerceIn(0f,w.value*.14f).dp,y=(h.value*design.textPos.y-25f).dp).width(w*.86f)
                    .then(if(!drawing) Modifier.pointerInput(uri){detectDragGestures{change,drag->change.consume();design.textPos=Offset((design.textPos.x+drag.x/(w.toPx())).coerceIn(0f,1f),(design.textPos.y+drag.y/(h.toPx())).coerceIn(0f,1f))}} else Modifier))
        }
        if(design.sticker.isNotBlank()) Text(design.sticker,fontSize=(w.value*100/720).sp,modifier=Modifier.align(Alignment.TopStart).offset(x=(w.value*design.stickerPos.x-w.value*.075f).dp,y=(h.value*design.stickerPos.y-w.value*.09f).dp)
            .then(if(!drawing) Modifier.pointerInput(uri){detectDragGestures{change,drag->change.consume();design.stickerPos=Offset((design.stickerPos.x+drag.x/w.toPx()).coerceIn(0f,1f),(design.stickerPos.y+drag.y/h.toPx()).coerceIn(0f,1f))}} else Modifier))
        if(drawing) Box(Modifier.fillMaxSize().pointerInput(uri){
            var i=-1
            fun point(o:Offset)=Offset((o.x/size.width.coerceAtLeast(1)).coerceIn(0f,1f),(o.y/size.height.coerceAtLeast(1)).coerceIn(0f,1f))
            detectDragGestures(onDragStart={p->if(design.strokes.size<50){design.strokes.add(listOf(point(p)));i=design.strokes.lastIndex}else i=-1},onDragEnd={i=-1},onDragCancel={i=-1}){change,_->change.consume();if(i in design.strokes.indices && design.strokes[i].size<600)design.strokes[i]=design.strokes[i]+point(change.position)}
        })
    }
}
@Composable
private fun StoryEditorTool(icon:androidx.compose.ui.graphics.vector.ImageVector,title:String,modifier:Modifier,onClick:()->Unit){
    Column(modifier.bouncy(onClick).padding(vertical=4.dp),horizontalAlignment=Alignment.CenterHorizontally){
        Box(Modifier.size(42.dp).clip(RoundedCornerShape(15.dp)).background(Color.White.copy(alpha=.12f)),contentAlignment=Alignment.Center){Icon(icon,null,tint=Color.White,modifier=Modifier.size(22.dp))}
        Text(title,color=Color.White,fontSize=10.sp,maxLines=1)
    }
}
@Composable
private fun StoryToolDialog(tool:String,design:StoryPhotoDesign,onSticker:(String)->Unit,onClose:()->Unit){
    LumoAlert(onDismissRequest=onClose,title={Text(when(tool){"text"->"Текст истории";"stickers"->"Стикеры и эмоции";else->"Фильтры"})},text={
        Column(verticalArrangement=Arrangement.spacedBy(12.dp)){
            when(tool){
                "text"->{
                    androidx.compose.material3.OutlinedTextField(value=design.text,onValueChange={design.text=it.take(300)},label={Text("Напишите что-нибудь…")},maxLines=4)
                    Row(horizontalArrangement=Arrangement.spacedBy(8.dp)){StoryPhotoDesign.colors.forEachIndexed{i,c->Box(Modifier.size(32.dp).clip(CircleShape).background(c).border(if(design.textColor==i)3.dp else 1.dp,P.a1,CircleShape).bouncy{design.textColor=i})}}
                    androidx.compose.material3.Slider(value=design.textSize,onValueChange={design.textSize=it},valueRange=.045f.. .105f)
                    Row{listOf("Слева","Центр","Справа").forEachIndexed{i,t->TextButton(onClick={design.align=i}){Text(if(design.align==i)"✓ $t" else t)}}}
                }
                "stickers"->listOf("✨","🤍","🌙","❄️","☕","🎄","💜","⭐","🌸","🫶","🎁","🔥","🥰","🌈","×").chunked(5).forEach{row->Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween){row.forEach{e->Text(e,fontSize=27.sp,modifier=Modifier.bouncy{onSticker(e);onClose()}.padding(6.dp))}}}
                else->listOf("Оригинал","Яркий","Моно","Мягкий").forEachIndexed{i,t->TextButton(onClick={design.filter=i;onClose()}){Text(if(i==design.filter)"✓ $t" else t)}}
            }
        }
    },confirmButton={TextButton(onClick=onClose){Text("Готово")}})
}


/** Copy the video track only; never upload the sound after mute was requested. */
private fun silentStoryVideo(ctx:android.content.Context,uri:android.net.Uri):ByteArray? {
    val source=android.media.MediaExtractor()
    val file=java.io.File.createTempFile("lumo-silent-",".mp4",ctx.cacheDir)
    var muxer:android.media.MediaMuxer?=null
    var started=false
    try {
        source.setDataSource(ctx,uri,null)
        val index=(0 until source.trackCount).firstOrNull{source.getTrackFormat(it).getString(android.media.MediaFormat.KEY_MIME)?.startsWith("video/")==true}?:return null
        val format=source.getTrackFormat(index)
        source.selectTrack(index)
        val writer=android.media.MediaMuxer(file.absolutePath,android.media.MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        muxer=writer
        val rot=if(format.containsKey(android.media.MediaFormat.KEY_ROTATION))format.getInteger(android.media.MediaFormat.KEY_ROTATION) else 0
        if(rot in listOf(0,90,180,270))writer.setOrientationHint(rot)
        val out=writer.addTrack(format);writer.start();started=true
        val capacity=if(format.containsKey(android.media.MediaFormat.KEY_MAX_INPUT_SIZE))format.getInteger(android.media.MediaFormat.KEY_MAX_INPUT_SIZE).coerceIn(1024*1024,24*1024*1024) else 12*1024*1024
        val bytes=java.nio.ByteBuffer.allocateDirect(capacity)
        val info=android.media.MediaCodec.BufferInfo()
        var firstTime=-1L
        while(true){
            bytes.clear()
            val n=source.readSampleData(bytes,0)
            if(n<0)break
            if(n>capacity)return null
            val t=source.sampleTime
            if(firstTime<0)firstTime=t
            info.set(0,n,(t-firstTime).coerceAtLeast(0L),if(source.sampleFlags and android.media.MediaExtractor.SAMPLE_FLAG_SYNC != 0) android.media.MediaCodec.BUFFER_FLAG_KEY_FRAME else 0)
            writer.writeSampleData(out,bytes,info)
            if(!source.advance())break
        }
        writer.stop();started=false;writer.release();muxer=null
        return file.takeIf{it.length()>0 && it.length()<=50L*1024*1024}?.readBytes()
    }catch(_:Exception){return null}
    finally{runCatching{source.release()};runCatching{if(started)muxer?.stop();muxer?.release()};file.delete()}
}


@Composable
private fun StoryForwardPicker(story:StoryItem,onClose:()->Unit){
    val p=P;val scope=rememberCoroutineScope()
    var q by remember{mutableStateOf("")}
    var busy by remember{mutableStateOf(false)}
    var comment by remember{mutableStateOf("")}
    val picked=remember{mutableStateListOf<String>()}
    androidx.compose.ui.window.Dialog(onDismissRequest={if(!busy)onClose()},properties=androidx.compose.ui.window.DialogProperties(usePlatformDefaultWidth=false)){
        Column(Modifier.fillMaxWidth().fillMaxHeight(.85f).clip(RoundedCornerShape(26.dp)).background(p.bg).padding(16.dp),verticalArrangement=Arrangement.spacedBy(10.dp)){
            Row(verticalAlignment=Alignment.CenterVertically){Text("Переслать историю",color=p.text,fontSize=21.sp,fontWeight=FontWeight.Bold,modifier=Modifier.weight(1f));RoundIcon(Icons.Filled.Close){if(!busy)onClose()}}
            SearchBox(q,{q=it},Modifier.fillMaxWidth())
            Text("Получатели смогут открыть историю, только если она им доступна.",color=p.muted,fontSize=12.sp)
            LazyColumn(Modifier.weight(1f)){
                items(AppModel.chats.filter{it.canPost && (q.isBlank()||it.displayName.contains(q,true))},key={it.id}){c->
                    Row(Modifier.fillMaxWidth().bouncy{if(!busy){if(c.id in picked)picked.remove(c.id)else picked.add(c.id)}}.padding(vertical=9.dp),verticalAlignment=Alignment.CenterVertically){
                        Avatar(c.displayName,c.displayAvatar,c.displayColor,44.dp);Spacer(Modifier.width(12.dp));Text(c.displayName,color=p.text,modifier=Modifier.weight(1f))
                        Icon(if(c.id in picked)Icons.Filled.CheckCircle else Icons.Filled.RadioButtonUnchecked,null,tint=if(c.id in picked)p.a1 else p.muted)
                    }
                }
            }
            SearchBox(comment,{comment=it},Modifier.fillMaxWidth())
            GradientButton("Переслать · ${picked.size}",loading=busy,enabled=picked.isNotEmpty()){busy=true;scope.launch{
                var count=0;for(cid in picked.toList())if(AppModel.shareStory(story,cid,comment))count++
                busy=false;if(count==picked.size){AppModel.say("История переслана");onClose()}else AppModel.say("Отправлено: $count из ${picked.size}")
            }}
        }
    }
}
