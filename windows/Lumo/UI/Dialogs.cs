using Lumo.Core;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Media;
using Microsoft.UI.Xaml.Media.Imaging;

namespace Lumo.UI;

/// <summary>Окна: настройки и профиль, сведения о чате, пересылка, подтверждения, поиск по чату, ключи шифрования</summary>
public static class Dialogs
{
    
    static Sheet Make(MainWindow w, string title, object content, string? primary = null, string? close = "Закрыть", string? secondary = null, bool danger = false)
    {
        var d = new Sheet { Title = title, Content = content, CloseButtonText = close ?? "", DangerSecondary = danger };
        if (primary != null) d.PrimaryButtonText = primary;
        if (secondary != null) d.SecondaryButtonText = secondary;
        if (content is FrameworkElement fe && fe.Width > 0 && !double.IsNaN(fe.Width)) d.Width = fe.Width + 46;
        return d;
    }

    static async Task<ContentDialogResult> Show(Sheet d)
    {
        try { return await d.ShowAsync(); }
        catch (Exception e) { App.Log("sheet: " + e.Message); return ContentDialogResult.None; }
    }

    public static async Task<bool> Confirm(MainWindow w, string text, string yes, string? sub = null)
    {
        var d = Make(w, text, T.Txt(sub ?? "Это действие нельзя отменить.", 13, T.Muted), yes, "Отмена");
        return await Show(d) == ContentDialogResult.Primary;
    }

    // ---------- мой профиль и настройки ----------

    public static async Task Settings(MainWindow w)
    {
        var me = Store.Me;
        if (me == null) { await Store.LoadMe(); me = Store.Me; if (me == null) return; }
        var sp = new StackPanel { Spacing = 10 };
        var top = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 16 };
        var av = new AvatarView(84); av.Set(me.Name, me.AvatarUrl, me.Color);
        top.Children.Add(av);
        var ts = new StackPanel { VerticalAlignment = VerticalAlignment.Center, Spacing = 4 };
        ts.Children.Add(T.Txt(me.Name, 18, bold: true, lines: 1));
        ts.Children.Add(T.Txt("@" + me.Username, 13, T.Muted));
        var photo = new HyperlinkButton { Content = "Изменить фото", Padding = new Thickness(0) };
        photo.Click += async (_, _) =>
        {
            var p = new Windows.Storage.Pickers.FileOpenPicker();
            WinRT.Interop.InitializeWithWindow.Initialize(p, w.Hwnd);
            foreach (var e in new[] { ".jpg", ".jpeg", ".png", ".webp" }) p.FileTypeFilter.Add(e);
            var f = await p.PickSingleFileAsync();
            if (f == null) return;
            var ext = Path.GetExtension(f.Path).TrimStart('.').ToLowerInvariant();
            var err = await Store.SetAvatar(await File.ReadAllBytesAsync(f.Path), ext, Store.Mime(ext));
            if (err != null) Store.Say(err); else { av.Set(Store.Me!.Name, Store.Me.AvatarUrl, Store.Me.Color); Store.Say("Фото обновлено"); }
        };
        ts.Children.Add(photo);
        top.Children.Add(ts);
        sp.Children.Add(top);
        var first = new TextBox { Header = "Имя", Text = me.FirstName };
        var last = new TextBox { Header = "Фамилия", Text = me.LastName };
        var user = new TextBox { Header = "Юзернейм", Text = me.Username };
        var bio = new TextBox { Header = "О себе", Text = me.Bio, AcceptsReturn = true, TextWrapping = TextWrapping.Wrap, Height = 80 };
        sp.Children.Add(first); sp.Children.Add(last); sp.Children.Add(user); sp.Children.Add(bio);
        var enc = E2E.Status == E2E.State.Ready ? "Сквозное шифрование включено: ключ сохранён на этом компьютере" : "Ключ шифрования не восстановлен — личные чаты не читаются";
        sp.Children.Add(T.Txt(enc, 12, E2E.Status == E2E.State.Ready ? T.Muted : T.Danger));
        sp.Children.Add(T.Txt("Lumo для Windows 1.0", 12, T.Muted));

        // разделы настроек
        var root = new StackPanel { Spacing = 14, Width = 500 };
        var seg = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 4 };
        var host = new Grid { MinHeight = 420 };
        var sections = new (string name, Func<Task<UIElement>> make)[]
        {
            ("Профиль", () => Task.FromResult<UIElement>(sp)),
            ("Приватность", () => PrivacyPanel()),
            ("Устройства", () => DevicesPanel()),
            ("Люмены", () => Task.FromResult<UIElement>(new WalletWeb())),
            ("Уведомления", () => Task.FromResult(NotifyPanel())),
        };
        var segBtns = new List<Button>();
        async Task Select(int i)
        {
            for (int k = 0; k < segBtns.Count; k++) { T.Fill(segBtns[k], k == i ? T.Accent : T.Panel2, k == i ? T.Accent : T.B(0xFF24264A)); ((TextBlock)segBtns[k].Content).Foreground = k == i ? T.White : T.Muted; }
            host.Children.Clear();
            host.Children.Add(new ProgressRing { IsActive = true, Width = 26, Height = 26, HorizontalAlignment = HorizontalAlignment.Center, VerticalAlignment = VerticalAlignment.Top, Margin = new Thickness(0, 30, 0, 0) });
            UIElement el;
            try { el = await sections[i].make(); } catch (Exception ex) { el = T.Txt(ex.Message, 13, T.Danger); }
            host.Children.Clear();
            if (el is FrameworkElement fe && fe.Parent is Panel pp) pp.Children.Remove(fe);
            host.Children.Add(el);
        }
        for (int i = 0; i < sections.Length; i++)
        {
            var b = new Button { Content = new TextBlock { Text = sections[i].name, FontSize = 13, FontWeight = Microsoft.UI.Text.FontWeights.SemiBold }, Height = 32, Padding = new Thickness(10, 0, 10, 0), CornerRadius = new CornerRadius(16), BorderThickness = new Thickness(0) };
            var idx = i;
            b.Click += async (_, _) => await Select(idx);
            segBtns.Add(b); seg.Children.Add(b);
        }
        root.Children.Add(new ScrollViewer { Content = seg, HorizontalScrollBarVisibility = ScrollBarVisibility.Hidden, HorizontalScrollMode = ScrollMode.Enabled, VerticalScrollBarVisibility = ScrollBarVisibility.Disabled, VerticalScrollMode = ScrollMode.Disabled });
        root.Children.Add(host);
        _ = Select(0);
        var d = Make(w, "Настройки", root, "Сохранить", "Закрыть", "Выйти из аккаунта", true);
        var r = await Show(d);
        if (r == ContentDialogResult.Primary)
        {
            var err = await Store.SaveProfile(first.Text, last.Text, bio.Text, user.Text);
            Store.Say(err ?? "Сохранено");
        }
        else if (r == ContentDialogResult.Secondary)
        {
            if (await Confirm(w, "Выйти из аккаунта на этом компьютере?", "Выйти")) await Api.SignOut();
        }
    }


    static string PrivName(string v) => v switch { "contacts" => "Мои контакты", "none" => "Никто", _ => "Все" };

    internal static async Task<UIElement> PrivacyPanel()
    {
        await Store.LoadMe();
        var me = Store.Me!;
        var sp = new StackPanel { Spacing = 12 };
        sp.Children.Add(T.Txt("Кто может видеть и делать", 12, T.Muted, bold: true));
        var keys = new[] { ("seen", "Время захода и «в сети»"), ("calls", "Звонить мне"), ("birthday", "День рождения"), ("phone", "Номер телефона") };
        foreach (var (k, label) in keys)
        {
            var cur = me.Privacy.Str(k) ?? (k == "seen" ? (me.ShowSeen ? "all" : "none") : k == "phone" ? "contacts" : "all");
            var cb = new ComboBox { Header = label, HorizontalAlignment = HorizontalAlignment.Stretch };
            var vals = new[] { "all", "contacts", "none" };
            foreach (var v in vals) cb.Items.Add(PrivName(v));
            cb.SelectedIndex = Math.Max(0, Array.IndexOf(vals, cur));
            var key = k;
            cb.SelectionChanged += async (_, _) =>
            {
                try { await Api.Rpc("lm_set_privacy", J.O(("p_key", key), ("p_value", vals[cb.SelectedIndex]))); await Store.LoadMe(); }
                catch (Exception e) { Store.Say(e.Message); }
            };
            sp.Children.Add(cb);
        }
        var docs = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 16 };
        var pol = new HyperlinkButton { Content = "Политика конфиденциальности", Padding = new Thickness(0) };
        pol.Click += async (_, _) => { Sheet.CloseTop(); await Task.Delay(250); await Policy(App.Win); };
        var del = new HyperlinkButton { Content = "Удалить аккаунт", Padding = new Thickness(0), Foreground = T.Danger };
        del.Click += async (_, _) => { Sheet.CloseTop(); await Task.Delay(250); if (App.Win != null) await DeleteAccount(App.Win); };
        docs.Children.Add(pol); docs.Children.Add(del);
        sp.Children.Add(docs);
        sp.Children.Add(T.Txt("Чёрный список", 12, T.Muted, bold: true));
        var blocked = new StackPanel { Spacing = 6 };
        sp.Children.Add(blocked);
        try
        {
            var j = await Api.Rpc("lm_my_blocks");
            var ids = j.Arr("mine")?.Select(x => x is System.Text.Json.Nodes.JsonValue v && v.TryGetValue<string>(out var s2) ? s2 : null).Where(x => x != null).Select(x => x!).ToList() ?? new();
            await Store.LoadProfiles(ids);
            if (ids.Count == 0) blocked.Children.Add(T.Txt("Никого нет", 13, T.Muted));
            foreach (var id in ids)
            {
                var row = new Grid { ColumnSpacing = 10 };
                row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
                var n = T.Txt(Store.DisplayName(id), 14, lines: 1); n.VerticalAlignment = VerticalAlignment.Center; row.Children.Add(n);
                var ub = new HyperlinkButton { Content = "Разблокировать" };
                var uid = id;
                ub.Click += async (_, _) => { try { await Api.Rpc("lm_block", J.O(("p_user", uid), ("p_on", false))); blocked.Children.Remove(row); } catch (Exception e) { Store.Say(e.Message); } };
                Grid.SetColumn(ub, 1); row.Children.Add(ub);
                blocked.Children.Add(row);
            }
        }
        catch { blocked.Children.Add(T.Txt("Не удалось загрузить", 13, T.Muted)); }
        return sp;
    }

    internal static async Task<UIElement> DevicesPanel()
    {
        var sp = new StackPanel { Spacing = 8 };
        sp.Children.Add(T.Txt("Где выполнен вход в ваш аккаунт", 12, T.Muted, bold: true));
        var mine = Prefs.Get("device_id");
        List<System.Text.Json.Nodes.JsonObject> rows;
        try { rows = await Api.Select("lm_sessions", Api.Q(("select", "id,device_id,name,platform,app_version,last_active,revoked"), ("order", "last_active.desc"))); }
        catch (Exception e) { sp.Children.Add(T.Txt(e.Message, 13, T.Danger)); return sp; }
        foreach (var r in rows.Where(x => !x.Bool("revoked")))
        {
            var g = new Grid { ColumnSpacing = 12, Padding = new Thickness(12, 10, 12, 10), CornerRadius = new CornerRadius(14), Background = T.Panel2 };
            g.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
            g.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            g.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
            var plat = r.Str("platform") ?? "";
            var ic = T.Icon(plat switch { "windows" or "web" or "desktop" => "\uE7F8", _ => "\uE8EA" }, 20, T.A2); ic.VerticalAlignment = VerticalAlignment.Center;
            g.Children.Add(ic);
            var tx = new StackPanel();
            var current = r.Str("device_id") == mine;
            tx.Children.Add(T.Txt((r.Str("name") ?? plat) + (current ? " · это устройство" : ""), 14, bold: true, lines: 1));
            tx.Children.Add(T.Txt(plat + " " + (r.Str("app_version") ?? "") + " · " + Fmt.ListTime(r.Date("last_active")), 12, T.Muted, lines: 1));
            Grid.SetColumn(tx, 1); g.Children.Add(tx);
            if (!current)
            {
                var kill = new HyperlinkButton { Content = "Завершить", VerticalAlignment = VerticalAlignment.Center, Foreground = T.Danger };
                var sid = r.Str("id");
                kill.Click += async (_, _) => { try { await Api.Rpc("lm_session_kill", J.O(("p_id", sid))); sp.Children.Remove(g); Store.Say("Сеанс завершён"); } catch (Exception e) { Store.Say(e.Message); } };
                Grid.SetColumn(kill, 2); g.Children.Add(kill);
            }
            sp.Children.Add(g);
        }
        return sp;
    }

    internal static async Task<UIElement> WalletPanel()
    {
        var sp = new StackPanel { Spacing = 12 };
        var me = Store.Me;
        var prem = new Border { CornerRadius = new CornerRadius(16), Padding = new Thickness(16), Background = me?.Premium == true ? T.Grad(0xFF7C5CFF, 0xFFFF5B8A) : T.Panel2 };
        var ps = new StackPanel { Spacing = 4 };
        ps.Children.Add(T.Txt("Lumo Premium", 16, T.White, bold: true));
        ps.Children.Add(T.Txt(me?.Premium == true ? "Подписка активна: 3 реакции, файлы до 200 МБ, эксклюзивные цвета и многое другое" : "Оформить подписку можно в приложении Lumo на телефоне", 12.5, me?.Premium == true ? T.White : T.Muted));
        prem.Child = ps;
        sp.Children.Add(prem);
        try
        {
            var j = await Api.Rpc("lm_wallet_me");
            var bal = j.Long("balance") ?? 0; var streak = j.Int("streak") ?? 0; var can = j.Bool("can_claim");
            var card = new Border { CornerRadius = new CornerRadius(16), Padding = new Thickness(16), Background = T.Panel2 };
            var cs = new StackPanel { Spacing = 6 };
            cs.Children.Add(T.Txt("Люмены", 13, T.Muted));
            var balT = T.Txt(bal.ToString("N0", new System.Globalization.CultureInfo("ru-RU")), 30, T.B(0xFFF5B942), bold: true);
            cs.Children.Add(balT);
            cs.Children.Add(T.Txt("Серия ежедневных бонусов: " + streak + " " + Fmt.Plural(streak, "день", "дня", "дней"), 12.5, T.Muted));
            if (can)
            {
                var b = T.Primary("Получить ежедневный бонус", () => { });
                b.Click += async (_, _) =>
                {
                    try { var r = await Api.Rpc("lm_wallet_daily"); Store.Say("Получено люменов: " + (r.Int("amount") ?? 0)); b.Visibility = Visibility.Collapsed;
                        var j2 = await Api.Rpc("lm_wallet_me"); balT.Text = (j2.Long("balance") ?? bal).ToString("N0", new System.Globalization.CultureInfo("ru-RU")); }
                    catch (Exception e) { Store.Say(e.Message); }
                };
                cs.Children.Add(b);
            }
            card.Child = cs;
            sp.Children.Add(card);
            sp.Children.Add(T.Txt("Люмены можно дарить за посты, ставить в играх и получать за приглашённых друзей.", 12, T.Muted));
        }
        catch { sp.Children.Add(T.Txt("Не удалось загрузить кошелёк", 13, T.Muted)); }
        return sp;
    }

    internal static UIElement NotifyPanel()
    {
        var sp = new StackPanel { Spacing = 10 };
        var on = new ToggleSwitch { Header = "Уведомления о новых сообщениях", IsOn = Prefs.GetBool("notify_on", true), OnContent = "Включены", OffContent = "Выключены" };
        on.Toggled += (_, _) => { Prefs.Set("notify_on", on.IsOn); if (!on.IsOn) Notifications.ClearAll(); };
        var prev = new ToggleSwitch { Header = "Показывать текст сообщения", IsOn = Prefs.GetBool("notify_preview", true), OnContent = "Да", OffContent = "Нет" };
        prev.Toggled += (_, _) => { Prefs.Set("notify_preview", prev.IsOn); if (!prev.IsOn) Notifications.ClearAll(); };
        var flash = new ToggleSwitch { Header = "Мигать кнопкой на панели задач", IsOn = Prefs.GetBool("notify_flash", true), OnContent = "Да", OffContent = "Нет" };
        flash.Toggled += (_, _) => Prefs.Set("notify_flash", flash.IsOn);
        sp.Children.Add(on); sp.Children.Add(prev); sp.Children.Add(flash);
        sp.Children.Add(T.Txt("Карточки Люмо появляются внизу экрана, пока приложение запущено. Нажмите на карточку, чтобы открыть чат.", 12, T.Muted));
        return sp;
    }

    // ---------- сведения о чате ----------

    static async Task SharedItems(MainWindow w, string chatId, bool links,string? kind=null)
    {
        var panel = new StackPanel { Width = 380, Spacing = 8 };
        var search = new TextBox { PlaceholderText = links ? "Поиск по ссылкам" : "Поиск по имени файла" };
        var results = new StackPanel { Spacing = 5 };
        panel.Children.Add(search);
        panel.Children.Add(new ScrollViewer { Content = results, MaxHeight = 420 });
        var entries = new List<(string label, Uri url)>();
        try
        {
            foreach (var msg in await Store.SharedItems(chatId, links,kind))
            {
                if (links)
                {
                    foreach (System.Text.RegularExpressions.Match match in System.Text.RegularExpressions.Regex.Matches(
                        msg.Body ?? "", @"https?://[^\s<>""']+", System.Text.RegularExpressions.RegexOptions.IgnoreCase))
                    {
                        if (Uri.TryCreate(match.Value.TrimEnd('.', ',', '!', ';', ')'), UriKind.Absolute, out var url))
                            entries.Add((url.AbsoluteUri, url));
                    }
                }
                else if (Uri.TryCreate(msg.MediaUrl, UriKind.Absolute, out var file) && file.Scheme is "https" or "http")
                    entries.Add((kind=="voice"?"Голосовое · "+Fmt.ListTime(msg.CreatedAt):msg.FileName, file));
            }
        }
        catch { Store.Say("Не удалось загрузить вложения"); return; }
        void Render()
        {
            results.Children.Clear();
            foreach (var entry in entries.Distinct().Where(e => e.label.Contains(search.Text, StringComparison.OrdinalIgnoreCase)))
            {
                var button = new HyperlinkButton { Content = entry.label, NavigateUri = entry.url, MaxWidth = 370 };
                results.Children.Add(button);
            }
            if (results.Children.Count == 0) results.Children.Add(T.Txt("Ничего не найдено", 14, T.Muted));
        }
        search.TextChanged += (_, _) => Render();
        Render();
        await Show(Make(w, kind=="voice"?"Голосовые":links ? "Ссылки" : "Файлы", panel));
    }

    public static FrameworkElement ContactBook(MainWindow w)
    {
        var query = new TextBox { PlaceholderText = "Имя или @юзернейм", CornerRadius = new CornerRadius(18) };
        var rows = new ListView { SelectionMode = ListViewSelectionMode.None, IsItemClickEnabled = true };
        var content = new Grid { RowSpacing = 12 };
        content.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        content.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });
        content.Children.Add(query);
        Grid.SetRow(rows, 1);
        content.Children.Add(rows);
        rows.Items.Add(new ProgressRing { IsActive = true, Width = 26, Height = 26 });
        _ = Load();
        return content;
        async Task Load()
        {
        try
        {
            var ids = Store.Demo ? Store.Profiles.Keys.ToList() : await Store.ContactIds(true);
            if (!Store.Demo) await Store.LoadProfiles(ids);
            void Filter()
            {
                rows.Items.Clear();
                var term = query.Text.Trim().TrimStart('@');
                foreach (var id in ids.Distinct().OrderBy(id => Store.DisplayName(id), StringComparer.CurrentCultureIgnoreCase))
                {
                    if (id == Store.MyId || !Store.Profiles.TryGetValue(id, out var person)) continue;
                    var title = Store.DisplayName(id);
                    if (!title.Contains(term, StringComparison.CurrentCultureIgnoreCase) && !person.Username.Contains(term, StringComparison.OrdinalIgnoreCase)) continue;
                    var row = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 12, Tag = id, Padding = new Thickness(2, 6, 2, 6) };
                    var avatar = new AvatarView(42);
                    avatar.Set(title, person.AvatarUrl, person.Color, Store.Online.Contains(id));
                    if (Store.Chats.FirstOrDefault(x => x.IsPrivate && x.PeerId == id) is {} chat)
                        avatar.Tapped += async (_,e) => { e.Handled = true; await ChatInfo(w,chat); };
                    row.Children.Add(avatar);
                    var labels = new StackPanel { Width = 226, VerticalAlignment = VerticalAlignment.Center };
                    labels.Children.Add(T.Txt(title, 15, bold: true, lines: 1));
                    labels.Children.Add(T.Txt(Store.Online.Contains(id) ? "в сети" : "@" + person.Username, 12, T.Muted, lines: 1));
                    row.Children.Add(labels);
                    rows.Items.Add(row);
                }
                if (rows.Items.Count == 0) rows.Items.Add(T.Txt(term.Length > 0 ? "Совпадений нет" : "Нет сохранённых контактов", 14, T.Muted));
            }
            query.TextChanged += (_, _) => Filter();
            rows.ItemClick += async (_, e) =>
            {
                if (e.ClickedItem is not FrameworkElement item || item.Tag is not string id) return;
                var existing = Store.Chats.FirstOrDefault(c => c.IsPrivate && c.PeerId == id);
                if (existing != null) { w.OpenChat(existing.Id); return; }
                if (!Store.Demo)
                {
                    var cid = await Store.OpenDm(id);
                    if (cid != null) w.OpenChat(cid);
                }
            };
            Filter();
        }
        catch (Exception ex) { rows.Items.Clear(); rows.Items.Add(T.Txt(ex.Message, 13, T.Danger)); }
        }
    }

    public static async Task ReactWithLumens(MainWindow w, Message m, ChatItem chat)
    {
        var account = Store.MyId;
        if (account == null || m.SenderId == null || m.SenderId == account || m.Id <= 0 || Store.Demo) return;
        try {
            var wallet = await Api.Rpc("lm_wallet_me");
            var balance = wallet.Int("balance") ?? 0;
            var cap = wallet.Int("tip_limit") ?? 0;
            if (!wallet.Bool("transfer_without_debit")) cap = Math.Min(cap,balance);
            if (cap < 1) { Store.Say(balance < 1 ? "Пополните баланс в кошельке" : "Платные реакции временно недоступны"); return; }
            var sp = new StackPanel { Spacing = 14 };
            var who = chat.IsChannel ? chat.DisplayName : Store.DisplayName(m.SenderId);
            sp.Children.Add(T.Txt(who,18,bold:true,lines:1));
            if (!string.IsNullOrWhiteSpace(m.Body) && m.Body != E2E.LOCKED)
                sp.Children.Add(T.Txt(m.Body,14,T.Muted,lines:2));
            sp.Children.Add(T.Txt($"Баланс  {balance:N0} лм",14,T.Muted));
            var amount = new TextBox { Header = "Количество люменов", Text = Math.Min(10,cap).ToString(), MaxLength = 10 };
            sp.Children.Add(amount);
            var choices = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 6 };
            foreach (var n in new[] {1,5,10,50,100}.Where(n => n <= cap)) {
                var b = new Button { Content = n.ToString(), CornerRadius = new CornerRadius(14) };
                b.Click += (_,_) => amount.Text = n.ToString();
                choices.Children.Add(b);
            }
            sp.Children.Add(choices);
            sp.Children.Add(T.Txt($"От 1 до {cap:N0} лм",13,T.Muted));
            if (await Show(Make(w,"Реакция люменами",sp,"Продолжить","Отмена")) != ContentDialogResult.Primary) return;
            if (!int.TryParse(amount.Text,out var count) || count < 1 || count > cap) { Store.Say("Проверьте сумму реакции"); return; }
            if (!await Confirm(w,$"Отправить {count:N0} лм?", "Отправить", $"Реакция на сообщение · {who}") || Store.MyId != account) return;
            await Api.Rpc("lm_wallet_tip",J.O(("p_message",m.Id),("p_amount",count)));
            Store.Say("Реакция отправлена");
        } catch (Exception ex) { Store.Say(ex.Message); }
    }

    public static async Task ChatInfo(MainWindow w, ChatItem c, ChatView? source = null)
    {
        var sp = new StackPanel { Spacing = 8, Width = 380, HorizontalAlignment = HorizontalAlignment.Center };
        bool person=c.IsPrivate && c.PeerId!=null && c.PeerId!=Store.MyId && !c.PeerBot;
        double side=person?112:96;
        var av = new AvatarView(side) { HorizontalAlignment = HorizontalAlignment.Center,VerticalAlignment=VerticalAlignment.Center };
        var name = T.Txt(c.DisplayName, person?26:20, bold: true); name.TextAlignment = TextAlignment.Center;
        var nameRow = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 6, HorizontalAlignment = HorizontalAlignment.Center };
        nameRow.Children.Add(name);
        var stat = T.Txt(Store.Status(c), 13, T.Muted); stat.HorizontalAlignment = HorizontalAlignment.Center;
        // фото: по нажатию плавно увеличивается (не на весь экран), повторное нажатие — обратно
        var avHost = new Grid { Width = side, Height = side, HorizontalAlignment = HorizontalAlignment.Center };
        if(person)avHost.Children.Add(new Microsoft.UI.Xaml.Shapes.Ellipse{Stroke=T.Accent,StrokeThickness=2,Margin=new Thickness(-5)});
        avHost.Children.Add(av);
        var bigImg = new Microsoft.UI.Xaml.Controls.Image { Stretch = Microsoft.UI.Xaml.Media.Stretch.UniformToFill, Opacity = 0 };
        var bigBox = new Border { CornerRadius = new CornerRadius(48), Child = bigImg, IsHitTestVisible = false };
        avHost.Children.Add(bigBox);
        string? photoUrl = c.DisplayAvatar;
        bool big = false;
        EventHandler<object>? activeTick=null;
        avHost.Unloaded+=(_,_)=>{if(activeTick!=null)Microsoft.UI.Xaml.Media.CompositionTarget.Rendering-=activeTick;};
        avHost.Tapped += (_, _) =>
        {
            if (photoUrl == null) return;
            big = !big;
            if (big && bigImg.Source == null) bigImg.Source = T.Bitmap(photoUrl, 720);
            if(activeTick!=null)Microsoft.UI.Xaml.Media.CompositionTarget.Rendering-=activeTick;
            var from = avHost.ActualWidth; var to = big ? 300.0 : side;
            var startOpacity=bigImg.Opacity;
            var sw = System.Diagnostics.Stopwatch.StartNew();
            EventHandler<object>? tick = null;
            tick = (_, _) =>
            {
                var t = Math.Min(1, sw.Elapsed.TotalMilliseconds / 320); var e = 1 - Math.Pow(1 - t, 3);
                var v = from + (to - from) * e;
                avHost.Width = v; avHost.Height = v;
                bigImg.Opacity=startOpacity+((big?1:0)-startOpacity)*e;
                bigBox.CornerRadius=new CornerRadius(side/2+(22-side/2)*bigImg.Opacity);
                av.Opacity=1-bigImg.Opacity;
                if (t >= 1) Microsoft.UI.Xaml.Media.CompositionTarget.Rendering -= tick;
            };
            activeTick=tick;Microsoft.UI.Xaml.Media.CompositionTarget.Rendering += tick;
        };
        var hero = new StackPanel { Spacing = 7 };
        name.MaxWidth = 290;
        hero.Children.Add(avHost); hero.Children.Add(nameRow); hero.Children.Add(stat);
        var sky=new Grid{CornerRadius=new CornerRadius(28),Background=T.Panel2};
        if(person){
            if(photoUrl!=null)sky.Background=new ImageBrush{ImageSource=T.Bitmap(photoUrl,160),Stretch=Stretch.UniformToFill};
            sky.Children.Add(new Border{Background=new AcrylicBrush{TintColor=T.C(0xFF5548A0),TintOpacity=.64,FallbackColor=T.C(0xFF413969)}});
            sky.Children.Add(new Border{Background=T.Grad(0x275D8FFF,0xF512132B)});
            var orbit=new Microsoft.UI.Xaml.Shapes.Ellipse{Width=278,Height=84,Margin=new Thickness(0,51,0,0),VerticalAlignment=VerticalAlignment.Top,Stroke=T.B(0x88FFFFFF),StrokeThickness=1,RenderTransform=new RotateTransform{Angle=-15},RenderTransformOrigin=new Windows.Foundation.Point(.5,.5)};
            sky.Children.Add(orbit);stat.Foreground=Store.Online.Contains(c.PeerId!)?T.A2:T.White;
            var qr=T.IconButton("\uED14","QR-код",async()=>{await Show(Make(w,"QR-код",new QrWeb(c){Width=380,Height=532},close:""));},42,20,T.White);
            qr.HorizontalAlignment=HorizontalAlignment.Right;qr.VerticalAlignment=VerticalAlignment.Top;
            qr.Margin=new Thickness(8);qr.Background=T.B(0x26FFFFFF);qr.CornerRadius=new CornerRadius(21);
            if(!string.IsNullOrEmpty(c.PeerUsername))sky.Children.Add(qr);qr.SetValue(Microsoft.UI.Xaml.Controls.Canvas.ZIndexProperty,1);
        }
        hero.Margin=new Thickness(12,24,12,12);
        sky.Children.Add(hero);sp.Children.Add(sky);
        av.Set(c.DisplayName, c.DisplayAvatar, c.DisplayColor);
        var details = new StackPanel { Spacing = 10, Margin = new Thickness(0, 12, 0, 0) };
        sp.Children.Add(new Border { Child = details, Background = T.Panel2, CornerRadius = new CornerRadius(20), Padding = new Thickness(16, 2, 16, 12) });
        void Row(string label, string value)
        {
            var r = new StackPanel { Spacing = 1 };
            var v = T.Txt(value, 14); v.IsTextSelectionEnabled = true;
            r.Children.Add(T.Txt(label, 12, T.Muted));r.Children.Add(v);
            details.Children.Add(r);
        }
        if (c.IsPrivate && c.PeerId != null)
        {
            var p = await Store.GetProfile(c.PeerId);
            if (p != null)
            {
                av.Set(p.Name, p.AvatarUrl, p.Color, Store.Online.Contains(p.Id));
                if(person){
                    if(p.ProfileBg!=null || p.Pattern!=null){
                        sky.Children.Insert(Math.Max(0,sky.Children.Count-2),SettingsPage.BackgroundFor(p));
                        name.Foreground=T.White;stat.Foreground=T.White;
                    }
                    SettingsPage.AddMusic(details,p);
                    _=SettingsPage.AddLinks(details,p);
                    if(p.ChannelId is string cid && Store.Chat(cid) is {} channel){
                        var go=T.Primary(p.ChannelTitle??channel.DisplayName,()=>{Sheet.CloseTop();w.Shell?.Open(cid);});
                        details.Children.Add(go);
                    }
                }
                photoUrl = p.AvatarUrl ?? photoUrl;
                if (p.Premium && string.IsNullOrEmpty(p.EmojiStatus)) nameRow.Children.Add(T.Txt("★",18,T.A2));
                if (!string.IsNullOrEmpty(p.EmojiStatus) && p.Premium) nameRow.Children.Add(new StatusEmoji(p.EmojiStatus, 24));
                if (p.Verified || c.PeerVerified) nameRow.Children.Add(VerifiedMark.Make(c.PeerBot ? "бот" : "профиль", 18));
                if (Store.Aliases.ContainsKey(p.Id) && p.Name.Length > 0 && p.Name != Store.DisplayName(p.Id)) Row("Имя в Lumo", p.Name);
                if (p.Bio.Length > 0) Row("О себе", p.Bio);
                if (p.Username.Length > 0) Row("Имя пользователя", "@" + p.Username);
                if(person)try{
                    var number=(await Api.Rpc("lm_phone_of",J.O(("p_user",p.Id))))?.GetValue<string>();
                    if(!string.IsNullOrWhiteSpace(number))Row("Телефон",number);
                }catch{ }
                if (p.Birthday is { Length: >= 10 } bd && DateTime.TryParse(bd[..10], out var b)) Row("День рождения", b.ToString("d MMMM yyyy", new System.Globalization.CultureInfo("ru-RU")));
            }
        }
        else
        {
            if (c.PeerVerified) nameRow.Children.Add(VerifiedMark.Make(c.IsChannel ? "канал" : "группа", 18));
            if (!string.IsNullOrEmpty(c.Username)) Row("Ссылка", Config.SITE + c.Username);
            if (!string.IsNullOrEmpty(c.Description)) Row("Описание", c.Description);
        }
        var mute = new ToggleSwitch { Header = "Уведомления", IsOn = !c.Muted, OnContent = "Включены", OffContent = "Выключены" };
        mute.Toggled += async (_, _) => await Store.SetMuted(c.Id, !mute.IsOn);
        if(person){
            mute.Header=null;mute.OffContent="";mute.OnContent="";mute.HorizontalAlignment=HorizontalAlignment.Right;
            var switches=new Grid{Background=T.Panel2,CornerRadius=new CornerRadius(18),Padding=new Thickness(14,5,12,5)};
            var label=T.Txt("Уведомления",16);label.VerticalAlignment=VerticalAlignment.Center;
            switches.Children.Add(label);switches.Children.Add(mute);sp.Children.Add(switches);
        }else details.Children.Add(mute);
        Sheet? sheet = null;

        var quick = new Grid { ColumnSpacing = 6, Margin = new Thickness(0, 6, 0, 0) };
        hero.Children.Add(quick);
        void Shortcut(string glyph, string title, Action run)
        {
            var column = quick.ColumnDefinitions.Count;
            quick.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            var icon = new StackPanel { Spacing = 4 };
            icon.Children.Add(T.Icon(glyph, 19, T.A2));
            icon.Children.Add(T.Txt(title, 12, T.Text));
            var button = new Button { Content = icon, HorizontalAlignment = HorizontalAlignment.Stretch, CornerRadius = new CornerRadius(16), BorderThickness = new Thickness(0), Padding = new Thickness(2, 10, 2, 10) };
            button.Height=70;
            T.Fill(button, person?(column==0?T.Out:T.B(0x27FFFFFF)):T.Panel, T.Selected);
            if(person) {button.BorderBrush=T.B(0x40FFFFFF);button.BorderThickness=new Thickness(1);button.Padding=new Thickness(2);}
            button.Click += (_, _) => { sheet?.Hide(); run(); };
            Grid.SetColumn(button, column);
            quick.Children.Add(button);
        }
        Shortcut("\uE8BD", person?"Написать":"Чат", () => w.OpenChat(c.Id));
        if (c.IsPrivate && c.PeerId != null && c.PeerId != Store.MyId && !c.PeerBot)
        {
            Shortcut("\uE717", "Звонок", () => CallHost.I?.Start(c, false));
            Shortcut("\uE714", "Видео", () => CallHost.I?.Start(c, true));
            Shortcut("\uF133", "Подарок", async () => { await Task.Delay(180); await Gifts.ShowShop(c.PeerId); });
        }
        if(!person) Shortcut("\uE8A5", "Файлы", () => _ = SharedItems(w, c.Id, false));
        else {
            var tabs=new StackPanel{Spacing=8};
            var choices=new StackPanel{Orientation=Orientation.Horizontal,Spacing=4,HorizontalAlignment=HorizontalAlignment.Center};
            var gallery=new Grid{ColumnSpacing=4,RowSpacing=4,HorizontalAlignment=HorizontalAlignment.Center};
            tabs.Children.Add(choices);tabs.Children.Add(gallery);sp.Children.Add(tabs);
            foreach(var kind in new[]{"Медиа","Файлы","Ссылки","Голосовые"}){
                var tab=new Button{Content=kind,CornerRadius=new CornerRadius(18),Padding=new Thickness(9,8,9,8)};
                T.Fill(tab,kind=="Медиа"?T.Out:T.Panel2,T.Selected);
                tab.Click+=async (_,_)=>{
                    if(kind=="Медиа")gallery.Visibility=gallery.Visibility==Visibility.Visible?Visibility.Collapsed:Visibility.Visible;
                    else await SharedItems(w,c.Id,kind=="Ссылки",kind=="Голосовые"?"voice":null);
                };choices.Children.Add(tab);
            }
            for(int i=0;i<3;i++)gallery.ColumnDefinitions.Add(new ColumnDefinition{Width=new GridLength(118)});
            gallery.Loaded+=async (_,_)=>{
                if(gallery.Children.Count!=0)return;
                try{
                    var items=await Store.SharedItems(c.Id,false,"media");
                    foreach(var msg in items.Take(9)){
                        int i=gallery.Children.Count;
                        if(i%3==0)gallery.RowDefinitions.Add(new RowDefinition{Height=new GridLength(102)});
                        var cell=new Grid{CornerRadius=new CornerRadius(12),Background=T.Panel2};
                        if(msg.Kind=="image")cell.Children.Add(new Image{Source=T.Bitmap(msg.MediaUrl,260),Stretch=Stretch.UniformToFill});
                        else {cell.Children.Add(VideoPreview.Make(msg,118));cell.Children.Add(T.Icon("\uE768",19,T.White));}
                        cell.Tapped+=(_,_)=>{sheet?.Hide();if(source==null)w.OpenChat(c.Id);else if(msg.Kind=="image")source.ShowImage(msg);else source.ShowVideo(msg,false);};
                        Grid.SetRow(cell,i/3);Grid.SetColumn(cell,i%3);gallery.Children.Add(cell);
                    }
                }catch{Store.Say("Не удалось загрузить медиа");}
            };
        }
        var acts = new StackPanel { Spacing = 2, Margin = new Thickness(0, 6, 0, 0) };
        void Act(string text, string glyph, Func<Task> fn, bool danger = false)
        {
            var row = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 12 };
            row.Children.Add(T.Icon(glyph, 16, danger ? T.Danger : T.A2));
            row.Children.Add(new TextBlock { Text = text, FontSize = 14, Foreground = danger ? T.Danger : T.Text });
            var b = new Button { Content = row, HorizontalAlignment = HorizontalAlignment.Stretch, HorizontalContentAlignment = HorizontalAlignment.Left, Padding = new Thickness(12, 10, 12, 10), CornerRadius = new CornerRadius(12), BorderThickness = new Thickness(0) };
            T.Fill(b, T.Transparent, T.B(0x14FFFFFF));
            b.Click += async (_, _) => await fn();
            acts.Children.Add(b);
        }
        if (!string.IsNullOrWhiteSpace(c.IsPrivate ? c.PeerUsername : c.Username))
            Act("QR-код", "\uED14", async () => {
                var qr = new QrWeb(c) { Width = 380, Height = 532 };
                await Show(Make(w,"QR-код",qr,close:""));
            });
        if (source != null) Act("Поиск по переписке", "\uE721", async () => { sheet?.Hide(); await Task.Delay(180); await SearchInChat(w, source); });
        Act(c.Pinned ? "Открепить чат" : "Закрепить чат", "\uE718", async () => { sheet?.Hide(); await Store.SetPinned(c.Id, !c.Pinned); });
        Act("Ссылки", "\uE71B", async () => { sheet?.Hide(); await Task.Delay(200); await SharedItems(w, c.Id, true); });
        if (c.IsPrivate && c.PeerId != null && c.PeerId != Store.MyId)
        {
            var peer = c.PeerId;
            if (!c.PeerBot) Act("Подарки пользователя", "\uF133", async () => {
                var gifts = Make(w, "Подарки", await Gifts.OwnedPanel(peer,false));
                await Show(gifts);
            });
            if (!c.PeerBot) Act("Имя контакта", "\uE70F", async () => {
                var field = new TextBox { Header = "Имя видно только вам", Text = Store.Aliases.GetValueOrDefault(peer) ?? "", PlaceholderText = "Оставьте пустым для сброса" };
                if (await Show(Make(w,"Имя контакта",field,"Сохранить","Отмена")) != ContentDialogResult.Primary) return;
                try {
                    await Api.Rpc("lm_set_alias",J.O(("p_user",peer),("p_alias",field.Text.Trim())));
                    await Store.ContactIds(true);
                    await Store.LoadChats();
                    name.Text = Store.DisplayName(peer);
                } catch (Exception ex) { Store.Say(ex.Message); }
            });
            var contacts = await Store.ContactIds();
            if (!contacts.Contains(peer))
                Act("Добавить в контакты", "\uE8FA", async () => { try { await Api.InsertQuiet("lm_contacts", J.O(("contact_id", peer))); await Store.ContactIds(true); Store.Say("Добавлено в контакты"); } catch (Exception e2) { Store.Say(e2.Message); } });
            Act("Код шифрования", "\uE72E", async () => { sheet?.Hide(); await Task.Delay(200); await Safety(w, c); });
            Act("Заблокировать", "\uE8F8", async () =>
            {
                if (!await Confirm(w, "Заблокировать " + c.DisplayName + "?", "Заблокировать", "Человек не сможет писать вам и звонить.")) return;
                try { await Api.Rpc("lm_block", J.O(("p_user", peer), ("p_on", true))); Store.Say("Пользователь заблокирован"); } catch (Exception e2) { Store.Say(e2.Message); }
            }, true);
        }
        if (!c.IsPrivate)
        {
            Act(c.IsChannel ? "Подписчики" : "Участники", "\uE716", async () => { sheet?.Hide(); await Task.Delay(200); await Members(w, c); });
            if (c.IsAdmin) Act(c.IsChannel ? "Добавить подписчиков" : "Добавить участников", "\uE8FA", async () => { sheet?.Hide(); await Task.Delay(200); await AddMembers(w, c); });
            if (c.IsAdmin) Act("Ссылка-приглашение", "\uE71B", async () =>
            {
                try
                {
                    var code = (await Api.Rpc("lm_chat_invite", J.O(("p_chat", c.Id), ("p_reset", false))))?.GetValue<string>();
                    if (code == null) return;
                    var link = Config.SITE + "+" + code;
                    var dp = new Windows.ApplicationModel.DataTransfer.DataPackage(); dp.SetText(link);
                    Windows.ApplicationModel.DataTransfer.Clipboard.SetContent(dp);
                    Store.Say("Ссылка скопирована: " + link);
                }
                catch (Exception e2) { Store.Say(e2.Message); }
            });
        }
        Act(c.IsPrivate ? "Удалить чат" : c.IsChannel ? "Отписаться" : "Покинуть группу", "\uE74D", async () =>
        {
            var everyone = false;
            if (c.Role == "owner" && !c.IsPrivate)
            {
                if (!await Confirm(w, "Удалить " + (c.IsChannel ? "канал" : "группу") + " для всех?", "Удалить")) return;
                everyone = true;
            }
            else if (!await Confirm(w, c.IsPrivate ? "Удалить чат у себя?" : "Выйти из " + (c.IsChannel ? "канала" : "группы") + "?", c.IsPrivate ? "Удалить" : "Выйти")) return;
            sheet?.Hide();
            await Store.DeleteChat(c.Id, everyone);
            App.Win?.CloseChatView();
        }, true);
        sp.Children.Add(acts);
        sheet = Make(w, "", sp);
        sheet.Profile = true;
        sheet.CloseButtonText = "";
        await Show(sheet);
    }

    // ---------- участники ----------

    public static async Task Members(MainWindow w, ChatItem c)
    {
        var sp = new StackPanel { Spacing = 4, Width = 400 };
        sp.Children.Add(new ProgressRing { IsActive = true, Width = 24, Height = 24 });
        var sheet = Make(w, c.IsChannel ? "Подписчики" : "Участники", sp);
        var t = Show(sheet);
        try
        {
            var rows = await Api.Select("lm_members", Api.Q(("select", "user_id,role"), ("chat_id", "eq." + c.Id), ("limit", "500")));
            var list = rows.Select(r => (id: r.Str("user_id") ?? "", role: r.Str("role") ?? "member")).Where(x => x.id.Length > 0).ToList();
            await Store.LoadProfiles(list.Select(x => x.id));
            var order = new Dictionary<string, int> { ["owner"] = 0, ["admin"] = 1 };
            sp.Children.Clear();
            sp.Children.Add(T.Txt(list.Count + " " + Fmt.Plural(list.Count, "человек", "человека", "человек"), 12, T.Muted));
            foreach (var (id, role) in list.OrderBy(x => order.GetValueOrDefault(x.role, 2)).ThenBy(x => Store.DisplayName(x.id)))
            {
                var p = Store.Profiles.GetValueOrDefault(id);
                var g = new Grid { ColumnSpacing = 10, Padding = new Thickness(4, 6, 4, 6) };
                g.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
                g.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                g.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
                var av = new AvatarView(36); av.Set(p?.Name ?? "?", p?.AvatarUrl, p?.Color ?? 0, Store.Online.Contains(id));
                g.Children.Add(av);
                var tx = new StackPanel { VerticalAlignment = VerticalAlignment.Center };
                tx.Children.Add(T.Txt(id == Store.MyId ? "Вы" : Store.DisplayName(id), 14, bold: true, lines: 1));
                tx.Children.Add(T.Txt(Store.Online.Contains(id) ? "в сети" : Fmt.LastSeen(p?.LastSeen, p?.ShowSeen ?? true), 12, T.Muted, lines: 1));
                Grid.SetColumn(tx, 1); g.Children.Add(tx);
                if (role is "owner" or "admin") { var r = T.Txt(role == "owner" ? "владелец" : "админ", 12, T.A2); r.VerticalAlignment = VerticalAlignment.Center; Grid.SetColumn(r, 2); g.Children.Add(r); }
                if (id != Store.MyId)
                {
                    g.Background = T.Transparent;
                    var uid = id;
                    g.Tapped += async (_, _) => { sheet.Hide(); var cid = await Store.OpenDm(uid); if (cid != null) w.OpenChat(cid); };
                }
                sp.Children.Add(g);
            }
        }
        catch (Exception e) { sp.Children.Clear(); sp.Children.Add(T.Txt(e.Message, 13, T.Danger)); }
        await t;
    }

    public static async Task AddMembers(MainWindow w, ChatItem c)
    {
        var sp = new StackPanel { Spacing = 8, Width = 400 };
        sp.Children.Add(T.Txt("Выберите из своих личных чатов", 12, T.Muted));
        var lv = ChatPicker(Store.Chats.Where(x => x.IsPrivate && x.PeerId != null && x.PeerId != Store.MyId && !x.PeerBot), Array.Empty<string>(), 340);
        sp.Children.Add(lv);
        if (await Show(Make(w, c.IsChannel ? "Добавить подписчиков" : "Добавить участников", sp, "Добавить", "Отмена")) != ContentDialogResult.Primary) return;
        var ids = Picked(lv).Select(id => Store.Chat(id)?.PeerId).Where(x => x != null).Select(x => x!).ToList();
        if (ids.Count == 0) return;
        try { await Api.Rpc("lm_add_members", J.O(("p_chat", c.Id), ("p_members", ids))); await Store.LoadChats(); Store.Say("Добавлено: " + ids.Count); }
        catch (Exception e) { Store.Say(e.Message); }
    }

    public static async Task Safety(MainWindow w, ChatItem c)
    {
        if (c.PeerId == null) return;
        await E2E.Prepare(c.Id, c.PeerId);
        var code = E2E.Safety(c.PeerId);
        var sp = new StackPanel { Spacing = 10, Width = 360 };
        sp.Children.Add(T.Txt("Сравните код с собеседником при встрече или по звонку. Если коды совпадают — переписку никто не перехватывает.", 13, T.Muted));
        var t = T.Txt(code ?? "Ключ собеседника ещё не получен", 22, T.Text, bold: true);
        t.FontFamily = new FontFamily("Consolas"); t.IsTextSelectionEnabled = true; t.TextAlignment = TextAlignment.Center;
        sp.Children.Add(t);
        if (E2E.KeyChanged.Contains(c.PeerId)) sp.Children.Add(T.Txt("Ключ собеседника менялся (новое устройство или сброс).", 12, T.Danger));
        await Show(Make(w, "Код шифрования", sp));
    }

    // ---------- пересылка ----------

    public static async Task PersonCard(MainWindow win,string id)
    {
        if(!Guid.TryParse(id,out _))return;
        var cid=Store.Chats.FirstOrDefault(c=>c.IsPrivate && c.PeerId==id)?.Id ?? await Store.OpenDm(id);
        if(cid!=null && Store.Chat(cid) is {} chat)await ChatInfo(win,chat);
    }

    public static async Task PostPreview(MainWindow win,ChatView owner,ChatItem chat,Message m)
    {
        var account=Store.MyId;
        var page=new StackPanel{Width=324,Spacing=8};
        var stage=new Grid{Width=288,Height=512,Background=T.ChatBg,CornerRadius=new CornerRadius(14)};
        stage.Children.Add(new WallLayer());
        var content=new StackPanel{MaxWidth=480,Spacing=6};
        var title=new StackPanel{Orientation=Orientation.Horizontal,Spacing=8,Margin=new Thickness(16,6,16,0)};
        var av=new AvatarView(32);av.Set(chat.DisplayName,chat.DisplayAvatar,chat.DisplayColor);
        title.Children.Add(av);title.Children.Add(T.Txt(chat.DisplayName,16,T.A2,bold:true,lines:1));
        content.Children.Add(title);
        content.Children.Add(new BubbleView(m,owner,false,true,true));
        var tr=new CompositeTransform();
        var card=new Viewbox{Child=content,MaxWidth=226,MaxHeight=390,Stretch=Stretch.Uniform,
            IsHitTestVisible=false,VerticalAlignment=VerticalAlignment.Center,HorizontalAlignment=HorizontalAlignment.Center,
            RenderTransform=tr,RenderTransformOrigin=new Windows.Foundation.Point(.5,.5)};
        stage.Children.Add(card);page.Children.Add(stage);
        Windows.Foundation.Point? last=null;
        stage.PointerPressed+=(_,e)=>{last=e.GetCurrentPoint(stage).Position;stage.CapturePointer(e.Pointer);};
        stage.PointerMoved+=(_,e)=>{
            if(last is not {} prev)return;
            var cur=e.GetCurrentPoint(stage).Position;last=cur;
            tr.TranslateX=Math.Clamp(tr.TranslateX+cur.X-prev.X,-122,122);
            tr.TranslateY=Math.Clamp(tr.TranslateY+cur.Y-prev.Y,-218,218);
        };
        stage.PointerReleased+=(_,e)=>{last=null;stage.ReleasePointerCapture(e.Pointer);};
        stage.PointerCaptureLost+=(_,e)=>last=null;
        stage.PointerWheelChanged+=(_,e)=>{e.Handled=true;tr.ScaleX=tr.ScaleY=Math.Clamp(tr.ScaleX+e.GetCurrentPoint(stage).Properties.MouseWheelDelta/1200d,.4,2);};
        var tools=new StackPanel{Orientation=Orientation.Horizontal,Spacing=12,HorizontalAlignment=HorizontalAlignment.Center};
        tools.Children.Add(T.IconButton("\uE7AD","Повернуть влево",()=>tr.Rotation-=10));
        tools.Children.Add(T.IconButton("\uE72C","Сбросить",()=>{tr.Rotation=tr.TranslateX=tr.TranslateY=0;tr.ScaleX=tr.ScaleY=1;}));
        tools.Children.Add(T.IconButton("\uE7AD","Повернуть вправо",()=>tr.Rotation+=10));page.Children.Add(tools);
        var sheet=Make(win,"Репост в истории",page);
        var publish=T.Primary("Опубликовать для всех · 24 ч",()=>{});
        page.Children.Add(publish);
        publish.Click+=async (_,_)=>{
            if(Store.MyId!=account||!publish.IsEnabled||card.ActualWidth<=0)return;
            publish.IsEnabled=false;stage.IsHitTestVisible=false;tools.IsHitTestVisible=false;
            try{
                var rt=new RenderTargetBitmap();
                await rt.RenderAsync(stage,864,1536);
                var pixels=await rt.GetPixelsAsync();
                using var buf=new Windows.Storage.Streams.InMemoryRandomAccessStream();
                var encoder=await Windows.Graphics.Imaging.BitmapEncoder.CreateAsync(Windows.Graphics.Imaging.BitmapEncoder.JpegEncoderId,buf);
                encoder.SetPixelData(Windows.Graphics.Imaging.BitmapPixelFormat.Bgra8,Windows.Graphics.Imaging.BitmapAlphaMode.Ignore,(uint)rt.PixelWidth,(uint)rt.PixelHeight,96,96,System.Runtime.InteropServices.WindowsRuntime.WindowsRuntimeBufferExtensions.ToArray(pixels));
                await encoder.FlushAsync();buf.Seek(0);
                using var reader=new Windows.Storage.Streams.DataReader(buf);
                var bytes=new byte[(int)buf.Size];await reader.LoadAsync((uint)bytes.Length);reader.ReadBytes(bytes);
                var src=J.O(("chat",chat.Id),("message",m.Id),("x",.5+tr.TranslateX/288),("y",.5+tr.TranslateY/512),("angle",tr.Rotation),("w",card.ActualWidth*tr.ScaleX/288),("h",card.ActualHeight*tr.ScaleY/512));
                if(!stage.IsLoaded||account!=Store.MyId)return;
                var url=await Api.Upload(bytes,"jpg","image/jpeg");
                if(!stage.IsLoaded||account!=Store.MyId)return;
                await Api.Rpc("lm_story_add3",J.O(("p_kind","image"),("p_url",url),("p_caption",""),("p_meta",J.O(("repost",src))),("p_hours",24),("p_aud","all"),("p_allow",Array.Empty<string>()),("p_pinned",false)));
                sheet.Hide();Store.Say("История опубликована");await Store.LoadStories();
            }catch(Exception e){Store.Say(e.Message);}
            finally{publish.IsEnabled=true;stage.IsHitTestVisible=true;tools.IsHitTestVisible=true;}
        };
        await Show(sheet);
    }

    internal static async Task ShareStory(MainWindow w, StoryItem story)
    {
        if (story.NoShot) return;
        var list = ChatPicker(Store.Chats.Where(c=>c.CanPost && !c.PeerBot), Array.Empty<string>(), 260);
        var comment = new TextBox { PlaceholderText="Комментарий", MaxLength=1000, CornerRadius=new CornerRadius(16) };
        var panel = new StackPanel { Spacing=12, Children={ list, comment } };
        if (await Show(Make(w,"Переслать историю",panel,"Отправить","Отмена")) != ContentDialogResult.Primary) return;
        var ids = Picked(list);
        if (ids.Count==0) { Store.Say("Выберите получателя"); return; }
        var fresh=await StoryViewer.Available(story.Id);
        if (fresh==null || fresh.NoShot) { Store.Say("История недоступна для пересылки"); return; }
        int count=0;
        foreach(var id in ids)
            if (Store.Chat(id)?.CanPost==true && await Store.Send(id,"text",string.IsNullOrWhiteSpace(comment.Text)?"История":comment.Text.Trim(),meta:StoryViewer.Reference(fresh,"share"))) count++;
        Store.Say($"Отправлено: {count} из {ids.Count}");
    }

    public static async Task Forward(MainWindow w, List<Message> msgs)
    {
        var lv = new ListView { SelectionMode = ListViewSelectionMode.Multiple, Height = 380, Width = 380 };
        var filter = new TextBox { PlaceholderText = "Поиск чата" };
        var hide = new CheckBox { Content = "Скрыть автора" };
        void Fill()
        {
            lv.Items.Clear();
            var q = filter.Text.Trim().ToLowerInvariant();
            foreach (var c in Store.Chats.Where(c => c.CanPost && (q.Length == 0 || c.DisplayName.ToLowerInvariant().Contains(q))))
            {
                var g = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 10, Tag = c.Id, Padding = new Thickness(0, 4, 0, 4) };
                var av = new AvatarView(34); av.Set(c.DisplayName, c.DisplayAvatar, c.DisplayColor);
                g.Children.Add(av);
                var n = T.Txt(c.PeerId == Store.MyId && c.IsPrivate ? "Избранное" : c.DisplayName, 14, lines: 1); n.VerticalAlignment = VerticalAlignment.Center;
                g.Children.Add(n);
                lv.Items.Add(g);
            }
        }
        filter.TextChanged += (_, _) => Fill();
        Fill();
        var sp = new StackPanel { Spacing = 8 };
        sp.Children.Add(filter); sp.Children.Add(lv); sp.Children.Add(hide);
        if (await Show(Make(w, "Переслать", sp, "Переслать", "Отмена")) != ContentDialogResult.Primary) return;
        var to = lv.SelectedItems.OfType<FrameworkElement>().Select(x => x.Tag as string).Where(x => x != null).ToList();
        foreach (var id in to) foreach (var m in msgs) await Store.Forward(m, id!, hide.IsChecked == true);
        if (to.Count > 0) Store.Say(to.Count == 1 ? "Переслано" : $"Переслано в {to.Count} {Fmt.Plural(to.Count, "чат", "чата", "чатов")}");
    }

    // ---------- отправка файлов ----------

    /// <summary>Подтвердить отправку файлов; подпись или null — отмена</summary>
    public static async Task<string?> ConfirmFiles(MainWindow w, List<string> paths, string caption)
    {
        var sp = new StackPanel { Spacing = 10, Width = 380 };
        var imgExt = new[] { ".jpg", ".jpeg", ".png", ".webp", ".gif", ".bmp" };
        if (paths.Count == 1 && imgExt.Contains(Path.GetExtension(paths[0]).ToLowerInvariant()))
        {
            try { sp.Children.Add(new Image { Source = new BitmapImage(new Uri(paths[0])), MaxHeight = 300, Stretch = Stretch.Uniform }); } catch { }
        }
        else
        {
            foreach (var p in paths.Take(8))
            {
                var row = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 10 };
                row.Children.Add(T.Icon("\uE8A5", 18, T.A2));
                long size = 0; try { size = new FileInfo(p).Length; } catch { }
                row.Children.Add(T.Txt(Path.GetFileName(p) + "  ·  " + Fmt.Size(size), 13, lines: 1));
                sp.Children.Add(row);
            }
            if (paths.Count > 8) sp.Children.Add(T.Txt($"и ещё {paths.Count - 8}", 12, T.Muted));
        }
        var cap = new TextBox { PlaceholderText = "Подпись", Text = caption, AcceptsReturn = true, TextWrapping = TextWrapping.Wrap, MaxHeight = 120 };
        sp.Children.Add(cap);
        var title = paths.Count == 1 ? "Отправить файл" : $"Отправить {paths.Count} {Fmt.Plural(paths.Count, "файл", "файла", "файлов")}";
        return await Show(Make(w, title, sp, "Отправить", "Отмена")) == ContentDialogResult.Primary ? cap.Text.Trim() : null;
    }

    // ---------- поиск по чату ----------

    public static async Task SearchInChat(MainWindow w, ChatView view)
    {
        var box = new TextBox { PlaceholderText = "Текст для поиска" };
        var lv = new ListView { Height = 380, Width = 420, IsItemClickEnabled = true, SelectionMode = ListViewSelectionMode.None };
        var info = T.Txt("", 12, T.Muted);
        Sheet? d = null;
        CancellationTokenSource? cts = null;
        box.TextChanged += async (_, _) =>
        {
            cts?.Cancel(); var c = new CancellationTokenSource(); cts = c;
            var q = box.Text.Trim();
            lv.Items.Clear();
            if (q.Length < 2) { info.Text = ""; return; }
            try { await Task.Delay(350, c.Token); } catch { return; }
            info.Text = "Ищу…";
            var found = await Store.SearchMessages(view.ChatId, q);
            if (c.IsCancellationRequested) return;
            info.Text = found.Count == 0 ? "Ничего не найдено" : $"Найдено: {found.Count}";
            foreach (var m in found)
            {
                var sp = new StackPanel { Tag = m.Id, Padding = new Thickness(0, 4, 0, 4) };
                sp.Children.Add(T.Txt(Store.DisplayName(m.SenderId) + " · " + Fmt.ListTime(m.CreatedAt), 12, T.A2));
                sp.Children.Add(T.Txt((m.Body ?? "").Replace('\n', ' '), 13.5, lines: 2));
                lv.Items.Add(sp);
            }
        };
        lv.ItemClick += async (_, e) =>
        {
            if (e.ClickedItem is FrameworkElement fe && fe.Tag is int id) { d?.Hide(); await view.JumpToLoading(id); }
        };
        var root = new StackPanel { Spacing = 8 };
        root.Children.Add(box); root.Children.Add(info); root.Children.Add(lv);
        d = Make(w, "Поиск по чату", root);
        await Show(d);
    }

    // ---------- ключи шифрования на новом устройстве ----------

    public static async Task RestoreKeys(MainWindow w)
    {
        if (await E2E.RetryRestore()) { await Store.LoadChats(); return; }
        while (E2E.Status == E2E.State.NeedRestore)
        {
            var sp = new StackPanel { Spacing = 10, Width = 400 };
            sp.Children.Add(T.Txt("Автоматическое восстановление пока недоступно. Откройте Lumo на прежнем устройстве. Если вы ранее создали парольную копию, её можно восстановить здесь.", 13, T.Muted));
            var pw = new PasswordBox { PlaceholderText = "Пароль резервной копии" };
            sp.Children.Add(pw);
            sp.Children.Add(T.Txt("«Новые ключи» — если пароль забыт: старые зашифрованные сообщения прочитать будет нельзя, на телефоне ключ тоже сменится.", 12, T.Danger));
            var r = await Show(Make(w, "Восстановление ключа", sp, "Восстановить", "Позже", "Новые ключи"));
            if (r == ContentDialogResult.Primary)
            {
                if (await E2E.Restore(pw.Password)) { Store.Say("Ключ восстановлен"); await Store.LoadChats(); return; }
                Store.Say("Неверный пароль");
            }
            else if (r == ContentDialogResult.Secondary)
            {
                if (await Confirm(w, "Создать новые ключи шифрования?", "Создать") && await E2E.Reset()) { Store.Say("Созданы новые ключи"); await Store.LoadChats(); }
                return;
            }
            else return;
        }
    }

    public static async Task<bool> JoinChat(MainWindow w, SearchResult s)
    {
        var sp = new StackPanel { Spacing = 10, Width = 340 };
        var av = new AvatarView(72) { HorizontalAlignment = HorizontalAlignment.Center }; av.Set(s.Name, s.AvatarUrl, s.Color);
        sp.Children.Add(av);
        var n = T.Txt(s.Name, 18, bold: true); n.HorizontalAlignment = HorizontalAlignment.Center; sp.Children.Add(n);
        if (s.Username != null) { var u = T.Txt("@" + s.Username, 13, T.Muted); u.HorizontalAlignment = HorizontalAlignment.Center; sp.Children.Add(u); }
        if (!string.IsNullOrEmpty(s.Extra)) { var e = T.Txt(s.Extra, 13, T.Muted); e.TextAlignment = TextAlignment.Center; sp.Children.Add(e); }
        var yes = s.Kind == "channel" ? "Подписаться" : "Вступить";
        return await Show(Make(w, "", sp, yes, "Отмена")) == ContentDialogResult.Primary;
    }

    // ---------- кружок ----------

    /// <summary>Записать видеосообщение: предпросмотр в круге, «Начать» → «Отправить»</summary>
    public static async Task<(string path, double dur)?> RecordRound(MainWindow w, string chatId)
    {
        var rec = new VideoNoteRecorder();
        var err = await rec.Open();
        if (err != null) { Store.Say(err); return null; }
        var sp = new StackPanel { Spacing = 14, Width = 340 };
        var circle = new Grid { Width = 300, Height = 300, CornerRadius = new CornerRadius(150), Background = T.B(0xFF000000), HorizontalAlignment = HorizontalAlignment.Center };
        var pe = new MediaPlayerElement { Stretch = Stretch.UniformToFill, AutoPlay = true, AreTransportControlsEnabled = false };
        if (rec.Preview != null) pe.Source = rec.Preview;
        circle.Children.Add(pe);
        sp.Children.Add(circle);
        var time = T.Txt("Нажмите «Начать»", 14, T.Muted); time.HorizontalAlignment = HorizontalAlignment.Center;
        sp.Children.Add(time);
        var sheet = new Sheet { Title = "Видеосообщение", Content = sp, PrimaryButtonText = "Начать", CloseButtonText = "Отмена", Width = 386 };
        bool recording = false;
        DispatcherTimer? timer = null;
        (string, double)? result = null;
        var task = sheet.ShowAsync();
        // первая «Начать» запускает запись, вторая — отправляет
        while (true)
        {
            var r = await task;
            if (r != ContentDialogResult.Primary) break;
            if (!recording)
            {
                var e2 = await rec.Start();
                if (e2 != null) { Store.Say(e2); break; }
                recording = true;
                Store.UserTyping(chatId, "video");
                sheet = new Sheet { Title = "Идёт запись", Content = Detach(sp), PrimaryButtonText = "Отправить", CloseButtonText = "Отмена", Width = 386 };
                timer = new DispatcherTimer { Interval = TimeSpan.FromMilliseconds(300) };
                timer.Tick += async (_, _) =>
                {
                    time.Text = Fmt.Duration(rec.Seconds) + " / 1:00";
                    Store.UserTyping(chatId, "video");
                    if (rec.Seconds >= 60) sheet.Hide2(ContentDialogResult.Primary);
                };
                timer.Start();
                task = sheet.ShowAsync();
                continue;
            }
            timer?.Stop();
            result = await rec.Stop();
            Store.UserTyping(chatId, "stop");
            pe.Source = null;
            return result;
        }
        timer?.Stop();
        pe.Source = null;
        if (recording) { var x = await rec.Stop(); if (x != null) try { File.Delete(x.Value.path); } catch { } }
        else rec.Close();
        Store.UserTyping(chatId, "stop");
        return null;
    }

    static UIElement Detach(UIElement e)
    {
        if (e is FrameworkElement fe && fe.Parent is ScrollViewer sv) sv.Content = null;
        return e;
    }

    // ---------- папки ----------

    static ListView ChatPicker(IEnumerable<ChatItem> chats, ICollection<string> selected, double height = 320)
    {
        var lv = new ListView { SelectionMode = ListViewSelectionMode.Multiple, Height = height };
        foreach (var c in chats)
        {
            var g = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 10, Tag = c.Id, Padding = new Thickness(0, 4, 0, 4) };
            var av = new AvatarView(32); av.Set(c.DisplayName, c.DisplayAvatar, c.DisplayColor);
            g.Children.Add(av);
            var n = T.Txt(c.IsPrivate && c.PeerId == Store.MyId ? "Избранное" : c.DisplayName, 14, lines: 1); n.VerticalAlignment = VerticalAlignment.Center;
            g.Children.Add(n);
            lv.Items.Add(g);
            if (selected.Contains(c.Id)) lv.SelectedItems.Add(g);
        }
        return lv;
    }

    static List<string> Picked(ListView lv) => lv.SelectedItems.OfType<FrameworkElement>().Select(x => x.Tag as string).Where(x => x != null).Select(x => x!).ToList();

    public static async Task EditFolder(MainWindow w, Folders.Folder? f)
    {
        var name = new TextBox { Header = "Название папки", Text = f?.Name ?? "", MaxLength = 24 };
        var sp = new StackPanel { Spacing = 10, Width = 400 };
        sp.Children.Add(name);
        sp.Children.Add(T.Txt("Чаты в папке", 12, T.Muted));
        var lv = ChatPicker(Store.Chats, f?.Chats ?? new List<string>());
        sp.Children.Add(lv);
        if (await Show(Make(w, f == null ? "Новая папка" : "Изменить папку", sp, f == null ? "Создать" : "Сохранить", "Отмена")) != ContentDialogResult.Primary) return;
        var n = name.Text.Trim();
        if (n.Length == 0) { Store.Say("Введите название папки"); return; }
        Folders.Upsert(new Folders.Folder(f?.Id ?? Guid.NewGuid().ToString("N")[..8], n, Picked(lv)));
    }

    // ---------- новая группа или канал ----------

    public static async Task<string?> CreateChat(MainWindow w, string type)
    {
        var channel = type == "channel";
        var sp = new StackPanel { Spacing = 10, Width = 420 };
        byte[]? photo = null;
        var top = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 14 };
        var av = new AvatarView(64); av.SetIcon(channel ? "\uE789" : "\uE716", T.Accent);
        var pick = new Button { Content = av, Padding = new Thickness(0), CornerRadius = new CornerRadius(32), BorderThickness = new Thickness(0) };
        T.Fill(pick, T.Transparent);
        ToolTipService.SetToolTip(pick, "Выбрать фото");
        pick.Click += async (_, _) =>
        {
            var p = new Windows.Storage.Pickers.FileOpenPicker();
            WinRT.Interop.InitializeWithWindow.Initialize(p, w.Hwnd);
            foreach (var e in new[] { ".jpg", ".jpeg", ".png" }) p.FileTypeFilter.Add(e);
            var f = await p.PickSingleFileAsync(); if (f == null) return;
            photo = await File.ReadAllBytesAsync(f.Path);
            av.Set("", f.Path, 0);
        };
        top.Children.Add(pick);
        var title = new TextBox { Header = channel ? "Название канала" : "Название группы", Width = 330, MaxLength = 64 };
        top.Children.Add(title);
        sp.Children.Add(top);
        var desc = new TextBox { Header = "Описание (необязательно)", AcceptsReturn = true, TextWrapping = TextWrapping.Wrap, Height = 70 };
        sp.Children.Add(desc);
        TextBox? uname = null;
        if (channel)
        {
            uname = new TextBox { Header = "Публичная ссылка (необязательно)", PlaceholderText = "имя_канала" };
            sp.Children.Add(uname);
        }
        sp.Children.Add(T.Txt(channel ? "Подписчики (можно добавить позже)" : "Участники", 12, T.Muted));
        var lv = ChatPicker(Store.Chats.Where(c => c.IsPrivate && c.PeerId != null && c.PeerId != Store.MyId && !c.PeerBot), Array.Empty<string>(), 240);
        sp.Children.Add(lv);
        if (await Show(Make(w, channel ? "Новый канал" : "Новая группа", sp, "Создать", "Отмена")) != ContentDialogResult.Primary) return null;
        var t = title.Text.Trim();
        if (t.Length == 0) { Store.Say("Введите название"); return null; }
        var members = Picked(lv).Select(id => Store.Chat(id)?.PeerId).Where(x => x != null).Select(x => x!).ToList();
        return await Store.CreateChat(type, t, desc.Text.Trim(), members, uname?.Text, photo);
    }

    // ---------- игры ----------

    public static async Task Games(MainWindow w, string chatId)
    {
        var sp = new StackPanel { Spacing = 12, Width = 460 };
        Sheet? sheet = null;
        sp.Children.Add(T.Txt("БРОСИТЬ В ЧАТ", 12, T.Muted, bold: true));
        var tg = new Grid { ColumnSpacing = 8 };
        var throws = new[] { ("dice", "Кубик", "\uE8EC"), ("darts", "Дартс", "\uE879"), ("basket", "Баскетбол", "\uE805"), ("football", "Футбол", "\uEA8F"), ("coin", "Монетка", "\uE8C7") };
        for (int i = 0; i < throws.Length; i++)
        {
            var (k, name, glyph) = throws[i];
            tg.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            var c = new StackPanel { Spacing = 6, HorizontalAlignment = HorizontalAlignment.Center };
            var ic = Art.Throw(k, k switch { "dice" => 5, "coin" => 1, "darts" => 6, _ => 5 }, 34); ic.HorizontalAlignment = HorizontalAlignment.Center; c.Children.Add(ic);
            c.Children.Add(new TextBlock { Text = name, FontSize = 12, Foreground = T.Text, HorizontalAlignment = HorizontalAlignment.Center });
            var b = new Button { Content = c, HorizontalAlignment = HorizontalAlignment.Stretch, Height = 72, CornerRadius = new CornerRadius(14), BorderThickness = new Thickness(0) };
            T.Fill(b, T.Panel2, T.B(0xFF24264A));
            var kind = k;
            b.Click += async (_, _) =>
            {
                sheet?.Hide();
                try { await Api.Rpc("lm_throw", J.O(("p_chat", chatId), ("p_kind", kind))); } catch (Exception e) { Store.Say(e.Message); }
            };
            Grid.SetColumn(b, i); tg.Children.Add(b);
        }
        sp.Children.Add(tg);

        sp.Children.Add(T.Txt("СЫГРАТЬ ВДВОЁМ", 12, T.Muted, bold: true));
        var game = "ttt";
        var gl = new StackPanel { Spacing = 6 };
        var games = new[] { ("ttt", "Крестики-нолики", "Три в ряд на поле 3×3"), ("checkers", "Шашки", "Русские шашки, взятие обязательно"), ("sea", "Морской бой", "Флот 10 кораблей, поле 10×10"), ("chess", "Шахматы", "Классические шахматы по всем правилам") };
        var clockRow = new StackPanel { Spacing = 6 };
        var gButtons = new List<(string, Button)>();
        void Mark() { foreach (var (k, b) in gButtons) T.Fill(b, k == game ? T.B(0x407C5CFF) : T.Panel2, k == game ? T.B(0x557C5CFF) : T.B(0xFF24264A)); clockRow.Visibility = game is "chess" or "checkers" ? Visibility.Visible : Visibility.Collapsed; }
        foreach (var (k, name, desc) in games)
        {
            var row = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 12 };
            row.Children.Add(BubbleView.GameIcon(k, 40));
            var tx = new StackPanel { VerticalAlignment = VerticalAlignment.Center };
            tx.Children.Add(T.Txt(name, 14.5, bold: true)); tx.Children.Add(T.Txt(desc, 12, T.Muted));
            row.Children.Add(tx);
            var b = new Button { Content = row, HorizontalAlignment = HorizontalAlignment.Stretch, HorizontalContentAlignment = HorizontalAlignment.Left, Padding = new Thickness(10), CornerRadius = new CornerRadius(14), BorderThickness = new Thickness(0) };
            var kk = k;
            b.Click += (_, _) => { game = kk; Mark(); };
            gButtons.Add((k, b));
            gl.Children.Add(b);
        }
        sp.Children.Add(gl);
        clockRow.Children.Add(T.Txt("Таймер партии", 12, T.Muted));
        var clocks = new[] { (0, 0, "Без таймера"), (1, 0, "1 мин"), (3, 2, "3 + 2"), (5, 0, "5 мин"), (10, 0, "10 мин"), (15, 10, "15 + 10"), (30, 0, "30 мин") };
        var clock = new ComboBox { HorizontalAlignment = HorizontalAlignment.Stretch };
        foreach (var c in clocks) clock.Items.Add(c.Item3);
        clock.SelectedIndex = 0;
        clockRow.Children.Add(clock);
        sp.Children.Add(clockRow);
        var stake = new NumberBox { Header = "Ставка в люменах (необязательно, до 1000)", Minimum = 0, Maximum = 1000, Value = 0, SpinButtonPlacementMode = NumberBoxSpinButtonPlacementMode.Compact };
        sp.Children.Add(stake);
        sp.Children.Add(T.Txt("Ставку вносят оба игрока, победитель забирает обе. При ничьей ставки возвращаются.", 12, T.Muted));
        Mark();
        sheet = Make(w, "Игры", sp, "Пригласить", "Отмена");
        if (await Show(sheet) != ContentDialogResult.Primary) return;
        try
        {
            var req = J.O(("action", "new"), ("chat_id", chatId), ("kind", game), ("stake", (int)(double.IsNaN(stake.Value) ? 0 : stake.Value)));
            var ci = clock.SelectedIndex;
            if (game is "chess" or "checkers" && ci > 0) { req["clock_min"] = clocks[ci].Item1; req["clock_inc"] = clocks[ci].Item2; }
            var g = await WebOverlay.GamesCall(req);
            Store.Say("Приглашение отправлено");
            var id = g.Str("id");
            if (id != null) { await Task.Delay(300); WebOverlay.I?.OpenGame(id); }
        }
        catch (Exception e) { Store.Say(e.Message); }
    }

    // ---------- политика конфиденциальности ----------

    /// <summary>Текст политики (Assets/privacy.md) в оформлении приложения</summary>
    public static UIElement PolicyView()
    {
        var sp = new StackPanel { Spacing = 8 };
        string md;
        try { md = File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "Assets", "privacy.md")); } catch { md = "Политика доступна на lumomess.ru/?privacy"; }
        foreach (var raw in md.Replace("\r", "").Split('\n'))
        {
            var line = raw.TrimEnd();
            if (line.Length == 0) continue;
            if (line.StartsWith("# ")) continue;   // заголовок — в шапке окна
            if (line.StartsWith("## ")) { var h = T.Txt(line[3..], 15.5, bold: true); h.Margin = new Thickness(0, 8, 0, 0); sp.Children.Add(h); continue; }
            var bullet = line.StartsWith("- ");
            var text = bullet ? line[2..] : line;
            var rtb = BubbleView.RichText(text, T.Text);
            rtb.FontSize = 13.5;
            if (bullet)
            {
                var g = new Grid { ColumnSpacing = 8 };
                g.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(10) });
                g.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
                g.Children.Add(new Border { Width = 5, Height = 5, CornerRadius = new CornerRadius(3), Background = T.A2, VerticalAlignment = VerticalAlignment.Top, Margin = new Thickness(0, 8, 0, 0) });
                Grid.SetColumn(rtb, 1); g.Children.Add(rtb);
                sp.Children.Add(g);
            }
            else sp.Children.Add(rtb);
        }
        return sp;
    }

    public static async Task Policy(MainWindow? w)
    {
        var sp = new StackPanel { Width = 560 };
        sp.Children.Add(PolicyView());
        await Show(new Sheet { Title = "Политика конфиденциальности", Content = sp, CloseButtonText = "Закрыть", Width = 606 });
    }

    public static async Task DeleteAccount(MainWindow w)
    {
        if (!await Confirm(w, "Удалить аккаунт навсегда?", "Удалить", "Профиль, ваши файлы и личные чаты будут удалены без возможности восстановления.")) return;
        if (!await Confirm(w, "Точно удалить аккаунт @" + (Store.Me?.Username ?? "") + "?", "Да, удалить")) return;
        try
        {
            var r = await Api.Function("/account", J.O(("action", "delete")));
            if (r.Has("error")) { Store.Say(r.Str("error") ?? "Ошибка"); return; }
            Store.Say("Аккаунт удалён");
            Api.Forget();
        }
        catch (Exception e) { Store.Say(e.Message); }
    }
}
