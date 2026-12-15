package ru.volshebnymir.lumo.ui

import android.graphics.Bitmap
import android.graphics.Canvas as ACanvas
import android.graphics.Color as AColor
import android.graphics.Paint
import android.graphics.Typeface
import android.text.TextPaint
import android.text.StaticLayout
import android.text.Layout
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.expandVertically
import androidx.compose.animation.shrinkVertically
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.gestures.detectTransformGestures
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalSoftwareKeyboardController
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import org.json.JSONObject
import org.json.JSONArray
import java.util.UUID
import kotlin.math.*

data class StoryLayer(
    val id:String=UUID.randomUUID().toString(),val text:String="Текст",val sticker:Boolean=false,
    val x:Float=.5f,val y:Float=.5f,val scale:Float=1f,val angle:Float=0f,val flipped:Boolean=false,
    val color:Int=0,val font:Int=0,val background:Boolean=false,val alignment:Int=1
){
    fun json()=JSONObject().put("id",id).put("text",text).put("sticker",sticker).put("x",x.toDouble()).put("y",y.toDouble())
        .put("scale",scale.toDouble()).put("angle",angle.toDouble()).put("flipped",flipped).put("color",color).put("font",font).put("background",background).put("alignment",alignment)
    fun bitmap():Bitmap{
        val p=TextPaint(Paint.ANTI_ALIAS_FLAG).apply{
            color=colors[this@StoryLayer.color.coerceIn(0,colors.lastIndex)].toArgb()
            textSize=if(sticker)100f else 46f
            typeface=if(sticker)Typeface.DEFAULT else when(font){1->Typeface.DEFAULT;2->Typeface.create("serif",Typeface.BOLD);3->Typeface.create("monospace",Typeface.BOLD);else->Typeface.DEFAULT_BOLD}
            setShadowLayer(4f,0f,2f,0x99000000.toInt())
        }
        val value=text.take(300).ifEmpty{" "}
        val w=if(sticker)152 else ceil(value.split('\n').maxOfOrNull{p.measureText(it)}?.toDouble() ?: 0.0).toInt().plus(28).coerceIn(105,570)
        val layout=StaticLayout.Builder.obtain(value,0,value.length,p,w-24)
            .setAlignment(listOf(Layout.Alignment.ALIGN_NORMAL,Layout.Alignment.ALIGN_CENTER,Layout.Alignment.ALIGN_OPPOSITE)[alignment.coerceIn(0,2)])
            .setMaxLines(12).build()
        val h=maxOf(if(sticker)135 else 68,layout.height+24)
        val bm=Bitmap.createBitmap(w,h,Bitmap.Config.ARGB_8888)
        val c=ACanvas(bm)
        if(background&&!sticker)c.drawRoundRect(0f,0f,w.toFloat(),h.toFloat(),18f,18f,Paint(Paint.ANTI_ALIAS_FLAG).apply{color=0x90000000.toInt()})
        c.translate(12f,(h-layout.height)/2f);layout.draw(c)
        return bm
    }
    companion object{
        val colors=listOf(Color.White,Color.Black,Color(0xFFE8B0FF),Color(0xFFFFCC80),Color(0xFF96FFD6),Color(0xFFFF5151),Color(0xFF55A5FF))
        fun from(j:JSONObject)=StoryLayer(
            id=j.optString("id").ifBlank{UUID.randomUUID().toString()},text=j.optString("text","Текст"),sticker=j.optBoolean("sticker"),
            x=j.optDouble("x",.5).toFloat().coerceIn(0f,1f),y=j.optDouble("y",.5).toFloat().coerceIn(0f,1f),
            scale=j.optDouble("scale",1.0).toFloat().coerceIn(.25f,4f),angle=j.optDouble("angle",0.0).toFloat(),
            flipped=j.optBoolean("flipped"),color=j.optInt("color").coerceIn(0,colors.lastIndex),font=j.optInt("font").coerceIn(0,3),
            background=j.optBoolean("background"),alignment=j.optInt("alignment",1).coerceIn(0,2)
        )
        fun composite(layers:List<StoryLayer>):Bitmap{
            val out=Bitmap.createBitmap(720,1280,Bitmap.Config.ARGB_8888)
            val c=ACanvas(out)
            val p=Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
            for(l in layers)if(l.text.isNotBlank()){
                val b=l.bitmap()
                c.save();c.translate(l.x*720,l.y*1280);c.rotate(l.angle);c.scale(l.scale*(if(l.flipped)-1f else 1f),l.scale)
                c.drawBitmap(b,-b.width/2f,-b.height/2f,p);c.restore();b.recycle()
            }
            return out
        }
    }
}

class StoryLayerState(initial:List<StoryLayer> = emptyList()){
    val layers=mutableStateListOf<StoryLayer>().apply{addAll(initial)}
    var selected by mutableStateOf<String?>(null)
    var editing by mutableStateOf<String?>(null)
    val active:StoryLayer? get()=layers.firstOrNull{it.id==selected}
    fun update(id:String,block:(StoryLayer)->StoryLayer){val i=layers.indexOfFirst{it.id==id};if(i>=0)layers[i]=block(layers[i])}
    fun add(text:String="Текст",sticker:Boolean=false){if(layers.size>=20)return;val l=StoryLayer(text=text,sticker=sticker,y=.43f+(layers.size%4)*.07f);layers.add(l);selected=l.id;editing=null}
    fun clear(){editing=null;selected=null}
    fun duplicate(){val l=active?:return;if(layers.size>=20)return;val copy=l.copy(id=UUID.randomUUID().toString(),x=(l.x+.05f).coerceAtMost(.95f),y=(l.y+.05f).coerceAtMost(.95f));layers.add(copy);selected=copy.id;editing=null}
    fun delete(){val id=selected;layers.removeAll{it.id==id};clear()}
    fun front(){val l=active?:return;layers.remove(l);layers.add(l)}
    fun back(){val l=active?:return;layers.remove(l);layers.add(0,l)}
}

@Composable
fun StoryLayerCanvas(state:StoryLayerState,enabled:Boolean,modifier:Modifier=Modifier){
    val haptic=androidx.compose.ui.platform.LocalHapticFeedback.current
    BoxWithConstraints(modifier.clip(RoundedCornerShape(20.dp))){
        val w=maxWidth;val h=maxHeight
        val density=LocalDensity.current
        val wp=with(density){w.toPx()}.coerceAtLeast(1f)
        val hp=with(density){h.toPx()}.coerceAtLeast(1f)
        if(enabled)Box(Modifier.fillMaxSize().pointerInput(Unit){detectTapGestures{state.clear()}})
        state.layers.toList().forEach{layer->
            key(layer.id){
                val selected=state.selected==layer.id
                val editing=state.editing==layer.id && !layer.sticker
                val focus=remember{FocusRequester()}
                val keyboard=LocalSoftwareKeyboardController.current
                val bitmap=remember(layer.text,layer.sticker,layer.color,layer.font,layer.background,layer.alignment){layer.bitmap()}
                val bw=(w.value*bitmap.width/720).dp
                val bh=(w.value*bitmap.height/720).dp
                val ew=if(editing)maxOf(bw,110.dp).coerceAtMost(w*.90f) else bw
                val eh=if(editing)maxOf(bh,48.dp) else bh
                Box(Modifier.offset(x=w*layer.x-ew/2,y=h*layer.y-eh/2).size(ew,eh)
                    .graphicsLayer{
                        val z=if(editing)1f else layer.scale
                        scaleX=z*(if(!editing&&layer.flipped)-1f else 1f);scaleY=z;rotationZ=if(editing)0f else layer.angle
                    }
                    .then(if(enabled&&!editing)Modifier.pointerInput(layer.id,wp,hp){
                        var rawX=Float.NaN;var rawY=Float.NaN
                        detectTransformGestures{_,pan,zoom,rot->
                            state.selected=layer.id;state.editing=null
                            state.update(layer.id){old->
                                val radians=old.angle*PI.toFloat()/180f
                                val px=pan.x*old.scale*(if(old.flipped)-1f else 1f)
                                val py=pan.y*old.scale
                                val dx=px*cos(radians)-py*sin(radians);val dy=px*sin(radians)+py*cos(radians)
                                if(rawX.isNaN()||kotlin.math.abs(rawX-old.x)>.03f)rawX=old.x;if(rawY.isNaN()||kotlin.math.abs(rawY-old.y)>.03f)rawY=old.y
                                rawX=(rawX+dx/wp).coerceIn(0f,1f);rawY=(rawY+dy/hp).coerceIn(0f,1f);val x=rawX;val y=rawY
                                val sx=if(kotlin.math.abs(x-.5f)*wp<7f).5f else x;val sy=if(kotlin.math.abs(y-.5f)*hp<7f).5f else y
                                if((sx==.5f&&old.x!=.5f)||(sy==.5f&&old.y!=.5f))haptic.performHapticFeedback(androidx.compose.ui.hapticfeedback.HapticFeedbackType.TextHandleMove)
                                old.copy(x=sx,y=sy,scale=(old.scale*zoom).coerceIn(.25f,4f),angle=(old.angle+rot)%360f)
                            }
                        }
                    }.pointerInput(layer.id){detectTapGestures(onTap={
                        if(state.selected==layer.id&&!layer.sticker)state.editing=layer.id
                        else{state.selected=layer.id;state.editing=null}
                    })} else Modifier)
                    .then(if(selected&&enabled)Modifier.border(1.dp,Color.White,RoundedCornerShape(4.dp))else Modifier),
                    contentAlignment=Alignment.Center){
                    if(editing){
                        val family=when(layer.font){2->FontFamily.Serif;3->FontFamily.Monospace;else->FontFamily.SansSerif}
                        BasicTextField(layer.text,{v->state.update(layer.id){it.copy(text=v.take(300))}},
                            modifier=Modifier.fillMaxWidth().background(Color.Black.copy(alpha=.35f)).padding(4.dp).focusRequester(focus),
                            textStyle=TextStyle(color=StoryLayer.colors[layer.color],fontSize=(w.value*46/720).coerceAtLeast(14f).sp,fontFamily=family,fontWeight=if(layer.font==1)FontWeight.Normal else FontWeight.Bold,textAlign=listOf(TextAlign.Start,TextAlign.Center,TextAlign.End)[layer.alignment]),
                            cursorBrush=SolidColor(Color.White),maxLines=12)
                        LaunchedEffect(layer.id){focus.requestFocus();keyboard?.show()}
                        DisposableEffect(Unit){onDispose{keyboard?.hide()}}
                    }else Image(bitmap.asImageBitmap(),null,Modifier.fillMaxSize(),contentScale=ContentScale.FillBounds)
                    if(selected&&!editing&&enabled){
                        listOf(Alignment.TopStart,Alignment.TopEnd,Alignment.BottomStart).forEach{corner->
                            Box(Modifier.align(corner).size(6.dp).clip(CircleShape).background(Color.White))
                        }
                        Box(Modifier.align(Alignment.BottomEnd).size(24.dp).clip(CircleShape).background(Color.White)
                            .pointerInput(layer.id){
                                var vx=0f;var vy=0f
                                detectDragGestures(onDragStart={
                                    vx=(with(density){bw.toPx()}/2).coerceAtLeast(10f)
                                    vy=(with(density){bh.toPx()}/2).coerceAtLeast(10f)
                                }){change,drag->
                                    change.consume()
                                    val oldLen=hypot(vx,vy).coerceAtLeast(10f)
                                    val oldAngle=atan2(vy,vx)
                                    val nx=vx+drag.x;val ny=vy+drag.y
                                    val ratio=hypot(nx,ny).coerceAtLeast(10f)/oldLen
                                    val delta=(atan2(ny,nx)-oldAngle)*180f/PI.toFloat()
                                    state.update(layer.id){it.copy(scale=(it.scale*ratio).coerceIn(.25f,4f),angle=(it.angle+delta)%360f)}
                                    vx=nx;vy=ny
                                }
                            },contentAlignment=Alignment.Center){Icon(Icons.Filled.OpenInFull,"Размер и поворот",tint=Color.Black,modifier=Modifier.size(14.dp))}
                    }
                }
            }
        }
    }
}
@Composable
fun StoryLayerToolbar(state:StoryLayerState){
    AnimatedVisibility(state.active!=null,enter=expandVertically()+fadeIn(),exit=shrinkVertically()+fadeOut()){
        val layer=state.active
        if(layer!=null){
            val id=layer.id
            var advanced by remember(id){mutableStateOf(false)}
            Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(Color(0xFF242432)).padding(6.dp),verticalArrangement=Arrangement.spacedBy(4.dp)){
                Row(Modifier.fillMaxWidth().padding(horizontal=4.dp),verticalAlignment=Alignment.CenterVertically){
                    Text(if(layer.sticker)"Стикер" else "Текст",color=Color.White.copy(alpha=.65f),fontSize=12.sp,modifier=Modifier.weight(1f))
                    LayerAction(if(advanced)Icons.Filled.KeyboardArrowDown else Icons.Filled.MoreHoriz,"Дополнительные инструменты"){advanced=!advanced}
                    Text(if(state.editing==id)"Готово" else "Снять выделение",color=Color.White,fontSize=12.sp,fontWeight=FontWeight.Bold,
                        modifier=Modifier.clip(CircleShape).background(if(state.editing==id)P.a1 else Color.Transparent).bouncy{if(state.editing==id)state.editing=null else state.clear()}.padding(horizontal=10.dp,vertical=6.dp))
                }
                if(!layer.sticker)Row(Modifier.horizontalScroll(rememberScrollState()),horizontalArrangement=Arrangement.spacedBy(7.dp),verticalAlignment=Alignment.CenterVertically){
                    LayerAction(Icons.Filled.Edit,"Изменить"){state.editing=id}
                    StoryLayer.colors.forEachIndexed{i,c->Box(Modifier.size(25.dp).clip(CircleShape).background(c).border(if(layer.color==i)2.dp else 1.dp,if(layer.color==i)P.a1 else Color.White.copy(alpha=.3f),CircleShape).clickable{state.update(id){it.copy(color=i)}})}
                    LayerAction(Icons.Filled.TextFields,"Шрифт"){state.update(id){it.copy(font=(it.font+1)%4)}}
                    LayerAction(Icons.Filled.FormatAlignCenter,"Выравнивание"){state.update(id){it.copy(alignment=(it.alignment+1)%3)}}
                    LayerAction(Icons.Filled.FormatColorFill,"Фон"){state.update(id){it.copy(background=!it.background)}}
                }
                if(advanced||layer.sticker)Row(Modifier.horizontalScroll(rememberScrollState()),horizontalArrangement=Arrangement.spacedBy(7.dp)){
                    LayerAction(Icons.Filled.ZoomOut,"Уменьшить"){state.update(id){it.copy(scale=(it.scale/1.15f).coerceAtLeast(.25f))}}
                    LayerAction(Icons.Filled.ZoomIn,"Увеличить"){state.update(id){it.copy(scale=(it.scale*1.15f).coerceAtMost(4f))}}
                    LayerAction(Icons.Filled.RotateLeft,"Повернуть влево"){state.update(id){it.copy(angle=it.angle-15f)}}
                    LayerAction(Icons.Filled.RotateRight,"Повернуть вправо"){state.update(id){it.copy(angle=it.angle+15f)}}
                    LayerAction(Icons.Filled.Flip,"Отразить"){state.update(id){it.copy(flipped=!it.flipped)}}
                    LayerAction(Icons.Filled.ContentCopy,"Копировать"){state.duplicate()}
                    LayerAction(Icons.Filled.KeyboardArrowUp,"На передний план"){state.front()}
                    LayerAction(Icons.Filled.KeyboardArrowDown,"На задний план"){state.back()}
                    LayerAction(Icons.Filled.Delete,"Удалить"){state.delete()}
                    LayerAction(Icons.Filled.Check,"Готово"){state.clear()}
                }
            }
        }
    }
}
@Composable
private fun LayerAction(icon:androidx.compose.ui.graphics.vector.ImageVector,title:String,action:()->Unit){
    Box(Modifier.size(37.dp,35.dp).clip(RoundedCornerShape(10.dp)).background(Color.White.copy(alpha=.09f)).bouncy(action),contentAlignment=Alignment.Center){Icon(icon,title,tint=Color.White,modifier=Modifier.size(19.dp))}
}
