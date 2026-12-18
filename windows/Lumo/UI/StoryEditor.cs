using Lumo.Core;
using Microsoft.UI.Xaml.Controls;
using static Lumo.UI.Actions;

namespace Lumo.UI;

internal static class StoryEditor
{
    internal static async Task Open(string owner)
    {
        var web=new WebView2{Height=510};
        var sheet=new Sheet{Title="Редактор истории",Content=web,Width=740,CloseButtonText=UiLanguage.Tr("Отмена")};
        var name=Path.Combine(AppContext.BaseDirectory,"Assets","story-editor.html");
        var html=await File.ReadAllTextAsync(name);
        using var buffer=new MemoryStream();
        string? kind=null;
        web.Loaded+=async(_,_)=>{
            try{
                await web.EnsureCoreWebView2Async();
                var core=web.CoreWebView2;
                core.Settings.AreDefaultContextMenusEnabled=false;
                core.NewWindowRequested+=(_,e)=>e.Handled=true;
                core.NavigationStarting+=(_,e)=>e.Cancel=e.Uri!="about:blank";
                core.WebMessageReceived+=(_,e)=>{
                    try{
                        var data=e.TryGetWebMessageAsString();
                        if(data is "image" or "video"){kind=data;buffer.SetLength(0);return;}
                        if(kind==null)return;
                        if(data=="end"){sheet.Hide2(ContentDialogResult.Primary);return;}
                        if(buffer.Length>64*1024*1024)throw new IOException();
                        buffer.Write(Convert.FromBase64String(data));
                    }catch{kind=null;sheet.Hide();Store.Say("Не удалось сохранить историю");}
                };
                core.NavigateToString(html);
            }catch{sheet.Hide();Store.Say("Редактор недоступен");}
        };
        try{
            if(await sheet.ShowAsync()!=ContentDialogResult.Primary||kind==null||buffer.Length==0||Store.MyId!=owner)return;
        }finally{web.Close();}
        var caption=new TextBox{PlaceholderText="Подпись",MaxLength=500};
        var audience=Choice("Кто увидит историю","Мои контакты","Близкие друзья","Все");
        var pin=new CheckBox{Content="Оставить в профиле"};
        var protect=new CheckBox{Content="Запретить пересылку"};
        if(!await Ask("История на 24 часа",Stack(caption,audience,pin,protect),"Опубликовать")||Store.MyId!=owner)return;
        Store.Say("Загрузка истории…");
        var url=await Api.Upload(buffer.ToArray(),kind=="video"?"mp4":"jpg",kind=="video"?"video/mp4":"image/jpeg");
        if(Store.MyId!=owner)return;
        await Rpc("lm_story_add3",("p_kind",kind),("p_url",url),("p_caption",caption.Text.Trim()),
            ("p_meta",J.O(("noshot",protect.IsChecked==true))),("p_hours",24),("p_allow",Array.Empty<string>()),
            ("p_aud",new[]{"contacts","close","all"}[audience.SelectedIndex]),("p_pinned",pin.IsChecked==true));
        await Store.LoadStories();
        Store.Say("История опубликована");
    }
}
