using Lumo.Core;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Media;
using System.Text.Json.Nodes;
using static Lumo.UI.Actions;

namespace Lumo.UI;

internal static class StoryActions
{
    internal static void Post(StackPanel page,JsonObject post)
    {
        if(post.Str("media_url") is string url && Uri.TryCreate(Net.MediaUrl(url),UriKind.Absolute,out var uri) && uri.Scheme=="https")
        {
            if(post.Str("kind")=="video")
                page.Children.Add(new MediaPlayerElement{Source=Windows.Media.Core.MediaSource.CreateFromUri(uri),AreTransportControlsEnabled=true,Height=250});
            else page.Children.Add(new Image{Source=T.Bitmap(url),MaxHeight=320,Stretch=Stretch.Uniform});
        }
        page.Children.Add(T.Txt(post.Str("caption")??""));
    }

    internal static async Task<UIElement> Archive()
    {
        var page=Stack();
        foreach(var row in (await Rpc("lm_story_archive")).Objects())
        {
            var card=Stack();
            Post(card,row);
            var id=row.Int("id");
            var pin=new CheckBox{Content="Закрепить в профиле",IsChecked=row.Bool("pinned")};
            pin.Click+=async(_,_)=>{
                var on=pin.IsChecked==true;
                pin.IsChecked=!on;
                await Run(async()=>{await Rpc("lm_story_set_pinned",("p_id",id),("p_on",on));pin.IsChecked=on;});
            };
            card.Children.Add(pin);
            card.Children.Add(Btn(UiLanguage.Tr("Удалить"),async()=>{
                if(!await Ask("Удалить историю?",T.Txt("Действие нельзя отменить"),"Удалить"))return;
                await Rpc("lm_story_delete",("p_id",id));page.Children.Remove(card);await Store.LoadStories();
            }));
            page.Children.Add(card);
        }
        if(page.Children.Count==0)page.Children.Add(T.Txt("Архив пуст"));
        return page;
    }

    internal static async Task Send(StoryItem s,bool share)
    {
        var peer=s.UserId;
        if(share)
        {
            var ids=await ChoosePeople("Поделиться историей",Array.Empty<string>(),false);
            if(ids?.Count!=1)return;
            peer=ids[0];
        }
        var input=new TextBox{PlaceholderText=share?"Комментарий":"Ваш ответ",MaxLength=1000};
        if(!await Ask(share?"Поделиться":"Ответить",input,"Отправить"))return;
        var text=input.Text.Trim();
        if(text=="" && !share)return;
        if(text=="")text="История";
        var fresh=(await Rpc("lm_stories_feed")).Objects().Select(StoryItem.From).FirstOrDefault(x=>x.Id==s.Id);
        if(fresh==null || (share && fresh.Protected)){Store.Say("История недоступна");return;}
        var cid=await Store.OpenDm(peer);
        if(cid==null)return;
        await Store.Prep(cid);
        if(Store.Chat(cid)==null || !await Preview.AllowSend(cid,text))return;
        if(await Store.Send(cid,"text",text,meta:J.O(("story",J.O(("id",s.Id),("kind",s.Kind),("owner",s.UserId),("mode",share?"share":"reply"))))))Store.Say("Отправлено");
    }

    internal static async Task Viewers(int id)
    {
        var list=Stack();
        foreach(var v in (await Rpc("lm_story_viewers",("p_id",id))).Objects())
            list.Children.Add(T.Txt((v.Str("name")??v.Str("username"))+"  "+v.Str("reaction")+"  "+Fmt.ListTime(v.Date("viewed_at"))));
        await Show($"Зрители · {list.Children.Count}",list);
    }
}
