
package ru.volshebnymir.lumo.ui

import android.Manifest
import android.annotation.SuppressLint
import android.app.*
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.IBinder
import androidx.core.content.ContextCompat
import androidx.core.app.NotificationCompat
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.clickable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import kotlinx.coroutines.*
import org.json.JSONObject
import org.json.JSONArray
import org.osmdroid.util.GeoPoint
import org.osmdroid.views.MapView
import org.osmdroid.views.overlay.Marker
import org.osmdroid.views.overlay.Polyline
import ru.volshebnymir.lumo.core.Api
import ru.volshebnymir.lumo.core.AppModel
import ru.volshebnymir.lumo.core.jsonOf
import java.time.Instant
import java.time.OffsetDateTime
import java.util.UUID
import java.util.concurrent.TimeUnit

private fun epoch(s:String):Long=runCatching{OffsetDateTime.parse(s).toInstant().toEpochMilli()}.getOrElse{runCatching{Instant.parse(s).toEpochMilli()}.getOrDefault(0)}
private fun fresh(j:JSONObject?):Boolean=j!=null && System.currentTimeMillis()-epoch(j.optString("updated_at"))<90000
private fun coords(j:JSONObject?):GeoPoint?{
    if(j==null || j.isNull("lat") || j.isNull("lng") || !fresh(j))return null
    val lat=j.optDouble("lat");val lng=j.optDouble("lng")
    return if(lat in -90.0..90.0 && lng in -180.0..180.0)GeoPoint(lat,lng)else null
}
class LiveLocationService:Service(),LocationListener{
    companion object{
        val sessions=mutableStateMapOf<String,Long>()
        private var account:String?=null
        private const val CHANNEL="lumo_live_location"
        private const val NOTIFICATION=8311
        private const val STOP="lumo.location.STOP"
        suspend fun begin(ctx:Context,chat:String,minutes:Int):Boolean{
            val owner=AppModel.myId ?: return false
            if(!hasPermission(ctx)){AppModel.say("Разрешите доступ к геопозиции");return false}
            var id:String?=null
            try{
                id=(Api.rpc("lm_live_location_start",jsonOf("p_chat" to chat,"p_minutes" to minutes)) as? String)?.let{UUID.fromString(it).toString()} ?: error("No share ID")
                if(!AppModel.send(chat,"text","Геопозиция в реальном времени\nlumo://live-location/"+id,queueOffline=false))error("Send failed")
                if(AppModel.myId!=owner)error("Account changed")
                account=owner;sessions[id]=System.currentTimeMillis()+(if(minutes==0)1440 else minutes)*60000L
                ContextCompat.startForegroundService(ctx,Intent(ctx,LiveLocationService::class.java))
                AppModel.say("Трансляция началась")
                return true
            }catch(e:Exception){id?.let{sessions.remove(it);runCatching{Api.rpc("lm_live_location_stop",jsonOf("p_id" to it))}};if(sessions.isEmpty())ctx.stopService(Intent(ctx,LiveLocationService::class.java));AppModel.say("Не удалось начать трансляцию. Доступна в закрытых личных чатах и группах.");return false}
        }
        fun hasPermission(ctx:Context)=ContextCompat.checkSelfPermission(ctx,Manifest.permission.ACCESS_FINE_LOCATION)==PackageManager.PERMISSION_GRANTED||ContextCompat.checkSelfPermission(ctx,Manifest.permission.ACCESS_COARSE_LOCATION)==PackageManager.PERMISSION_GRANTED
        suspend fun stop(ctx:Context,id:String){
            sessions.remove(id);if(sessions.isEmpty())ctx.stopService(Intent(ctx,LiveLocationService::class.java))
            val ok=runCatching{Api.rpc("lm_live_location_stop",jsonOf("p_id" to id))==true}.getOrDefault(false)
            if(!ok)AppModel.say("Передача остановлена на устройстве. Сервер не подтвердил остановку.")
        }
        suspend fun stopAll(ctx:Context){val ids=sessions.keys.toList();sessions.clear();ctx.stopService(Intent(ctx,LiveLocationService::class.java));for(id in ids)runCatching{Api.rpc("lm_live_location_stop",jsonOf("p_id" to id))};account=null}
    }
    private val scope=CoroutineScope(SupervisorJob()+Dispatchers.Main.immediate)
    private lateinit var lm:LocationManager
    private var running=false
    private var last:Location?=null
    private var sent:Location?=null
    private var lastUpload=0L
    private var uploading=false
    private var retrySoon=false
    override fun onBind(intent:Intent?):IBinder?=null
    override fun onCreate(){super.onCreate();lm=getSystemService(LOCATION_SERVICE) as LocationManager
        getSystemService(NotificationManager::class.java).createNotificationChannel(NotificationChannel(CHANNEL,"Трансляция геопозиции",NotificationManager.IMPORTANCE_LOW))
    }
    @SuppressLint("MissingPermission")
    override fun onStartCommand(intent:Intent?,flags:Int,startId:Int):Int{
        if(intent?.action==STOP){scope.launch{stopAll(this@LiveLocationService)};return START_NOT_STICKY}
        if(sessions.isEmpty()||!hasPermission(this)||account!=AppModel.myId){stopSelf();return START_NOT_STICKY}
        val stop=PendingIntent.getService(this,0,Intent(this,LiveLocationService::class.java).setAction(STOP),PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val launch=packageManager.getLaunchIntentForPackage(packageName)
        val open=launch?.let{PendingIntent.getActivity(this,1,it,PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)}
        val n=NotificationCompat.Builder(this,CHANNEL).setSmallIcon(ru.volshebnymir.lumo.R.drawable.ic_stat).setContentTitle("Lumo — геопозиция").setContentText("Ваше местоположение транслируется").setOngoing(true).setOnlyAlertOnce(true).setContentIntent(open).addAction(0,"Остановить",stop).build()
        try{
            if(Build.VERSION.SDK_INT>=29)startForeground(NOTIFICATION,n,ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION)else startForeground(NOTIFICATION,n)
            if(!running){
                running=true
                val providers=lm.getProviders(true).filter{it==LocationManager.GPS_PROVIDER||it==LocationManager.NETWORK_PROVIDER}
                if(providers.isEmpty()){scope.launch{stopAll(this@LiveLocationService)};return START_NOT_STICKY}
                providers.forEach{runCatching{lm.requestLocationUpdates(it,4000L,0f,this)}}
                providers.mapNotNull{runCatching{lm.getLastKnownLocation(it)}.getOrNull()}.maxByOrNull{it.time}?.takeIf{System.currentTimeMillis()-it.time<60000}?.let{onLocationChanged(it)}
                scope.launch{while(isActive){
                    delay(15000)
                    if(account!=AppModel.myId||!hasPermission(this@LiveLocationService)){sessions.clear();stopSelf();break}
                    sessions.entries.toList().filter{it.value<=System.currentTimeMillis()}.forEach{sessions.remove(it.key)}
                    val rows=runCatching{Api.rpc("lm_live_location_mine") as? JSONArray}.getOrNull()
                    if(rows!=null){val active=(0 until rows.length()).mapNotNull{rows.optJSONObject(it)?.optString("id")}.toSet();sessions.keys.toList().filter{it !in active}.forEach{sessions.remove(it)}}
                    if(sessions.isEmpty()){stopSelf();break}
                    last?.let{if(System.currentTimeMillis()-it.time<90000)upload(it)}
                }}
            }
        }catch(e:Exception){scope.launch{stopAll(this@LiveLocationService)}}
        return START_NOT_STICKY
    }
    override fun onLocationChanged(location:Location){if(location.accuracy<0||System.currentTimeMillis()-location.time>60000)return;last=location;scope.launch{upload(location)}}
    private suspend fun upload(location:Location){
        if(uploading||account!=AppModel.myId||sessions.isEmpty())return
        val now=System.currentTimeMillis()
        sessions.entries.toList().filter{it.value<=now}.forEach{sessions.remove(it.key)};if(sessions.isEmpty()){stopSelf();return}
        val moving=sent?.let{location.distanceTo(it)>8}?:true
        if(now-lastUpload<(if(moving||retrySoon)4000 else 25000))return
        uploading=true;lastUpload=now;retrySoon=false;var accepted=false
        try{for(id in sessions.keys.toList()){if(account!=AppModel.myId||id !in sessions)break
            val result=runCatching{Api.rpc("lm_live_location_update",jsonOf("p_id" to id,"p_lat" to location.latitude,"p_lng" to location.longitude,"p_accuracy" to location.accuracy.toDouble()))}.getOrNull()
            if(result==false)sessions.remove(id) else if(result==true)accepted=true else retrySoon=true
        };if(accepted)sent=location;if(sessions.isEmpty())stopSelf()}finally{uploading=false}
    }
    override fun onProviderEnabled(provider:String){}
    override fun onProviderDisabled(provider:String){}
    @Deprecated("Deprecated in Java") override fun onStatusChanged(provider:String?,status:Int,extras:android.os.Bundle?){}
    override fun onDestroy(){runCatching{lm.removeUpdates(this)};scope.cancel();running=false;sessions.clear();stopForeground(STOP_FOREGROUND_REMOVE);super.onDestroy()}
}
@Composable fun LiveLocationBanner(){
    val ctx=LocalContext.current;val scope=rememberCoroutineScope()
    if(LiveLocationService.sessions.isNotEmpty())Row(Modifier.fillMaxWidth().padding(horizontal=10.dp,vertical=4.dp).clip(RoundedCornerShape(16.dp)).background(P.panel).padding(8.dp),verticalAlignment=Alignment.CenterVertically){Icon(Icons.Filled.LocationOn,null,tint=P.a1);Text("Геопозиция транслируется",color=P.text,fontSize=12.sp,modifier=Modifier.weight(1f).padding(start=6.dp));TextButton(onClick={scope.launch{LiveLocationService.stopAll(ctx)}}){Text("Остановить")}}
}
@Composable fun LiveLocationCard(id:String,chat:String,mine:Boolean,fg:Color){
    val ctx=LocalContext.current;val scope=rememberCoroutineScope();var row by remember(id){mutableStateOf<JSONObject?>(null)};var failed by remember(id){mutableStateOf(false)};var open by remember{mutableStateOf(false)}
    suspend fun refresh(){try{row=Api.rpc("lm_live_location_read",jsonOf("p_id" to id,"p_chat" to chat)) as? JSONObject;failed=row==null}catch(e:Exception){row=null;failed=true}}
    LaunchedEffect(id,chat){while(isActive){refresh();delay(8000)}}
    val active=row?.optBoolean("active")==true
    Column(Modifier.widthIn(min=220.dp,max=270.dp).padding(5.dp)){
        Row(Modifier.fillMaxWidth().clickable{open=true}.padding(5.dp),verticalAlignment=Alignment.CenterVertically){Icon(Icons.Filled.LocationOn,null,tint=P.a1,modifier=Modifier.size(38.dp));Column(Modifier.weight(1f).padding(start=8.dp)){Text("Геопозиция в реальном времени",color=fg,fontWeight=FontWeight.Bold);Text(if(failed)"Нет доступа или связи" else if(row==null)"Загрузка…" else if(!active)"Трансляция завершена" else if(fresh(row))"Обновляется • LIVE" else "Ожидание координат / нет связи",color=fg.copy(alpha=.8f),fontSize=12.sp)};Icon(Icons.Filled.ChevronRight,null,tint=fg)}
        if(active){val left=((epoch(row?.optString("expires_at")?:"")-System.currentTimeMillis())/60000).coerceAtLeast(0);Text("Осталось $left мин.",color=fg,fontSize=11.sp)}
        if(mine&&active)TextButton(onClick={scope.launch{LiveLocationService.stop(ctx,id);refresh()}}){Text("Остановить трансляцию",color=fg)}
    }
    if(open)LumoLiveMap("Геопозиция",liveId=id,chat=chat,mine=mine,onClose={open=false})
}
private data class MapPerson(val id:String,val name:String,val point:GeoPoint)
private data class RouteResult(val points:List<GeoPoint>,val meters:Double,val seconds:Double,val steps:List<String>)
private val routingHttp=okhttp3.OkHttpClient.Builder().connectTimeout(12,TimeUnit.SECONDS).readTimeout(20,TimeUnit.SECONDS).build()
private suspend fun requestRoute(a:GeoPoint,b:GeoPoint,foot:Boolean):RouteResult=withContext(Dispatchers.IO){
    // Public, low-volume OSRM demo. No automatic rerouting; explicit confirmation for every request.
    val profile=if(foot)"foot" else "car"
    val mode=if(foot)"walking" else "driving"
    val url="https://routing.openstreetmap.de/routed-$profile/route/v1/$mode/${a.longitude},${a.latitude};${b.longitude},${b.latitude}?overview=full&geometries=geojson&steps=true"
    val req=okhttp3.Request.Builder().url(url).header("User-Agent","Lumo/2.28 (https://github.com/tymur44-hub/lumo-build)").build()
    routingHttp.newCall(req).execute().use{response->
        if(!response.isSuccessful)error("Route unavailable")
        val data=JSONObject(response.body?.string()?:error("Empty response"));if(data.optString("code")!="Ok")error("Route unavailable")
        val route=data.getJSONArray("routes").getJSONObject(0);val coords=route.getJSONObject("geometry").getJSONArray("coordinates")
        val points=(0 until coords.length()).map{val c=coords.getJSONArray(it);GeoPoint(c.getDouble(1),c.getDouble(0))}
        val steps=mutableListOf<String>();val legs=route.optJSONArray("legs")?:JSONArray()
        for(i in 0 until legs.length()){val ss=legs.getJSONObject(i).optJSONArray("steps")?:JSONArray();for(j in 0 until ss.length()){val s=ss.getJSONObject(j);val m=s.optJSONObject("maneuver");val type=m?.optString("type");val direction=when(m?.optString("modifier")){"left","slight left","sharp left"->"налево";"right","slight right","sharp right"->"направо";"uturn"->"разворот";else->"прямо"};val instr=when(type){"depart"->"Начало маршрута";"arrive"->"Прибытие";"roundabout","rotary"->"Круговое движение";else->"Двигайтесь $direction"};steps.add(instr+s.optString("name").takeIf{it.isNotBlank()}?.let{" • "+it}.orEmpty()+" · "+s.optDouble("distance",0.0).toInt()+" м")}}
        RouteResult(points,route.optDouble("distance"),route.optDouble("duration"),steps)
    }
}
@SuppressLint("MissingPermission")
private suspend fun ownLocation(ctx:Context):GeoPoint?=suspendCancellableCoroutine{cont->
    if(!LiveLocationService.hasPermission(ctx)){cont.resumeWith(Result.success(null));return@suspendCancellableCoroutine}
    val lm=ctx.getSystemService(Context.LOCATION_SERVICE) as LocationManager
    val providers=lm.getProviders(true).filter{it==LocationManager.GPS_PROVIDER||it==LocationManager.NETWORK_PROVIDER}
    val last=providers.mapNotNull{runCatching{lm.getLastKnownLocation(it)}.getOrNull()}.maxByOrNull{it.time}
    if(last!=null&&System.currentTimeMillis()-last.time<60000){cont.resumeWith(Result.success(GeoPoint(last.latitude,last.longitude)));return@suspendCancellableCoroutine}
    val provider=providers.firstOrNull();if(provider==null){cont.resumeWith(Result.success(null));return@suspendCancellableCoroutine}
    val signal=android.os.CancellationSignal();cont.invokeOnCancellation{signal.cancel()}
    try{androidx.core.location.LocationManagerCompat.getCurrentLocation(lm,provider,signal,ContextCompat.getMainExecutor(ctx),androidx.core.util.Consumer<Location?>{loc->if(cont.isActive)cont.resumeWith(Result.success(loc?.let{GeoPoint(it.latitude,it.longitude)}))})}catch(e:Exception){if(cont.isActive)cont.resumeWith(Result.success(null))}
}
@Composable fun LumoLiveMap(title:String,staticPoint:GeoPoint?=null,liveId:String?=null,chat:String?=null,mine:Boolean=false,onPick:((GeoPoint)->Unit)?=null,onClose:()->Unit){
    val ctx=LocalContext.current;val p=P;val scope=rememberCoroutineScope()
    var points by remember{mutableStateOf(staticPoint?.let{listOf(MapPerson("static",title,it))}?:emptyList())}
    var row by remember{mutableStateOf<JSONObject?>(null)};var failed by remember{mutableStateOf(false)}
    var follow by remember{mutableStateOf(true)};var selected by remember{mutableStateOf<String?>(liveId)}
    var origin by remember{mutableStateOf<GeoPoint?>(null)};var route by remember{mutableStateOf<RouteResult?>(null)}
    var routing by remember{mutableStateOf(false)};var routeError by remember{mutableStateOf("")};var confirm by remember{mutableStateOf<Boolean?>(null)}
    var query by remember{mutableStateOf("")};var searching by remember{mutableStateOf(false)};var found by remember{mutableStateOf<List<android.location.Address>>(emptyList())}
    var pendingRoute by remember{mutableStateOf<Boolean?>(null)}
    val active=row?.optBoolean("active")==true
    val target=points.firstOrNull{it.id==selected}?.point ?:points.firstOrNull()?.point
    fun routeNow(foot:Boolean){
        val t=target?:return
        if(routing)return
        routing=true;routeError=""
        scope.launch{try{val a=withTimeoutOrNull(15000){ownLocation(ctx)};if(a==null){routeError="Не удалось определить ваше местоположение";return@launch};origin=a;route=requestRoute(a,t,foot)}catch(e:Exception){routeError="Маршрут недоступен"}finally{routing=false}}
    }
    val permission=androidx.activity.compose.rememberLauncherForActivityResult(androidx.activity.result.contract.ActivityResultContracts.RequestMultiplePermissions()){res->val mode=pendingRoute;pendingRoute=null;if(res.values.any{it}&&mode!=null)routeNow(mode)else if(mode!=null)routeError="Нет доступа к геопозиции"}
    LaunchedEffect(liveId,chat){if(liveId!=null&&chat!=null)while(isActive){
        try{
            row=Api.rpc("lm_live_location_read",jsonOf("p_id" to liveId,"p_chat" to chat)) as? JSONObject;failed=row==null
            if(row?.optBoolean("active")==true){
                val group=Api.rpc("lm_live_location_group",jsonOf("p_chat" to chat)) as? JSONArray ?: JSONArray().put(row)
                val users=(0 until group.length()).mapNotNull{group.optJSONObject(it)?.optString("owner")}.filter{it.isNotBlank()}
                if(users.isNotEmpty())AppModel.loadProfiles(users)
                points=(0 until group.length()).mapNotNull{i->val j=group.optJSONObject(i)?:return@mapNotNull null;val c=coords(j)?:return@mapNotNull null;MapPerson(j.optString("id"),AppModel.displayName(j.optString("owner")),c)}
                if(points.isEmpty())route=null
            }else{points=emptyList();route=null}
        }catch(e:Exception){failed=true;row=null;points=emptyList();route=null}
        delay(5000)
    }}
    androidx.compose.ui.window.Dialog(onDismissRequest=onClose,properties=androidx.compose.ui.window.DialogProperties(usePlatformDefaultWidth=false)){
        val map=remember{
            val config=org.osmdroid.config.Configuration.getInstance();config.userAgentValue="Lumo/2.28 (https://github.com/tymur44-hub/lumo-build)";config.osmdroidBasePath=java.io.File(ctx.cacheDir,"lumo-map").apply{mkdirs()};config.osmdroidTileCache=java.io.File(config.osmdroidBasePath,"tiles").apply{mkdirs()}
            MapView(ctx).apply{setTileSource(org.osmdroid.tileprovider.tilesource.XYTileSource("OpenStreetMap",0,19,256,".png",arrayOf("https://tile.openstreetmap.org/"),"© OpenStreetMap contributors"));setMultiTouchControls(true);controller.setZoom(16.0);staticPoint?.let{controller.setCenter(it)}}
        }
        val markers=remember{mutableMapOf<String,Marker>()};var line by remember{mutableStateOf<Polyline?>(null)}
        var centered by remember{mutableStateOf(false)}
        DisposableEffect(map){map.onResume();onDispose{map.onPause();map.onDetach()}}
        LaunchedEffect(onPick!=null){if(onPick!=null && LiveLocationService.hasPermission(ctx)){val loc=withTimeoutOrNull(10000){ownLocation(ctx)};if(loc!=null)map.controller.setCenter(loc)}}
        LaunchedEffect(points){markers.keys.filter{key->points.none{it.id==key}}.toList().forEach{key->markers.remove(key)?.let{map.overlays.remove(it)}};points.forEach{person->val m=markers.getOrPut(person.id){Marker(map).apply{setAnchor(Marker.ANCHOR_CENTER,Marker.ANCHOR_BOTTOM);map.overlays.add(this)}};m.position=person.point;m.title=person.name};map.invalidate()
            if(target!=null&&route==null&&(!centered||follow)){map.controller.animateTo(target);centered=true}
        }
        LaunchedEffect(route){line?.let{map.overlays.remove(it)};line=null;route?.let{r->val l=Polyline(map);l.setPoints(r.points);l.outlinePaint.color=android.graphics.Color.rgb(147,112,231);l.outlinePaint.strokeWidth=10f;map.overlays.add(0,l);line=l;if(r.points.size>=2)map.zoomToBoundingBox(org.osmdroid.util.BoundingBox.fromGeoPoints(r.points),true,75)};map.invalidate()}
        Column(Modifier.fillMaxSize().background(p.bg).statusBarsPadding().navigationBarsPadding()){
            Row(Modifier.fillMaxWidth().padding(10.dp),verticalAlignment=Alignment.CenterVertically){RoundIcon(Icons.Filled.Close){onClose()};Text(title,color=p.text,fontWeight=FontWeight.Bold,modifier=Modifier.weight(1f).padding(horizontal=12.dp));RoundIcon(Icons.Filled.MyLocation){target?.let{map.controller.animateTo(it)}}}
            if(onPick!=null){Row(Modifier.fillMaxWidth().padding(horizontal=10.dp),verticalAlignment=Alignment.CenterVertically){OutlinedTextField(query,{query=it},placeholder={Text("Адрес или место")},modifier=Modifier.weight(1f),singleLine=true,shape=RoundedCornerShape(24.dp));TextButton(onClick={if(query.isNotBlank()&&!searching){searching=true;scope.launch{found=withContext(Dispatchers.IO){runCatching{android.location.Geocoder(ctx,java.util.Locale.getDefault()).getFromLocationName(query,5).orEmpty()}.getOrDefault(emptyList())};searching=false;if(found.isEmpty())AppModel.say("Место не найдено")}}}){Text(if(searching)"…" else "Найти")}};found.take(3).forEach{address->TextButton(onClick={map.controller.animateTo(GeoPoint(address.latitude,address.longitude));found=emptyList()}){Text(address.getAddressLine(0)?:address.featureName?:"Место",maxLines=1)}}}
            Box(Modifier.weight(1f).fillMaxWidth()){
                AndroidView(factory={map},modifier=Modifier.fillMaxSize())
                if(onPick!=null)Icon(Icons.Filled.LocationOn,null,tint=p.a1,modifier=Modifier.align(Alignment.Center).size(36.dp))
                Text("© OpenStreetMap contributors",color=Color.Black,fontSize=10.sp,modifier=Modifier.align(Alignment.BottomEnd).background(Color.White.copy(alpha=.85f)).padding(5.dp))
            }
            Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(topStart=24.dp,topEnd=24.dp)).background(p.panel).padding(14.dp),verticalArrangement=Arrangement.spacedBy(4.dp)){
                if(onPick!=null){GradientButton("Отправить точку"){val point=map.mapCenter;onPick(GeoPoint(point.latitude,point.longitude))}}
                else{
                    if(liveId!=null){Text(if(failed)"Нет доступа или связи" else if(active)"Трансляция активна" else "Трансляция завершена",fontWeight=FontWeight.Bold,color=p.text);if(active){val age=((System.currentTimeMillis()-epoch(row?.optString("updated_at")?:""))/1000).coerceAtLeast(0);val left=((epoch(row?.optString("expires_at")?:"")-System.currentTimeMillis())/60000).coerceAtLeast(0);Text(if(fresh(row))"Обновлено $age сек. назад · ещё $left мин." else "Ожидание координат / нет связи · ещё $left мин.",color=p.muted,fontSize=12.sp)}}
                    if(points.size>1)Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(4.dp)){points.take(4).forEach{person->TextButton(onClick={selected=person.id;route=null;map.controller.animateTo(person.point)}){Text(person.name,maxLines=1)}}}
                    if(origin!=null&&target!=null){val d=origin!!.distanceToAsDouble(target);Text("По прямой: %.1f км".format(d/1000),color=p.muted,fontSize=12.sp)}
                    Row{TextButton(onClick={follow=!follow;if(follow)target?.let{map.controller.animateTo(it)}}){Text(if(follow)"Следим" else "Следить")};TextButton(enabled=target!=null&&!routing,onClick={confirm=true}){Text("Пешком")};TextButton(enabled=target!=null&&!routing,onClick={confirm=false}){Text("На авто")}}
                    if(routing)CircularProgressIndicator(Modifier.size(22.dp))
                    route?.let{r->Text("%.1f км • %d мин".format(r.meters/1000,kotlin.math.ceil(r.seconds/60).toInt()),fontWeight=FontWeight.Bold,color=p.text);Column(Modifier.heightIn(max=120.dp).verticalScroll(rememberScrollState())){r.steps.forEach{Text(it,color=p.text,fontSize=12.sp)}};TextButton(onClick={route=null}){Text("Убрать маршрут")}}
                    if(routeError.isNotBlank())Text(routeError,color=Color(0xFFDB5555),fontSize=12.sp)
                    if(mine&&active&&liveId!=null)TextButton(onClick={scope.launch{LiveLocationService.stop(ctx,liveId);row=null;points=emptyList();route=null}}){Text("Остановить трансляцию",color=Color(0xFFDB5555))}
                }
            }
        }
        confirm?.let{foot->AlertDialog(onDismissRequest={confirm=null},title={Text("Построить маршрут?")},text={Text("Начальная и конечная точки будут отправлены сервису OSRM / FOSSGIS (OpenStreetMap). Сервис может сохранять запросы. Маршрут отображается внутри Lumo.")},confirmButton={TextButton(onClick={confirm=null;if(LiveLocationService.hasPermission(ctx))routeNow(foot)else{pendingRoute=foot;permission.launch(arrayOf(Manifest.permission.ACCESS_FINE_LOCATION,Manifest.permission.ACCESS_COARSE_LOCATION))}}){Text("Построить")}},dismissButton={TextButton(onClick={confirm=null}){Text("Отмена")}})}
    }
}
