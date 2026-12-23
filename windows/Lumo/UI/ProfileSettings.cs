using Lumo.Core;
using System.Text.Json.Nodes;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Media;
using Microsoft.UI.Xaml.Media.Animation;

namespace Lumo.UI;

public sealed partial class SettingsPage
{
    static readonly (uint Start,uint End)[] tones = {
        (0xFF6f8cff,0xFF3d4fd8),(0xFFb06bff,0xFF6a2fd8),(0xFFff6fae,0xFFd8336f),(0xFFff8a4c,0xFFe0442a),
        (0xFFffc24c,0xFFe08a12),(0xFF4cd98a,0xFF1f9e5c),(0xFF3cc6e0,0xFF1a7fa8),(0xFF7a8296,0xFF434a5e),
        (0xFFff5f6d,0xFFc0263a),(0xFF9be15d,0xFF4caf2e),(0xFF5ee7df,0xFF2a9d8f),(0xFF2b2d42,0xFF101120)
    };
    static readonly string[] patterns={"star.fill","heart.fill","sparkles","moon.stars.fill","leaf.fill","bolt.fill","music.note","pawprint.fill","snowflake","flame.fill","gamecontroller.fill","crown.fill","cloud.fill","camera.fill","airplane","sun.max.fill","@status"};
    static readonly string[] marks={"★","♥","✨","🌙","🍃","⚡","♫","🐾","❄","🔥","🎮","👑","☁","📷","✈","☀","☺"};
    internal static Grid BackgroundFor(Profile me)
    {
        var g=new Grid { IsHitTestVisible=false, CornerRadius=new CornerRadius(26) };
        if(me.ProfileBg is int bg && bg>=0 && bg<tones.Length) g.Background=T.Grad(tones[bg].Start,tones[bg].End);
        else g.Background=T.AvatarBrush(me.Color);
        int k=Array.IndexOf(patterns,me.Pattern);
        if(k>=0) {
            var glyph=me.Pattern=="@status" && me.EmojiStatus?.Length is >0 and <12 ? me.EmojiStatus : marks[k];
            for(int i=0;i<5;i++)g.RowDefinitions.Add(new RowDefinition());
            for(int i=0;i<8;i++)g.ColumnDefinitions.Add(new ColumnDefinition());
            for(int i=0;i<40;i++){
                var t=T.Txt(glyph,17+(i*7%8),T.White);
                t.Opacity=.21;t.HorizontalAlignment=HorizontalAlignment.Center;t.VerticalAlignment=VerticalAlignment.Center;
                t.Margin=new Thickness(i/8%2==0?0:14,0,0,0);
                Grid.SetRow(t,i/8);Grid.SetColumn(t,i%8);g.Children.Add(t);
            }
        }
        return g;
    }
    static Border Card(UIElement child)=>new(){Background=T.Panel2,CornerRadius=new CornerRadius(18),Padding=new Thickness(16),Child=child};
    static void Label(StackPanel parent,string title,string? text)
    {
        if(string.IsNullOrWhiteSpace(text))return;
        var stack=new StackPanel{Spacing=3};
        stack.Children.Add(T.Txt(title,12,T.Muted));
        var value=T.Txt(text,16);value.IsTextSelectionEnabled=true;
        stack.Children.Add(value);parent.Children.Add(stack);
    }
    internal static void AddMusic(StackPanel parent, Profile p)
    {
        if(!Uri.TryCreate(p.MusicInfo.Str("url"),UriKind.Absolute,out var uri) || uri.Scheme!="https")return;
        var stack=new StackPanel {Spacing=6};
        Label(stack,"♫  "+(p.MusicInfo.Str("artist")??"Музыка"),p.MusicInfo.Str("title")??"Музыка профиля");
        var audio=new MediaPlayerElement {Height=84,AutoPlay=false,AreTransportControlsEnabled=true};
        var play=T.Primary("▶  Слушать",()=>{
            try {
                audio.Source=Windows.Media.Core.MediaSource.CreateFromUri(new Uri(Net.MediaUrl(uri.AbsoluteUri)!));
                Music.Pause(); audio.MediaPlayer?.Play();
            } catch {Store.Say("Не удалось воспроизвести музыку");}
        });
        audio.Unloaded+=(_,_)=>{audio.MediaPlayer?.Pause();audio.Source=null;};
        stack.Children.Add(play);stack.Children.Add(audio);
        audio.Visibility=Visibility.Collapsed;
        play.Click+=(_,_)=>{play.Visibility=Visibility.Collapsed;audio.Visibility=Visibility.Visible;};
        parent.Children.Add(Card(stack));
    }
    static async Task<JsonObject?> Extra(string id)
    {
        var r=await Api.Rpc("lm_profile_extra",J.O(("p_id",id)));
        return r as JsonObject ?? r.Objects().FirstOrDefault();
    }
    internal static async Task AddLinks(StackPanel parent,Profile p)
    {
        if(!p.Premium || Store.Demo)return;
        try{
            var data=await Extra(p.Id);
            foreach(var l in data.Arr("links").Objects().Take(3)){
                if(!Uri.TryCreate(l.Str("url"),UriKind.Absolute,out var url) || url.Scheme is not ("http" or "https"))continue;
                var link=new HyperlinkButton {Content=(l.Str("title")??url.Host)+"  ·  "+url.Host};
                link.Click+=(_,_)=>Browser.Open(url);parent.Children.Add(link);
            }
        }catch(Exception e){App.Log("profile links: "+e.Message);}
    }

    async Task<UIElement> SelfPanel()
    {
        var me=Store.Me!;
        var sp=new StackPanel{Spacing=12,MaxWidth=530};
        var header=new Grid{CornerRadius=new CornerRadius(26)};
        header.Children.Add(BackgroundFor(me));
        var hero=new StackPanel{Spacing=8,Margin=new Thickness(12,40,12,22),HorizontalAlignment=HorizontalAlignment.Center};
        var avatar=new AvatarView(116){HorizontalAlignment=HorizontalAlignment.Center};
        avatar.Set(me.Name,me.AvatarUrl,me.Color);
        avatar.Tapped+=(_,_)=>ChangePhoto();
        hero.Children.Add(avatar);
        var name=new StackPanel{Orientation=Orientation.Horizontal,HorizontalAlignment=HorizontalAlignment.Center,Spacing=6};
        name.Children.Add(T.Txt(me.Name,23,T.White,true,1));
        if(me.Verified)name.Children.Add(VerifiedMark.Make("профиль",20));
        if(me.Premium && !string.IsNullOrEmpty(me.EmojiStatus))name.Children.Add(new StatusEmoji(me.EmojiStatus,24));
        else if(me.Premium) name.Children.Add(T.Txt("★",21,T.White));
        hero.Children.Add(name);
        var user=T.Txt("@"+me.Username,15,T.White);user.TextAlignment=TextAlignment.Center;
        user.Tapped+=(_,_)=>CopyLink();hero.Children.Add(user);header.Children.Add(hero);
        var add=T.IconButton("\uE710","Добавить историю",async()=>await StoriesStrip.Publish(win),40,18,T.White);
        var edit=T.IconButton("\uE70F","Изменить",()=>Select("profile"),40,18,T.White);
        foreach(var b in new[]{add,edit}){b.Background=T.B(0x44000000);b.Margin=new Thickness(10);b.VerticalAlignment=VerticalAlignment.Top;b.HorizontalAlignment=b==add?HorizontalAlignment.Left:HorizontalAlignment.Right;header.Children.Add(b);}
        sp.Children.Add(header);
        var bar=new StackPanel {Orientation=Orientation.Horizontal,HorizontalAlignment=HorizontalAlignment.Center,Spacing=6};
        bar.Children.Add(Pill("\uED14","QR-код",()=>Select("qr")));bar.Children.Add(Pill("\uE71B","Ссылка",CopyLink));
        bar.Children.Add(Pill("\uE76E","Статус",SetStatus));sp.Children.Add(bar);
        var info=new StackPanel {Spacing=12};
        if(!Store.Demo)try{var r=await Api.Rpc("lm_my_phone");Label(info,"номер телефона",(r as JsonObject ?? r.Objects().FirstOrDefault()).Str("phone"));}catch{}
        Label(info,"имя пользователя","@"+me.Username);Label(info,"о себе",me.Bio);
        if(DateTime.TryParse(me.Birthday,out var day))Label(info,"день рождения",day.ToString("d MMMM yyyy",new System.Globalization.CultureInfo("ru-RU")));
        sp.Children.Add(Card(info));
        if(me.ChannelId is string cid)sp.Children.Add(Pill("\uE789",me.ChannelTitle??"Канал",()=>shell.Open(cid)));
        AddMusic(sp,me);_ = AddLinks(info,me);
        var tabs=new StackPanel{Orientation=Orientation.Horizontal,HorizontalAlignment=HorizontalAlignment.Center,Spacing=8};
        tabs.Children.Add(Pill("\uE91B","Публикации",()=>Select("self")));
        tabs.Children.Add(Pill("\uF133","Подарки",()=>Select("owned")));
        sp.Children.Add(tabs);
        var own=Store.Stories.FirstOrDefault(x=>x.UserId==me.Id);
        if(own==null)sp.Children.Add(T.Txt("Нет активных историй",14,T.Muted));
        else foreach(var s in own.Items.AsEnumerable().Reverse()){
            var item=Pill(s.Kind=="video"?"\uE714":"\uE91B",Fmt.ListTime(s.CreatedAt)+"   ·   "+s.Views+" просмотров",()=>shell.OpenStory(s.Id));
            sp.Children.Add(item);
        }
        return sp;
    }
    async void SetStatus(){
        if(Store.Me?.Premium!=true){Select("premium");return;}
        await StatusPicker.Show();RefreshHero();
        if(current=="self"){current=null;Select("self");}
    }
    Task<UIElement> AccountsPanel()
    {
        var p=new StackPanel {Spacing=12};
        Label(p,"Текущий аккаунт",Store.Me?.Name+"   @"+Store.Me?.Username);
        p.Children.Add(Pill("\uE7F8","Устройства",()=>Select("devices")));
        p.Children.Add(Pill("\uF3B1","Выйти из аккаунта",Logout));
        return Task.FromResult<UIElement>(p);
    }
    async Task<UIElement> ActivityPanel(bool capsules)
    {
        var p=new StackPanel{Spacing=10};
        var rows=(await Api.Rpc(capsules?"lm_capsule_list":"lm_streaks")).Objects();
        p.Children.Add(T.Txt(capsules?"Сообщения, которые можно открыть в назначенное время.":"Обменивайтесь сообщениями каждый день, чтобы поддерживать огонёк.",14,T.Muted));
        foreach(var row in rows){
            if(row.Str("chat_id") is not string id || Store.Chat(id) is not {} c)continue;
            var at=row.Date("open_at");
            var text=capsules?(row.Bool("opened")?"Открыта":"Откроется")+" · "+at?.LocalDateTime.ToString("dd.MM.yyyy HH:mm")
                :$"🔥 {row.Int("count")??0}   ·   Рекорд {row.Int("best")??0}   ·   "+(row.Bool("done")?"Сегодня готово":"Ждём сообщений");
            var block=new StackPanel{Spacing=6};
            block.Children.Add(Pill(capsules?"\uE916":"\uE7C1",c.DisplayName,async()=>await shell.OpenChannelPost(id,capsules?row.Int("message_id"):null)));
            block.Children.Add(T.Txt(text,13,T.Muted));
            p.Children.Add(Card(block));
        }
        if(p.Children.Count==1)p.Children.Add(T.Txt(capsules?"Капсул пока нет":"Нет активных огоньков",15));
        if(!capsules){
            var active=rows.Where(r=>r.Bool("enabled")).Select(r=>r.Str("chat_id")).ToHashSet();
            var options=Store.Chats.Where(c=>c.IsPrivate && c.PeerId!=null && c.PeerId!=Store.MyId && !c.PeerBot && !active.Contains(c.Id)).ToList();
            var pick=new ComboBox {PlaceholderText="Выберите чат",HorizontalAlignment=HorizontalAlignment.Stretch};
            foreach(var c in options)pick.Items.Add(c.DisplayName);
            if(options.Count>0){
                p.Children.Add(pick);
                p.Children.Add(T.Primary("Зажечь огонёк",async()=>{
                    if(pick.SelectedIndex<0)return;
                    try{await Api.Rpc("lm_streak_enable",J.O(("p_chat",options[pick.SelectedIndex].Id)));if(current=="streaks"){current=null;Select("streaks");}}
                    catch(Exception ex){Store.Say(ex.Message);}
                }));
            }
        }
        return p;
    }
    Func<Task> Customize(Profile me,StackPanel sp)
    {
        ComboBox Pick(string title,IEnumerable<string> options,int index){
            var box=new ComboBox {Header=title,HorizontalAlignment=HorizontalAlignment.Stretch,CornerRadius=new CornerRadius(14)};
            foreach(var text in options)box.Items.Add(text);
            box.SelectedIndex=Math.Clamp(index,0,box.Items.Count-1);sp.Children.Add(box);return box;
        }
        var color=Pick("Персональные цвета",new[]{"Коралловый","Сиреневый","Голубой","Бирюзовый","Оранжевый","Розовый","Синий","Зелёный"},(me.Color%8+8)%8);
        var original=color.SelectedIndex;
        var bg=Pick("Оформление профиля",new[]{"Стандартное","Синий","Фиолетовый","Розовый","Оранжевый","Золотой","Зелёный","Бирюзовый","Серый","Красный","Лайм","Мята","Ночной"},(me.ProfileBg??-1)+1);
        var pattern=Pick("Узор Premium",new[]{"Без узора"}.Concat(marks),Array.IndexOf(patterns,me.Pattern)+1);
        pattern.IsEnabled=me.Premium;
        var preview=new Grid {Height=132,CornerRadius=new CornerRadius(24)};
        void Draw(){
            preview.Children.Clear();
            preview.Children.Add(BackgroundFor(me with {Color=color.SelectedIndex,ProfileBg=bg.SelectedIndex==0?null:bg.SelectedIndex-1,Pattern=pattern.SelectedIndex>0?patterns[pattern.SelectedIndex-1]:null}));
            var av=new AvatarView(80){HorizontalAlignment=HorizontalAlignment.Center,VerticalAlignment=VerticalAlignment.Center};
            av.Set(me.Name,me.AvatarUrl,color.SelectedIndex);preview.Children.Add(av);
        }
        bg.SelectionChanged+=(_,_)=>Draw();pattern.SelectionChanged+=(_,_)=>Draw();color.SelectionChanged+=(_,_)=>Draw();Draw();sp.Children.Add(preview);
        sp.Children.Add(Pill("\uE76E","Эмодзи-статус",SetStatus));
        var channels=Store.Chats.Where(x=>x.IsChannel && x.Role=="owner").ToList();
        var ids=channels.Select(c=>c.Id).ToList();var titles=channels.Select(c=>c.DisplayName).ToList();
        if(me.ChannelId is string id && !ids.Contains(id)){ids.Add(id);titles.Add(me.ChannelTitle??"Мой канал");}
        var channel=Pick("Канал",new[]{"Не показывать"}.Concat(titles),ids.IndexOf(me.ChannelId)+1);
        var music=T.Txt(me.MusicInfo.Str("title")??"Музыка профиля",14);
        sp.Children.Add(music);
        Windows.Storage.StorageFile? track=null;bool clear=false;
        sp.Children.Add(Pill("\uE8D6","Выбрать музыку",async()=>{
            try{
                var picker=new Windows.Storage.Pickers.FileOpenPicker();
                WinRT.Interop.InitializeWithWindow.Initialize(picker,win.Hwnd);
                foreach(var ext in new[]{".mp3",".m4a",".wav"})picker.FileTypeFilter.Add(ext);
                if(await picker.PickSingleFileAsync() is {} file){
                    if((await file.GetBasicPropertiesAsync()).Size>20*1024*1024){Store.Say("Выберите аудио до 20 МБ");return;}
                    track=file;clear=false;music.Text=file.DisplayName;
                }
            }catch(Exception e){Store.Say(e.Message);}
        }));
        sp.Children.Add(Pill("\uE74D","Убрать музыку",()=>{clear=true;track=null;music.Text="Без музыки";}));
        sp.Children.Add(Pill("\uE72E","Изменить пароль",async()=>{
            var first=new PasswordBox {PlaceholderText="Новый пароль"};
            var second=new PasswordBox {PlaceholderText="Повторите пароль"};
            var form=new StackPanel {Spacing=10,Children={first,second}};
            var sheet=new Sheet{Title="Пароль",Content=form,PrimaryButtonText="Изменить пароль",CloseButtonText="Отмена"};
            try {
                if(await sheet.ShowAsync()!=ContentDialogResult.Primary || Store.MyId!=me.Id || Store.Demo)return;
                if(first.Password.Length<6 || first.Password!=second.Password){Store.Say("Пароли должны совпадать и содержать не менее 6 символов");return;}
                await Api.Raw("PUT","/auth/v1/user",body:J.O(("password",first.Password)));
                Store.Say("Пароль изменён");
            }catch{Store.Say("Не удалось изменить пароль");}
            finally{first.Password="";second.Password="";}
        }));
        var links=new StackPanel{Spacing=6};
        sp.Children.Add(links);
        var fields=new List<(TextBox Title,TextBox Url)>();
        JsonObject? extra=null;bool dirty=false;
        async Task LoadExtra(){
            try{
                extra=await Extra(me.Id)??new JsonObject();
                var saved=extra.Arr("links").Objects();
                links.Children.Add(T.Txt("Ссылки в профиле",15,T.Text,true));
                for(int i=0;i<3;i++){
                    var row=saved.ElementAtOrDefault(i);
                    var title=new TextBox{PlaceholderText="Название",Text=row.Str("title")??"",MaxLength=60};
                    var url=new TextBox{PlaceholderText="https://",Text=row.Str("url")??"",MaxLength=512};
                    title.TextChanged+=(_,_)=>dirty=true;url.TextChanged+=(_,_)=>dirty=true;
                    fields.Add((title,url));links.Children.Add(title);links.Children.Add(url);
                }
            }catch(Exception e){App.Log("profile extra: "+e.Message);}
        }
        if(me.Premium && !Store.Demo)_=LoadExtra();
        return async()=>{
            if(Store.MyId!=me.Id)return;
            var updates=new JsonObject();
            if(color.SelectedIndex!=original)updates["color"]=color.SelectedIndex;
            string? cid=channel.SelectedIndex>0?ids[channel.SelectedIndex-1]:null;
            if(cid!=me.ChannelId)updates["channel_id"]=cid;
            if(updates.Count>0)await Api.Update("lm_profiles",Api.Q(("id",me.Id)),updates);
            int? b=bg.SelectedIndex>0?bg.SelectedIndex-1:null;
            string? pt=pattern.SelectedIndex>0?patterns[pattern.SelectedIndex-1]:null;
            if(b!=me.ProfileBg || pt!=me.Pattern)await Api.Rpc("lm_set_profile_style",J.O(("p_bg",b),("p_pattern",pt)));
            if(dirty && extra!=null){
                var items=new JsonArray();
                foreach(var field in fields){
                    string t=field.Title.Text.Trim(),u=field.Url.Text.Trim();
                    if(t.Length==0 && u.Length==0)continue;
                    if(t.Length==0 || !Uri.TryCreate(u,UriKind.Absolute,out var link) || link.Scheme is not ("https" or "http"))throw new Exception("Проверьте название и адрес ссылки");
                    items.Add(J.O(("title",t),("url",u)));
                }
                await Api.Rpc("lm_set_profile_extra",J.O(("p_links",items),("p_cover",extra.Str("cover"))));dirty=false;
            }
            if(track!=null){
                var file=track;
                var meta=await file.Properties.GetMusicPropertiesAsync();
                var url=await Api.Upload(await File.ReadAllBytesAsync(file.Path),file.FileType.TrimStart('.'),file.ContentType);
                await Api.Rpc("lm_set_profile_music",J.O(("p",J.O(("url",url),("title",string.IsNullOrEmpty(meta.Title)?file.DisplayName:meta.Title),("artist",meta.Artist),("dur",meta.Duration.TotalSeconds)))));
                track=null;
            }else if(clear){await Api.Rpc("lm_set_profile_music",J.O(("p",null)));clear=false;}
            await Store.LoadMe();
            me=Store.Me??me;original=color.SelectedIndex;
        };
    }
}
