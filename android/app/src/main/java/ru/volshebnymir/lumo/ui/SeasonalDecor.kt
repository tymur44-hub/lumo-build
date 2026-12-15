package ru.volshebnymir.lumo.ui

import android.provider.Settings
import androidx.compose.animation.core.*
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.*
import androidx.compose.material3.Icon
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLifecycleOwner
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import ru.volshebnymir.lumo.core.RemoteConfig
import ru.volshebnymir.lumo.core.Tab
import kotlin.math.PI
import kotlin.math.sin

data class ServerDecorShape(val path:Path,val fill:Color?,val stroke:Color?,val width:Float,val opacity:Float)
private val serverDecorSlots=mapOf("header" to Size(360f,36f),"calls" to Size(40f,40f),"chats" to Size(40f,40f),
    "settings" to Size(40f,40f),"contacts" to Size(40f,40f),"edge_left" to Size(48f,25f),"edge_right" to Size(48f,25f))
private fun parseServerDecorArt(raw:org.json.JSONObject?):Map<String,List<ServerDecorShape>> {
    if(raw==null)return emptyMap()
    val result=mutableMapOf<String,List<ServerDecorShape>>()
    fun color(v:Any?):Color? {
        val s=v as? String ?: return null
        if(!Regex("#[0-9a-fA-F]{6}").matches(s))return null
        return s.drop(1).toLongOrNull(16)?.let{Color(0xFF000000L or it)}
    }
    for((slot,dims) in serverDecorSlots){
        val arr=raw.optJSONArray(slot)?:continue
        if(arr.length()>24)continue
        var budget=0;val out=mutableListOf<ServerDecorShape>()
        for(i in 0 until arr.length()){
            val shape=arr.optJSONObject(i)?:continue
            val commands=shape.optJSONArray("commands")?:continue
            if(commands.length() !in 2..48 || commands.optJSONArray(0)?.optString(0)!="M")continue
            budget+=commands.length();if(budget>192)break
            val fill=color(shape.opt("fill"));val stroke=color(shape.opt("stroke"))
            if(fill==null&&stroke==null)continue
            val path=Path();var good=true
            for(j in 0 until commands.length()){
                val c=commands.optJSONArray(j)
                if(c==null){good=false;break}
                val cmd=c.optString(0)
                val count=when(cmd){"M","L"->2;"Q"->4;"C"->6;"Z"->0;else->-1}
                if(count<0||c.length()!=count+1){good=false;break}
                val n=FloatArray(count)
                for(i2 in 0 until count){
                    val v=(c.opt(i2+1) as? Number)?.toFloat()
                    if(v==null||!v.isFinite()||v< -12f||v>(if(i2%2==0)dims.width else dims.height)+12f){good=false;break}
                    n[i2]=v
                }
                if(!good)break
                when(cmd){"M"->path.moveTo(n[0],n[1]);"L"->path.lineTo(n[0],n[1]);"Q"->path.quadraticBezierTo(n[0],n[1],n[2],n[3]);"C"->path.cubicTo(n[0],n[1],n[2],n[3],n[4],n[5]);"Z"->path.close()}
            }
            if(good){
                val w=(shape.opt("width") as? Number)?.toFloat()?.takeIf{it.isFinite()}?.coerceIn(.25f,4f)?:1f
                val o=(shape.opt("opacity") as? Number)?.toFloat()?.takeIf{it.isFinite()}?.coerceIn(0f,1f)?:1f
                out.add(ServerDecorShape(path,fill,stroke,w,o))
            }
        }
        if(out.isNotEmpty())result[slot]=out
    }
    return result
}
private fun DrawScope.drawServerDecor(slot:String,shapes:List<ServerDecorShape>){
    val dims=serverDecorSlots[slot]?:return
    scale(size.width/dims.width,size.height/dims.height,pivot=Offset.Zero){
        for(s in shapes){
            s.fill?.let{drawPath(s.path,it.copy(alpha=s.opacity))}
            s.stroke?.let{drawPath(s.path,it.copy(alpha=s.opacity),style=Stroke(s.width,cap=StrokeCap.Round,join=androidx.compose.ui.graphics.StrokeJoin.Round))}
        }
    }
}
private fun decorSlot(t:Tab)=when(t){Tab.Chats->"chats";Tab.Calls->"calls";Tab.Settings->"settings";Tab.Contacts->"contacts"}
@Composable
fun SeasonalEdge(slot:String,modifier:Modifier=Modifier){
    val m=activeDecor()?:return
    if(!m.dock)return
    if(m.custom)Canvas(modifier.requiredSize(43.dp,23.dp)){drawServerDecor(slot,m.art[slot].orEmpty())}
    else if(m.holiday)SeasonalSprig(if(slot=="edge_right")modifier.graphicsLayer{scaleX=-1f}else modifier)
}

// Data-only allowlist; old builds safely ignore the new config key.
data class DecorManifest(
    val preset: String, val header: Boolean, val dock: Boolean,
    val stories: Boolean, val gifts: Boolean, val motion: Boolean, val art:Map<String,List<ServerDecorShape>>
) {
    val holiday get() = preset == "golden_holiday"
    val custom get() = preset == "custom"
}
fun decorManifest(): DecorManifest? {
    val v = RemoteConfig.cfg.optJSONObject("app")?.optJSONObject("decorations") ?: return null
    if (v.optInt("version", 0) != 1 || v.opt("enabled") != true) return null
    val preset = v.optString("preset")
    if (preset !in listOf("golden_holiday", "celebration", "custom")) return null
    return DecorManifest(preset, v.optBoolean("header", true), v.optBoolean("dock", true),
        v.optBoolean("stories", true), v.optBoolean("gifts", true), v.optBoolean("motion", true),parseServerDecorArt(v.optJSONObject("art")))
}
fun activeDecor(): DecorManifest? = if (Look.decorEnabled) decorManifest() else null
private val gold = Color(0xFFFFD08A)
private val green = Color(0xFF698779)
private val bulbs = listOf(0xFFFFC147,0xFFFF646B,0xFF52E2A2,0xFFFFD36C,0xFF8C9DFF,0xFFFFB54C,0xFFFF7488,0xFF53DFB5,0xFFFFE07B,0xFFA393FF,0xFFFF8A70,0xFFFFCE68).map { Color(it) }

@Composable
private fun seasonalMotionAllowed(): Boolean {
    val ctx = LocalContext.current
    val owner = LocalLifecycleOwner.current
    var resumed by remember(owner) { mutableStateOf(owner.lifecycle.currentState.isAtLeast(Lifecycle.State.RESUMED)) }
    DisposableEffect(owner) {
        val observer = LifecycleEventObserver { _, _ -> resumed = owner.lifecycle.currentState.isAtLeast(Lifecycle.State.RESUMED) }
        owner.lifecycle.addObserver(observer)
        onDispose { owner.lifecycle.removeObserver(observer) }
    }
    val systemMotion = remember(ctx) { runCatching { Settings.Global.getFloat(ctx.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) > 0f }.getOrDefault(true) }
    return Look.decorMotion && systemMotion && resumed && activeDecor()?.motion == true
}

private fun DrawScope.star(x: Float, y: Float, r: Float, color: Color = gold) {
    val p = Path().apply {
        moveTo(x,y-r);quadraticBezierTo(x+.8f,y-.8f,x+r,y);quadraticBezierTo(x+.8f,y+.8f,x,y+r)
        quadraticBezierTo(x-.8f,y+.8f,x-r,y);quadraticBezierTo(x-.8f,y-.8f,x,y-r);close()
    }
    drawPath(p,color)
}
private fun DrawScope.lamp(x:Float,y:Float,c:Color,glow:Boolean) {
    if(glow) {
        drawCircle(c.copy(alpha=.10f),10f,Offset(x,y))
        drawOval(c.copy(alpha=.18f),Offset(x-7,y-8),Size(14f,16f))
    } else drawRect(green,Offset(x-2.2f,y-9),Size(4.4f,3.3f))
    drawOval(c.copy(alpha=if(glow)1f else .75f),Offset(x-4,y-6),Size(8f,12f))
    drawOval(Color.White.copy(alpha=.85f),Offset(x-1.6f,y-4.2f),Size(1.6f,3.3f))
}
private fun DrawScope.headerDrawing(holiday:Boolean, phase:Int = -1) {
    scale(size.width/360f,size.height/34f,pivot=Offset.Zero) {
        if(phase < 0) {
            if(holiday) {
                val path=Path().apply { moveTo(0f,4f);quadraticBezierTo(90f,20f,180f,4f);quadraticBezierTo(270f,20f,360f,4f) }
                drawPath(path,green,style=Stroke(width=1.25f,cap=StrokeCap.Round))
            }
            listOf(60f,180f,300f).forEach { star(it,if(holiday)27f else 17f,if(holiday)3.2f else 5f) }
        }
        if(holiday) bulbs.forEachIndexed { i,c ->
            if(phase < 0 || i%4==phase) {
                val x=14f+i*30.18f; val t=(x%180f)/180f
                lamp(x,14f+32f*t*(1f-t),c,phase>=0)
            }
        }
    }
}

@Composable
fun SeasonalHeader() {
    val m=activeDecor() ?: return
    if(!m.header||m.custom&&m.art["header"].isNullOrEmpty()) return
    val animate=seasonalMotionAllowed()
    Box(Modifier.fillMaxWidth().padding(horizontal=7.dp).height(34.dp)) {
        Canvas(Modifier.matchParentSize()) { if(m.custom)drawServerDecor("header",m.art["header"].orEmpty()) else headerDrawing(m.holiday) }
        if(m.holiday) {
            for(i in 0..3) {
                if(animate) {
                    val transition=rememberInfiniteTransition(label="seasonal-wave-$i")
                    val alpha=transition.animateFloat(.22f,1f,infiniteRepeatable(
                        animation=tween(2400,easing=FastOutSlowInEasing),
                        repeatMode=RepeatMode.Reverse,
                        initialStartOffset=StartOffset(i*1200,StartOffsetType.FastForward)),label="bulbs")
                    Canvas(Modifier.matchParentSize().graphicsLayer { this.alpha=alpha.value }) { headerDrawing(true,i) }
                } else Canvas(Modifier.matchParentSize().graphicsLayer { alpha=.86f }) { headerDrawing(true,i) }
            }
        }
    }
}

@Composable
fun SeasonalSprig(modifier:Modifier=Modifier) {
    Canvas(modifier.requiredSize(43.dp,23.dp)) {
        scale(size.width/48f,size.height/25f,pivot=Offset.Zero) {
            drawLine(green,Offset(3f,22f),Offset(44f,5f),1.5f,StrokeCap.Round)
            val a=listOf(12f,17f,9f,7f,16f,14f,15f,3f,22f,11f,25f,2f,28f,10f,36f,3f,15f,15f,27f,20f,21f,12f,33f,16f,27f,9f,39f,11f)
            a.chunked(4).forEach { drawLine(Color(0xFF4EAF86),Offset(it[0],it[1]),Offset(it[2],it[3]),2f,StrokeCap.Round) }
            drawCircle(Color(0xFFF17477),2.8f,Offset(25f,14f))
            drawCircle(Color(0xFFE1AE57),2.4f,Offset(31f,16f))
            drawCircle(Color(0xFFF18F85),2.1f,Offset(29f,9f))
            star(43f,17f,3.8f)
        }
    }
}

private fun DrawScope.dockArt(tab:Tab,holiday:Boolean, progress:Float) {
    scale(size.width/40f,size.height/40f,pivot=Offset.Zero) {
        if(!holiday||tab==Tab.Contacts) { star(33f,8f,4f);return@scale }
        when(tab) {
            Tab.Chats -> {
                val wire=Path().apply { moveTo(5f,8f);quadraticBezierTo(20f,15f,35f,8f) }
                drawPath(wire,green,style=Stroke(width=1.1f))
                for(i in 0..4) {
                    val x=8f+i*5.6f;val t=(x-5f)/30f;val y=12.3f+14f*t*(1f-t)
                    val q=((progress-i*.075f-.03f)/.46f).coerceIn(0f,1f)
                    val intensity=sin(q*PI).toFloat().coerceIn(0f,1f)
                    if(intensity>.01f)drawCircle(bulbs[i].copy(alpha=.2f*intensity),5f,Offset(x,y))
                    drawOval(bulbs[i],Offset(x-1.9f,y-2.7f),Size(3.8f,5.4f))
                    drawOval(Color.White.copy(alpha=.8f),Offset(x-.8f,y-1.7f),Size(.8f,1.4f))
                }
                star(31f,4f,3.1f)
            }
            Tab.Calls -> {
                val arc=Path().apply {moveTo(23f,7f);quadraticBezierTo(30f,4f,35f,11f)}
                drawPath(arc,Color(0xFFE5B66E),style=Stroke(3f,cap=StrokeCap.Round))
                star(33f,18f,3.7f);star(27.5f,23f,1.8f)
            }
            else -> {
                val bow=Path().apply {moveTo(20f,8f);quadraticBezierTo(12f,-1f,10f,4f);quadraticBezierTo(6f,14f,20f,8f);quadraticBezierTo(28f,-1f,30f,4f);quadraticBezierTo(34f,14f,20f,8f);close()}
                drawPath(bow,Color(0xFFE5A56A));drawPath(bow,Color(0xFFA56C39),style=Stroke(.7f))
                drawRoundRect(gold,Offset(17.5f,5.5f),Size(5f,5f),cornerRadius=androidx.compose.ui.geometry.CornerRadius(1.5f,1.5f))
            }
        }
        if(progress>0f&&progress<1f) {
            val a=sin(progress*PI).toFloat().coerceIn(0f,1f)
            star(36f,5f,2.4f+1.5f*a,gold.copy(alpha=a))
        }
    }
}

@Composable
fun SeasonalTabIcon(tab:Tab,icon:ImageVector,selected:Boolean,tap:Int,tint:Color) {
    val m=activeDecor()
    val decorated=m?.let{it.dock&&(!it.custom||!it.art[decorSlot(tab)].isNullOrEmpty())}==true
    val animated=seasonalMotionAllowed()
    val phase=remember { Animatable(0f) }
    LaunchedEffect(tap,selected,decorated,animated) {
        phase.snapTo(0f)
        if(tap>0&&selected&&decorated&&animated) {
            phase.animateTo(1f,tween(980,easing=LinearEasing))
            phase.snapTo(0f)
        }
    }
    Box(Modifier.size(25.dp),contentAlignment=Alignment.Center) {
        if(decorated&&selected) Canvas(Modifier.requiredSize(38.dp)) {
            drawCircle(gold.copy(alpha=.08f));drawCircle(gold.copy(alpha=.47f),style=Stroke(1.dp.toPx()))
        }
        Icon(icon,null,tint=tint,modifier=Modifier.size(25.dp).graphicsLayer {
            val k=sin(phase.value*PI).toFloat()
            scaleX=1f+.065f*k;scaleY=scaleX;translationY=-2.dp.toPx()*k
            rotationZ=k*when(tab){Tab.Calls->-13f;Tab.Settings->24f;Tab.Chats->-7f;else->0f}
        })
        if(decorated&&m!=null) Canvas(Modifier.requiredSize(40.dp).graphicsLayer {
            val k=sin(phase.value*PI).toFloat()
            translationY=-2.dp.toPx()*k;rotationZ=-5f*k
        }) { if(m.custom)drawServerDecor(decorSlot(tab),m.art[decorSlot(tab)].orEmpty()) else dockArt(tab,m.holiday,phase.value) }
    }
}

@Composable
fun SeasonalSettings() {
    val m=decorManifest() ?: return
    val p=P
    Card {
        Text(if(m.holiday)"Golden Holiday" else if(m.custom)"Декор Lumo" else "Celebration",color=p.text,fontWeight=FontWeight.Bold,fontSize=16.sp,modifier=Modifier.padding(top=10.dp))
        Row(Modifier.fillMaxWidth().padding(vertical=4.dp),verticalAlignment=Alignment.CenterVertically) {
            Text("Декоративные детали",color=p.text,modifier=Modifier.weight(1f))
            Switch(Look.decorEnabled,{Look.decorEnabled=it;Look.save()})
        }
        Row(Modifier.fillMaxWidth().padding(bottom=6.dp),verticalAlignment=Alignment.CenterVertically) {
            Text("Плавные анимации",color=p.text,modifier=Modifier.weight(1f))
            Switch(Look.decorMotion,{Look.decorMotion=it;Look.save()},enabled=Look.decorEnabled&&m.motion)
        }
    }
}
