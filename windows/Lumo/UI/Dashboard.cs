using Lumo.Core;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using static Lumo.UI.Actions;

namespace Lumo.UI;

public sealed partial class SettingsPage
{
    readonly TextBlock premiumLabel = T.Txt("Подробнее", 12, T.Muted);
    readonly TextBlock balanceLabel = T.Txt("—", 24, T.White, true, 1);

    void Dashboard(StackPanel menu, List<Item[]> groups)
    {
        Background = T.Bg;
        var root = new Grid { MaxWidth = 640 };
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        root.RowDefinitions.Add(new RowDefinition());
        var header = new Grid { Padding = new Thickness(14,8,14,8), Background = T.B(0xE8101022) };
        var nav = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 6, HorizontalAlignment = HorizontalAlignment.Left };
        nav.Children.Add(T.IconButton("\uE72B", "К чатам", shell.CloseSettings, 38,17,T.White));
        var qr = T.IconButton("\uED14","Мой QR-код",()=>Select("qr"),42,19,T.White);
        T.Fill(qr,T.B(0x1FFFFFFF),T.Hover);
        nav.Children.Add(qr);
        var title = T.Txt(UiLanguage.Tr("Настройки"),17,T.Text,true,1);
        title.VerticalAlignment = VerticalAlignment.Center;
        title.HorizontalAlignment = HorizontalAlignment.Center;
        title.Margin = new Thickness(92,0,78,0);
        var edit = Link(UiLanguage.Tr("Изм."),()=>Select("profile"));
        edit.HorizontalAlignment = HorizontalAlignment.Right;
        edit.CornerRadius = new CornerRadius(22);
        header.Children.Add(nav); header.Children.Add(title); header.Children.Add(edit);
        root.Children.Add(header);
        menu.Padding = new Thickness(14,8,14,40);
        menu.HorizontalAlignment = HorizontalAlignment.Stretch;
        var hero = new StackPanel { Padding = new Thickness(16), Spacing=14, CornerRadius=new CornerRadius(24),
            Background = T.Grad(0xFF302654,0xFF152138) };
        var top = new Grid { ColumnSpacing=15 };
        top.ColumnDefinitions.Add(new ColumnDefinition { Width=GridLength.Auto });
        top.ColumnDefinitions.Add(new ColumnDefinition());
        top.Children.Add(heroAv);
        heroNameRow.Children.Add(heroName); heroNameRow.Children.Add(heroEmoji);
        var identity=Stack(heroNameRow,heroUser);
        identity.Spacing=5; identity.VerticalAlignment=VerticalAlignment.Center;
        identity.SizeChanged += (_,e)=>heroName.MaxWidth=Math.Max(30,e.NewSize.Width-32);
        SetColumn(identity,1); top.Children.Add(identity);
        top.Tapped += (_,_)=>Select("me");
        hero.Children.Add(top);
        var actions=new Grid { ColumnSpacing=8 };
        foreach(var (glyph,label,key) in new[]{("\uE77B","Мой профиль","me"),("\uED14","QR-код","qr"),("\uE716","Аккаунты","accounts")})
        {
            var b=Link(label,()=>Select(key));
            var content=Stack(T.Icon(glyph,18,T.White),T.Txt(UiLanguage.Tr(label),11,T.White,false,1));
            content.Spacing=5;
            b.Content=content; b.Height=52; b.Padding=new Thickness(2);
            SetColumn(b,actions.ColumnDefinitions.Count);
            actions.ColumnDefinitions.Add(new ColumnDefinition());
            actions.Children.Add(b);
        }
        hero.Children.Add(actions);
        menu.Children.Add(hero);
        var tiles=new Grid { ColumnSpacing=10 };
        void Tile(string label,TextBlock main,TextBlock sub,bool primary)
        {
            var button=Link(label,()=>Select(primary ? "wallet" : "premium"));
            button.Content=Stack(T.Txt(label,10,primary ? T.White : T.Muted,true),main,sub);
            button.HorizontalContentAlignment=HorizontalAlignment.Left;
            button.CornerRadius=new CornerRadius(21);
            T.Fill(button,primary ? T.Accent : T.Panel2,T.Hover);
            SetColumn(button,tiles.ColumnDefinitions.Count);
            tiles.ColumnDefinitions.Add(new ColumnDefinition());
            tiles.Children.Add(button);
        }
        pages["premium"]=("Premium",()=>Task.FromResult<UIElement>(new WalletWeb(()=>Select("gifts"),true)));
        Tile("КОШЕЛЁК", balanceLabel,T.Txt("люмены",12,T.White),true);
        Tile("ПОДПИСКА",T.Txt("Premium",22,T.Text,true,1),premiumLabel,false);
        menu.Children.Add(tiles);
        var search=new TextBox { PlaceholderText="Поиск по настройкам",CornerRadius=new CornerRadius(18),Padding=new Thickness(14,8,14,8) };
        menu.Children.Add(search);
        var original=Stack();
        foreach(var g in groups) original.Children.Add(Group(g));
        menu.Children.Add(original);
        var results=Stack(); menu.Children.Add(results);
        search.TextChanged+=(_,_)=>{
            results.Children.Clear();
            var q=search.Text.Trim();
            original.Visibility=q.Length==0?Visibility.Visible:Visibility.Collapsed;
            if(q.Length==0)return;
            foreach(var pair in pages.Where(p=>UiLanguage.Tr(p.Value.Title).Contains(q,StringComparison.CurrentCultureIgnoreCase)))
                results.Children.Add(Link(UiLanguage.Tr(pair.Value.Title),()=>Select(pair.Key)));
            foreach(var it in groups.SelectMany(x=>x).Where(it=>it.Act!=null && UiLanguage.Tr(it.Title).Contains(q,StringComparison.CurrentCultureIgnoreCase)))
                results.Children.Add(Link(UiLanguage.Tr(it.Title),it.Act!));
            if(results.Children.Count==0) results.Children.Add(T.Txt(UiLanguage.Tr("Ничего не найдено"),14,T.Muted));
        };
        var scroll=new ScrollViewer {Content=menu,HorizontalScrollMode=ScrollMode.Disabled,HorizontalScrollBarVisibility=ScrollBarVisibility.Disabled};
        scroll.ViewChanged+=(_,_)=>title.Text=scroll.VerticalOffset>100 ? Store.Me?.Name??"Настройки":UiLanguage.Tr("Настройки");
        SetRow(scroll,1); root.Children.Add(scroll); Children.Add(root);
        Loaded+=async (_,_)=>{
            if(Store.Demo)return;
            try { balanceLabel.Text=((await Rpc("lm_wallet_me")).Long("balance")??0).ToString("N0"); } catch {balanceLabel.Text="—";}
        };
    }
}
