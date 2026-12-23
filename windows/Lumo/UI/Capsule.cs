using Lumo.Core;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Media;
using Microsoft.UI.Xaml.Media.Animation;

namespace Lumo.UI;

internal static class Capsule
{
    internal static async Task Compose(MainWindow win,string id)
    {
        if(Store.Chat(id) is not { CanPost:true } chat || Store.Demo)return;
        var account=Store.MyId;
        var date=new CalendarDatePicker { Header="Дата открытия", Date=DateTimeOffset.Now.AddDays(1), MinDate=DateTimeOffset.Now.Date,HorizontalAlignment=HorizontalAlignment.Stretch };
        var time=new TimePicker { Header="Время", ClockIdentifier="24HourClock",Time=new TimeSpan(DateTime.Now.Hour,DateTime.Now.Minute,0) };
        var text=new TextBox {PlaceholderText="Сообщение",AcceptsReturn=true,MinHeight=84,MaxHeight=160,TextWrapping=TextWrapping.Wrap,MaxLength=3000};
        var photo=new Button {Content="Добавить фото"};
        Windows.Storage.StorageFile? file=null;
        photo.Click+=async(_,_)=>{
            if(file!=null){file=null;photo.Content="Добавить фото";return;}
            try{
                var picker=new Windows.Storage.Pickers.FileOpenPicker();
                WinRT.Interop.InitializeWithWindow.Initialize(picker,win.Hwnd);
                foreach(var ext in new[]{".jpg",".jpeg",".png"})picker.FileTypeFilter.Add(ext);
                var picked=await picker.PickSingleFileAsync();
                if(picked==null)return;
                if((await picked.GetBasicPropertiesAsync()).Size>20*1024*1024){Store.Say("Выберите фото до 20 МБ");return;}
                file=picked;photo.Content="Убрать фото";
            }catch(Exception e){Store.Say(e.Message);}
        };
        var layout=new StackPanel{Spacing=10,Children={T.Txt(chat.DisplayName,15,T.A2,true,1),date,time,text,photo}};
        var dialog=new Sheet{Title="Капсула времени",Content=layout,PrimaryButtonText="Отправить",CloseButtonText="Отмена"};
        try {
            if(await dialog.ShowAsync()!=ContentDialogResult.Primary || Store.MyId!=account)return;
            if(date.Date==null || string.IsNullOrWhiteSpace(text.Text)&&file==null){Store.Say("Выберите дату и добавьте текст или фото");return;}
            var at=new DateTimeOffset(DateTime.SpecifyKind(date.Date.Value.Date+time.Time,DateTimeKind.Local));
            if(at<=DateTimeOffset.Now){Store.Say("Укажите будущее время");return;}
            await Store.Prep(id);
            string Protect(string value) => E2E.Encrypt(id,value) ?? (chat.IsPrivate && !chat.PeerBot ? throw new InvalidOperationException("Ключ шифрования недоступен") : value);
            var payload=J.O(("kind",file==null?"text":"image"));
            if(!string.IsNullOrWhiteSpace(text.Text))payload["text"]=Protect(text.Text.Trim());
            if(file!=null){
                var url=await Api.Upload(await File.ReadAllBytesAsync(file.Path),file.FileType.TrimStart('.'),file.ContentType);
                payload["image"]=Protect(url);
            }
            if(Store.MyId!=account)return;
            await Api.Rpc("lm_capsule_send",J.O(("p_chat",id),("p_open_at",at.UtcDateTime.ToString("O")),("p_payload",payload)));
            await Store.LoadMessages(id);Store.Say("Капсула отправлена");
        }catch(Exception e){Store.Say(e.Message);}
    }

    internal static FrameworkElement Card(Message m)
    {
        var at=m.Meta.Date("open_at")??m.CreatedAt;
        var root=new StackPanel {Spacing=8,Width=240,ChildrenTransitions=new TransitionCollection{new EntranceThemeTransition {FromVerticalOffset=10}}};
        root.Children.Add(T.Txt("⌛  Капсула времени",16,T.White,true));
        root.Children.Add(T.Txt(at.ToLocalTime().ToString("dd.MM.yyyy · HH:mm"),13,T.White));
        var open=new Button {Content="Открыть",CornerRadius=new CornerRadius(14),HorizontalAlignment=HorizontalAlignment.Stretch};
        root.Children.Add(open);
        open.Click+=async(_,_)=>{
            if(at>DateTimeOffset.Now && m.SenderId!=Store.MyId){Store.Say("Ещё рано открывать капсулу");return;}
            open.IsEnabled=false;
            try{
                var response=await Api.Rpc("lm_capsule_open",J.O(("p_msg",m.Id)));
                var data=response.Obj("payload");
                await Store.Prep(m.ChatId);
                string? Read(string key){
                    var value=data.Str(key);
                    return E2E.IsEnc(value)?E2E.Decrypt(m.ChatId,value):value;
                }
                var text=Read("text");var url=Read("image");
                if(string.IsNullOrEmpty(text)&&string.IsNullOrEmpty(url)){Store.Say("Содержимое недоступно");return;}
                if(Uri.TryCreate(url,UriKind.Absolute,out var uri) && uri.Scheme=="https")
                    root.Children.Add(new Image {Source=T.Bitmap(url),MaxHeight=260, Stretch=Stretch.Uniform});
                if(!string.IsNullOrEmpty(text))root.Children.Add(T.Txt(text,15,T.White));
                root.Children.Add(T.Txt("Просмотры · "+(response.Int("views")??0),12,T.White));
                open.Visibility=Visibility.Collapsed;
            }catch(Exception e){Store.Say(e.Message);}
            finally{open.IsEnabled=true;}
        };
        return new Border { Background=T.Grad(0xFF93491F,0xFF663253), Padding=new Thickness(14),CornerRadius=new CornerRadius(18),Child=root };
    }
}
