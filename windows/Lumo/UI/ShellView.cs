using Lumo.Core;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Input;
using Microsoft.UI.Xaml.Media;

namespace Lumo.UI;

/// <summary>Главный экран: слева список чатов и поиск, справа открытый чат</summary>
public sealed class ShellView : Grid
{
    readonly MainWindow win;
    readonly Grid section = new() { Background = T.Panel, Visibility = Visibility.Collapsed };
    readonly Grid dock = new() { Background = T.Panel2, VerticalAlignment = VerticalAlignment.Bottom, CornerRadius = new CornerRadius(27), Padding = new Thickness(4), Margin = new Thickness(9, 6, 9, 10) };
    readonly List<Action<int>> dockUpdates = new();
    int selectedTab = 2;
    void Highlight(int index)
    {
        selectedTab = index;
        foreach (var paint in dockUpdates) paint(index);
    }
    public void ShowTab(int index)
    {
        if (index == 3) { ShowSettings(); return; }
        CloseSettings();
        CloseSearch();
        Highlight(index);
        section.Children.Clear();
        section.Visibility = index == 2 ? Visibility.Collapsed : Visibility.Visible;
        if (index == 2) return;
        var page = new Grid { Padding = new Thickness(14, 8, 14, 4), RowSpacing = 12 };
        page.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        page.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });
        var header = new Grid();
        var title = T.Txt(index == 0 ? "Контакты" : "Звонки", 24, bold: true);
        title.VerticalAlignment = VerticalAlignment.Center;
        header.Children.Add(title);
        var refresh = T.IconButton("\uE72C", "Обновить", () => ShowTab(index), 34, 16, T.A2);
        refresh.HorizontalAlignment = HorizontalAlignment.Right;
        header.Children.Add(refresh);
        page.Children.Add(header);
        var content = index == 0 ? Dialogs.ContactBook(win) : CallsSheet.Panel(Open);
        Grid.SetRow(content, 1);
        page.Children.Add(content);
        section.Children.Add(page);
        var anim = new Microsoft.UI.Xaml.Media.Animation.DoubleAnimation { From = 0, To = 1, Duration = TimeSpan.FromMilliseconds(165) };
        Microsoft.UI.Xaml.Media.Animation.Storyboard.SetTarget(anim, page);
        Microsoft.UI.Xaml.Media.Animation.Storyboard.SetTargetProperty(anim, "Opacity");
        var sb = new Microsoft.UI.Xaml.Media.Animation.Storyboard();
        sb.Children.Add(anim); sb.Begin();
    }
    readonly AvatarView meAv = new(34);
    readonly TextBox search = new() { PlaceholderText = "Поиск", Height = 36, CornerRadius = new CornerRadius(18) };
    readonly ListView list = new() { SelectionMode = ListViewSelectionMode.Single, IsItemClickEnabled = true, Padding = new Thickness(6, 0, 6, 8) };
    readonly ListView results = new() { SelectionMode = ListViewSelectionMode.None, IsItemClickEnabled = true, Visibility = Visibility.Collapsed, Padding = new Thickness(6, 0, 6, 8) };
    readonly Grid right = new() { Background = T.ChatBg };
    readonly StackPanel empty;
    readonly ProgressRing loading = new() { IsActive = true, Width = 28, Height = 28, Margin = new Thickness(0, 30, 0, 0) };
    readonly Dictionary<string, ChatRow> rows = new();
    ChatView? chat;
    string? openId;
    string tab = "all";
    readonly StoriesStrip stories = new();
    readonly StackPanel tabs = new() { Orientation = Orientation.Horizontal, Spacing = 4, Padding = new Thickness(10, 0, 10, 6) };
    readonly ScrollViewer tabsScroll = new() { HorizontalScrollBarVisibility = ScrollBarVisibility.Hidden, VerticalScrollBarVisibility = ScrollBarVisibility.Disabled, HorizontalScrollMode = ScrollMode.Enabled, VerticalScrollMode = ScrollMode.Disabled };

    public ShellView(MainWindow w)
    {
        win = w;
        ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(370), MinWidth = 300 });
        ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });

        // ----- левая колонка -----
        var left = new Grid { Background = T.Panel, BorderBrush = T.Line, BorderThickness = new Thickness(0, 0, 1, 0) };
        left.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        left.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        left.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        left.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        left.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });

        left.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        var head = new Grid { Padding = new Thickness(14, 4, 10, 8) };
        head.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        head.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        head.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        var meBtn = new Button { Content = meAv, Padding = new Thickness(0), Background = T.Transparent, BorderThickness = new Thickness(0), CornerRadius = new CornerRadius(17) };
        ToolTipService.SetToolTip(meBtn, "Мой профиль и настройки");
        meBtn.Click += (_, _) => ShowSettings();
        head.Children.Add(meBtn);
        var title = T.Txt(SettingsPage.Tr("Чаты"), 20, bold: true); title.VerticalAlignment = VerticalAlignment.Center; title.Margin = new Thickness(12, 0, 0, 0);
        var titleRow = new StackPanel { Orientation = Orientation.Horizontal, VerticalAlignment = VerticalAlignment.Center, Spacing = 8 };
        titleRow.Children.Add(title);
        var shield = T.IconButton("\uEA18", "Подключение", () => { }, 28, 15);
        var status = T.Txt(Net.Status, 14, T.Text, bold: true);
        var details = new StackPanel { Spacing = 10 };
        details.Children.Add(status);
        details.Children.Add(T.Txt("Люмо выбирает подключение автоматически.", 12, T.Muted));
        var retry = new Button { Content = "Проверить подключение" };
        details.Children.Add(retry);
        shield.Flyout = new Flyout { Content = details };
        void UpdateConnection()
        {
            status.Text = Net.Status;
            shield.Content = T.Icon("\uEA18", 15, Net.Current.Proxy != null && Realtime.IsOpen ? T.Ok : T.Muted);
            ToolTipService.SetToolTip(shield, Net.Status);
        }
        retry.Click += async (_, _) =>
        {
            retry.IsEnabled = false;
            status.Text = "Проверка…";
            try { await Net.Pick(true); }
            finally { retry.IsEnabled = true; UpdateConnection(); }
        };
        void RefreshShield(bool connected) => UpdateConnection();
        shield.Loaded += (_, _) => { Net.Changed += UpdateConnection; Store.NetState += RefreshShield; UpdateConnection(); };
        shield.Unloaded += (_, _) => { Net.Changed -= UpdateConnection; Store.NetState -= RefreshShield; };
        titleRow.Children.Add(shield);
        // временная тема: звёзды «уровня розыска» — сколько чатов с непрочитанными
        var stars = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 1, VerticalAlignment = VerticalAlignment.Center, Visibility = Visibility.Collapsed };
        for (int i = 0; i < 5; i++) stars.Children.Add(new FontIcon { Glyph = "\uE735", FontSize = 12 });
        ToolTipService.SetToolTip(stars, "Уровень розыска: чаты с непрочитанными");
        void SyncStars()
        {
            stars.Visibility = Vice.On && !Vice.Generic ? Visibility.Visible : Visibility.Collapsed;
            if (!Vice.On || Vice.Generic) return;
            var n = Math.Min(5, Store.Chats.Count(c => c.Unread > 0 && !c.Muted));
            for (int i = 0; i < 5; i++) ((FontIcon)stars.Children[i]).Foreground = i < n ? T.B(0xFFFFD36B) : T.B(0x4DFFFFFF);
        }
        titleRow.Children.Add(stars);
        Store.ChatsChanged += () => DispatcherQueue.TryEnqueue(SyncStars);
        Grid.SetColumn(titleRow, 1); head.Children.Add(titleRow);
        // временная тема: закат за шапкой и неоновый заголовок
        UIElement? sky = null;
        void ApplyVice()
        {
            if (sky != null) { left.Children.Remove(sky); sky = null; }
            if (Vice.On)
            {
                sky = Vice.Sky(); Grid.SetRowSpan((FrameworkElement)sky, 5); left.Children.Insert(0, sky);
                title.Text = "ЧАТЫ"; title.FontFamily = Vice.TitleFont; title.FontSize = 26; title.CharacterSpacing = 40;
            }
            else { title.Text = SettingsPage.Tr("Чаты"); title.FontFamily = new FontFamily("Segoe UI Variable Display, Segoe UI"); title.FontSize = 20; title.CharacterSpacing = 0; }
            SyncStars();
        }
        ApplyVice();
        Vice.Changed += () => DispatcherQueue.TryEnqueue(ApplyVice);
        _ = Vice.Refresh();
        var tools = new StackPanel { Orientation = Orientation.Horizontal };
        var newBtn = T.IconButton("\uE710", "Новый чат, группа или канал", () => { });
        newBtn.Click += (_, _) => NewMenu().ShowAt(newBtn);
        tools.Children.Add(newBtn);

        Grid.SetColumn(tools, 2); head.Children.Add(tools);
        left.Children.Add(head);

        search.Margin = new Thickness(12, 0, 12, 8);
        var topBox = new StackPanel();
        topBox.Children.Add(new UpdateBar());
        topBox.Children.Add(new MiniPlayerBar(false));
        topBox.Children.Add(new BirthdayBar(Open));
        topBox.Children.Add(search);
        Grid.SetRow(topBox, 1); left.Children.Add(topBox);

        Grid.SetRow(stories, 2); left.Children.Add(stories);
        stories.Open += i => ShowStories(i);
        tabsScroll.Content = tabs;
        Grid.SetRow(tabsScroll, 3); left.Children.Add(tabsScroll);

        var listHost = new Grid();
        listHost.Children.Add(list); listHost.Children.Add(results);
        loading.HorizontalAlignment = HorizontalAlignment.Center; loading.VerticalAlignment = VerticalAlignment.Top;
        listHost.Children.Add(loading);
        Grid.SetRow(listHost, 4); left.Children.Add(listHost);
        Grid.SetRowSpan(section, 5);
        left.Children.Add(section);
        var dockSpace = new Border { Height = 78 };
        Grid.SetRow(dockSpace, 5);
        left.Children.Add(dockSpace);
        void TabButton(string label, string glyph)
        {
            var index = dock.ColumnDefinitions.Count;
            dock.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            var stack = new StackPanel { Spacing = 3 };
            var icon = T.Icon(glyph, 19, T.Text);
            var text = T.Txt(SettingsPage.Tr(label), 11, T.Muted);
            stack.Children.Add(icon);
            stack.Children.Add(text);
            var btn = new Button { Content = stack, HorizontalAlignment = HorizontalAlignment.Stretch, CornerRadius = new CornerRadius(23), BorderThickness = new Thickness(0), Padding = new Thickness(0, 7, 0, 7) };
            dockUpdates.Add(active =>
            {
                btn.Background = index == active ? T.Selected : T.Transparent;
                icon.Foreground = index == active ? T.A2 : T.Text;
                text.Foreground = index == active ? T.A2 : T.Muted;
            });
            btn.Click += (_, _) => ShowTab(index);
            Grid.SetColumn(btn, index);
            dock.Children.Add(btn);
        }
        TabButton("Контакты", "\uE716");
        TabButton("Звонки", "\uE717");
        TabButton("Чаты", "\uE8BD");
        TabButton("Профиль", "\uE77B");
        Children.Add(left);

        Highlight(2);

        // ----- правая колонка -----
        empty = new StackPanel { HorizontalAlignment = HorizontalAlignment.Center, VerticalAlignment = VerticalAlignment.Center, Spacing = 10 };
        var ic = T.Icon("\uE8BD", 44, T.Muted); ic.HorizontalAlignment = HorizontalAlignment.Center;
        empty.Children.Add(ic);
        var et = T.Txt("Выберите чат, чтобы начать переписку", 14, T.Muted); et.HorizontalAlignment = HorizontalAlignment.Center;
        empty.Children.Add(et);
        right.Children.Add(empty);
        Grid.SetColumn(right, 1);
        Children.Add(right);
        Children.Add(dock);

        list.ItemClick += (_, e) =>
        {
            if (e.ClickedItem is ChatRow row) Open(row.Id);
            else if (e.ClickedItem is FrameworkElement element && element.Tag is string id) Open(id);
        };
        list.SelectionChanged += (_, _) => { if (list.FocusState == FocusState.Keyboard && list.SelectedItem is ChatRow r && r.Id != openId) Open(r.Id); };
        results.ItemClick += (_, e) => { if (e.ClickedItem is FrameworkElement fe && fe.Tag is SearchResult s) OpenResult(s); };
        search.GotFocus += (_, _) => { if (search.Text.Length == 0) ShowRecent(); };
        search.TextChanged += (_, _) => OnSearch();
        search.KeyDown += (_, e) => { if (e.Key == Windows.System.VirtualKey.Escape) CloseSearch(); };

        Store.ChatsChanged += OnChats;
        Store.OnlineChanged += OnChats;
        Folders.Changed += OnFolders;
        Store.TypingChanged += OnTyping;
        Store.MeChanged += OnMe;
        KeyboardAccelerators.Add(Accel(Windows.System.VirtualKey.F, () => search.Focus(FocusState.Keyboard)));
        KeyboardAccelerators.Add(Accel(Windows.System.VirtualKey.K, () => search.Focus(FocusState.Keyboard)));
    }

    static KeyboardAccelerator Accel(Windows.System.VirtualKey k, Action a)
    {
        var x = new KeyboardAccelerator { Key = k, Modifiers = Windows.System.VirtualKeyModifiers.Control };
        x.Invoked += (_, e) => { e.Handled = true; a(); };
        return x;
    }

    public void Detach()
    {
        Store.ChatsChanged -= OnChats;
        Store.OnlineChanged -= OnChats;
        Folders.Changed -= OnFolders;
        stories.Detach();
        Store.TypingChanged -= OnTyping;
        Store.MeChanged -= OnMe;
        chat?.Detach();
    }

    void OnMe() { var m = Store.Me; if (m != null) meAv.Set(m.Name, m.AvatarUrl, m.Color); }

    void OnTyping(string id) { if (rows.TryGetValue(id, out var r) && Store.Chat(id) is { } c) r.Update(c); }

    void OnChats()
    {
        loading.IsActive = false; loading.Visibility = Visibility.Collapsed;
        if (!foldersLoaded && Store.MyId != null) { foldersLoaded = true; Folders.Load(); }
        var chats = Folders.Filter(Store.Chats, tab).ToList();
        var seen = new HashSet<string>();
        for (int i = 0; i < chats.Count; i++)
        {
            var c = chats[i]; seen.Add(c.Id);
            if (!rows.TryGetValue(c.Id, out var r)) { r = new ChatRow(c.Id, Open,async id=>{if(Store.Chat(id) is {} item)await Dialogs.ChatInfo(win,item);}); rows[c.Id] = r; }
            r.Update(c);
            var cur = list.Items.IndexOf(r);
            if (cur != i)
            {
                if (cur >= 0) list.Items.RemoveAt(cur);
                list.Items.Insert(Math.Min(i, list.Items.Count), r);
            }
        }
        foreach (var k in rows.Keys.Where(k => !seen.Contains(k)).ToList()) { list.Items.Remove(rows[k]); rows.Remove(k); }
        if (openId != null && rows.TryGetValue(openId, out var sel) && list.SelectedItem != sel) list.SelectedItem = sel;
        BuildTabs();
    }

    public async void OpenStory(int id)
    {
        await Store.LoadStories();
        int i = Store.Stories.FindIndex(g => g.Items.Any(s => s.Id == id));
        if (i < 0) { Store.Say("История больше недоступна"); return; }
        ShowStories(i, id);
    }
    void ShowStories(int i, int? initial = null)
    {
        if (Store.Stories.Count == 0) return;
        var v = new StoryViewer(win, Store.Stories.ToList(), Math.Clamp(i, 0, Store.Stories.Count - 1), initial);
        Grid.SetColumnSpan(v, 2);
        v.Closed += () => Children.Remove(v);
        v.Person+=async uid=>await Dialogs.PersonCard(win,uid);
        v.Source+=async (id,mid)=>{
            try{
                if(Store.Chat(id)==null){
                    if(!await Dialogs.Confirm(win,"Подписаться на канал и перейти к публикации?","Подписаться"))return;
                    await Api.Rpc("lm_join",J.O(("p_chat",id)));await Store.LoadChats();
                }
                if(Store.Chat(id)?.IsChannel==true)await OpenChannelPost(id,mid);else Store.Say("Пост недоступен");
            }catch(Exception e){Store.Say(e.Message);}
        };
        Children.Add(v);
    }

    bool foldersLoaded;

    void OnFolders() { BuildTabs(); OnChats(); }

    void BuildTabs()
    {
        tabs.Children.Clear();
        void Tab(string id, string name, bool custom = false)
        {
            var sel = tab == id;
            var unread = Folders.Filter(Store.Chats, id).Where(c => !c.Muted).Sum(c => c.Unread);
            var sp = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 6 };
            sp.Children.Add(new TextBlock { Text = name, FontSize = 13, FontWeight = sel ? Microsoft.UI.Text.FontWeights.SemiBold : Microsoft.UI.Text.FontWeights.Normal, Foreground = sel ? T.White : T.Muted, VerticalAlignment = VerticalAlignment.Center });
            if (unread > 0 && id != "all")
                sp.Children.Add(new Border { Background = sel ? T.B(0x40FFFFFF) : T.B(0xFF4A4D72), CornerRadius = new CornerRadius(8), Padding = new Thickness(5, 0, 5, 0), Child = new TextBlock { Text = unread > 99 ? "99+" : unread.ToString(), FontSize = 11, Foreground = T.White } });
            var b = new Button { Content = sp, Height = 30, Padding = new Thickness(12, 0, 12, 0), CornerRadius = new CornerRadius(15), BorderThickness = new Thickness(0) };
            T.Fill(b, sel ? T.Accent : T.Transparent, sel ? T.Accent : T.B(0x14FFFFFF));
            b.Click += (_, _) => { tab = id; BuildTabs(); OnChats(); };
            if (custom)
            {
                b.RightTapped += (_, e) =>
                {
                    e.Handled = true;
                    var fl = new MenuFlyout();
                    var ed = new MenuFlyoutItem { Text = "Изменить папку", Icon = new FontIcon { Glyph = "\uE70F", FontFamily = T.IconFont } };
                    ed.Click += async (_, _) => await Dialogs.EditFolder(win, Folders.List.FirstOrDefault(f => f.Id == id));
                    var del = new MenuFlyoutItem { Text = "Удалить папку", Icon = new FontIcon { Glyph = "\uE74D", FontFamily = T.IconFont }, Foreground = T.Danger };
                    del.Click += (_, _) => { Folders.Remove(id); if (tab == id) tab = "all"; };
                    fl.Items.Add(ed); fl.Items.Add(del);
                    fl.ShowAt(b);
                };
            }
            tabs.Children.Add(b);
        }
        Tab("all", "Все");
        foreach (var f in Folders.List) Tab(f.Id, f.Name, true);
        if (Folders.Archive.Count > 0) Tab("archive", "Архив");
        var add = T.IconButton("\uE710", "Новая папка", async () => await Dialogs.EditFolder(win, null), 30, 12);
        tabs.Children.Add(add);
        if (tab != "all" && tab != "archive" && Folders.List.All(f => f.Id != tab)) tab = "all";
    }

    MenuFlyout NewMenu()
    {
        var fl = new MenuFlyout();
        MenuFlyoutItem It(string t, string g, Action a) { var i = new MenuFlyoutItem { Text = t, Icon = new FontIcon { Glyph = g, FontFamily = T.IconFont } }; i.Click += (_, _) => a(); return i; }
        fl.Items.Add(It("Найти человека по юзернейму", "\uE721", () => { search.Focus(FocusState.Programmatic); win.ShowToast("Введите @юзернейм в поиске"); }));
        fl.Items.Add(It("Новая история", "\uE722", async () => await StoriesStrip.Publish(win)));
        fl.Items.Add(It("Новая группа", "\uE716", async () => { var id = await Dialogs.CreateChat(win, "group"); if (id != null) Open(id); }));
        fl.Items.Add(It("Новый канал", "\uE789", async () => { var id = await Dialogs.CreateChat(win, "channel"); if (id != null) Open(id); }));
        fl.Items.Add(It("Новая папка", "\uE8B7", async () => await Dialogs.EditFolder(win, null)));
        return fl;
    }

    internal bool DemoChatVisible(string id) =>
        chat?.ChatId == id && chat.IsLoaded && chat.ActualWidth > 0 &&
        chat.Bubbles.Any(b => b.IsLoaded && b.ActualHeight > 0);

    internal (int X, int Y) DemoTarget(string id)
    {
        var row = rows[id];
        var point = row.TransformToVisual(null).TransformPoint(
            new Windows.Foundation.Point(row.ActualWidth * 0.45, row.ActualHeight * 0.5));
        double scale = row.XamlRoot.RasterizationScale;
        return ((int)(point.X * scale), (int)(point.Y * scale));
    }

    public async void Open(string chatId) => await OpenChannelPost(chatId,null);
    internal async Task OpenChannelPost(string chatId,int? post)
    {
        CloseSettings();
        CloseSearch();
        if (openId == chatId && chat?.ChatId == chatId && right.Children.Contains(chat)) {if(post.HasValue)await chat.JumpToLoading(post.Value);return;}
        ChatView? next = null;
        try
        {
            next = new ChatView(win, chatId);
            chat?.Detach();
            right.Children.Clear();
            chat = next;
            openId = chatId;
            right.Children.Add(next);
            Store.OpenChatId = chatId;
            if (rows.TryGetValue(chatId, out var row)) list.SelectedItem = row;
            if (Store.Chat(chatId) is { IsPrivate: true, PeerBot: false, PeerId: not null })
                Prefs.Set(FrequencyKey, string.Join("|", Visits.Prepend(chatId).Take(100)));
            Notifications.ClearChat(chatId);
            await next.Load();
            if(post.HasValue && chat==next)await next.JumpToLoading(post.Value);
        }
        catch (Exception e)
        {
            App.Log("open chat: " + e);
            if (next != null && chat != next) return;
            if (next != null) CloseChat();
            Store.Say("Не удалось открыть чат: " + e.Message);
        }
    }

    SettingsPage? settings;

    /// <summary>Настройки — на всё окно, поверх списка чатов</summary>
    bool escAdded;
    public void ShowSettings(string? section = null)
    {
        if (!escAdded)
        {
            escAdded = true;
            var esc = new Microsoft.UI.Xaml.Input.KeyboardAccelerator { Key = Windows.System.VirtualKey.Escape };
            esc.Invoked += (_, e) => { if (settings == null || Sheet.IsOpen) return; e.Handled = true; settings.Back(); };
            KeyboardAccelerators.Add(esc);
        }
        this.section.Children.Clear();
        this.section.Visibility = Visibility.Collapsed;
        Highlight(3);
        if (settings == null)
        {
            settings = new SettingsPage(win, this) { Opacity = 0, RenderTransform = new ScaleTransform { CenterX = 0, CenterY = 0 } };
            Grid.SetColumn(settings, 0);
            Children.Insert(Children.IndexOf(dock), settings);
            var sb = new Microsoft.UI.Xaml.Media.Animation.Storyboard();
            var o = new Microsoft.UI.Xaml.Media.Animation.DoubleAnimation { To = 1, Duration = TimeSpan.FromMilliseconds(175), EasingFunction = new Microsoft.UI.Xaml.Media.Animation.CubicEase { EasingMode = Microsoft.UI.Xaml.Media.Animation.EasingMode.EaseOut } };
            Microsoft.UI.Xaml.Media.Animation.Storyboard.SetTarget(o, settings); Microsoft.UI.Xaml.Media.Animation.Storyboard.SetTargetProperty(o, "Opacity");
            sb.Children.Add(o); sb.Begin();
        }
        if (section != null) settings.DispatcherQueue.TryEnqueue(Microsoft.UI.Dispatching.DispatcherQueuePriority.Low, () => settings?.Select(section));
    }

    public void CloseSettings()
    {
        var s = settings; if (s == null) return;
        settings = null;
        s.IsHitTestVisible = false;
        Highlight(2);
        var sb = new Microsoft.UI.Xaml.Media.Animation.Storyboard();
        var o = new Microsoft.UI.Xaml.Media.Animation.DoubleAnimation { To = 0, Duration = TimeSpan.FromMilliseconds(180) };
        Microsoft.UI.Xaml.Media.Animation.Storyboard.SetTarget(o, s); Microsoft.UI.Xaml.Media.Animation.Storyboard.SetTargetProperty(o, "Opacity");
        sb.Children.Add(o);
        sb.Completed += (_, _) => Children.Remove(s);
        sb.Begin();
    }

    public void CloseChat()
    {
        chat?.Detach(); chat = null; openId = null; Store.OpenChatId = null;
        list.SelectedItem = null;
        right.Children.Clear(); right.Children.Add(empty);
    }

    CancellationTokenSource? searchCts;

    string FrequencyKey => "visits_" + Store.MyId;
    string[] Visits => (Prefs.Get(FrequencyKey) ?? "").Split('|', StringSplitOptions.RemoveEmptyEntries);
    string RecentKey => "recent_search_" + Store.MyId;
    string[] Recent => (Prefs.Get(RecentKey) ?? "").Split('|', StringSplitOptions.RemoveEmptyEntries);

    void CloseSearch()
    {
        search.Text = "";
        searchCts?.Cancel();
        results.Visibility = Visibility.Collapsed;
        list.Visibility = Visibility.Visible;
    }

    void ShowRecent()
    {
        results.Items.Clear();
        var recent = Recent.Select(id => Store.Chat(id)).OfType<ChatItem>().ToList();
        var frequent = Visits.GroupBy(id => id).OrderByDescending(g => g.Count())
            .Select(g => Store.Chat(g.Key)).OfType<ChatItem>().Take(5).ToList();
        if (recent.Count == 0 && frequent.Count == 0) { CloseSearch(); return; }
        results.Visibility = Visibility.Visible;
        list.Visibility = Visibility.Collapsed;
        var bar = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 12 };
        bar.Children.Add(T.Txt(frequent.Count > 0 ? "Частые контакты" : "Недавние поиски", 13, T.Muted));
        var clear = new Button { Content = "Очистить" };
        clear.Click += (_, _) => { Prefs.Remove(RecentKey, FrequencyKey); CloseSearch(); };
        bar.Children.Add(clear);
        bar.Children.Add(T.IconButton("\uE711", "Закрыть поиск", CloseSearch));
        results.Items.Add(bar);
        if (frequent.Count > 0)
        {
            var strip = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 5 };
            foreach (var person in frequent)
            {
                var cell = new StackPanel { Width = 50, Spacing = 4 };
                var avatar = new AvatarView(42);
                avatar.Set(person.DisplayName, person.DisplayAvatar, person.DisplayColor);
                cell.Children.Add(avatar);
                cell.Children.Add(T.Txt(person.DisplayName, 11, T.Text, lines: 1));
                var button = new Button { Content = cell, Background = T.Transparent, Padding = new Thickness(2) };
                ToolTipService.SetToolTip(button, person.DisplayName);
                button.Click += (_, _) => OpenFromSearch(person.Id);
                strip.Children.Add(button);
            }
            results.Items.Add(strip);
            if (recent.Count > 0) results.Items.Add(T.Txt("Недавние поиски", 13, T.Muted));
        }
        foreach (var c in recent)
            results.Items.Add(ResultRow(new SearchResult(c.Id, "chat", c.DisplayName, c.IsPrivate ? c.PeerUsername : c.Username, c.DisplayAvatar, c.DisplayColor, Store.Status(c))));
    }

    void OpenFromSearch(string id)
    {
        Prefs.Set(RecentKey, string.Join("|", Recent.Prepend(id).Distinct().Take(12)));
        Open(id);
    }

    async void OnSearch()
    {
        var q = search.Text.Trim();
        searchCts?.Cancel();
        if (q.Length == 0) { results.Visibility = Visibility.Collapsed; list.Visibility = Visibility.Visible; return; }
        results.Visibility = Visibility.Visible; list.Visibility = Visibility.Collapsed;
        results.Items.Clear();
        // сначала — свои чаты по названию
        var low = q.TrimStart('@').ToLowerInvariant();
        foreach (var c in Store.Chats.Where(c => c.DisplayName.ToLowerInvariant().Contains(low) || (c.PeerUsername ?? c.Username ?? "").ToLowerInvariant().StartsWith(low)).Take(20))
            results.Items.Add(ResultRow(new SearchResult(c.Id, "chat", c.DisplayName, c.IsPrivate ? c.PeerUsername : c.Username, c.DisplayAvatar, c.DisplayColor, Store.Status(c))));
        var cts = new CancellationTokenSource(); searchCts = cts;
        try { await Task.Delay(300, cts.Token); } catch { return; }
        var found = await Store.Search(q);
        if (cts.IsCancellationRequested) return;
        var have = results.Items.OfType<FrameworkElement>().Select(x => (x.Tag as SearchResult)?.Id).ToHashSet();
        var add = found.Where(s => !have.Contains(s.Id) && !Store.Chats.Any(c => c.Id == s.Id || (s.Kind == "user" && c.PeerId == s.Id))).ToList();
        if (add.Count > 0)
        {
            var h = T.Txt("Глобальный поиск", 12, T.Muted); h.Margin = new Thickness(10, 10, 0, 4);
            results.Items.Add(new ListViewItem { Content = h, IsEnabled = false });
            foreach (var s in add) results.Items.Add(ResultRow(s));
        }
        if (results.Items.Count == 0)
        {
            var t = T.Txt(low.Length < 3 ? "Введите не меньше 3 символов юзернейма" : "Ничего не найдено", 13, T.Muted);
            t.Margin = new Thickness(10, 16, 10, 0); t.HorizontalAlignment = HorizontalAlignment.Center;
            results.Items.Add(new ListViewItem { Content = t, IsEnabled = false });
        }
    }

    FrameworkElement ResultRow(SearchResult s)
    {
        var g = new Grid { Tag = s, Padding = new Thickness(6, 8, 6, 8), ColumnSpacing = 12 };
        g.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        g.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        var av = new AvatarView(44); av.Set(s.Name, s.AvatarUrl, s.Color);
        g.Children.Add(av);
        var sp = new StackPanel { VerticalAlignment = VerticalAlignment.Center, Spacing = 2 };
        sp.Children.Add(T.Txt(s.Name, 15, bold: true, lines: 1));
        var sub = s.Kind == "chat" ? s.Extra ?? "" : (s.Username != null ? "@" + s.Username : "") + (s.Kind switch { "channel" => " · канал", "group" => " · группа", "bot" => " · бот", _ => "" });
        sp.Children.Add(T.Txt(sub, 13, T.Muted, lines: 1));
        Grid.SetColumn(sp, 1); g.Children.Add(sp);
        return g;
    }

    async void OpenResult(SearchResult s)
    {
        if (s.Kind == "chat") { OpenFromSearch(s.Id); return; }
        if (s.Kind is "user" or "bot")
        {
            var cid = await Store.OpenDm(s.Id);
            if (cid != null) OpenFromSearch(cid);
            return;
        }
        // группа или канал: вступить и открыть
        if (Store.Chat(s.Id) == null)
        {
            if (!await Dialogs.JoinChat(win, s)) return;
            await Store.Join(s.Id);
        }
        OpenFromSearch(s.Id);
    }
}

/// <summary>Строка списка чатов</summary>
public sealed class ChatRow : ListViewItem
{
    public string Id { get; }
    readonly AvatarView av = new(50);
    readonly TextBlock name = T.Txt("", 15, bold: true, lines: 1);
    readonly TextBlock preview = T.Txt("", 13, T.Muted, lines: 1);
    readonly TextBlock time = T.Txt("", 12, T.Muted, lines: 1);
    readonly Border badge;
    readonly TextBlock badgeText = new() { FontSize = 12, Foreground = T.White, FontWeight = Microsoft.UI.Text.FontWeights.SemiBold, HorizontalAlignment = HorizontalAlignment.Center };
    readonly FontIcon verified = T.Icon("\uE930", 13, T.A2), muted = T.Icon("\uE74F", 12, T.Muted), pin = T.Icon("\uE718", 12, T.Muted),
        lockIc = T.Icon("\uE72E", 11, T.Muted);
    readonly CheckMark check = new();

    public ChatRow(string id, Action<string> open,Action<string>? profile=null)
    {
        Id = id;
        HorizontalContentAlignment = HorizontalAlignment.Stretch;
        Padding = new Thickness(6, 0, 6, 0); MinHeight = 66; CornerRadius = new CornerRadius(10);
        var g = new Grid { Padding = new Thickness(0, 8, 0, 8), ColumnSpacing = 12 };
        g.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        g.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        g.Children.Add(av);
        av.Tapped+=(_,e)=>{e.Handled=true;profile?.Invoke(Id);};
        var mid = new Grid { VerticalAlignment = VerticalAlignment.Center, RowSpacing = 3, ColumnSpacing = 5 };
        mid.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        mid.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        mid.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        mid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        mid.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        // имя (обрезается) + значки
        var top = new Grid { ColumnSpacing = 5 };
        top.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        top.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        top.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        name.HorizontalAlignment = HorizontalAlignment.Left;
        top.Children.Add(name);
        verified.VerticalAlignment = VerticalAlignment.Center; muted.VerticalAlignment = VerticalAlignment.Center;
        Grid.SetColumn(verified, 1); top.Children.Add(verified);
        Grid.SetColumn(muted, 2); top.Children.Add(muted);
        mid.Children.Add(top);
        Grid.SetColumn(check, 1); mid.Children.Add(check);
        Grid.SetColumn(time, 2); mid.Children.Add(time);
        Grid.SetRow(preview, 1); mid.Children.Add(preview);
        var br = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 6, HorizontalAlignment = HorizontalAlignment.Right };
        badge = new Border { MinWidth = 22, Height = 22, CornerRadius = new CornerRadius(11), Padding = new Thickness(6, 0, 6, 0), Child = badgeText };
        badgeText.VerticalAlignment = VerticalAlignment.Center;
        pin.VerticalAlignment = VerticalAlignment.Center;
        br.Children.Add(pin); br.Children.Add(badge);
        Grid.SetRow(br, 1); Grid.SetColumn(br, 1); Grid.SetColumnSpan(br, 2); mid.Children.Add(br);
        Grid.SetColumn(mid, 1);
        g.Children.Add(mid);
        g.Background = T.Transparent;
        g.Tag = id;
        Content = g;
        openChat = open;
        AddHandler(UIElement.TappedEvent, new Microsoft.UI.Xaml.Input.TappedEventHandler((_, e) =>
        {
            if(e.Handled)return;
            e.Handled = true;
            openChat(Id);
        }), true);
        KeyDown += (_, e) =>
        {
            if (e.Key != Windows.System.VirtualKey.Enter) return;
            e.Handled = true;
            openChat(Id);
        };
        RightTapped += (_, e) => { e.Handled = true; Menu().ShowAt(this, new Microsoft.UI.Xaml.Controls.Primitives.FlyoutShowOptions { Position = e.GetPosition(this) }); };
    }

    readonly Action<string> openChat;

    async Task Peek(ChatItem chat)
    {
        var account = Store.MyId;
        var panel = new StackPanel { Spacing = 8 };
        panel.Children.Add(T.Txt("Загрузка…", 13, T.Muted));
        var sheet = new Sheet { Title = chat.DisplayName, Content = panel,
            PrimaryButtonText = "Открыть чат", CloseButtonText = "Закрыть" };
        var closed = sheet.ShowAsync();
        try
        {
            if (Store.OpenChatId != Id) await Store.LoadMessages(Id);
            if (account != Store.MyId) { sheet.Hide(); return; }
            panel.Children.Clear();
            foreach (var m in Store.Msgs(Id).TakeLast(6))
            {
                var mine = m.SenderId == account;
                var body = new StackPanel { Spacing = 3 };
                body.Children.Add(T.Txt(m.Preview, 14, T.Text, lines: 3));
                body.Children.Add(T.Txt(Fmt.ListTime(m.CreatedAt), 11, T.Muted));
                panel.Children.Add(new Border { Background = mine ? T.Selected : T.Bubble, MaxWidth = 330,
                    CornerRadius = new CornerRadius(14), Padding = new Thickness(12, 7, 12, 7),
                    HorizontalAlignment = mine ? HorizontalAlignment.Right : HorizontalAlignment.Left, Child = body });
            }
            if (panel.Children.Count == 0) panel.Children.Add(T.Txt("Нет сообщений", 13, T.Muted));
        }
        catch { panel.Children.Clear(); panel.Children.Add(T.Txt("Не удалось загрузить сообщения", 13, T.Muted)); }
        if (await closed == ContentDialogResult.Primary && Store.MyId == account) openChat(Id);
    }

    MenuFlyout Menu()
    {
        var fl = new MenuFlyout();
        var c = Store.Chat(Id);
        if (c == null) return fl;
        MenuFlyoutItem It(string t, string glyph, Action a)
        {
            var i = new MenuFlyoutItem { Text = t, Icon = new FontIcon { Glyph = glyph, FontFamily = T.IconFont } };
            i.Click += (_, _) => a();
            return i;
        }
        fl.Items.Add(It("Предпросмотр", "\uE890", async () => await Peek(c)));
        fl.Items.Add(It(c.Pinned ? "Открепить" : "Закрепить", "\uE718", async () => await Store.SetPinned(Id, !c.Pinned)));
        fl.Items.Add(It(c.Muted ? "Включить уведомления" : "Выключить уведомления", c.Muted ? "\uE767" : "\uE74F", async () => await Store.SetMuted(Id, !c.Muted)));
        if (c.Unread > 0) fl.Items.Add(It("Отметить прочитанным", "\uE73E", async () => { await Store.LoadMessages(Id); Store.MarkRead(Id); }));
        if (Folders.List.Count > 0)
        {
            var sub = new MenuFlyoutSubItem { Text = "Папки", Icon = new FontIcon { Glyph = "\uE8B7", FontFamily = T.IconFont } };
            foreach (var f in Folders.List)
            {
                var t = new ToggleMenuFlyoutItem { Text = f.Name, IsChecked = f.Chats.Contains(Id) };
                var fid = f.Id;
                t.Click += (_, _) => Folders.Toggle(fid, Id);
                sub.Items.Add(t);
            }
            fl.Items.Add(sub);
        }
        var arch = Folders.Archive.Contains(Id);
        fl.Items.Add(It(arch ? "Вернуть из архива" : "В архив", "\uE7B8", () => Folders.SetArchived(Id, !arch)));
        return fl;
    }

    public void Update(ChatItem c)
    {
        var online = c.IsPrivate && c.PeerId != null && Store.Online.Contains(c.PeerId);
        if (c.IsPrivate && (c.PeerId == null || c.PeerId == Store.MyId)) av.SetIcon("\uE734", T.Accent);
        else av.Set(c.DisplayName, c.DisplayAvatar, c.DisplayColor, online);
        name.Text = c.PeerId == Store.MyId && c.IsPrivate ? "Избранное" : c.DisplayName;
        verified.Visibility = c.PeerVerified ? Visibility.Visible : Visibility.Collapsed;
        muted.Visibility = c.Muted ? Visibility.Visible : Visibility.Collapsed;
        var typing = Store.TypingText(c.Id);
        preview.Text = typing ?? c.Preview(Store.MyId, Store.ChatPreview.GetValueOrDefault(c.Id)).Replace('\n', ' ');
        preview.Foreground = typing != null ? T.A2 : T.Muted;
        time.Text = Fmt.ListTime(c.LastAt);
        var mine = c.LastSender == Store.MyId && c.LastId != null && c.LastKind != "system" && !c.IsChannel;
        check.Set(!mine ? 0 : c.OthersReadAt != null && c.LastAt != null && c.OthersReadAt >= c.LastAt ? 3 : 2, T.A2);
        badge.Visibility = c.Unread > 0 ? Visibility.Visible : Visibility.Collapsed;
        badgeText.Text = c.Unread > 999 ? "999+" : c.Unread.ToString();
        badge.Background = c.Muted ? T.B(0xFF4A4D72) : T.Accent;
        pin.Visibility = c.Pinned && c.Unread == 0 ? Visibility.Visible : Visibility.Collapsed;
    }
}
