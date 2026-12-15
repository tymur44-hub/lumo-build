@file:OptIn(androidx.media3.common.util.UnstableApi::class)
package ru.volshebnymir.lumo.ui

import android.content.Context
import android.net.Uri
import android.media.MediaMetadataRetriever
import android.graphics.Bitmap
import android.text.SpannableString
import android.text.Spanned
import android.text.style.ForegroundColorSpan
import android.text.style.AbsoluteSizeSpan
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.expandVertically
import androidx.compose.animation.shrinkVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.Image
import androidx.compose.foundation.border
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.Icon
import androidx.compose.material3.Slider
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.Switch
import androidx.compose.material3.OutlinedTextField
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.media3.common.MediaItem
import androidx.media3.common.MimeTypes
import androidx.media3.common.Effect
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.audio.SonicAudioProcessor
import androidx.media3.common.audio.ChannelMixingAudioProcessor
import androidx.media3.common.audio.ChannelMixingMatrix
import androidx.media3.effect.*
import androidx.media3.transformer.*
import androidx.media3.transformer.Composition
import com.google.common.collect.ImmutableList
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import org.json.JSONObject
import org.json.JSONArray
import java.io.File
import java.util.UUID
import ru.volshebnymir.lumo.core.AppModel

data class StoryVideoClip(val uri:Uri,val photo:Boolean)
class StoryVideoOptions {
    var start by mutableFloatStateOf(0f)
    var end by mutableFloatStateOf(60f)
    var speed by mutableFloatStateOf(1f)
    var volume by mutableFloatStateOf(1f)
    var musicVolume by mutableFloatStateOf(.55f)
    var brightness by mutableFloatStateOf(0f)
    var contrast by mutableFloatStateOf(0f)
    var saturation by mutableFloatStateOf(0f)
    var cover by mutableFloatStateOf(0f)
    var title by mutableStateOf("")
    var sticker by mutableStateOf("")
    val layers=mutableStateListOf<StoryLayer>()
    fun resolvedLayers():List<StoryLayer>{
        if(layers.isNotEmpty())return layers.toList()
        return buildList {if(title.isNotBlank())add(StoryLayer(text=title,y=.75f));if(sticker.isNotBlank())add(StoryLayer(text=sticker,sticker=true,y=.85f))}
    }
    var fillFrame by mutableStateOf(true)
    var fade by mutableStateOf(true)
    var music by mutableStateOf<Uri?>(null)
    val clips=mutableStateListOf<StoryVideoClip>()
    fun toJson():JSONObject=JSONObject().put("start",start.toDouble()).put("end",end.toDouble()).put("speed",speed.toDouble()).put("volume",volume.toDouble()).put("musicVolume",musicVolume.toDouble())
        .put("brightness",brightness.toDouble()).put("contrast",contrast.toDouble()).put("saturation",saturation.toDouble()).put("cover",cover.toDouble()).put("title",title).put("sticker",sticker).put("fade",fade).put("fillFrame",fillFrame)
        .put("layers",JSONArray().apply{layers.forEach{put(it.json())}})
        .put("music",music?.toString() ?: "").put("clips",JSONArray().apply{clips.forEach{put(JSONObject().put("uri",it.uri.toString()).put("photo",it.photo))}})
    companion object {
        fun fromJson(j:JSONObject)=StoryVideoOptions().apply{
            start=j.optDouble("start",0.0).toFloat();end=j.optDouble("end",60.0).toFloat();speed=j.optDouble("speed",1.0).toFloat()
            volume=j.optDouble("volume",1.0).toFloat();musicVolume=j.optDouble("musicVolume",.55).toFloat()
            brightness=j.optDouble("brightness",0.0).toFloat();contrast=j.optDouble("contrast",0.0).toFloat();saturation=j.optDouble("saturation",0.0).toFloat();cover=j.optDouble("cover",0.0).toFloat()
            title=j.optString("title");sticker=j.optString("sticker");fade=j.optBoolean("fade",true);fillFrame=j.optBoolean("fillFrame",true);music=j.optString("music").takeIf{it.isNotBlank()}?.let{Uri.parse(it)}
            val ls=j.optJSONArray("layers") ?: JSONArray();for(i in 0 until ls.length().coerceAtMost(20)){layers.add(StoryLayer.from(ls.getJSONObject(i)))}
            val a=j.optJSONArray("clips") ?: JSONArray();for(i in 0 until a.length()){val c=a.getJSONObject(i);clips.add(StoryVideoClip(Uri.parse(c.getString("uri")),c.optBoolean("photo")))}
        }
    }
}
@Composable
fun StoryVideoTools(o:StoryVideoOptions,duration:Float,source:Uri,onSeek:(Float)->Unit,onSave:()->Unit){
    val ctx=LocalContext.current;val scope=rememberCoroutineScope()
    var expanded by remember{mutableStateOf(false)}
    var tab by remember{mutableIntStateOf(0)}
    val end=minOf(duration.coerceAtLeast(.1f),o.end)
    val addClip=rememberLauncherForActivityResult(ActivityResultContracts.PickVisualMedia()){u->
        if(u!=null && o.clips.size<5)scope.launch{
            val copied=withContext(Dispatchers.IO){copyEditorFile(ctx,u)}
            if(copied!=null)o.clips.add(StoryVideoClip(copied,ctx.contentResolver.getType(u)?.startsWith("video")!=true))
            else AppModel.say("Не удалось добавить фрагмент")
        }
    }
    val music=rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()){u->
        if(u!=null)scope.launch{
            val copied=withContext(Dispatchers.IO){copyEditorFile(ctx,u)}
            if(copied!=null)o.music=copied else AppModel.say("Не удалось открыть аудио")
        }
    }
    Column(verticalArrangement=Arrangement.spacedBy(6.dp)){
        StoryTrimStrip(o,duration,source,onSeek)
        Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(8.dp)){
            Spacer(Modifier.weight(1f))
            RoundIcon(Icons.Filled.Tune,size=35.dp,tint=Color.White,bg=Color(0xFF242432)){expanded=!expanded}
            RoundIcon(Icons.Filled.Save,size=35.dp,tint=Color.White,bg=Color(0xFF242432)){onSave()}
            RoundIcon(Icons.Filled.Add,size=35.dp,tint=Color.White,bg=Color(0xFF242432)){if(o.clips.size<5)addClip.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageAndVideo))}
        }
        if(expanded&&o.clips.isNotEmpty())Row(Modifier.horizontalScroll(rememberScrollState()),horizontalArrangement=Arrangement.spacedBy(5.dp)){
            Text("Основной клип",color=Color.White,fontSize=11.sp,modifier=Modifier.clip(RoundedCornerShape(10.dp)).background(P.a1).padding(8.dp))
            o.clips.toList().forEachIndexed{i,c->
                Row(Modifier.clip(RoundedCornerShape(10.dp)).background(Color(0xFF242432)).padding(8.dp),verticalAlignment=Alignment.CenterVertically){
                    Text(if(c.photo)"Фото 3 с" else "Видео ${i+2}",color=Color.White,fontSize=11.sp)
                    Icon(Icons.Filled.Close,null,tint=Color.White,modifier=Modifier.size(18.dp).bouncy{o.clips.remove(c)})
                }
            }
        }
        if(expanded)androidx.compose.ui.window.Dialog(onDismissRequest={expanded=false}){
            Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(24.dp)).background(Color(0xFF242432)).padding(14.dp),verticalArrangement=Arrangement.spacedBy(8.dp)){
                Row(verticalAlignment=Alignment.CenterVertically){Text("Параметры видео",color=Color.White,fontWeight=FontWeight.Bold,modifier=Modifier.weight(1f));TextButton(onClick={expanded=false}){Text("Готово",color=Color.White)}}
                Row(Modifier.horizontalScroll(rememberScrollState()),horizontalArrangement=Arrangement.spacedBy(5.dp)){
                    listOf("Переходы","Скорость","Звук","Цвет","Текст","Обложка").forEachIndexed{i,t->
                        Text(t,color=Color.White,fontSize=12.sp,fontWeight=FontWeight.SemiBold,modifier=Modifier.clip(CircleShape).background(if(tab==i)P.a1 else Color(0xFF242432)).bouncy{tab=i}.padding(horizontal=11.dp,vertical=8.dp))
                    }
                }
                Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(18.dp)).background(Color(0xFF242432)).padding(10.dp),verticalArrangement=Arrangement.spacedBy(4.dp)){
                    when(tab){
                        0->{
                            Text("%.1f – %.1f с".format(o.start,end),color=Color.White,fontSize=12.sp)
                            Row(verticalAlignment=Alignment.CenterVertically){Text("Плавные переходы",color=Color.White,modifier=Modifier.weight(1f),fontSize=12.sp);Switch(o.fade,{o.fade=it})}
                        }
                        1->Row(horizontalArrangement=Arrangement.spacedBy(6.dp)){listOf(.5f,1f,1.5f,2f).forEach{v->Text("${v}×",color=Color.White,fontSize=14.sp,modifier=Modifier.weight(1f).clip(CircleShape).background(if(o.speed==v)P.a1 else Color(0xFF353546)).bouncy{o.speed=v}.padding(10.dp))}}
                        2->{
                            Text("Оригинальный звук",color=Color.White,fontSize=12.sp);Slider(o.volume,{o.volume=it})
                            TextButton(onClick={music.launch(arrayOf("audio/*"))}){Text(if(o.music==null)"Добавить музыку из файлов" else "Заменить музыку")}
                            if(o.music!=null){Text("Громкость музыки",color=Color.White,fontSize=12.sp);Slider(o.musicVolume,{o.musicVolume=it});TextButton(onClick={o.music=null}){Text("Удалить музыку")}}
                        }
                        3->{
                            Text("Яркость",color=Color.White,fontSize=12.sp);Slider(o.brightness,{o.brightness=it},valueRange=-.35f.. .35f)
                            Text("Контраст",color=Color.White,fontSize=12.sp);Slider(o.contrast,{o.contrast=it},valueRange=-.4f.. .5f)
                            Text("Насыщенность",color=Color.White,fontSize=12.sp);Slider(o.saturation,{o.saturation=it},valueRange=-100f..80f)
                        }
                        4->{
                            Text("Добавляйте и редактируйте текст и стикеры прямо на холсте.",color=Color.White,fontSize=12.sp)
                        }
                        else->{
                            Text("Кадр обложки · %.1f с".format(o.cover),color=Color.White,fontSize=12.sp)
                            val max=((end-o.start)/o.speed).coerceAtLeast(.1f)
                            Slider(o.cover.coerceIn(0f,max),{o.cover=it;onSeek(o.start+it*o.speed)},valueRange=0f..max)
                        }
                    }
                }
            }
        }
    }
}

private fun copyEditorFile(ctx:Context,u:Uri):Uri?=runCatching{
    val ext=android.webkit.MimeTypeMap.getSingleton().getExtensionFromMimeType(ctx.contentResolver.getType(u)) ?: "media"
    val f=File(ctx.cacheDir,"story-part-${UUID.randomUUID()}.$ext")
    try{ctx.contentResolver.openInputStream(u)?.use{input->f.outputStream().use{output->
        val buffer=ByteArray(64*1024);var total=0L
        while(true){val n=input.read(buffer);if(n<0)break;total+=n;if(total>60L*1024*1024)error("Файл слишком большой");output.write(buffer,0,n)}
    }} ?: error("Нет файла");Uri.fromFile(f)}catch(e:Exception){f.delete();throw e}
}.getOrNull()
fun storyDuration(ctx:Context,u:Uri):Double {
    val r=MediaMetadataRetriever()
    return try{r.setDataSource(ctx,u);(r.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?:0L)/1000.0}catch(_:Exception){0.0}finally{runCatching{r.release()}}
}
fun storyVideoCover(ctx:Context,u:Uri,seconds:Float):ByteArray? {
    val r=MediaMetadataRetriever()
    return try{
        r.setDataSource(ctx,u)
        val frame=r.getFrameAtTime((seconds.coerceAtLeast(0f)*1_000_000).toLong(),MediaMetadataRetriever.OPTION_CLOSEST_SYNC) ?: return null
        val scale=minOf(540f/frame.width,960f/frame.height,1f)
        val bm=Bitmap.createScaledBitmap(frame,(frame.width*scale).toInt().coerceAtLeast(1),(frame.height*scale).toInt().coerceAtLeast(1),true)
        try{java.io.ByteArrayOutputStream().use{bm.compress(Bitmap.CompressFormat.JPEG,80,it);it.toByteArray()}}finally{if(bm!==frame)bm.recycle();frame.recycle()}
    }catch(_:Exception){null}finally{runCatching{r.release()}}
}

object StoryVideoExport {
    private fun volume(v:Float)=ChannelMixingAudioProcessor().apply{
        for(n in 1..8)putChannelMixingMatrix(ChannelMixingMatrix.create(n,n).scaleBy(v.coerceIn(0f,1f)))
    }
    suspend fun render(ctx:Context,source:Uri,options:StoryVideoOptions,muted:Boolean):File {
        val o=StoryVideoOptions.fromJson(options.toJson())
        val clips=listOf(StoryVideoClip(source,false))+o.clips.toList()
        val durations=withContext(Dispatchers.IO){clips.map{if(it.photo)3.0 else storyDuration(ctx,it.uri)}}
        var total=0.0
        val items=clips.mapIndexed{index,c->
            val d=durations[index]
            if(d<=0)error("Не удалось определить длительность фрагмента")
            val start=if(index==0)o.start.toDouble().coerceIn(0.0,(d-.1).coerceAtLeast(0.0)) else 0.0
            val end=if(index==0)o.end.toDouble().coerceIn((start+.1).coerceAtMost(d),d) else d
            val outputDuration=(end-start)/o.speed
            total+=outputDuration
            if(total>60.05)error("Итоговая история должна быть до 60 секунд")
            val b=MediaItem.Builder().setUri(c.uri)
            if(c.photo)b.setMimeType("image/jpeg").setImageDurationMs(3000)
            else b.setClippingConfiguration(MediaItem.ClippingConfiguration.Builder().setStartPositionMs((start*1000).toLong()).setEndPositionMs((end*1000).toLong()).build())
            val video=mutableListOf<Effect>(Presentation.createForWidthAndHeight(720,1280,if(o.fillFrame)Presentation.LAYOUT_SCALE_TO_FIT_WITH_CROP else Presentation.LAYOUT_SCALE_TO_FIT))
            val audio=mutableListOf<AudioProcessor>()
            if(o.speed!=1f){video.add(SpeedChangeEffect(o.speed));audio.add(SonicAudioProcessor().apply{setSpeed(o.speed)})}
            if(!muted && o.volume!=1f)audio.add(volume(o.volume))
            if(o.brightness!=0f)video.add(Brightness(o.brightness))
            if(o.contrast!=0f)video.add(Contrast(o.contrast))
            if(o.saturation!=0f)video.add(HslAdjustment.Builder().adjustSaturation(o.saturation).build())
            if(o.fade && outputDuration>.5)video.add(object:RgbMatrix{
                override fun getMatrix(presentationTimeUs:Long,useHdr:Boolean):FloatArray{
                    val t=presentationTimeUs/1_000_000.0
                    val k=minOf(1.0,t/.18,(outputDuration-t)/.18).coerceIn(0.0,1.0).toFloat()
                    return floatArrayOf(k,0f,0f,0f,0f,k,0f,0f,0f,0f,k,0f,0f,0f,0f,1f)
                }
            })
            if(o.resolvedLayers().isNotEmpty()){
                val bitmap=StoryLayer.composite(o.resolvedLayers())
                video.add(OverlayEffect(ImmutableList.of<TextureOverlay>(BitmapOverlay.createStaticBitmapOverlay(bitmap))))
            }
            EditedMediaItem.Builder(b.build()).setRemoveAudio(muted || c.photo || o.volume<=0f).setFrameRate(30)
                .setEffects(Effects(audio,video)).build()
        }
        val sequences=mutableListOf(EditedMediaItemSequence(items))
        o.music?.let{u->
            val item=EditedMediaItem.Builder(MediaItem.fromUri(u)).setRemoveVideo(true)
                .setEffects(Effects(listOf(volume(o.musicVolume)),emptyList())).build()
            sequences.add(EditedMediaItemSequence(listOf(item),true))
        }
        val composition=Composition.Builder(sequences).experimentalSetForceAudioTrack(true).build()
        val file=File(ctx.cacheDir,"story-montage-${UUID.randomUUID()}.mp4")
        return withContext(Dispatchers.Main.immediate){
            suspendCancellableCoroutine<File>{c->
                val transformer=Transformer.Builder(ctx).setVideoMimeType(MimeTypes.VIDEO_H264).setAudioMimeType(MimeTypes.AUDIO_AAC)
                    .addListener(object:Transformer.Listener{
                        override fun onCompleted(composition:Composition,exportResult:ExportResult){if(c.isActive)c.resume(file)else file.delete()}
                        override fun onError(composition:Composition,exportResult:ExportResult,exportException:ExportException){file.delete();if(c.isActive)c.resumeWithException(exportException)}
                    }).build()
                c.invokeOnCancellation{android.os.Handler(android.os.Looper.getMainLooper()).post{runCatching{transformer.cancel()};file.delete()}}
                try{transformer.start(composition,file.absolutePath)}catch(e:Exception){file.delete();if(c.isActive)c.resumeWithException(e)}
            }
        }
    }
}

data class StoryVideoDraft(val source:Uri,val options:StoryVideoOptions,val caption:String,val muted:Boolean) {
    companion object{
        private fun dir(ctx:Context,uid:String?):File?{val id=runCatching{UUID.fromString(uid).toString()}.getOrNull()?:return null;return File(ctx.filesDir,"story-drafts/$id")}
        fun exists(ctx:Context,uid:String?)=dir(ctx,uid)?.let{File(it,"draft.json").isFile}==true
        fun load(ctx:Context,uid:String?):StoryVideoDraft?=runCatching{
            val j=JSONObject(File(dir(ctx,uid) ?: error("Нет аккаунта"),"draft.json").readText())
            StoryVideoDraft(Uri.parse(j.getString("source")),StoryVideoOptions.fromJson(j.getJSONObject("options")),j.optString("caption"),j.optBoolean("muted"))
        }.getOrNull()
        fun remove(ctx:Context,uid:String?){dir(ctx,uid)?.deleteRecursively()}
        fun save(ctx:Context,uid:String?,source:Uri,options:StoryVideoOptions,caption:String,muted:Boolean):Boolean=runCatching{
            val folder=dir(ctx,uid) ?: error("Нет аккаунта");folder.parentFile?.mkdirs()
            val staging=File(folder.parentFile,"draft-${UUID.randomUUID()}");staging.mkdirs()
            try{
                fun copy(u:Uri,name:String):Uri{
                    val ext=u.lastPathSegment?.substringAfterLast('.', "media")?.takeIf{it.length<10} ?: "media"
                    val f=File(staging,"$name.$ext")
                    ctx.contentResolver.openInputStream(u)?.use{input->f.outputStream().use{input.copyTo(it)}} ?: error("Нет файла")
                    return Uri.fromFile(File(folder,f.name))
                }
                val src=copy(source,"source")
                val o=StoryVideoOptions.fromJson(options.toJson())
                for(i in o.clips.indices){val c=o.clips[i];o.clips[i]=c.copy(uri=copy(c.uri,"clip-$i"))}
                o.music=o.music?.let{copy(it,"music")}
                File(staging,"draft.json").writeText(JSONObject().put("source",src.toString()).put("options",o.toJson()).put("caption",caption).put("muted",muted).toString())
                val backup=File(folder.parentFile,"backup-${UUID.randomUUID()}")
                if(folder.exists()&&!folder.renameTo(backup))error("Не удалось сохранить")
                if(!staging.renameTo(folder)){backup.renameTo(folder);error("Не удалось сохранить")}
                backup.deleteRecursively()
                true
            }finally{staging.deleteRecursively()}
        }.getOrDefault(false)
    }
}

@Composable
private fun StoryTrimStrip(o:StoryVideoOptions,duration:Float,source:Uri,onSeek:(Float)->Unit){
    val ctx=LocalContext.current
    val total=duration.coerceAtLeast(.1f)
    var frames by remember(source){mutableStateOf<List<Bitmap?>>(emptyList())}
    var cursor by remember(source){mutableFloatStateOf(0f)}
    val seek by rememberUpdatedState(onSeek)
    LaunchedEffect(source,duration){if(duration>0)frames=withContext(Dispatchers.IO){val r=MediaMetadataRetriever();try{r.setDataSource(ctx,source);(0 until 8).map{i->runCatching{r.getScaledFrameAtTime((duration*(i+.5f)/8*1000000).toLong(),MediaMetadataRetriever.OPTION_CLOSEST_SYNC,120,100)}.getOrNull()}}catch(e:Exception){emptyList()}finally{r.release()}}}
    Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).background(Color(0xFF242432)).padding(6.dp)){
        Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween){Text("%.1f с".format(o.start),color=Color.White,fontSize=10.sp);Text("%.1f с".format((minOf(total,o.end)-o.start).coerceAtLeast(0f)/o.speed),color=Color.White,fontSize=10.sp);Text("%.1f с".format(minOf(total,o.end)),color=Color.White,fontSize=10.sp)}
        BoxWithConstraints(Modifier.fillMaxWidth().height(34.dp).clip(RoundedCornerShape(8.dp))){
            val w=maxWidth
            val l=w*(o.start/total).coerceIn(0f,1f);val rr=w*(o.end/total).coerceIn(0f,1f)
            Row(Modifier.fillMaxSize()){repeat(8){i->Box(Modifier.weight(1f).fillMaxHeight().background(Color.DarkGray)){frames.getOrNull(i)?.let{Image(it.asImageBitmap(),null,Modifier.fillMaxSize(),contentScale=ContentScale.Crop)}}}}
            Box(Modifier.width(l).fillMaxHeight().background(Color.Black.copy(alpha=.6f)))
            Box(Modifier.offset(x=rr).width((w-rr).coerceAtLeast(0.dp)).fillMaxHeight().background(Color.Black.copy(alpha=.6f)))
            Box(Modifier.offset(x=l).width((rr-l).coerceAtLeast(1.dp)).fillMaxHeight().border(2.dp,P.a1,RoundedCornerShape(5.dp)))
            listOf(l,rr).forEach{x->Box(Modifier.offset(x=(x-6.dp).coerceIn(0.dp,(w-12.dp).coerceAtLeast(0.dp))).width(12.dp).fillMaxHeight().clip(RoundedCornerShape(4.dp)).background(P.a1),contentAlignment=Alignment.Center){Box(Modifier.width(2.dp).height(16.dp).background(Color.White))}}
            Box(Modifier.offset(x=w*(cursor/total).coerceIn(0f,.995f)).width(2.dp).fillMaxHeight().background(Color.White))
            Box(Modifier.fillMaxSize().pointerInput(source,total){var edge=2;detectDragGestures(onDragStart={p->val a=size.width*o.start/total;val b=size.width*minOf(total,o.end)/total;edge=if(kotlin.math.abs(p.x-a)<24)0 else if(kotlin.math.abs(p.x-b)<24)1 else 2}){change,_->change.consume();val t=(change.position.x/size.width*total).coerceIn(0f,total);when(edge){0->{o.start=minOf(t,(minOf(total,o.end)-.1f).coerceAtLeast(0f));cursor=o.start};1->{o.end=maxOf(t,o.start+.1f).coerceAtMost(total);cursor=o.end};else->cursor=t.coerceIn(o.start,minOf(total,o.end).coerceAtLeast(o.start))};seek(cursor)}}.pointerInput(source,total){detectTapGestures{p->cursor=(p.x/size.width*total).coerceIn(o.start,minOf(total,o.end).coerceAtLeast(o.start));seek(cursor)}})
        }
    }
}
