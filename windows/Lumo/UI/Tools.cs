using Lumo.Core;
using System.Text.Json.Nodes;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using static Lumo.UI.Actions;

namespace Lumo.UI;

static class Tools
{
    static async Task<string?> When(string title)
    {
        var next=DateTimeOffset.Now.AddHours(1);
        var date=new CalendarDatePicker{Date=next,MinDate=DateTimeOffset.Now.Date,HorizontalAlignment=HorizontalAlignment.Stretch};
        var time=new TimePicker{Time=next.TimeOfDay,ClockIdentifier="24HourClock"};
        if(!await Ask(title,Stack(date,time,T.Txt("Местное время компьютера",12,T.Muted)),"Выбрать")||date.Date==null)return null;
        var local=date.Date.Value.Date+time.Time;
        if(local<=DateTime.Now||TimeZoneInfo.Local.IsInvalidTime(local)){ Store.Say("Выберите доступное время в будущем");return null; }
        return new DateTimeOffset(local).UtcDateTime.ToString("O");
    }

    public static async Task<bool> Plan(string chat,string text,int? reply,bool capsule)
    {
        if(string.IsNullOrWhiteSpace(text)||text.Length>4000){Store.Say("Введите от 1 до 4000 символов");return false;}
        var date=await When(capsule?"Когда открыть капсулу?":"Отправить позже");
        if(date==null)return false;
        await Store.Prep(chat);
        var wire=E2E.Encrypt(chat,text);
        if(wire==null && Store.Chat(chat) is not { IsChannel:true } and not { PeerBot:true })
        { Store.Say("Нет ключа переписки");return false; }
        wire??=text;
        if(capsule)
        {
            await Rpc("lm_capsule_send",("p_chat",chat),("p_open_at",date),("p_payload",J.O(("kind","text"),("text",wire))),("p_reply",reply));
            await Store.LoadMessages(chat);
        }
        else await Rpc("lm_schedule",("p_chat",chat),("p_kind","text"),("p_body",wire),("p_media",null),("p_meta",new JsonObject()),("p_at",date),("p_reply",reply));
        Store.Say(capsule?"Капсула отправлена":"Сообщение запланировано");
        return true;
    }

    public static async Task OpenCapsule(Message m)
    {
        var r=await Rpc("lm_capsule_open",("p_msg",m.Id));
        if(r.Get("payload") is not JsonObject payload){ Store.Say("Капсула ещё закрыта");return; }
        await Store.Prep(m.ChatId);
        var p=Stack(T.Txt(E2E.Decrypt(m.ChatId,payload.Str("text"))??""));
        if(E2E.Decrypt(m.ChatId,payload.Str("image")) is string url && url.StartsWith(Config.SUPABASE+"/storage/"))
            p.Children.Add(new Image{Source=T.Bitmap(url),MaxHeight=360});
        await Show("Капсула времени",p);
    }

    public static async Task Remind(Message m)
    {
        if(await When("Напомнить о сообщении") is string date)
            await Save("lm_remind_set",("p_msg",m.Id),("p_at",date));
    }

    public static async Task<UIElement> History(string type,string? chat=null)
    {
        var panel=Stack();
        var rows=type switch {
            "fires"=>await Rpc("lm_streaks"),
            "capsules"=>await Rpc("lm_capsule_list"),
            "remind"=>await Rpc("lm_remind_list"),
            _=>await Rpc("lm_scheduled_list",("p_chat",chat))
        };
        foreach(var row in rows.Objects())
        {
            if(row.Str("chat_id") is not string cid)continue;
            var name=Store.Chat(cid)?.DisplayName??"Чат";
            var date=row.Date(type=="schedule"?"send_at":type=="remind"?"remind_at":"open_at");
            var item=Stack();
            var message=row.Int("message_id");
            string subtitle=date?.ToLocalTime().ToString("dd.MM.yyyy HH:mm")??"";
            if(type=="fires") subtitle=$"🔥 {row.Int("count")}  ·  Рекорд {row.Int("best")}  ·  "+(row.Bool("done")?"Сегодня выполнено":"Продолжите общение");
            if(type=="capsules"&&row.Bool("opened"))subtitle+=" · Открыта";
            if(type=="schedule"){await Store.Prep(cid);subtitle+="\n"+E2E.Decrypt(cid,row.Str("body"));}
            item.Children.Add(Link(name+"\n"+subtitle,()=>{if(Sheet.IsOpen)Sheet.CloseTop();App.Win?.OpenMessage(cid,message);}));
            if(type=="schedule"||type=="remind")
                item.Children.Add(Btn(type=="schedule"?"Отменить отправку":"Убрать напоминание",async()=>{
                    if(!await Ask("Отменить?",T.Txt(name+" · "+date?.ToLocalTime().ToString("g")),"Подтвердить"))return;
                    if(type=="schedule")await Rpc("lm_scheduled_cancel",("p_id",row.Long("id")));
                    else await Rpc("lm_remind_del",("p_msg",message));
                    panel.Children.Remove(item);
                }));
            panel.Children.Add(item);
        }
        if(panel.Children.Count==0)panel.Children.Add(T.Txt(UiLanguage.Tr("Здесь пока пусто"),14,T.Muted));
        return panel;
    }

    public static async Task Readers(Message m)
    {
        var panel=Stack();
        if(Store.Chat(m.ChatId)?.IsChannel==true)
        {
            var views=(await Rpc("lm_msg_views",("p_chat",m.ChatId),("p_ids",new[]{m.Id}))).Objects().FirstOrDefault().Int("n")??0;
            panel.Children.Add(T.Txt($"Просмотров · {views}"));
        }
        else {
            var r=(await Rpc("lm_msg_readers",("p_msg",m.Id))).Objects();
            await Store.LoadProfiles(r.Select(x=>x.Str("user_id")!));
            foreach(var x in r) panel.Children.Add(T.Txt(Store.DisplayName(x.Str("user_id"))+"  "+x.Str("emoji")+"  "+Fmt.ListTime(x.Date("read_at"))));
            if(r.Count==0)panel.Children.Add(T.Txt("Пока никто не прочитал"));
        }
        await Show("Информация о сообщении",panel);
    }

    public static async Task Report(Message m)
    {
        var reason=Choice("Причина","Спам","Мошенничество","Оскорбления","Другое");
        var comment=new TextBox{Header="Подробности",MaxLength=500,AcceptsReturn=true};
        var encrypted=m.Enc && !string.IsNullOrEmpty(m.Body)&&m.Body!=E2E.LOCKED;
        var main=Stack(reason,comment);
        if(encrypted)main.Children.Add(T.Txt("Вместе с жалобой модератору будет передан текст этого сообщения. Остальная переписка останется закрытой.",13,T.Muted));
        if(!await Ask("Пожаловаться",main,"Отправить жалобу"))return;
        var p=J.O(("p_user",m.SenderId),("p_chat",m.ChatId),("p_message",m.Id),("p_reason",new[]{"spam","scam","abuse","other"}[reason.SelectedIndex]),("p_comment",comment.Text));
        if(encrypted)p["p_plain"]=m.Body;
        await Api.Rpc(encrypted?"lm_report_e2e":"lm_report",p);
        Store.Say("Жалоба отправлена");
    }

    public static async Task Tip(Message m)
    {
        var amount=new NumberBox{Header="Количество люменов",Minimum=1,Value=1};
        var name=Store.Chat(m.ChatId)?.DisplayName;
        if(!await Ask("Поддержать автора",Stack(T.Txt(name??"Публикация"),amount),"Далее"))return;
        if(!double.IsFinite(amount.Value)||amount.Value!=Math.Truncate(amount.Value)||amount.Value<1||amount.Value>int.MaxValue)return;
        if(await Ask("Подтвердить перевод",T.Txt($"Отправить автору публикации «{name}» {amount.Value} люм.?"),"Отправить")){
            await Rpc("lm_wallet_tip",("p_message",m.Id),("p_amount",(int)amount.Value));Store.Say("Чаевые отправлены");
        }
    }

    public static async Task Comments(Message m)
    {
        var list=Stack();
        async Task Load()
        {
            var rows=(await Rpc("lm_comments",("p_post",m.Id))).Objects();
            await Store.LoadProfiles(rows.Select(r=>r.Str("sender_id")??""));
            list.Children.Clear();
            foreach(var row in rows){
                var comment=Message.From(row);
                list.Children.Add(T.Txt(Store.DisplayName(comment.SenderId)+" · "+Fmt.ListTime(comment.CreatedAt),12,T.A2,true));
                list.Children.Add(T.Txt(comment.Preview));
            }
            if(rows.Count==0)list.Children.Add(T.Txt("Комментариев пока нет",14,T.Muted));
        }
        await Load();
        var input=new TextBox{PlaceholderText="Комментарий",MaxLength=4000,AcceptsReturn=true};
        await Show("Комментарии",Stack(list,input,Btn(UiLanguage.Tr("Опубликовать"),async()=>{
            if(input.Text.Trim().Length==0)return;
            await Rpc("lm_comment_add",("p_post",m.Id),("p_body",input.Text.Trim()));
            input.Text="";await Load();
        })));
    }

    public static async Task Stats(ChatItem c)
    {
        var stats=await Rpc("lm_channel_stats",("p_chat",c.Id));
        var page=Stack(T.Txt($"{stats.Int("subscribers")} подписчиков",23,T.Text,true),
            T.Txt($"За 7 дней  ·  +{stats.Int("joined_7d")} подписчиков  ·  {stats.Int("posts_7d")} публикаций"));
        var days=stats.Arr("days").Objects();
        foreach(var key in new[]{"joined","posts"}){
            page.Children.Add(T.Txt(key=="joined"?"Подписки по дням":"Публикации по дням",16,T.Text,true));
            double max=Math.Max(1,days.Select(x=>x.Int(key)??0).DefaultIfEmpty().Max());
            var bars=new StackPanel{Orientation=Orientation.Horizontal,Spacing=3,Height=106};
            foreach(var d in days.TakeLast(30)){
                var count=d.Int(key)??0;
                var bar=new Border{VerticalAlignment=VerticalAlignment.Bottom,Background=key=="posts"?T.A2:T.A1,Height=2+100*count/max,Width=9,CornerRadius=new CornerRadius(4)};
                ToolTipService.SetToolTip(bar,d.Str("d")+" · "+count);
                bars.Children.Add(bar);
            }
            page.Children.Add(bars);
        }
        await Show("Статистика канала",page);
    }

    public static async Task Manage(ChatItem c)
    {
        var p=Stack();
        p.Children.Add(Btn(UiLanguage.Tr("Обои чата"),()=>WallLayer.Configure(c.Id)));
        if(c.IsPrivate&&!c.PeerBot&&!c.IsSaved)p.Children.Add(Btn("Включить огонёк",async()=>await Save("lm_streak_enable",("p_chat",c.Id))));
        if(c.IsPrivate||c.IsAdmin){
            var ttl=Choice("Автоудаление новых сообщений","Выключено","Через час","Через сутки","Через неделю","Через месяц");
            p.Children.Add(ttl);
            p.Children.Add(Btn("Применить таймер",async()=>{
                if(await Ask("Изменить таймер для участников?",T.Txt(ttl.SelectedItem.ToString()!),"Изменить"))
                    await Save("lm_set_chat_ttl",("p_chat",c.Id),("p_seconds",new[]{0,3600,86400,604800,2592000}[ttl.SelectedIndex]));
            }));
        }
        if(c.IsChannel&&c.IsAdmin)p.Children.Add(Btn(UiLanguage.Tr("Статистика канала"),()=>Stats(c)));
        if(c.IsAdmin&&!c.IsPrivate){
            var allowed=new TextBox{Header="Разрешённые реакции через пробел",PlaceholderText="Пусто · все реакции"};
            p.Children.Add(allowed);
            p.Children.Add(Btn("Сохранить реакции",async()=>await Save("lm_set_reactions",("p_chat",c.Id),("p_list",string.IsNullOrWhiteSpace(allowed.Text)?null:allowed.Text.Split(' ',StringSplitOptions.RemoveEmptyEntries).Distinct().ToArray()))));
            if(c.Type=="group"){
                var mode=Choice("Кто может начать звонок","Все","Администраторы","Никто");
                p.Children.Add(mode);p.Children.Add(Btn("Сохранить права звонков",async()=>await Save("lm_set_group_calls",("p_chat",c.Id),("p_mode",new[]{"all","admins","off"}[mode.SelectedIndex]))));
            }
            p.Children.Add(Btn("Заявки на вступление",async()=>{
                var box=Stack(Btn("Включить одобрение",async()=>await Save("lm_set_join_requests",("p_chat",c.Id),("p_on",true))),
                    Btn("Отключить одобрение",async()=>await Save("lm_set_join_requests",("p_chat",c.Id),("p_on",false))));
                foreach(var req in (await Rpc("lm_requests_list",("p_chat",c.Id))).Objects()){
                    var id=req.Str("user_id")!;
                    var name=(await Store.GetProfile(id))?.Name??id;
                    var row=Stack(T.Txt(name));
                    foreach(bool yes in new[]{true,false})row.Children.Add(Btn(yes?"Принять":"Отклонить",async()=>{
                        await Rpc("lm_request_decide",("p_chat",c.Id),("p_user",id),("p_ok",yes));
                        box.Children.Remove(row);
                    }));
                    box.Children.Add(row);
                }
                await Show("Заявки",box);
            }));
            if(c.Role=="owner"){
                p.Children.Add(Btn("Администраторы",async()=>{
                    var list=Stack();
                    var members=await Api.Select("lm_members",Api.Q(("chat_id","eq."+c.Id),("select","user_id,role")));
                    await Store.LoadProfiles(members.Select(x=>x.Str("user_id")!));
                    foreach(var member in members.Where(m=>m.Str("role")!="owner")){
                        var uid=member.Str("user_id")!;
                        bool admin=member.Str("role")=="admin";
                        var title=Store.DisplayName(uid)+(admin?" · Снять права":" · Назначить администратором");
                        list.Children.Add(Btn(title,async()=>{
                            if(!await Ask("Изменить права?",T.Txt(title),"Подтвердить"))return;
                            await Save("lm_set_role",("p_chat",c.Id),("p_user",uid),("p_role",admin?"member":"admin"));
                            Sheet.CloseTop();
                        }));
                    }
                    await Show("Участники",list);
                }));
                if(c.IsChannel)p.Children.Add(Btn("Привязать группу для обсуждений",async()=>{
                    var groups=Stack();
                    foreach(var g in Store.Chats.Where(x=>x.Role=="owner"&&x.Type=="group"))
                        groups.Children.Add(Btn(g.DisplayName,async()=>{
                            if(!await Ask("Связать канал с группой?",T.Txt(g.DisplayName),"Связать"))return;
                            await Save("lm_link_discussion",("p_channel",c.Id),("p_group",g.Id));Sheet.CloseTop();
                        }));
                    if(groups.Children.Count==0)groups.Children.Add(T.Txt("Сначала создайте группу"));
                    await Show("Обсуждения",groups);
                }));
                var protect=new ToggleSwitch{Header="Запретить копирование и пересылку",IsOn=(await Rpc("lm_chat_protected",("p_chat",c.Id)))?.GetValue<bool>()==true};
                p.Children.Add(protect);
                p.Children.Add(Btn("Сохранить защиту",async()=>{
                    await Save("lm_set_protected",("p_chat",c.Id),("p_on",protect.IsOn));Protected[c.Id]=protect.IsOn;
                }));
            }
        }
        await Show("Управление чатом",p);
    }
    static readonly Dictionary<string,bool> Protected=new();
    public static bool Locked(string chat)=>Protected.GetValueOrDefault(chat);
    public static async Task LoadProtection(string chat)
    {
        if(Store.Chat(chat)?.IsPrivate!=false)return;
        Protected[chat]=true;
        try { Protected[chat]=(await Rpc("lm_chat_protected",("p_chat",chat)))?.GetValue<bool>()==true; } catch {}
    }
}
