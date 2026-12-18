using Lumo.Core;
using Microsoft.UI.Xaml.Controls;
using static Lumo.UI.Actions;

namespace Lumo.UI;

internal static class Preview
{
    internal static async Task<bool> AllowSend(string chat,string text,Func<bool>? queue=null)
    {
        if(Store.Demo || Store.Chat(chat) is not { IsPrivate:true, PeerBot:false, PeerId:string peer })return true;
        try
        {
            var price=(await Rpc("lm_paid_info",("p_peer",peer)))?.GetValue<int>()??0;
            return price<=0 || await Ask("Платное сообщение",T.Txt($"Стоимость отправки — {price*((text.Length+3999)/4000)} люм."),"Отправить");
        }
        catch (Exception e) when(e is HttpRequestException or TaskCanceledException or ApiError {Status:>=500})
        {
            Store.Say(queue?.Invoke()==true?"Сообщение в очереди. Платные сообщения автоматически не отправляются":"Нет связи. Повторите отправку позже");
            return false;
        }
        catch { Store.Say("Не удалось проверить стоимость отправки"); return false; }
    }

    internal static Task Open(string id,Action<string> open)=>Run(async()=>{
        var c=Store.Chat(id);
        if(c==null)return;
        var list=Stack();
        var scroll=new ScrollViewer{Content=list,Height=320};
        void Refresh(string chat)
        {
            if(chat!=id)return;
            var bottom=scroll.ScrollableHeight-scroll.VerticalOffset<24;
            list.Children.Clear();
            foreach(var m in Store.Msgs(id))
                list.Children.Add(Stack(T.Txt((m.SenderId==Store.MyId?"Вы":Store.Profiles.GetValueOrDefault(m.SenderId??"")?.Name??c.DisplayName)+" · "+Fmt.Clock(m.CreatedAt),12,T.A2),T.Txt(m.Preview)));
            if(bottom)scroll.DispatcherQueue.TryEnqueue(()=>{scroll.UpdateLayout();scroll.ChangeView(null,scroll.ScrollableHeight,null,true);});
        }
        var page=Stack(Btn("Более ранние сообщения",()=>Store.LoadMessages(id,true)),scroll);
        if(c.CanPost)
        {
            var input=new TextBox{PlaceholderText="Быстрый ответ",MaxLength=4000};
            page.Children.Add(input);
            page.Children.Add(Btn(UiLanguage.Tr("Ответить"),async()=>{
                var text=input.Text.Trim();
                if(text.Length>0 && await AllowSend(id,text) && await Store.Send(id,"text",text) && input.Text.Trim()==text)input.Text="";
            }));
        }
        Store.MessagesChanged+=Refresh;
        try
        {
            Refresh(id);
            _=Run(()=>Store.LoadMessages(id));
            if(await Ask(c.DisplayName,page,"Открыть чат"))open(id);
        }
        finally {Store.MessagesChanged-=Refresh;}
    });
}
