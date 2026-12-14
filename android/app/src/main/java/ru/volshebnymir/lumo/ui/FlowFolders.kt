package ru.volshebnymir.lumo.ui

import androidx.compose.ui.input.pointer.pointerInput

import androidx.compose.foundation.gestures.detectDragGesturesAfterLongPress

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import org.json.JSONArray
import org.json.JSONObject
import ru.volshebnymir.lumo.core.AppModel

data class FlowFolder(val id: String,val name: String,val icon: String,val chats: Set<String>)
object FlowFolders {
    val items = mutableStateListOf<FlowFolder>()
    private val hidden = mutableStateListOf<String>()
    private val excluded = mutableStateMapOf<String,Set<String>>()
    private var owner = ""
    private val prefs get() = AppModel.ctx.getSharedPreferences("lumo_flow_folders",android.content.Context.MODE_PRIVATE)
    fun sync() {
        val uid = AppModel.myId ?: return
        if (uid == owner) return
        owner = uid; items.clear(); hidden.clear(); excluded.clear()
        runCatching {
            val data = JSONObject(prefs.getString(uid,"{}") ?: "{}")
            val a = data.optJSONArray("folders") ?: JSONArray()
            for(i in 0 until a.length()) {
                val f = a.getJSONObject(i); val ids = f.optJSONArray("chats") ?: JSONArray()
                items.add(FlowFolder(f.getString("id"),f.getString("name"),f.optString("icon","📁"),(0 until ids.length()).map { ids.getString(it) }.toSet()))
            }
            val h = data.optJSONArray("hidden") ?: JSONArray()
            for(i in 0 until h.length()) hidden.add(h.getString(i))
            val e = data.optJSONObject("excluded") ?: JSONObject()
            for(k in e.keys()) { val ids = e.getJSONArray(k); excluded[k] = (0 until ids.length()).map { ids.getString(it) }.toSet() }
        }
    }
    private fun save() {
        val data = JSONObject().put("folders",JSONArray(items.map { f -> JSONObject().put("id",f.id).put("name",f.name).put("icon",f.icon).put("chats",JSONArray(f.chats.toList())) }))
            .put("hidden",JSONArray(hidden.toList())).put("excluded",JSONObject().also { e -> excluded.forEach { (k,v) -> e.put(k,JSONArray(v.toList())) } })
        prefs.edit().putString(owner,data.toString()).apply()
    }
    fun visible(id: String) = id == "all" || id !in hidden
    fun setVisible(id:String,on:Boolean) { if(on) hidden.remove(id) else if(id!="all" && id !in hidden) hidden.add(id); save() }
    fun includes(folder:String,chat:String): Boolean = items.firstOrNull { it.id == folder }?.chats?.contains(chat) ?: (chat !in excluded[folder].orEmpty())
    fun remove(folder:String,chat:String) { val i=items.indexOfFirst { it.id==folder }; if(i>=0) items[i]=items[i].copy(chats=items[i].chats-chat) else if(folder!="all") excluded[folder]=excluded[folder].orEmpty()+chat;save() }
    fun restore(folder:String,chat:String) { excluded[folder]=excluded[folder].orEmpty()-chat;save() }
    fun canRestore(folder:String,chat:String)=chat in excluded[folder].orEmpty()
    fun add(folder:String,chat:String) { val i=items.indexOfFirst { it.id==folder }; if(i>=0) { items[i]=items[i].copy(chats=items[i].chats+chat);save() } else restore(folder,chat) }
    fun upsert(folder:FlowFolder) { val i=items.indexOfFirst { it.id==folder.id }; if(i<0) items.add(folder) else items[i]=folder;save() }
    fun delete(id:String) { items.removeAll { it.id==id };save() }
    fun move(id:String,delta:Int) { val i=items.indexOfFirst { it.id==id }; val j=i+delta; if(i in items.indices && j in items.indices) { val f=items.removeAt(i);items.add(j,f);save() } }
}

@Composable
fun FlowFolderEditor(onClose:()->Unit,onSelect:(String)->Unit) {
    val p=P
    var editing by remember { mutableStateOf<FlowFolder?>(null) }
    androidx.compose.ui.window.Dialog(onDismissRequest=onClose,properties=androidx.compose.ui.window.DialogProperties(usePlatformDefaultWidth=false)) {
        Column(Modifier.fillMaxWidth().padding(15.dp).heightIn(max=640.dp).clip(RoundedCornerShape(28.dp)).background(p.panel).padding(16.dp)) {
            Row(verticalAlignment=Alignment.CenterVertically) {
                Text(if(editing==null) "Папки чатов" else "Настройка папки",color=p.text,modifier=Modifier.weight(1f),style=MaterialTheme.typography.titleLarge)
                RoundIcon(Icons.Filled.Close) { if(editing!=null) editing=null else onClose() }
            }
            val f=editing
            if(f==null) {
                LazyColumn(Modifier.weight(1f,fill=false)) {
                    item { TextButton({ editing=FlowFolder("f:"+java.util.UUID.randomUUID(),"","📁",emptySet()) }) { Text("＋ Новая папка") } }
                    items(listOf("private" to "Личные","group" to "Группы","channel" to "Каналы")) { (key,title) ->
                        Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically) { Text(title,Modifier.weight(1f),color=p.text); Switch(FlowFolders.visible(key),{ FlowFolders.setVisible(key,it) }) }
                    }
                    items(FlowFolders.items,key={it.id}) { folder ->
                        Row(Modifier.fillMaxWidth().padding(vertical=5.dp),verticalAlignment=Alignment.CenterVertically) {
                            Text(folder.icon+" "+folder.name,Modifier.weight(1f).clickable { editing=folder },color=p.text)
                            Box(Modifier.size(44.dp).pointerInput(folder.id) {
                                var total=0f
                                detectDragGesturesAfterLongPress(onDragStart={total=0f}) { change,delta ->
                                    change.consume();total+=delta.y;val threshold=48.dp.toPx()
                                    if(total>threshold){FlowFolders.move(folder.id,1);total-=threshold}
                                    else if(total < -threshold){FlowFolders.move(folder.id,-1);total+=threshold}
                                }
                            },contentAlignment=Alignment.Center){Icon(Icons.Filled.DragHandle,"Изменить порядок",tint=p.muted)}
                        }
                    }
                }
            } else {
                var query by remember(f.id) { mutableStateOf("") }
                var category by remember(f.id){mutableStateOf("all")}
                Text(f.icon+" "+f.name.ifBlank { "Новая папка" }+" · "+f.chats.size,Modifier.fillMaxWidth().clip(RoundedCornerShape(22.dp)).background(p.accent).padding(18.dp),color=Color.White,style=MaterialTheme.typography.titleLarge)
                OutlinedTextField(f.name,{ editing=f.copy(name=it) },label={Text("Название")},singleLine=true,modifier=Modifier.fillMaxWidth())
                Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceEvenly) { listOf("📁","⭐","❤️","💼","🏠","🎓","🎮").forEach { ic -> Text(ic,Modifier.clickable { editing=f.copy(icon=ic) }.padding(7.dp)) } }
                Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(4.dp)) { listOf("all" to "Все","private" to "Личные","group" to "Группы","channel" to "Каналы").forEach{(k,t)->Pill(t,category==k){category=k}} }
                OutlinedTextField(query,{query=it},label={Text("Поиск чатов")},singleLine=true,modifier=Modifier.fillMaxWidth())
                LazyColumn(Modifier.weight(1f,fill=false)) {
                    items(AppModel.chats.filter { it.displayName.contains(query,true) && when(category){"private"->it.isPrivate;"group"->it.type=="group";"channel"->it.isChannel;else->true} },key={it.id}) { chat ->
                        Row(Modifier.fillMaxWidth().clickable { editing=f.copy(chats=if(chat.id in f.chats) f.chats-chat.id else f.chats+chat.id) }.padding(6.dp),verticalAlignment=Alignment.CenterVertically) {
                            Avatar(chat.displayName,chat.displayAvatar,chat.displayColor,36.dp)
                            Text(chat.displayName,Modifier.weight(1f).padding(start=10.dp),color=p.text)
                            Checkbox(chat.id in f.chats,null)
                        }
                    }
                }
                Button({ FlowFolders.upsert(f.copy(name=f.name.trim().ifBlank { "Папка" }));onSelect(f.id) },Modifier.fillMaxWidth()) { Text("Сохранить папку") }
                if(FlowFolders.items.any { it.id==f.id }) TextButton({ FlowFolders.delete(f.id);editing=null }) { Text("Удалить папку",color=p.danger) }
            }
        }
    }
}
