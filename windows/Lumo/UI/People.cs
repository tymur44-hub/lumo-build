using Lumo.Core;
using System.Text.Json.Nodes;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Media;
using static Lumo.UI.Actions;

namespace Lumo.UI;

static class People
{
    static MediaPlayerElement Player(string url, bool video)
    {
        var player = new MediaPlayerElement { Height=video ? 200 : 68, AutoPlay=video, AreTransportControlsEnabled=!video,
            Stretch=Stretch.UniformToFill, Source=Windows.Media.Core.MediaSource.CreateFromUri(new Uri(Net.MediaUrl(url))) };
        player.Loaded+=(_,_)=>{ if (video && player.MediaPlayer is {} p) { p.IsMuted=true; p.IsLoopingEnabled=true; } };
        player.Unloaded+=(_,_)=>player.MediaPlayer?.Pause();
        return player;
    }

    public static async Task<UIElement> Profile(string id,bool self,Action<string>? select=null)
    {
        var data=(await Rpc("lm_profiles_get",("p_ids",new[]{id}))).Objects().FirstOrDefault();
        var user=data==null?await Store.GetProfile(id):Lumo.Core.Profile.From(data);
        if(user==null)return T.Txt("Профиль недоступен");
        var page=Stack();
        var hero=Stack();
        hero.Background=T.AvatarBrush(data.Int("profile_bg")??user.Color);
        hero.Padding=new Thickness(14,26,14,18);
        hero.CornerRadius=new CornerRadius(26);
        var av=new AvatarView(112){HorizontalAlignment=HorizontalAlignment.Center};
        av.Set(user.Name,user.AvatarUrl,user.Color);
        hero.Children.Add(av);
        void Center(string label,double size,bool bold=false)
        {
            var t=T.Txt(label,size,T.White,bold,1);
            t.HorizontalAlignment=HorizontalAlignment.Center;
            hero.Children.Add(t);
        }
        Center(user.Name+(user.Premium?"  ✦":""),24,true);
        Center(self||Store.Online.Contains(id)?"в сети":Fmt.LastSeen(user.LastSeen,user.ShowSeen),13);
        page.Children.Add(hero);
        if(user.AvatarUrl!=null) av.Tapped+=async (_,_)=>await Show(user.Name,new Image{Source=T.Bitmap(user.AvatarUrl),MaxHeight=480});
        if(data.Get("profile_music") is JsonObject music && music.Str("url") is string url)
        {
            hero.Children.Add(T.Txt("♫  "+music.Str("title")+"  "+music.Str("artist"),14,T.White,true,1));
            hero.Children.Add(Player(url,false));
        }
        page.Children.Add(Link("Имя пользователя   @"+user.Username,()=>{
            var d=new Windows.ApplicationModel.DataTransfer.DataPackage();
            d.SetText("@"+user.Username); Windows.ApplicationModel.DataTransfer.Clipboard.SetContent(d);Store.Say("Скопировано");
        }));
        if(self)
        {
            page.Children.Add(Link(UiLanguage.Tr("Мой QR-код"),()=>select?.Invoke("qr")));
            page.Children.Add(Link(UiLanguage.Tr("Изменить профиль"),()=>select?.Invoke("profile")));
            try {
                var state=await Rpc("lm_my_phone");
                var phone=(state as JsonObject??state.Objects().FirstOrDefault()).Str("phone");
                if(!string.IsNullOrEmpty(phone))page.Children.Add(T.Txt("Номер телефона   +"+phone.TrimStart('+')));
            } catch {}
        }
        if(user.Bio.Length>0) page.Children.Add(T.Txt(user.Bio,15));
        if(user.Birthday is {} birthday) page.Children.Add(T.Txt("День рождения   "+birthday,14,T.Muted));
        if(data.Str("channel_id") is string channel) page.Children.Add(Link("Канал   "+data.Str("channel_title"),()=>App.Win?.OpenChat(channel)));
        try {
            var videos=(await Rpc("lm_avatar_videos",("p_ids",new[]{id}))).Objects();
            if(videos.FirstOrDefault().Str("video") is string v)
            {
                var clip=Player(v,true);clip.Width=200;
                hero.Children.Remove(av);
                hero.Children.Insert(0,new Border{CornerRadius=new CornerRadius(100),Width=200,Height=200,Child=clip,HorizontalAlignment=HorizontalAlignment.Center});
            }
            var extra=await Rpc("lm_profile_extra",("p_id",id));
            var obj=extra as JsonObject??extra.Objects().FirstOrDefault();
            if(obj.Str("cover") is string cover) hero.Background=new ImageBrush{ImageSource=T.Bitmap(cover),Stretch=Stretch.UniformToFill};
            foreach(var l in obj.Arr("links").Objects())
                if(Uri.TryCreate(l.Str("url"),UriKind.Absolute,out var uri) && uri.Scheme is "http" or "https")
                    page.Children.Add(Btn(l.Str("title")+"  ·  "+uri.Host,async()=>await Windows.System.Launcher.LaunchUriAsync(uri)));
        } catch {}
        if(data.Int("posts")>0)
        {
            page.Children.Add(T.Txt("Публикации",18,T.Text,true));
            foreach(var post in (await Rpc("lm_profile_posts",("p_user",id))).Objects())
                StoryActions.Post(page,post);
        }
        return page;
    }

    public static void EditExtras(StackPanel p)
    {
        p.Children.Add(Btn("Видеоаватар",async()=>{
            var file=await Pick(".mp4"); if(file==null)return;
            var props=await file.Properties.GetVideoPropertiesAsync();
            if(props.Duration.TotalSeconds>10){ Store.Say("Выберите ролик до 10 секунд");return; }
            if(!await Ask("Видеоаватар",T.Txt(file.Name+" · Видео будет видно в профиле"),"Установить"))return;
            await Save("lm_set_avatar_video",("p_video",await Upload(file)),("p_cover",Store.Me?.AvatarUrl));
        }));
        p.Children.Add(Btn("Музыка в профиле",async()=>{
            var f=await Pick(".mp3",".m4a",".wav");if(f==null)return;
            var info=await f.Properties.GetMusicPropertiesAsync();
            var title=new TextBox{Header=UiLanguage.Tr("Название"),Text=string.IsNullOrEmpty(info.Title)?f.DisplayName:info.Title};
            var artist=new TextBox{Header="Исполнитель",Text=info.Artist??""};
            if(await Ask("Добавить музыку",Stack(title,artist)))
                await Save("lm_set_profile_music",("p",J.O(("url",await Upload(f)),("title",title.Text),("artist",artist.Text))));
        }));
        p.Children.Add(Btn("Убрать музыку",async()=>{if(await Ask("Музыка",T.Txt("Удалить трек из профиля?"),"Удалить"))await Save("lm_set_profile_music",("p",null));}));
        p.Children.Add(Btn(UiLanguage.Tr("Персональные цвета"),async()=>{
            var colors=new Grid{ColumnSpacing=6};
            int selected=Store.Me?.Color??0;
            for(int i=0;i<8;i++){
                var n=i;
                var b=new Button{Background=T.AvatarBrush(i),Height=36,Width=36,CornerRadius=new CornerRadius(18)};
                b.Click+=(_,_)=>{selected=n;foreach(Button x in colors.Children)x.Content=null;b.Content="✓";};
                Grid.SetColumn(b,i);colors.ColumnDefinitions.Add(new ColumnDefinition());colors.Children.Add(b);
            }
            if(await Ask("Цвет профиля",colors))await Save("lm_set_profile_style",("p_bg",selected),("p_pattern",null));
        }));
        p.Children.Add(Btn("Обложка и ссылки",async()=>{
            var raw=await Rpc("lm_profile_extra",("p_id",Store.MyId));
            var extra=raw as JsonObject??raw.Objects().FirstOrDefault();
            var links=extra.Arr("links").Objects();
            var cover=extra.Str("cover");
            Windows.Storage.StorageFile? image=null;
            var name=T.Txt(cover==null?"Без обложки":"Установлена обложка",13,T.Muted);
            var form=Stack(name,Btn("Выбрать обложку",async()=>{var f=await Pick(".jpg",".png",".jpeg");if(f!=null){image=f;name.Text=f.Name;}}),
                Link("Убрать обложку",()=>{cover=null;image=null;name.Text="Без обложки";}));
            var fields=new List<(TextBox Title,TextBox Url)>();
            for(int i=0;i<3;i++){
                var link=links.ElementAtOrDefault(i);
                var t=new TextBox{PlaceholderText="Название ссылки",Text=link.Str("title")??""};
                var u=new TextBox{PlaceholderText="https://",Text=link.Str("url")??""};
                form.Children.Add(t);form.Children.Add(u);fields.Add((t,u));
            }
            if(!await Ask("Оформление профиля",form))return;
            var result=new JsonArray();
            foreach(var field in fields){
                if(field.Url.Text.Trim().Length==0)continue;
                if(!Uri.TryCreate(field.Url.Text,UriKind.Absolute,out var u)||u.Scheme is not ("http" or "https")) {Store.Say("Проверьте ссылку");return;}
                result.Add(J.O(("url",u.AbsoluteUri),("title",field.Title.Text)));
            }
            if(image!=null)cover=await Upload(image);
            await Save("lm_set_profile_extra",("p_cover",cover),("p_links",result));
        }));
        p.Children.Add(Btn("Эмодзи-статус",async()=>await StatusPicker.Show()));
    }

    public static async Task<UIElement> Contacts()
    {
        var filter=new TextBox{PlaceholderText="Поиск по контактам"};
        var list=Stack();
        TextChangedEventHandler? previous=null;
        async Task Refresh()
        {
            var contacts=await Api.Select("lm_contacts",Api.Q(("select","contact_id,alias,note,photo")));
            await Store.LoadProfiles(contacts.Select(o=>o.Str("contact_id")!));
            void Render()
            {
                list.Children.Clear();
                foreach(var row in contacts.OrderBy(r=>r.Str("alias")??Store.Profiles.GetValueOrDefault(r.Str("contact_id")!)?.Name))
                {
                    if(row.Str("contact_id") is not string id || Store.Profiles.GetValueOrDefault(id) is not {} person || person.IsBot)continue;
                    var name=row.Str("alias")??person.Name;
                    if(!(name+" "+person.Username).Contains(filter.Text,StringComparison.CurrentCultureIgnoreCase))continue;
                    var button=Btn(name,async()=>{
                        var alias=new TextBox{Header=UiLanguage.Tr("Имя в контактах"),Text=name};
                        var note=new TextBox{Header=UiLanguage.Tr("Заметка"),Text=row.Str("note")??""};
                        var card=Stack(Btn(UiLanguage.Tr("Профиль"),async()=>await Show(person.Name,await Profile(id,false))),
                            Btn(UiLanguage.Tr("Написать"),async()=>{var cid=await Store.OpenDm(id);if(cid!=null){Sheet.CloseTop();App.Win?.OpenChat(cid);}}),alias,note);
                        var answer=await new Sheet{Title=name,Content=card,PrimaryButtonText=UiLanguage.Tr("Сохранить"),SecondaryButtonText=UiLanguage.Tr("Удалить"),CloseButtonText=UiLanguage.Tr("Отмена"),DangerSecondary=true}.ShowAsync();
                        if(answer==ContentDialogResult.Secondary){
                            if(!await Ask("Удалить из контактов?",T.Txt(name),"Удалить"))return;
                            await Api.Raw("DELETE","/rest/v1/lm_contacts",Api.Q(("contact_id","eq."+id)));
                            contacts.Remove(row);
                        }else if(answer==ContentDialogResult.Primary){
                            await Rpc("lm_set_alias",("p_user",id),("p_alias",alias.Text.Trim()));
                            await Rpc("lm_set_contact_extra",("p_user",id),("p_note",note.Text),("p_photo",row.Str("photo")));
                            row["alias"]=alias.Text;row["note"]=note.Text;
                        }else return;
                        await Store.ContactIds(true);await Store.LoadChats();Render();
                    });
                    var avatar=new AvatarView(40);avatar.Set(name,row.Str("photo")??person.AvatarUrl,person.Color);
                    var line=new StackPanel{Orientation=Orientation.Horizontal,Spacing=12};
                    line.Children.Add(avatar);line.Children.Add(Stack(T.Txt(name,14,T.Text,true,1),T.Txt("@"+person.Username,12,T.Muted)));
                    button.Content=line;button.HorizontalContentAlignment=HorizontalAlignment.Left;
                    list.Children.Add(button);
                }
                if(list.Children.Count==0)list.Children.Add(T.Txt("Контактов не найдено",13,T.Muted));
            }
            if(previous!=null)filter.TextChanged-=previous;
            previous=(_,_)=>Render();
            filter.TextChanged+=previous;Render();
        }
        var add=Btn("Добавить по имени пользователя",async()=>{
            var input=new TextBox{PlaceholderText="@username"};
            if(!await Ask("Добавить контакт",input,"Найти"))return;
            var key=input.Text.Trim().TrimStart('@');
            if(key.Length<3)return;
            var match=(await Store.Search(key)).FirstOrDefault(x=>x.Kind=="user"&&string.Equals(x.Username,key,StringComparison.OrdinalIgnoreCase));
            if(match==null){Store.Say("Пользователь не найден");return;}
            if(!await Ask("Добавить контакт?",T.Txt(match.Name+"  @"+match.Username),"Добавить"))return;
            await Api.Insert("lm_contacts",J.O(("contact_id",match.Id)));
            await Store.ContactIds(true);await Refresh();
        });
        await Refresh();
        var import=Btn("Найти контакты из vCard",async()=>{
            var file=await Pick(".vcf");if(file==null)return;
            var numbers=new HashSet<string>();
            foreach(var line in await File.ReadAllLinesAsync(file.Path)){
                if(!line.StartsWith("TEL",StringComparison.OrdinalIgnoreCase)||!line.Contains(':'))continue;
                var phone=new string(line[(line.IndexOf(':')+1)..].Where(char.IsAsciiDigit).ToArray());
                if(phone.Length==11&&phone[0]=='8')phone="7"+phone[1..];
                if(phone.Length==10&&phone[0]=='9')phone="7"+phone;
                if(phone.Length==11&&phone.StartsWith("79"))numbers.Add(phone);
            }
            if(numbers.Count==0){Store.Say("В файле нет мобильных номеров +7");return;}
            if(!await Ask("Поиск контактов",T.Txt($"Передать Люмо номера из файла ({numbers.Count}) для поиска зарегистрированных пользователей?"),"Найти"))return;
            var existing=(await Store.ContactIds(true)).ToHashSet();
            var matches=Stack();
            foreach(var chunk in numbers.Chunk(400))
                foreach(var contact in (await Rpc("lm_match_contacts",("p_phones",chunk))).Objects()){
                    if(contact.Str("user_id") is not string id||id==Store.MyId||!existing.Add(id))continue;
                    Button? button=null;
                    button=Btn("Добавить · "+contact.Str("name")+"  +"+contact.Str("phone"),async()=>{
                        await Api.Insert("lm_contacts",J.O(("contact_id",id)));matches.Children.Remove(button);
                        await Store.ContactIds(true);await Refresh();
                    });
                    matches.Children.Add(button);
                }
            if(matches.Children.Count==0)matches.Children.Add(T.Txt("Новых контактов не найдено"));
            await Show("Контакты в Люмо",matches);
        });
        return Stack(filter,add,import,list);
    }

    public static async Task<UIElement> Friends()
    {
        var rows=await Rpc("lm_close_friends_get") as JsonArray??new JsonArray();
        var ids=rows.Select(x=>x is JsonValue ? x.GetValue<string>() : x.Str("lm_close_friends_get")).OfType<string>().ToList();
        var label=T.Txt("В списке · "+ids.Count);
        return Stack(label,Btn("Изменить список",async()=>{
            var result=await ChoosePeople("Близкие друзья",ids);if(result==null)return;
            await Save("lm_close_friends_set",("p_ids",result));ids=result;label.Text="В списке · "+ids.Count;
        }));
    }

    public static async Task Security()
    {
        var state=await Rpc("lm_my_phone");
        var on=(state as JsonObject??state.Objects().FirstOrDefault()).Bool("tfa");
        var old=new PasswordBox{Header="Текущий пароль",Visibility=on?Visibility.Visible:Visibility.Collapsed};
        var next=new PasswordBox{Header=UiLanguage.Tr("Новый пароль")};
        var repeat=new PasswordBox{Header=UiLanguage.Tr("Повторите пароль")};
        var hint=new TextBox{PlaceholderText="Подсказка"};
        var answer=await new Sheet{Title="Двухэтапная защита",Content=Stack(old,next,repeat,hint),
            SecondaryButtonText=on?"Отключить":"",DangerSecondary=true,PrimaryButtonText=UiLanguage.Tr("Сохранить"),CloseButtonText=UiLanguage.Tr("Отмена")}.ShowAsync();
        if(answer==ContentDialogResult.Secondary && on)await Save("lm_tfa_remove",("p_pwd",old.Password));
        if(answer!=ContentDialogResult.Primary)return;
        if(next.Password.Length<6||next.Password!=repeat.Password||hint.Text.Contains(next.Password)){Store.Say("Проверьте пароль, повтор и подсказку");return;}
        await Save("lm_tfa_set",("p_old",old.Password),("p_new",next.Password),("p_hint",hint.Text));
    }

    public static async Task<UIElement> Paid()
    {
        var price=new NumberBox{Header="Люмены за сообщение · 0 отключает оплату",Minimum=0,Value=(await Rpc("lm_paid_get"))?.GetValue<int>()??0};
        return Stack(price,Btn("Установить цену",async()=>{
            if(double.IsFinite(price.Value)&&await Ask("Подтверждение",T.Txt($"Цена сообщения · {(int)price.Value} люм."),"Установить"))
                await Save("lm_paid_set",("p_price",(int)price.Value));
        }),Btn("Разрешить писать бесплатно",async()=>{
            var ids=await ChoosePeople("Доверенные пользователи",Array.Empty<string>());
            if(ids!=null)foreach(var id in ids) await Save("lm_paid_trust",("p_user",id));
        }));
    }

    public static async Task<UIElement> Referrals()
    {
        var r=await Rpc("lm_my_referrals");
        var p=Stack(T.Txt($"Приглашено · {r.Int("invited")??0}     Получено · {r.Int("earned")??0} люм.",16));
        if(r.Bool("can_claim")){
            var user=new TextBox{PlaceholderText="Кто вас пригласил?"};
            p.Children.Add(user);
            p.Children.Add(Btn("Подтвердить приглашение",async()=>await Save("lm_claim_referral",("p_username",user.Text.Trim().TrimStart('@')))));
        }
        return p;
    }

    static string DndKey=>"quiet_"+Store.MyId;
    public static bool Quiet=>Prefs.GetLong(DndKey)>DateTimeOffset.UtcNow.ToUnixTimeSeconds();
    public static async Task SyncDnd()
    {
        var state=await Rpc("lm_my_dnd");
        Prefs.Set(DndKey,state.Date("until")?.ToUnixTimeSeconds()??0L);
    }
    public static async Task<UIElement> Dnd()
    {
        var state=await Rpc("lm_my_dnd");
        var line=T.Txt(state.Date("until")>DateTimeOffset.Now?"До "+state.Date("until")?.ToLocalTime().ToString("g"):"Выключено");
        var text=new TextBox{Header="Статус",Text=state.Str("text")??""};
        var urgent=Choice("Срочные сообщения","Контакты","Все","Никто");
        urgent.SelectedIndex=state.Str("urgent") switch {"all"=>1,"none"=>2,_=>0};
        var p=Stack(line,text,urgent);
        foreach(var minutes in new[]{30,60,480,0})
            p.Children.Add(Btn(minutes==0?"Выключить":minutes==30?"На 30 минут":minutes==60?"На час":"На 8 часов",async()=>{
                var until=DateTimeOffset.UtcNow.AddMinutes(minutes);
                await Rpc("lm_set_dnd",("p_until",minutes==0?null:until.ToString("O")),("p_text",text.Text),("p_urgent",new[]{"contacts","all","none"}[urgent.SelectedIndex]));
                Prefs.Set(DndKey,minutes==0?0L:until.ToUnixTimeSeconds());
                if(minutes!=0)Prefs.Set(DndKey+"_from",DateTimeOffset.UtcNow.ToUnixTimeSeconds());
                line.Text=minutes==0?"Выключено":"До "+until.ToLocalTime().ToString("g");
            }));
        p.Children.Add(Btn("Сводка пропущенных сообщений",async()=>{
            var start=DateTimeOffset.FromUnixTimeSeconds(Prefs.GetLong(DndKey+"_from",DateTimeOffset.UtcNow.AddHours(-8).ToUnixTimeSeconds()));
            var summary=await Rpc("lm_dnd_summary",("p_from",start.ToString("O")),("p_to",DateTimeOffset.UtcNow.ToString("O")));
            await Show("Сводка",T.Txt($"Сообщений · {summary.Int("msgs")}\nЧатов · {summary.Int("chats")}"));
        }));
        return p;
    }
}
