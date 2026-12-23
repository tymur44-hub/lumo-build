using System.Text;
using System.Text.RegularExpressions;
using Lumo.Core;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Controls.Primitives;
using Microsoft.UI.Xaml.Documents;
using Microsoft.UI.Xaml.Media;
using Microsoft.UI.Xaml.Media.Imaging;

namespace Lumo.UI;

/// <summary>Одно сообщение в переписке</summary>
public sealed class BubbleView : Grid
{
    public Message M { get; private set; }
    public string Sig { get; }
    readonly ChatView owner;
    readonly bool mine;
    readonly ReactionPanel reacts = new() { Margin = new Thickness(0, 4, 0, 0) };
    readonly CheckMark check = new(11);
    readonly Border? box;

    public static string Signature(Message m) => $"{m.Id}|{m.Body}|{m.EditedAt?.Ticks}|{m.Pending}|{m.MediaUrl}|{m.Meta.ToJsonString().GetHashCode()}";

    public BubbleView(Message m, ChatView owner, bool showName, bool tail, bool preview=false)
    {
        M = m; this.owner = owner; Sig = Signature(m) + "|" + showName + tail + "|a" + (owner.Albums.TryGetValue(m.Id, out var alb) ? string.Join(",", alb.Select(x => x.Id.ToString() + x.Pending)) : "");
        mine = m.SenderId == Store.MyId && m.SenderId != null;
        var chat = Store.Chat(m.ChatId);
        if (chat?.IsChannel == true && chat.CanPost) mine = m.SenderId == Store.MyId;
        Padding = new Thickness(16, tail ? 6 : 1, 16, 1);

        if (!m.Deleted && m.Kind is ("lumen_transfer" or "premium_gift"))
        {
            var premium = m.Kind == "premium_gift";
            var accent = premium ? T.B(0xFF8160F5) : T.B(0xFFF59C35);
            var amount = m.Meta.Long("amount") ?? 0;
            var months = m.Meta.Long("months") ?? 0;
            var term = months == 1 ? "1 месяц" : months == 6 ? "6 месяцев" : months == 12 ? "1 год" : $"{months} мес.";
            var state = premium ? (mine ? "Подписка подарена" : "Подписка активирована") : (mine ? "Люмены отправлены" : "Зачислено на баланс");
            var title = premium ? "Lumo Premium" : (mine ? "" : "+") + amount.ToString("N0",System.Globalization.CultureInfo.GetCultureInfo("ru-RU")) + (amount % 100 is >= 11 and <= 14 ? " люменов" : amount % 10 == 1 ? " люмен" : amount % 10 is >= 2 and <= 4 ? " люмена" : " люменов");
            var who = mine ? "Вы → " + (chat?.DisplayName ?? "Получатель") : Store.DisplayName(m.SenderId);
            var info = new StackPanel { Width = 250, Spacing = 7 };
            void AddCentered(string value, double size, Brush tint, bool bold = false) {
                var t = T.Txt(value, size, tint, bold: bold); t.TextAlignment = TextAlignment.Center; t.TextWrapping = TextWrapping.Wrap; info.Children.Add(t);
            }
            AddCentered(premium ? "★" : "✦", 52, accent, true);
            AddCentered(who, 13, T.Muted);
            AddCentered(title, 23, T.Text, true);
            if (premium) AddCentered(term, 16, accent, true);
            AddCentered(state, 13, T.Muted);
            var details = new Button { Content = "Подробнее", HorizontalAlignment = HorizontalAlignment.Stretch, CornerRadius = new CornerRadius(14) };
            details.Click += async (_, _) => {
                var dialog = new ContentDialog { XamlRoot = this.XamlRoot, PrimaryButtonText = "Готово", DefaultButton = ContentDialogButton.Primary };
                var stack = new StackPanel { Spacing = 12, MinWidth = 250 };
                var header = new Grid();
                var heading = T.Txt(premium ? "Детали подарка" : "Детали перевода", 20, T.Text, bold:true);
                heading.HorizontalAlignment = HorizontalAlignment.Center;
                heading.VerticalAlignment = VerticalAlignment.Center;
                header.Children.Add(heading);
                header.Children.Add(T.IconButton("\uE711", "Закрыть", () => dialog.Hide()));
                ((FrameworkElement)header.Children[1]).HorizontalAlignment = HorizontalAlignment.Right;
                stack.Children.Add(header);
                void CenterLine(string value, double size, Brush tint) {
                    var item = T.Txt(value, size, tint, bold:true); item.TextAlignment = TextAlignment.Center; stack.Children.Add(item);
                }
                CenterLine(premium ? "★" : "✦", 70, accent);
                CenterLine(title, 26, T.Text);
                CenterLine("✓  " + (premium ? state : "Перевод выполнен"), 16, T.B(0xFF25BE64));
                var rows = new StackPanel { Spacing = 12 };
                void Line(string label, string value, bool person = false) {
                    var row = new Grid { ColumnSpacing = 8 };
                    row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
                    row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                    var key = T.Txt(label,14,T.Muted); key.VerticalAlignment = VerticalAlignment.Center; row.Children.Add(key);
                    var valueBox = new Grid { ColumnSpacing = 6 };
                    valueBox.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
                    valueBox.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
                    if (person && chat != null) {
                        var face = new AvatarView(28); face.Set(value,chat.DisplayAvatar,chat.DisplayColor,false); valueBox.Children.Add(face);
                    }
                    var txt = T.Txt(value,14,T.Text,bold:true,lines:1); txt.MaxWidth = 148; txt.VerticalAlignment = VerticalAlignment.Center;
                    Grid.SetColumn(txt,1); valueBox.Children.Add(txt);
                    valueBox.HorizontalAlignment = HorizontalAlignment.Right; Grid.SetColumn(valueBox,1); row.Children.Add(valueBox); rows.Children.Add(row);
                }
                Line(mine ? "Получатель" : "Отправитель",chat?.DisplayName ?? Store.DisplayName(m.SenderId),true);
                if (premium) Line("Срок",term);
                Line("Дата",m.CreatedAt.LocalDateTime.ToString("d MMMM yyyy",System.Globalization.CultureInfo.GetCultureInfo("ru-RU")));
                Line("Время",Fmt.Clock(m.CreatedAt));
                stack.Children.Add(new Border { Background = T.Panel2, Padding = new Thickness(14), CornerRadius = new CornerRadius(18), Child = rows });
                dialog.Content = stack; await dialog.ShowAsync();
            };
            info.Children.Add(details);
            var time = T.Txt(Fmt.Clock(m.CreatedAt), 11, T.Muted); time.HorizontalAlignment = HorizontalAlignment.Right; info.Children.Add(time);
            Children.Add(new Border { Background = T.Panel, BorderBrush = accent, BorderThickness = new Thickness(1), CornerRadius = new CornerRadius(26), Padding = new Thickness(16), HorizontalAlignment = HorizontalAlignment.Center, Child = info });
            return;
        }

        if (m.Kind == "system")
        {
            var pill = new Border { Background = T.B(0x26FFFFFF), CornerRadius = new CornerRadius(12), Padding = new Thickness(12, 5, 12, 5), HorizontalAlignment = HorizontalAlignment.Center, Margin = new Thickness(0, 6, 0, 6) };
            var t = T.Txt(m.Body ?? "", 12.5, T.Text); t.TextAlignment = TextAlignment.Center;
            pill.Child = t;
            Children.Add(pill);
            return;
        }

        var col = new StackPanel { HorizontalAlignment = mine ? HorizontalAlignment.Right : HorizontalAlignment.Left, MaxWidth = 520 };
        if(!preview)SizeChanged+=(_,e)=>{
            var available=e.NewSize.Width-Padding.Left-Padding.Right-(chat?.IsChannel==true&&chat.IsPublic?42:0);
            col.MaxWidth=Math.Max(1,Math.Min(520,available));
        };
        var big = m.Kind == "text" && IsEmojiOnly(m.Body);
        var bare = m.Kind is "sticker" or "video_note" or "game" or "dice" || big;
        var inner = new StackPanel { Spacing = 4 };

        if (showName && !mine && chat != null && !chat.IsPrivate && !chat.IsChannel && m.SenderId != null)
        {
            var color = Store.Profiles.GetValueOrDefault(m.SenderId)?.Color ?? m.SenderId.GetHashCode();
            var sender=T.Txt(Store.DisplayName(m.SenderId), 13, T.NameBrush(color), bold: true, lines: 1);
            sender.Tapped+=(_,e)=>{e.Handled=true;owner.PersonCard(m.SenderId);};inner.Children.Add(sender);
        }
        if (!string.IsNullOrEmpty(m.ForwardedFrom))
        {
            var forwarded=T.Txt("Переслано от " + m.ForwardedFrom, 12.5, mine ? T.OutMuted : T.A2, lines: 1);
            if(m.Meta.Str("forward_author_id") is string uid)forwarded.Tapped+=(_,e)=>{e.Handled=true;owner.PersonCard(uid);};
            inner.Children.Add(forwarded);
        }
        if (m.ReplyTo is int rid) inner.Children.Add(ReplyQuote(rid));

        var messageBody = Content(m, big);
        var btns = BotButtons(m);

        // время и галочки
        var foot = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 4, HorizontalAlignment = HorizontalAlignment.Right };
        var fg = mine && !bare ? T.OutMuted : T.Muted;
        if (m.Enc) { var l = T.Icon("\uE72E", 10, fg); l.VerticalAlignment = VerticalAlignment.Center; ToolTipService.SetToolTip(l, "Сквозное шифрование"); foot.Children.Add(l); }
        if (m.EditedAt != null) foot.Children.Add(T.Txt("изм.", 11, fg));
        foot.Children.Add(T.Txt(Fmt.Clock(m.CreatedAt), 11, fg));
        if (mine)
        {
            check.Width = 18;
            foot.Children.Add(check);
        }
        if (!bare && btns == null && m.Kind == "text" && messageBody is RichTextBlock rich &&
            rich.Blocks.Count == 1 && rich.Blocks[0] is Paragraph paragraph)
        {
            // Reserve the entire receipt as one unbreakable object on the final line.
            // Fixed check width covers both sent and read states.
            // Keep the receipt on a non-breaking run without parenting a UIElement inside rich text.
            int spaces = 4 + (mine ? 2 : 0) + (m.EditedAt != null ? 2 : 0) + (m.Enc ? 1 : 0);
            paragraph.Inlines.Add(new Run { Text = " " + new string('\u00A0', spaces * 4) });
            var bodyGrid = new Grid();
            bodyGrid.Children.Add(rich);
            foot.VerticalAlignment = VerticalAlignment.Bottom;
            foot.IsHitTestVisible = false;
            bodyGrid.Children.Add(foot);
            inner.Children.Add(bodyGrid);
        }
        else
        {
            inner.Children.Add(messageBody);
            if (btns != null) inner.Children.Add(btns);
            inner.Children.Add(foot);
        }

        if (bare)
        {
            col.Children.Add(inner);
            foot.Padding = new Thickness(8, 2, 8, 2);
            box = null;
        }
        else
        {
            box = new Border
            {
                Background = mine ? T.Out : T.Bubble, Padding = new Thickness(12, 8, 9, 6), Child = inner,
                CornerRadius = mine ? new CornerRadius(18, 18, tail ? 6 : 18, 18) : new CornerRadius(18, 18, 18, tail ? 6 : 18),
                HorizontalAlignment = mine ? HorizontalAlignment.Right : HorizontalAlignment.Left,
            };
            col.Children.Add(box);
        }
        reacts.HorizontalAlignment = mine ? HorizontalAlignment.Right : HorizontalAlignment.Left;
        col.Children.Add(reacts);
        if(!preview && chat?.IsChannel==true && chat.IsPublic && !m.Deleted && m.Id>0){
            var pair=new StackPanel{Orientation=Orientation.Horizontal,Spacing=6,HorizontalAlignment=mine?HorizontalAlignment.Right:HorizontalAlignment.Left};
            var share=T.IconButton("\uE72D","Поделиться",()=>owner.SharePost(m),36,16,T.A2);
            share.VerticalAlignment=VerticalAlignment.Bottom;
            if(mine)pair.Children.Add(share);pair.Children.Add(col);if(!mine)pair.Children.Add(share);
            Children.Add(pair);
        }else Children.Add(col);
        UpdateStatus();
        UpdateReactions();

        col.RightTapped += (_, e) => { e.Handled = true; owner.Menu(this, col, e.GetPosition(col)); };
        col.DoubleTapped += (_, e) => { e.Handled = true; owner.Reply(M); };
    }

    static bool IsEmojiOnly(string? s)
    {
        if (string.IsNullOrWhiteSpace(s) || s.Length > 16) return false;
        foreach (var r in s.EnumerateRunes())
        {
            if (Rune.IsLetterOrDigit(r) || Rune.IsPunctuation(r)) return false;
            if (r.Value < 0x2000 && !Rune.IsWhiteSpace(r)) return false;
        }
        return true;
    }

    FrameworkElement ReplyQuote(int rid)
    {
        var r = Store.Find(rid, M.ChatId);
        var g = new Grid { ColumnSpacing = 8, Background = mine ? T.B(0x22FFFFFF) : T.B(0x147C5CFF), CornerRadius = new CornerRadius(8), Padding = new Thickness(0, 4, 8, 4) };
        g.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(3) });
        g.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        g.Children.Add(new Border { Background = mine ? T.White : T.A1, CornerRadius = new CornerRadius(2) });
        var sp = new StackPanel();
        sp.Children.Add(T.Txt(r == null ? "Сообщение" : Store.DisplayName(r.SenderId), 12.5, mine ? T.White : T.A2, bold: true, lines: 1));
        sp.Children.Add(T.Txt(r == null ? "…" : r.Preview.Replace('\n', ' '), 12.5, mine ? T.OutMuted : T.Muted, lines: 1));
        Grid.SetColumn(sp, 1); g.Children.Add(sp);
        g.Tapped += (_, e) => { e.Handled = true; owner.JumpTo(rid); };
        return g;
    }

    /// <summary>Подарок в чате: картинка, название, редкость и номер</summary>
    FrameworkElement GiftCard(Message m, Brush fg)
    {
        var id = m.Meta.Str("gift_id") ?? "";
        var rarity = m.Meta.Str("rarity") ?? "";
        var sp = new StackPanel { Spacing = 6, Width = 220 };
        var box = new Border { Width = 200, Height = 200, CornerRadius = new CornerRadius(18), HorizontalAlignment = HorizontalAlignment.Center };
        box.Child = Gifts.Art(id, 200);
        if (Gifts.Svg(id) == null && !File.Exists(Path.Combine(AppContext.BaseDirectory, "Assets", "gifts", "gift_" + id + ".png")))
            ((Func<Task>)(async () => { try { await Gifts.LoadCatalog(); box.Child = Gifts.Art(id, 200); } catch { } }))();
        sp.Children.Add(box);
        sp.Children.Add(T.Txt(m.Meta.Str("name") ?? "Подарок", 15, fg, bold: true));
        var serial = m.Meta.Long("serial"); var supply = m.Meta.Long("supply");
        var line = Gifts.RarityName(rarity) + (serial is > 0 ? " · №" + serial + (supply is > 0 ? " из " + supply : "") : "");
        var tag = new Border { CornerRadius = new CornerRadius(8), Padding = new Thickness(8, 3, 8, 3), Background = Gifts.RarityBrush(rarity), HorizontalAlignment = HorizontalAlignment.Left, Child = T.Txt(line, 12, T.White, bold: true) };
        sp.Children.Add(tag);
        return sp;
    }

    FrameworkElement Content(Message m, bool big)
    {
        var fg = mine ? T.White : T.Text;
        switch (m.Kind)
        {
            case "text":
                if (LocationCard.Make(m) is { } location) return location;
                if (big) return T.Txt(m.Body ?? "", 44);
                var text=m.Body??"";
                if(m.Meta["story"] is System.Text.Json.Nodes.JsonObject story && story.Int("id") is int sid && sid>0) {
                    var quote = new StackPanel { Spacing=5 };
                    var link = new Border { Padding=new Thickness(10,6,10,6), CornerRadius=new CornerRadius(10), Background=T.B(0x25000000),
                        Child=T.Txt(story.Str("mode")=="share" ? "◉  Поделились историей  ›" : "↩  Ответ на историю  ›", 13, mine ? T.White : T.A2, bold:true) };
                    link.Tapped+=(_,e)=>{ e.Handled=true; owner.OpenStory(sid); };
                    quote.Children.Add(link);
                    text=Regex.Replace(text,@"^↩[︎️]? Ответ на историю:\s*","");
                    if(text.Length>0 && !(text=="История" && story.Str("mode")=="share"))quote.Children.Add(RichText(text,fg));
                    return quote;
                }
                return RichText(text, fg);
            case "image":
            case "video":
            {
                var sp = new StackPanel { Spacing = 6 };
                if (owner.Albums.TryGetValue(m.Id, out var grp) && grp.Count > 1)
                {
                    sp.Children.Add(FitMedia(AlbumGrid(grp)));
                    var cap = grp.Select(x => x.Body).FirstOrDefault(b => !string.IsNullOrEmpty(b));
                    if (cap != null) sp.Children.Add(RichText(cap, fg));
                    return sp;
                }
                sp.Children.Add(MediaFrame(m));
                if (!string.IsNullOrEmpty(m.Body)) sp.Children.Add(RichText(m.Body, fg));
                return sp;
            }
            case "sticker":
            {
                var img = new Image { Width = 160, Height = 160, Stretch = Stretch.Uniform, Source = T.Bitmap(m.MediaUrl, 320) };
                return img;
            }
            case "video_note": return new RoundVideo(m, mine);
            case "voice": return new VoiceView(m, mine);
            case "capsule": return Capsule.Card(m);
            case "game": return GameCard(m);
            case "dice": return ThrowCard(m);
            case "gift": return GiftCard(m, fg);
            case "file": return Music.IsAudio(m.FileName) && !m.Pending ? new AudioView(m, mine, fg) : FileView(m, fg);
            case "call":
            {
                var sp = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 10 };
                var mineCall = m.SenderId == Store.MyId;
                var st = m.MetaStatus;
                var missed = st is "missed" or "rejected" or "busy" || (st == null && !mineCall);
                var ic = T.Icon(m.IsVideoCall ? "\uE714" : "\uE717", 18, missed ? T.Danger : fg); ic.VerticalAlignment = VerticalAlignment.Center;
                sp.Children.Add(ic);
                var tx = new StackPanel();
                tx.Children.Add(T.Txt((mineCall ? "Исходящий" : "Входящий") + (m.IsVideoCall ? " видеозвонок" : " звонок"), 14, fg, bold: true));
                var dur = m.Meta.Dbl("dur") ?? m.Meta.Dbl("duration");
                tx.Children.Add(T.Txt(dur is > 0 ? Fmt.Duration(dur.Value) : st switch { "rejected" => "Отклонён", "missed" => "Пропущен", "busy" => "Занято", _ => "" }, 12.5, mine ? T.OutMuted : T.Muted));
                sp.Children.Add(tx);
                ToolTipService.SetToolTip(sp, "Позвонить ещё раз");
                sp.Background = T.Transparent;
                sp.Tapped += (_, e) => { e.Handled = true; var c = Store.Chat(m.ChatId); if (c != null && c.IsPrivate) CallHost.I?.Start(c, m.IsVideoCall); };
                return sp;
            }
            default:
            {
                var t = T.Txt(Message.PreviewText(m.Kind, m.Body), 14, fg);
                t.FontStyle = Windows.UI.Text.FontStyle.Italic;
                var sp = new StackPanel { Spacing = 2 };
                sp.Children.Add(t);
                if (m.Kind == "poll")
                    sp.Children.Add(T.Txt("Откройте на телефоне — на компьютере появится в следующем обновлении", 11.5, mine ? T.OutMuted : T.Muted));
                return sp;
            }
        }
    }

    static readonly Dictionary<string, string> gameTitles = new() { ["ttt"] = "Крестики-нолики", ["checkers"] = "Шашки", ["sea"] = "Морской бой", ["chess"] = "Шахматы" };
    static readonly Dictionary<string, (uint, uint)> gameColors = new() { ["ttt"] = (0xFF22C1FF, 0xFF3A7BFF), ["checkers"] = (0xFFA7743F, 0xFF6B4426), ["sea"] = (0xFF2BB3FF, 0xFF1460C8), ["chess"] = (0xFF4A4F5C, 0xFF16181D) };
    static readonly Dictionary<string, string> gameGlyphs = new() { ["ttt"] = "\uE711", ["checkers"] = "\uEA3A", ["sea"] = "\uE804", ["chess"] = "\uE7FC" };

    public static FrameworkElement GameIcon(string k, double size = 46) => Art.Game(k, size);

    /// <summary>Карточка игры вдвоём (как на телефонах)</summary>
    FrameworkElement GameCard(Message m)
    {
        var mt = m.Meta; var k = mt.Str("g") ?? "ttt"; var st = mt.Str("st") ?? "invite"; var me = Store.MyId;
        var p1 = mt.Str("p1"); var p2 = mt.Str("p2");
        var player = me != null && (me == p1 || me == p2);
        var btn = st switch
        {
            "invite" => p1 != me && m.SenderId != me ? "Принять" : "Открыть",
            "active" or "setup" => player ? "Играть" : "Смотреть",
            _ => "Посмотреть",
        };
        var status = st switch
        {
            "invite" => p1 == me ? "Ждём соперника" : "Приглашение сыграть",
            "setup" => "Расстановка кораблей",
            "active" => "Идёт игра",
            "declined" => "Приглашение отклонено",
            "canceled" => "Игра отменена",
            _ => mt.Str("winner") is { } w ? (w == me ? "Вы победили" : "Победил(а) " + (mt.Str("wn") ?? "")) : "Ничья",
        };
        var fg = mine ? T.White : T.Text;
        var card = new StackPanel { Width = 280, Spacing = 8, Padding = new Thickness(12), CornerRadius = new CornerRadius(18), Background = mine ? T.Out : T.Bubble };
        var top = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 11 };
        top.Children.Add(GameIcon(k));
        var tt = new StackPanel { VerticalAlignment = VerticalAlignment.Center };
        tt.Children.Add(T.Txt(gameTitles.GetValueOrDefault(k, "Игра"), 15.5, fg, bold: true));
        tt.Children.Add(T.Txt(status, 13, mine ? T.OutMuted : T.Muted));
        top.Children.Add(tt);
        card.Children.Add(top);
        var vs = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 6 };
        vs.Children.Add(T.Txt(mt.Str("p1n") ?? Store.DisplayName(m.SenderId), 13.5, fg, bold: true, lines: 1));
        vs.Children.Add(T.Txt("VS", 11, mine ? T.OutMuted : T.Muted, bold: true));
        vs.Children.Add(T.Txt(p2 == null ? "ждём соперника" : mt.Str("p2n") ?? "", 13.5, fg, bold: p2 != null, lines: 1));
        var stake = mt.Int("stake") ?? 0;
        if (stake > 0) vs.Children.Add(T.Txt("  " + stake + " люм.", 13, T.B(0xFFF5B942), bold: true));
        card.Children.Add(vs);
        var b = new Button { Content = new TextBlock { Text = btn, FontWeight = Microsoft.UI.Text.FontWeights.Bold, Foreground = btn == "Посмотреть" && !mine ? T.Text : T.White },
            HorizontalAlignment = HorizontalAlignment.Stretch, Height = 40, CornerRadius = new CornerRadius(12), BorderThickness = new Thickness(0) };
        T.Fill(b, mine ? T.B(0x2EFFFFFF) : btn == "Посмотреть" ? T.Panel2 : T.Accent);
        b.Click += (_, _) => { var id = mt.Str("game"); if (id != null) WebOverlay.I?.OpenGame(id); };
        card.Children.Add(b);
        return card;
    }

    /// <summary>Бросок в чат: кубик, дартс, баскетбол, футбол, монетка</summary>
    FrameworkElement ThrowCard(Message m)
    {
        var k = m.Meta.Str("g") ?? "dice"; var v = m.Meta.Int("v") ?? 1;
        var (name, label) = k switch
        {
            "dice" => ("Кубик", "Выпало " + v),
            "darts" => ("Дартс", v == 6 ? "В яблочко!" : v == 1 ? "Мимо" : "Очков: " + v),
            "basket" => ("Баскетбол", v >= 4 ? "Попал!" : "Мимо"),
            "football" => ("Футбол", v >= 3 ? "Гол!" : "Мимо"),
            _ => ("Монетка", v == 1 ? "Орёл" : "Решка"),
        };
        var card = new StackPanel { Width = 170, Spacing = 6, Padding = new Thickness(12), CornerRadius = new CornerRadius(18), Background = mine ? T.Out : T.Bubble, HorizontalAlignment = HorizontalAlignment.Left };
        var face = Art.Throw(k, v, 72); face.HorizontalAlignment = HorizontalAlignment.Center;
        card.Children.Add(face);
        var l1 = T.Txt(name, 12.5, mine ? T.OutMuted : T.Muted); l1.HorizontalAlignment = HorizontalAlignment.Center; card.Children.Add(l1);
        var l2 = T.Txt(label, 15, mine ? T.White : T.Text, bold: true); l2.HorizontalAlignment = HorizontalAlignment.Center; card.Children.Add(l2);
        return card;
    }

    /// <summary>Кнопки под сообщением бота: строки по [текст, data | url | web_app]</summary>
    FrameworkElement? BotButtons(Message m)
    {
        if (m.Meta.Arr("buttons") is not { Count: > 0 } rows) return null;
        var sp = new StackPanel { Spacing = 4, Margin = new Thickness(0, 4, 0, 0) };
        foreach (var row in rows.OfType<System.Text.Json.Nodes.JsonArray>())
        {
            var g = new Grid { ColumnSpacing = 4 };
            int i = 0;
            foreach (var b in row.OfType<System.Text.Json.Nodes.JsonObject>())
            {
                g.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                var text = b.Str("text") ?? ""; var data = b.Str("data"); var url = b.Str("url"); var web = b.Str("web_app");
                var sp2 = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 6, HorizontalAlignment = HorizontalAlignment.Center };
                if (url != null || web != null) sp2.Children.Add(T.Icon(web != null ? "\uE8A7" : "\uE71B", 11, mine ? T.White : T.A2));
                sp2.Children.Add(new TextBlock { Text = text, FontSize = 13, Foreground = mine ? T.White : T.Text, TextTrimming = TextTrimming.CharacterEllipsis });
                var btn = new Button { Content = sp2, HorizontalAlignment = HorizontalAlignment.Stretch, Height = 34, CornerRadius = new CornerRadius(10), BorderThickness = new Thickness(0) };
                T.Fill(btn, mine ? T.B(0x2EFFFFFF) : T.B(0x22FFFFFF), mine ? T.B(0x44FFFFFF) : T.B(0x33FFFFFF));
                btn.Click += async (_, _) =>
                {
                    if (web != null && m.SenderId != null) { WebOverlay.I?.OpenMini(m.SenderId, web); return; }
                    if (url != null)
                    {
                        // оплата — в окне оплаты внутри Lumo, остальные ссылки — во встроенном браузере
                        if (Uri.TryCreate(url, UriKind.Absolute, out var uu) && uu.Host.EndsWith("yoomoney.ru")) Pay.Open(url, Pay.OrderFrom(url));
                        else if (uu != null) Browser.Open(uu);
                        return;
                    }
                    if (data == null) return;
                    try
                    {
                        var body = J.O(("message_id", m.Id), ("data", data));
                        if (data.StartsWith("pay_")) body["inline"] = true;
                        var r = await Api.Raw("POST", "/functions/v1/lumo-bots/cb", body: body);
                        var pu = r.Str("pay_url");
                        if (pu != null) { Pay.Open(pu, r.Str("order_id")); return; }
                        var t = r.Str("toast"); if (t != null) Store.Say(t);
                    }
                    catch { Store.Say("Не удалось выполнить действие"); }
                };
                Grid.SetColumn(btn, i++);
                g.Children.Add(btn);
            }
            sp.Children.Add(g);
        }
        return sp;
    }

    static readonly Regex linkRx = new(@"(https?://[^\s<>""]+)|(\*\*(.+?)\*\*)|(@[A-Za-z0-9_]{3,32})", RegexOptions.Compiled);

    public static RichTextBlock RichText(string text, Brush fg)
    {
        var rtb = new RichTextBlock { IsTextSelectionEnabled = true, TextWrapping = TextWrapping.Wrap, FontSize = 14.5, Foreground = fg };
        var p = new Paragraph();
        int pos = 0;
        foreach (Match mt in linkRx.Matches(text))
        {
            if (mt.Index > pos) p.Inlines.Add(new Run { Text = text[pos..mt.Index] });
            if (mt.Groups[1].Success && Uri.TryCreate(mt.Value.TrimEnd('.', ',', ')', '!', '?'), UriKind.Absolute, out var u))
            {
                var h = new Hyperlink { Foreground = T.A2 };
                var uu = u; h.Click += (_, _) => Browser.Open(uu);   // во встроенном браузере
                h.Inlines.Add(new Run { Text = mt.Value });
                p.Inlines.Add(h);
            }
            else if (mt.Groups[2].Success) p.Inlines.Add(new Run { Text = mt.Groups[3].Value, FontWeight = Microsoft.UI.Text.FontWeights.Bold });
            else p.Inlines.Add(new Run { Text = mt.Value, Foreground = T.A2 });
            pos = mt.Index + mt.Length;
        }
        if (pos < text.Length) p.Inlines.Add(new Run { Text = text[pos..] });
        rtb.Blocks.Add(p);
        return rtb;
    }

    static void Photo(Grid cell,BitmapImage? src)
    {
        var image=new Image{Stretch=Stretch.UniformToFill};
        var ring=new ProgressRing{IsActive=src!=null,Width=30,Height=30};
        cell.Children.Add(image);cell.Children.Add(ring);
        image.ImageOpened+=(_,_)=>{ring.IsActive=false;ring.Visibility=Visibility.Collapsed;};
        image.ImageFailed+=(_,_)=>{ring.IsActive=false;ring.Visibility=Visibility.Collapsed;cell.Children.Add(T.Icon("\uE91B",28,T.Muted));};
        image.Source=src;
    }

    FrameworkElement MediaFrame(Message m)
    {
        double w = m.Width ?? 0, h = m.Height ?? 0;
        double maxW = 360, maxH = 400;
        if (!double.IsFinite(w) || !double.IsFinite(h) || w <= 0 || h <= 0) { w = 300; h = m.Kind == "video" ? 200 : 260; }
        var k = Math.Min(maxW / w, maxH / h); if (k > 1) k = Math.Min(k, 1.0);
        w = Math.Max(120, w * k); h = Math.Max(90, h * k);
        var g = new Grid { Width = w, Height = h, CornerRadius = new CornerRadius(12), Background = T.B(0x33000000) };
        if (m.Kind == "image")
        {
            BitmapImage? src = null;
            if (m.MediaUrl != null) src = T.Bitmap(m.MediaUrl, (int)(w * 2));
            else if (m.LocalPath != null) try { src = new BitmapImage(new Uri(m.LocalPath)); } catch { }
            Photo(g,src);
            g.Tapped += (_, e) => { e.Handled = true; owner.ShowImage(m); };
        }
        else
        {
            g.Children.Add(VideoPreview.Make(m, w));
            if (m.Duration > 0)
            {
                var d = new Border { Background = T.B(0x99000000), CornerRadius = new CornerRadius(8), Padding = new Thickness(6, 2, 6, 2), Margin = new Thickness(8), HorizontalAlignment = HorizontalAlignment.Left, VerticalAlignment = VerticalAlignment.Top, Child = T.Txt(Fmt.Duration(m.Duration), 11.5, T.White) };
                g.Children.Add(d);
            }
            g.Tapped += (_, e) => { e.Handled = true; owner.ShowVideo(m, false); };
        }
        if (m.Pending) g.Children.Add(UploadBadge(m.Id));
        return FitMedia(g);
    }

    static Viewbox FitMedia(FrameworkElement child)=>new(){Child=child,Stretch=Stretch.Uniform,MaxWidth=child.Width};

    static int[] AlbumRows(int n) => n switch
    {
        2 => new[] { 2 }, 3 => new[] { 1, 2 }, 4 => new[] { 2, 2 }, 5 => new[] { 2, 3 }, 6 => new[] { 3, 3 },
        7 => new[] { 1, 3, 3 }, 8 => new[] { 2, 3, 3 }, 9 => new[] { 3, 3, 3 }, _ => new[] { 2, 2, 3, 3 },
    };

    /// <summary>Сетка альбома: фото и видео одним блоком</summary>
    FrameworkElement AlbumGrid(List<Message> items)
    {
        const double width = 380, gap = 2;
        var shown = items.Take(10).ToList();
        var rs = AlbumRows(shown.Count);
        var col = new StackPanel { Spacing = gap, Width = width, CornerRadius = new CornerRadius(12) };
        int idx = 0;
        foreach (var n in rs)
        {
            var h = n == 1 ? 260 : n == 2 ? 170 : 116;
            var row = new StackPanel { Orientation = Orientation.Horizontal, Spacing = gap };
            for (int c = 0; c < n && idx < shown.Count; c++, idx++)
            {
                var m = shown[idx];
                var cw = (width - gap * (n - 1)) / n;
                var cell = new Grid { Width = cw, Height = h, Background = T.B(0x33000000) };
                if (m.Kind == "image")
                {
                    BitmapImage? src = null;
                    if (m.MediaUrl != null) src = T.Bitmap(m.MediaUrl, (int)(cw * 2));
                    else if (m.LocalPath != null) try { src = new BitmapImage(new Uri(m.LocalPath)); } catch { }
                    Photo(cell,src);
                    cell.Tapped += (_, e) => { e.Handled = true; owner.ShowImage(m); };
                }
                else
                {
                    cell.Children.Add(VideoPreview.Make(m, cw));
                    if (m.Duration > 0)
                        cell.Children.Add(new Border { Background = T.B(0x99000000), CornerRadius = new CornerRadius(7), Padding = new Thickness(5, 1, 5, 1), Margin = new Thickness(6), HorizontalAlignment = HorizontalAlignment.Left, VerticalAlignment = VerticalAlignment.Top, Child = T.Txt(Fmt.Duration(m.Duration), 11, T.White) });
                    cell.Tapped += (_, e) => { e.Handled = true; owner.ShowVideo(m, false); };
                }
                if (m.Pending) cell.Children.Add(UploadBadge(m.Id));
                row.Children.Add(cell);
            }
            col.Children.Add(row);
        }
        if (items.Count > 10)
        {
            // остальное — «+N» поверх последней ячейки
            var last = (Grid)((StackPanel)col.Children[^1]).Children[^1];
            last.Children.Add(new Border { Background = T.B(0x88000000), Child = new TextBlock { Text = "+" + (items.Count - 10), FontSize = 22, FontWeight = Microsoft.UI.Text.FontWeights.Bold, Foreground = T.White, HorizontalAlignment = HorizontalAlignment.Center, VerticalAlignment = VerticalAlignment.Center } });
        }
        return new Border { CornerRadius = new CornerRadius(12), Child = col };
    }

    /// <summary>Колечко отправки поверх фото/видео: проценты и мегабайты</summary>
    static FrameworkElement UploadBadge(int id)
    {
        var sp = new StackPanel { HorizontalAlignment = HorizontalAlignment.Center, VerticalAlignment = VerticalAlignment.Center, Spacing = 6 };
        var box = new Border { Background = T.B(0x77000000), CornerRadius = new CornerRadius(14), Padding = new Thickness(14, 10, 14, 10), HorizontalAlignment = HorizontalAlignment.Center, VerticalAlignment = VerticalAlignment.Center, Child = sp };
        var ringG = new Grid { Width = 50, Height = 50, HorizontalAlignment = HorizontalAlignment.Center };
        var ring = new ProgressRing { IsActive = true, IsIndeterminate = true, Width = 50, Height = 50, Foreground = T.White, Maximum = 1 };
        var pct = T.Txt("", 12, T.White, bold: true); pct.HorizontalAlignment = HorizontalAlignment.Center; pct.VerticalAlignment = VerticalAlignment.Center;
        ringG.Children.Add(ring); ringG.Children.Add(pct);
        var mb = T.Txt("", 11, T.White); mb.HorizontalAlignment = HorizontalAlignment.Center;
        sp.Children.Add(ringG); sp.Children.Add(mb);
        var tm = new DispatcherTimer { Interval = TimeSpan.FromMilliseconds(200) };
        tm.Tick += (_, _) =>
        {
            if (!Store.Up.TryGetValue(id, out var u)) return;
            ring.IsIndeterminate = false; ring.Value = u.F;
            pct.Text = $"{(int)(u.F * 100)}%";
            mb.Text = Fmt.Size((long)(u.Total * u.F)) + " / " + Fmt.Size(u.Total);
        };
        tm.Start();
        box.Unloaded += (_, _) => tm.Stop();
        return box;
    }

    FrameworkElement FileView(Message m, Brush fg)
    {
        var g = new Grid { ColumnSpacing = 12, MaxWidth = 360 };
        g.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        g.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        var icBox = new Grid { Width = 44, Height = 44 };
        icBox.Children.Add(new Border { CornerRadius = new CornerRadius(22), Background = mine ? T.B(0x33FFFFFF) : T.Accent });
        var ic = T.Icon(m.Pending ? "\uE898" : "\uE896", 18, T.White); ic.HorizontalAlignment = HorizontalAlignment.Center; ic.VerticalAlignment = VerticalAlignment.Center;
        icBox.Children.Add(ic);
        var ring = new ProgressRing { IsActive = false, Width = 44, Height = 44, Foreground = T.White, Visibility = Visibility.Collapsed, IsIndeterminate = false, Maximum = 1 };
        icBox.Children.Add(ring);
        g.Children.Add(icBox);
        var sp = new StackPanel { VerticalAlignment = VerticalAlignment.Center };
        sp.Children.Add(T.Txt(m.FileName, 14, fg, bold: true, lines: 1));
        var size = T.Txt(m.FileSize is long s ? Fmt.Size(s) : "", 12.5, mine ? T.OutMuted : T.Muted);
        sp.Children.Add(size);
        if (m.Pending)
        {
            // отправка: проценты и мегабайты
            ring.Visibility = Visibility.Visible; ring.IsActive = true; ic.Visibility = Visibility.Collapsed;
            var tm = new DispatcherTimer { Interval = TimeSpan.FromMilliseconds(200) };
            tm.Tick += (_, _) =>
            {
                if (Store.Up.TryGetValue(m.Id, out var u)) { ring.IsIndeterminate = false; ring.Value = u.F; size.Text = $"{(int)(u.F * 100)}% · {Fmt.Size((long)(u.Total * u.F))} из {Fmt.Size(u.Total)}"; }
            };
            tm.Start();
            g.Unloaded += (_, _) => tm.Stop();
        }
        Grid.SetColumn(sp, 1); g.Children.Add(sp);
        g.Tapped += async (_, e) =>
        {
            e.Handled = true;
            if (m.MediaUrl == null || ring.Visibility == Visibility.Visible) return;
            ring.Visibility = Visibility.Visible; ring.IsActive = true; ic.Visibility = Visibility.Collapsed;
            var prog = new Progress<double>(v => ring.Value = v);
            var path = await Media.Cached(m.MediaUrl, m.FileName, m.Parts, prog);
            ring.Visibility = Visibility.Collapsed; ring.IsActive = false; ic.Visibility = Visibility.Visible;
            if (path == null) { Store.Say("Не удалось скачать файл"); return; }
            try { System.Diagnostics.Process.Start(new System.Diagnostics.ProcessStartInfo(path) { UseShellExecute = true }); }
            catch { Store.Say("Файл скачан: " + path); }
        };
        return g;
    }

    public void UpdateStatus()
    {
        if (!mine) return;
        var c = Store.Chat(M.ChatId);
        var bare = box == null;
        var fg = bare ? T.A2 : T.OutMuted;
        int st = M.Pending ? 1 : c?.IsChannel == true ? 0 : c?.OthersReadAt != null && c.OthersReadAt >= M.CreatedAt ? 3 : 2;
        check.Set(st, fg);
    }

    Dictionary<string,int>? previousCounts;
    public void UpdateReactions()
    {
        reacts.Children.Clear();
        var list = Store.Reactions.GetValueOrDefault(M.Id);
        var old = previousCounts;
        previousCounts = new();
        if (list == null || list.Count == 0) { reacts.Visibility = Visibility.Collapsed; return; }
        reacts.Visibility = Visibility.Visible;
        foreach (var g in list.GroupBy(r => r.Emoji))
        {
            var me = g.Any(r => r.UserId == Store.MyId);
            var b = new Button
            {
                Padding = new Thickness(8, 2, 8, 2), MinHeight = 0, CornerRadius = new CornerRadius(12), BorderThickness = new Thickness(me ? 1.5 : 0),
                BorderBrush = T.A2,
            };
            T.Fill(b, me ? T.B(0x407C5CFF) : T.B(0x22FFFFFF), me ? T.B(0x557C5CFF) : T.B(0x33FFFFFF));
            var sp = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 5 };
            sp.Children.Add(new TextBlock { Text = g.Key, FontSize = 15 });
            sp.Children.Add(new TextBlock { Text = g.Count().ToString(), FontSize = 12.5, Foreground = T.Text, VerticalAlignment = VerticalAlignment.Center });
            b.Content = sp;
            var who = string.Join(", ", g.Select(r => Store.DisplayName(r.UserId)).Take(8));
            ToolTipService.SetToolTip(b, who);
            var emoji = g.Key;
            b.Click += async (_, _) => await Store.React(M, emoji);
            reacts.Children.Add(b);
            previousCounts[emoji] = g.Count();
            if (old != null && previousCounts[emoji] > old.GetValueOrDefault(emoji))
            {
                var scale = new ScaleTransform();
                b.RenderTransform = scale;
                b.RenderTransformOrigin = new Windows.Foundation.Point(0.5, 0.5);
                var sb = new Microsoft.UI.Xaml.Media.Animation.Storyboard();
                foreach (var axis in new[] { "ScaleX", "ScaleY" })
                {
                    var pulse = new Microsoft.UI.Xaml.Media.Animation.DoubleAnimation {
                        From = 0.74, To = 1, Duration = TimeSpan.FromMilliseconds(270),
                        EasingFunction = new Microsoft.UI.Xaml.Media.Animation.BackEase { Amplitude = 0.7, EasingMode = Microsoft.UI.Xaml.Media.Animation.EasingMode.EaseOut }
                    };
                    Microsoft.UI.Xaml.Media.Animation.Storyboard.SetTarget(pulse, scale);
                    Microsoft.UI.Xaml.Media.Animation.Storyboard.SetTargetProperty(pulse, axis);
                    sb.Children.Add(pulse);
                }
                sb.Begin();
            }
        }
    }
}

/// <summary>Голосовое сообщение: кнопка, полоса прослушивания, длительность</summary>
public sealed class VoiceView : Grid
{
    static Windows.Media.Playback.MediaPlayer? player;
    static VoiceView? playing;
    readonly Message m;
    readonly FontIcon icon;
    readonly ProgressBar bar = new() { Minimum = 0, Maximum = 1, Height = 4, MinWidth = 150, VerticalAlignment = VerticalAlignment.Center };
    readonly TextBlock time;
    readonly bool mine;
    readonly Border? dot;

    public VoiceView(Message m, bool mine)
    {
        this.m = m;
        this.mine = mine;
        ColumnSpacing = 10;
        ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        var btn = new Button { Width = 42, Height = 42, CornerRadius = new CornerRadius(21), Padding = new Thickness(0), BorderThickness = new Thickness(0) };
        T.Fill(btn, mine ? T.B(0x33FFFFFF) : T.Accent);
        icon = T.Icon("\uE768", 16, T.White);
        btn.Content = icon;
        btn.Click += (_, _) => Toggle();
        Children.Add(btn);
        var sp = new StackPanel { VerticalAlignment = VerticalAlignment.Center, Spacing = 6, MinWidth = 160 };
        bar.Foreground = mine ? T.White : T.A2;
        bar.Background = mine ? T.B(0x44FFFFFF) : T.B(0x33FFFFFF);
        sp.Children.Add(bar);
        time = T.Txt(Fmt.Duration(m.Duration), 12, mine ? T.OutMuted : T.Muted);
        var tr = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 6 };
        tr.Children.Add(time);
        if (Listened.Unheard(m, mine)) { dot = Listened.Dot(mine); tr.Children.Add(dot); }
        sp.Children.Add(tr);
        Grid.SetColumn(sp, 1); Children.Add(sp);
    }

    public static void StopAll()
    {
        player?.Pause();
        if (playing != null) { playing.icon.Glyph = "\uE768"; playing.bar.Value = 0; playing = null; }
    }

    void Toggle()
    {
        RoundVideo.StopCurrent();
        if (m.MediaUrl == null) return;
        if (Music.Playing) Music.Pause();   // голосовое — музыку на паузу
        if (player == null)
        {
            player = new Windows.Media.Playback.MediaPlayer();
            player.PlaybackSession.PositionChanged += (s, _) =>
            {
                var v = playing; if (v == null) return;
                var pos = s.Position.TotalSeconds; var dur = s.NaturalDuration.TotalSeconds;
                v.DispatcherQueue?.TryEnqueue(() => { v.bar.Value = dur > 0 ? pos / dur : 0; v.time.Text = Fmt.Duration(pos) + " / " + Fmt.Duration(dur > 0 ? dur : v.m.Duration); });
            };
            player.MediaEnded += (_, _) => { var v = playing; v?.DispatcherQueue?.TryEnqueue(() => { v.icon.Glyph = "\uE768"; v.bar.Value = 0; v.time.Text = Fmt.Duration(v.m.Duration); }); playing = null; };
        }
        if (playing == this)
        {
            if (player.PlaybackSession.PlaybackState == Windows.Media.Playback.MediaPlaybackState.Playing) { player.Pause(); icon.Glyph = "\uE768"; }
            else { player.Play(); icon.Glyph = "\uE769"; }
            return;
        }
        if (playing != null) { playing.icon.Glyph = "\uE768"; playing.bar.Value = 0; }
        playing = this;
        Listened.Mark(m, mine, dot);
        player.Source = Windows.Media.Core.MediaSource.CreateFromUri(new Uri(Net.MediaUrl(m.MediaUrl)!));
        player.Play();
        icon.Glyph = "\uE769";
    }
}


/// <summary>Превью видео: картинка из meta.thumb, а если её нет — первый кадр самого видео (подгружается только начало)</summary>
public static class VideoPreview
{
    public static FrameworkElement Make(Message m, double w)
    {
        var host=new Grid { IsHitTestVisible=false };
        var thumb=m.Meta.Str("thumb")??m.Meta.Str("poster");
        if(thumb!=null)host.Children.Add(new Image {Source=T.Bitmap(thumb,(int)(w*2)),Stretch=Stretch.UniformToFill});
        var badge=new Border {Width=44,Height=44,CornerRadius=new CornerRadius(22),Background=T.B(0x99000000),
            HorizontalAlignment=HorizontalAlignment.Center,VerticalAlignment=VerticalAlignment.Center,Child=T.Icon("\uE768",19,T.White)};
        host.Children.Add(badge);
        if(m.MediaUrl==null || (thumb!=null && m.Duration>20))return host;
        var ring=new ProgressRing{Width=34,Height=34,IsActive=false,Visibility=Visibility.Collapsed};
        host.Children.Add(ring);
        Windows.Media.Playback.MediaPlayer? player=null;
        MediaPlayerElement? layer=null;
        var wait=new DispatcherTimer {Interval=TimeSpan.FromMilliseconds(165)};
        bool visible=false;
        void Loading(bool on) {
            ring.IsActive=on;ring.Visibility=on?Visibility.Visible:Visibility.Collapsed;
            badge.Visibility=on?Visibility.Collapsed:Visibility.Visible;
        }
        void Release(){
            wait.Stop();
            var old=player;player=null;
            if(layer!=null){host.Children.Remove(layer);layer=null;}
            try{old?.Pause();old?.Dispose();}catch{}
            Loading(false);
        }
        wait.Tick+=(_,_)=>{
            wait.Stop();
            if(!host.IsLoaded || !visible || player!=null)return;
            try {
                Loading(true);
                var p=new Windows.Media.Playback.MediaPlayer {IsMuted=true,AutoPlay=false};
                player=p;
                layer=new MediaPlayerElement {Stretch=Stretch.UniformToFill,AreTransportControlsEnabled=false,IsHitTestVisible=false};
                layer.SetMediaPlayer(p);host.Children.Insert(thumb==null?0:1,layer);
                var dispatcher=host.DispatcherQueue;
                p.MediaFailed+=(_,_)=>dispatcher.TryEnqueue(()=>{if(player==p)Release();});
                p.MediaOpened+=(_,_)=>dispatcher.TryEnqueue(()=>{
                    if(player!=p)return;
                    try{
                        Loading(false);
                        double seconds=p.PlaybackSession.NaturalDuration.TotalSeconds;
                        if(seconds>0 && seconds<=20){
                            badge.Visibility=Visibility.Collapsed;p.IsLoopingEnabled=true;p.Play();
                        } else {
                            p.PlaybackSession.Position=TimeSpan.FromMilliseconds(90);
                        }
                    }catch{Release();}
                });
                p.Source=Windows.Media.Core.MediaSource.CreateFromUri(new Uri(Net.MediaUrl(m.MediaUrl)!));
            }catch{Release();}
        };
        host.EffectiveViewportChanged+=(_,e)=>{
            var r=e.EffectiveViewport;
            var height=Math.Min(host.ActualHeight,r.Bottom)-Math.Max(0,r.Y);
            bool next=height>=Math.Max(1,host.ActualHeight*.4) && r.Right>0 && r.X<host.ActualWidth;
            if(next==visible)return;
            visible=next;
            if(visible)wait.Start();else Release();
        };
        host.Unloaded+=(_,_)=>{visible=false;Release();};
        return host;
    }
}

internal sealed class ReactionPanel : Panel
{
    protected override Windows.Foundation.Size MeasureOverride(Windows.Foundation.Size available) =>
        LayoutChips(Math.Min(520, available.Width), false);
    protected override Windows.Foundation.Size ArrangeOverride(Windows.Foundation.Size size)
    {
        LayoutChips(size.Width, true);
        return size;
    }
    Windows.Foundation.Size LayoutChips(double width, bool arrange)
    {
        double x = 0, y = 0, line = 0, used = 0;
        foreach (var child in Children)
        {
            if (!arrange) child.Measure(new Windows.Foundation.Size(width, double.PositiveInfinity));
            var d = child.DesiredSize;
            if (x > 0 && x + d.Width > width + 0.01) { y += line + 4; x = line = 0; }
            if (arrange) child.Arrange(new Windows.Foundation.Rect(x, y, d.Width, d.Height));
            used = Math.Max(used, x + d.Width);
            line = Math.Max(line, d.Height);
            x += d.Width + 4;
        }
        return new Windows.Foundation.Size(used, y + line);
    }
}


// The first frame is a bitmap. Only the currently playing note owns a decoder.
internal sealed class RoundVideo : Grid
{
    static readonly SemaphoreSlim readers = new(2);
    static RoundVideo? playing;
    readonly Message message;
    readonly bool mine;
    readonly Image poster = new() { Stretch = Stretch.UniformToFill };
    readonly Grid disk = new() { Background = T.Panel2, CornerRadius = new CornerRadius(160) };
    readonly ProgressRing spinner = new() { Width = 32, Height = 32, IsActive = false };
    readonly Border play = new() { Width = 48, Height = 48, CornerRadius = new CornerRadius(24), Background = T.B(0x95000000), HorizontalAlignment = HorizontalAlignment.Center, VerticalAlignment = VerticalAlignment.Center, Child = T.Icon("\uE768", 20, T.White) };
    readonly TextBlock duration;
    readonly Border? dot;
    readonly DispatcherTimer timer = new() { Interval = TimeSpan.FromMilliseconds(200) };
    Windows.Media.Playback.MediaPlayer? player;
    MediaPlayerElement? surface;
    Task<string?>? download;
    bool previewing, starting, heard;
    int generation;

    internal RoundVideo(Message m, bool outgoing)
    {
        message = m; mine = outgoing;
        Width = Height = 212;
        HorizontalAlignment = mine ? HorizontalAlignment.Right : HorizontalAlignment.Left;
        Children.Add(disk);
        disk.Children.Add(poster);
        disk.Children.Add(play);
        disk.Children.Add(spinner);
        duration = T.Txt(Fmt.Duration(m.Duration), 12, T.White, bold: true);
        disk.Children.Add(new Border { Background = T.B(0x92000000), Padding = new Thickness(9, 3, 9, 3),
            CornerRadius = new CornerRadius(12), HorizontalAlignment = HorizontalAlignment.Center,
            VerticalAlignment = VerticalAlignment.Bottom, Margin = new Thickness(0, 0, 0, 13), Child = duration });
        if (Listened.Unheard(m, mine))
        {
            dot = new Border { Width = 16, Height = 16, CornerRadius = new CornerRadius(8), Background = T.ChatBg,
                Padding = new Thickness(3), HorizontalAlignment = HorizontalAlignment.Right, VerticalAlignment = VerticalAlignment.Bottom,
                Margin = new Thickness(0, 0, 18, 18), Child = Listened.Dot(mine, 10) };
            Children.Add(dot);
        }
        var thumb = m.Meta.Str("thumb") ?? m.Meta.Str("poster");
        if (!string.IsNullOrEmpty(thumb)) poster.Source = T.Bitmap(thumb, 440);
        poster.ImageFailed += (_, _) => { poster.Source = null; _ = Preview(); };
        if (Store.Demo && m.MediaUrl == "demo:fixture") DemoNote = this;
        EffectiveViewportChanged += (sender, e) =>
        {
            var vp = e.EffectiveViewport;
            visible = vp.Height > 0 && vp.Width > 0 && vp.Y < ActualHeight && vp.Bottom > 0;
            if (visible && poster.Source == null) _ = Preview();
        };
        Loaded += (_, _) => { if (visible && poster.Source == null) _ = Preview(); };
        Unloaded += (_, _) => Stop();
        Tapped += async (_, e) => { e.Handled = true; await Toggle(); };
        timer.Tick += (_, _) =>
        {
            if (player == null) return;
            var session = player.PlaybackSession;
            var total = session.NaturalDuration.TotalSeconds;
            duration.Text = Fmt.Duration(Math.Max(0, (total > 0 ? total : m.Duration) - session.Position.TotalSeconds));
        };
    }

    bool visible;
    internal static RoundVideo? DemoNote;
    internal async Task<bool> CheckDemo()
    {
        if (!Store.Demo || poster.Source is not BitmapImage cover || cover.PixelWidth <= 0) return false;
        await Toggle();
        for (int i=0; i<40; i++) {
            await Task.Delay(100);
            if (player != null && player.PlaybackSession.Position.TotalMilliseconds > 150) { Stop(); return true; }
        }
        Stop();
        return false;
    }

    async Task<string?> Local()
    {
        if (Store.Demo && message.MediaUrl == "demo:fixture") return Path.Combine(Prefs.Dir,"shots","fixture.mp4");
        if (string.IsNullOrEmpty(message.MediaUrl)) return null;
        if (download == null) download = Media.Cached(message.MediaUrl, "note.mp4", message.Parts);
        var path = await download;
        if (path == null || !File.Exists(path)) download = null;
        return path;
    }

    async Task Preview()
    {
        if (previewing || poster.Source != null) return;
        previewing = true;
        await readers.WaitAsync();
        try
        {
            if (!IsLoaded || !visible || player != null) return;
            var path = await Local();
            if (path == null || !IsLoaded) return;
            var cached = path + ".cover.jpg";
            if (!File.Exists(cached))
            {
                var file = await Windows.Storage.StorageFile.GetFileFromPathAsync(path);
                var clip = await Windows.Media.Editing.MediaClip.CreateFromFileAsync(file);
                var composition = new Windows.Media.Editing.MediaComposition();
                composition.Clips.Add(clip);
                var time = TimeSpan.FromSeconds(Math.Min(0.35, clip.OriginalDuration.TotalSeconds * 0.25));
                using var image = await composition.GetThumbnailAsync(time, 420, 0, Windows.Media.Editing.VideoFramePrecision.NearestFrame);
                using var stream = image.AsStreamForRead();
                using var memory = new MemoryStream();
                await stream.CopyToAsync(memory);
                if (memory.Length > 0) await File.WriteAllBytesAsync(cached, memory.ToArray());
            }
            if (IsLoaded && File.Exists(cached))
            {
                var bitmap = new BitmapImage();
                var f = await Windows.Storage.StorageFile.GetFileFromPathAsync(cached);
                using var input = await f.OpenReadAsync();
                await bitmap.SetSourceAsync(input);
                poster.Source = bitmap;
            }
        }
        catch (Exception ex) { App.Log("circle preview: " + ex.Message); }
        finally { previewing = false; readers.Release(); }
    }

    async Task Toggle()
    {
        if (starting) { Stop(); return; }
        if (player != null)
        {
            if (player.PlaybackSession.PlaybackState == Windows.Media.Playback.MediaPlaybackState.Playing)
            {
                player.Pause(); timer.Stop(); play.Visibility = Visibility.Visible;
            }
            else { player.Play(); timer.Start(); play.Visibility = Visibility.Collapsed; }
            return;
        }
        playing?.Stop();
        VoiceView.StopAll();
        if (Music.Playing) Music.Pause();
        playing = this;
        int ticket = ++generation;
        starting = true;
        spinner.IsActive = true;
        play.Visibility = Visibility.Collapsed;
        try
        {
            var path = await Local();
            if (ticket != generation || !IsLoaded) return;
            if (path == null) throw new IOException("Кружок не загружен");
            var file = await Windows.Storage.StorageFile.GetFileFromPathAsync(path);
            if (ticket != generation || !IsLoaded) return;
            var mp = new Windows.Media.Playback.MediaPlayer { AutoPlay = false };
            player = mp;
            var queue = DispatcherQueue;
            surface = new MediaPlayerElement { Stretch = Stretch.UniformToFill, AreTransportControlsEnabled = false, IsHitTestVisible = false };
            surface.SetMediaPlayer(mp);
            disk.Children.Insert(1, surface);
            Width = Height = 278;
            mp.MediaOpened += (_, _) => queue.TryEnqueue(() =>
            {
                if (player != mp) return;
                starting = false; spinner.IsActive = false;
                mp.Play(); timer.Start();
                if (!heard) { heard = true; Listened.Mark(message, mine, dot); }
            });
            mp.MediaEnded += (_, _) => queue.TryEnqueue(() => { if (player == mp) Stop(); });
            mp.MediaFailed += (_, _) => queue.TryEnqueue(() =>
            {
                if (player != mp) return;
                Stop(); Store.Say("Не удалось воспроизвести кружок. Проверьте видеокодеки Windows.");
            });
            mp.Source = Windows.Media.Core.MediaSource.CreateFromStorageFile(file);
        }
        catch (Exception ex)
        {
            if (ticket != generation) return;
            App.Log("circle play: " + ex.Message);
            Stop(); Store.Say("Не удалось открыть кружок. Нажмите для повтора.");
        }
    }

    public static void StopCurrent() => playing?.Stop();

    void Stop()
    {
        generation++;
        if (playing == this) playing = null;
        timer.Stop(); starting = false; spinner.IsActive = false;
        var old = player; player = null;
        if (surface != null) { disk.Children.Remove(surface); surface = null; }
        old?.Dispose();
        Width = Height = 212;
        duration.Text = Fmt.Duration(message.Duration);
        play.Visibility = Visibility.Visible;
    }
}
