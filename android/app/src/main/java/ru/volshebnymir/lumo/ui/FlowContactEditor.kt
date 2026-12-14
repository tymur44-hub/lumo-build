package ru.volshebnymir.lumo.ui
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlinx.coroutines.Dispatchers
import ru.volshebnymir.lumo.core.*
@Composable
fun FlowContactEditor(userId:String,onClose:()->Unit){
    val p=P;val ctx=LocalContext.current;val scope=rememberCoroutineScope()
    val pr=AppModel.profiles[userId]
    val parts=(AppModel.aliases[userId]?:pr?.name.orEmpty()).split(" ",limit=2)
    var first by remember(userId){mutableStateOf(parts.firstOrNull().orEmpty())}
    var last by remember(userId){mutableStateOf(parts.getOrNull(1).orEmpty())}
    var note by remember(userId){mutableStateOf("")}
    var photo by remember(userId){mutableStateOf<String?>(null)}
    var newBytes by remember{mutableStateOf<ByteArray?>(null)}
    var loaded by remember{mutableStateOf(false)}
    var busy by remember{mutableStateOf(false)}
    var remove by remember{mutableStateOf(false)}
    LaunchedEffect(userId){
        runCatching { Api.select("lm_contacts",mapOf("select" to "note,photo","contact_id" to "eq."+userId)).firstOrNull() }.onSuccess{row->note=row?.optString("note").orEmpty();photo=row?.optString("photo")?.takeIf{it.isNotBlank()&&it!="null"};loaded=true}.onFailure{AppModel.say("Не удалось загрузить контакт")}
    }
    val pick=rememberLauncherForActivityResult(ActivityResultContracts.PickVisualMedia()){uri->if(uri!=null)scope.launch{newBytes=withContext(Dispatchers.IO){MediaUtil.read(ctx,uri)?.let{MediaUtil.jpeg(it)}?.first}}}
    if(remove) AlertDialog(onDismissRequest={remove=false},title={Text("Удалить контакт?")},confirmButton={TextButton({remove=false;scope.launch{AppModel.removeContact(userId);onClose()}}){Text("Удалить",color=p.danger)}},dismissButton={TextButton({remove=false}){Text("Отмена")}})
    Dialog(onDismissRequest={if(!busy)onClose()},properties=DialogProperties(usePlatformDefaultWidth=false)){
        Column(Modifier.fillMaxSize().background(p.bg).statusBarsPadding().navigationBarsPadding().imePadding()){
            Row(Modifier.fillMaxWidth().padding(16.dp),verticalAlignment=Alignment.CenterVertically){
                RoundIcon(Icons.Filled.Close){if(!busy)onClose()};Spacer(Modifier.weight(1f))
                if(busy) CircularProgressIndicator(Modifier.size(30.dp)) else RoundIcon(Icons.Filled.Check,bg=p.a1,tint=androidx.compose.ui.graphics.Color.White){
                    if(!loaded)return@RoundIcon
                    busy=true;scope.launch{
                        runCatching{
                            val url=newBytes?.let{Api.upload(it,"jpg","image/jpeg")}?:photo
                            Api.rpc("lm_set_contact_extra",jsonOf("p_user" to userId,"p_note" to note.trim(),"p_photo" to (url?:"")))
                            val name=listOf(first.trim(),last.trim()).filter{it.isNotBlank()}.joinToString(" ")
                            AppModel.setAlias(userId,if(name==pr?.name) "" else name)
                        }.onSuccess{onClose()}.onFailure{AppModel.say(it.message?:"Ошибка сохранения")}
                        busy=false
                    }
                }
            }
            Column(Modifier.weight(1f).verticalScroll(rememberScrollState()).padding(16.dp),horizontalAlignment=Alignment.CenterHorizontally,verticalArrangement=Arrangement.spacedBy(16.dp)){
                Avatar(first.ifBlank{pr?.name.orEmpty()},photo?:pr?.avatarUrl,pr?.color?:0,116.dp)
                Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(26.dp)).background(p.panel).padding(12.dp)){
                    LumoField(first,{first=it},"Имя");Divider();LumoField(last,{last=it},"Фамилия")
                }
                LumoField(note,{note=it},"Заметка")
                Text("Заметку видите только вы.",color=p.muted,fontSize=12.sp,modifier=Modifier.fillMaxWidth())
                Card {
                    SettingsRow(Icons.Filled.CameraAlt,p.a1,"Установить фото для "+first){pick.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly))}
                    if(photo!=null || newBytes!=null) SettingsRow(Icons.Filled.Restore,p.a1,"Вернуть настоящее фото"){photo=null;newBytes=null}
                }
                if(newBytes!=null)Text("Новое фото выбрано",color=p.a1)
                Text("Личная фотография контакта видна только вам.",color=p.muted,fontSize=12.sp)
                if(AppModel.isContact(userId))Card{SettingsRow(Icons.Filled.Delete,p.danger,"Удалить контакт",titleColor=p.danger){remove=true}}
            }
        }
    }
}
