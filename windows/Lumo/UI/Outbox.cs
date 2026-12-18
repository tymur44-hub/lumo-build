using Lumo.Core;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json.Nodes;
using Microsoft.UI.Xaml;
using static Lumo.UI.Actions;

namespace Lumo.UI;

// Never persist cleartext or replay across accounts. Keep ambiguous sends until reconciled.
static class Outbox
{
    static bool sending;
    static string DirectoryFor(string user)=>Path.Combine(Prefs.Dir,"outbox",Guid.Parse(user).ToString("N"));
    static JsonNode? Read(string path)=>JsonNode.Parse(ProtectedData.Unprotect(File.ReadAllBytes(path),null,DataProtectionScope.CurrentUser));
    static IEnumerable<string> Paths(string user)
    {
        var dir=DirectoryFor(user);
        return Directory.Exists(dir)?Directory.GetFiles(dir,"*.bin").OrderBy(x=>x):Array.Empty<string>();
    }

    public static bool Keep(string user,string chat,string text,int? reply,string nonce)
    {
        if(Store.Demo||Store.MyId!=user)return false;
        try{
            var dir=DirectoryFor(user);Directory.CreateDirectory(dir);
            var path=Path.Combine(dir,$"{DateTime.UtcNow.Ticks}-{nonce}.bin");
            var payload=J.O(("chat",chat),("text",text),("reply",reply),("nonce",nonce));
            File.WriteAllBytes(path+".tmp",ProtectedData.Protect(Encoding.UTF8.GetBytes(payload.ToJsonString()),null,DataProtectionScope.CurrentUser));
            File.Move(path+".tmp",path);
            return true;
        }catch{return false;}
    }

    public static async Task Flush()
    {
        if(sending||Store.Demo||Store.MyId is not string user)return;
        sending=true;
        try{
            foreach(var path in Paths(user)){
                if(Store.MyId!=user)return;
                var entry=Read(path);
                if(entry.Str("chat") is not string id||entry.Str("nonce") is not string nonce||entry.Str("text") is not string text)continue;
                if(Store.Chat(id) is not { CanPost:true } chat)continue;
                var sent=await Api.Select("lm_messages",Api.Q(("chat_id","eq."+id),("sender_id","eq."+user),("meta->>client_nonce","eq."+nonce),("select","id"),("limit","1")));
                if(Store.MyId!=user||!File.Exists(path))return;
                if(sent.Count==0){
                    if(chat.IsPrivate&&chat.PeerId is string peer && !chat.PeerBot && peer!=user &&
                        (await Rpc("lm_paid_info",("p_peer",peer)))?.GetValue<int>()!=0)continue;
                    if(Store.MyId!=user||!File.Exists(path))return;
                    if(!await Store.Send(id,"text",text,meta:J.O(("client_nonce",nonce)),replyTo:entry.Int("reply"),replay:true))return;
                }
                File.Delete(path);
            }
        }catch{}finally{sending=false;}
    }

    public static Task<UIElement> Panel()
    {
        var p=Stack(T.Txt("Неотправленные сообщения сохраняются на этом устройстве. После восстановления связи Люмо повторит отправку. Платные сообщения автоматически не отправляются.",13,T.Muted));
        var list=Stack();
        void Render(){
            list.Children.Clear();
            if(Store.Demo||Store.MyId is not string id)return;
            foreach(var path in Paths(id)){
                JsonNode? item;
                try{item=Read(path);}catch{continue;}
                var name=Store.Chat(item.Str("chat")??"")?.DisplayName??"Чат";
                list.Children.Add(T.Txt(name,14,T.A2,true));
                list.Children.Add(T.Txt(item.Str("text")??"",14,T.Text,false,4));
                list.Children.Add(Btn("Отменить отправку",async()=>{
                    if(sending){Store.Say("Отправка уже идёт");return;}
                    if(await Ask("Убрать из очереди?",T.Txt(name),"Убрать")&&!sending){File.Delete(path);Render();}
                }));
            }
            if(list.Children.Count==0)list.Children.Add(T.Txt("Очередь пуста"));
        }
        Render();p.Children.Add(list);p.Children.Add(Btn("Повторить отправку",async()=>{await Flush();Render();}));
        return Task.FromResult<UIElement>(p);
    }
}
