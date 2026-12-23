using Lumo.Core;
using Lumo.UI;
using Microsoft.UI;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Media;
using Microsoft.UI.Xaml.Media.Imaging;
using Windows.Graphics;

namespace Lumo;

public sealed class MainWindow : Window
{
    public IntPtr Hwnd { get; }
    readonly Grid root = new() { Background = T.Bg };
    readonly Grid host = new();
    readonly Grid layer = new() { Visibility = Visibility.Collapsed };
    readonly Grid callLayer = new();
    readonly Grid gameLayer = new();
    readonly Border gameBar;
    readonly TextBlock gameBarText = new() { Foreground = T.Text, FontSize = 13 };
    readonly Border callBar;
    readonly TextBlock callBarText = new() { Foreground = T.White, FontSize = 13, FontWeight = Microsoft.UI.Text.FontWeights.SemiBold };
    readonly Border toast;
    readonly TextBlock toastText = new() { Foreground = T.Text, FontSize = 13, TextWrapping = TextWrapping.Wrap };
    readonly TextBlock titleText = new() { Text = "Lumo", FontSize = 12, Foreground = T.Muted, VerticalAlignment = VerticalAlignment.Center };
    ShellView? shell;
    public ShellView? Shell => shell;
    bool loggedIn;
    DateTimeOffset? inactiveAt;
    Grid? pinLayer;
    bool pinUnlock;
    int badPins;
    DateTimeOffset nextPinAttempt;
    public static bool HasAppLock => !string.IsNullOrEmpty(Prefs.Get("app_lock_v1"));
    public XamlRoot? Root => root.XamlRoot;

    internal bool NoticesLocked => !loggedIn || pinUnlock && pinLayer != null ||
        HasAppLock && !Store.WindowActive;

    [System.Runtime.InteropServices.DllImport("user32.dll")]
    static extern bool ReleaseCapture();
    [System.Runtime.InteropServices.DllImport("user32.dll", EntryPoint = "SendMessageW")]
    static extern IntPtr SendCaptionMessage(IntPtr hwnd, uint message, IntPtr command, IntPtr data);

    void InstallCaption(Grid bar)
    {
        if (AppWindow.Presenter is not Microsoft.UI.Windowing.OverlappedPresenter frame) return;
        try { frame.SetBorderAndTitleBar(true, false); }
        catch (Exception ex) { App.Log("caption: " + ex.Message); return; }
        var buttons = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 6,
            HorizontalAlignment = HorizontalAlignment.Right, VerticalAlignment = VerticalAlignment.Center,
            Margin = new Thickness(0, 0, 10, 0) };
        void Zoom()
        {
            if (frame.State == Microsoft.UI.Windowing.OverlappedPresenterState.Maximized) frame.Restore();
            else frame.Maximize();
        }
        var minimize = T.IconButton("\uE921", "Свернуть", () => frame.Minimize(), 30, 12, T.Text);
        var zoom = T.IconButton("\uE922", "Развернуть", Zoom, 30, 12, T.Text);
        var close = T.IconButton("\uE711", "Закрыть", () => Close(), 30, 12, T.Danger);
        T.Fill(minimize, T.Panel2, T.Selected);
        T.Fill(zoom, T.Panel2, T.Selected);
        T.Fill(close, T.B(0x20FF5B7A), T.B(0x48FF5B7A));
        buttons.Children.Add(minimize);
        buttons.Children.Add(zoom);
        buttons.Children.Add(close);
        bar.Children.Add(buttons);
        AppWindow.Changed += (_, e) =>
        {
            if (!e.DidPresenterChange && !e.DidSizeChange) return;
            var full = frame.State == Microsoft.UI.Windowing.OverlappedPresenterState.Maximized;
            zoom.Content = T.Icon(full ? "\uE923" : "\uE922", 12, T.Text);
            ToolTipService.SetToolTip(zoom, full ? "Восстановить" : "Развернуть");
        };
        // A separate grip keeps pointer handling away from all three caption buttons.
        var grip = new Border { Background = T.Transparent, Margin = new Thickness(0, 0, 118, 0) };
        long lastPress = 0;
        Windows.Foundation.Point previous = default;
        grip.PointerPressed += (_, e) =>
        {
            var point = e.GetCurrentPoint(grip);
            if (!point.Properties.IsLeftButtonPressed) return;
            e.Handled = true;
            var t = Environment.TickCount64;
            if (t - lastPress < 380 && Math.Abs(point.Position.X - previous.X) < 5 && Math.Abs(point.Position.Y - previous.Y) < 5)
            {
                lastPress = 0;
                Zoom();
                return;
            }
            previous = point.Position;
            lastPress = t;
            ReleaseCapture();
            SendCaptionMessage(Hwnd, 0x0112, new IntPtr(0xF012), IntPtr.Zero);
        };
        bar.Children.Add(grip);
    }

    public MainWindow()
    {
        Title = "Lumo";

        root.RowDefinitions.Add(new RowDefinition { Height = new GridLength(40) });
        root.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });

        var bar = new Grid { Background = T.Transparent };
        var bp = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 8, Margin = new Thickness(14, 0, 0, 0), VerticalAlignment = VerticalAlignment.Center };
        try { bp.Children.Add(new Image { Source = new BitmapImage(new Uri(Path.Combine(AppContext.BaseDirectory, "Assets", "logo.png"))), Width = 16, Height = 16 }); } catch { }
        bp.Children.Add(titleText);
        bar.Children.Add(bp);
        root.Children.Add(bar);


        Grid.SetRow(host, 1);
        root.Children.Add(host);

        toast = new Border
        {
            Background = T.Panel2, CornerRadius = new CornerRadius(12), Padding = new Thickness(16, 10, 16, 10), BorderBrush = T.Line, BorderThickness = new Thickness(1),
            HorizontalAlignment = HorizontalAlignment.Center, VerticalAlignment = VerticalAlignment.Bottom, Margin = new Thickness(0, 0, 0, 90),
            MaxWidth = 460, Child = toastText, Visibility = Visibility.Collapsed, IsHitTestVisible = false,
        };
        Grid.SetRow(gameLayer, 1);
        root.Children.Add(gameLayer);
        gameBar = new Border
        {
            Background = T.Panel2, CornerRadius = new CornerRadius(18), Padding = new Thickness(14, 8, 14, 8), BorderBrush = T.Line, BorderThickness = new Thickness(1),
            HorizontalAlignment = HorizontalAlignment.Center, VerticalAlignment = VerticalAlignment.Bottom, Margin = new Thickness(0, 0, 0, 70),
            Child = gameBarText, Visibility = Visibility.Collapsed,
        };
        gameBar.Tapped += (_, _) => WebOverlay.I?.Expand();
        Grid.SetRow(gameBar, 1);
        root.Children.Add(gameBar);
        Grid.SetRow(callLayer, 1);
        root.Children.Add(callLayer);
        callBar = new Border
        {
            Background = T.Grad(0xFF13B0A5, 0xFF2EE6A6), CornerRadius = new CornerRadius(16), Padding = new Thickness(14, 6, 14, 6),
            HorizontalAlignment = HorizontalAlignment.Center, VerticalAlignment = VerticalAlignment.Top, Margin = new Thickness(0, 4, 0, 0),
            Child = callBarText, Visibility = Visibility.Collapsed,
        };
        callBar.Tapped += (_, _) => CallHost.I?.Expand();
        ToolTipService.SetToolTip(callBar, "Вернуться к звонку");
        Grid.SetRow(callBar, 1);
        root.Children.Add(callBar);
        Grid.SetRow(layer, 1);
        root.Children.Add(layer);
        Sheet.Layer = layer;
        Grid.SetRowSpan(toast, 2);
        root.Children.Add(toast);
        Content = root;

        Hwnd = WinRT.Interop.WindowNative.GetWindowHandle(this);
        try
        {
            var work = Microsoft.UI.Windowing.DisplayArea.GetFromWindowId(AppWindow.Id, Microsoft.UI.Windowing.DisplayAreaFallback.Primary).WorkArea;
            int width = Math.Min(1240, work.Width - 24), height = Math.Min(820, work.Height - 24);
            AppWindow.MoveAndResize(new RectInt32(work.X + (work.Width - width) / 2, work.Y + (work.Height - height) / 2, width, height));
            AppWindow.SetIcon(Path.Combine(AppContext.BaseDirectory, "Assets", "lumo.ico"));
        }
        catch { }
        InstallCaption(bar);

        Realtime.Post = a => DispatcherQueue.TryEnqueue(() => a());
        var calls = new CallHost(this, callLayer);
        calls.Changed += () =>
        {
            callBar.Visibility = calls.State != null && calls.Minimized ? Visibility.Visible : Visibility.Collapsed;
            callBarText.Text = "Звонок · " + calls.PeerName + (calls.Seconds > 0 ? " · " + Fmt.Duration(calls.Seconds) : "") + " — вернуться";
        };
        Store.OnlineChanged += () => calls.SyncOnline();
        var games = new WebOverlay(this, gameLayer);
        games.Changed += () =>
        {
            gameBar.Visibility = games.Mode == "game" && games.Minimized ? Visibility.Visible : Visibility.Collapsed;
            gameBarText.Text = games.BarTitle + (games.BarStatus.Length > 0 ? " · " + games.BarStatus : "") + " — вернуться к игре";
        };
        Activated += (_, e) =>
        {
            Store.WindowActive = e.WindowActivationState != WindowActivationState.Deactivated;
            if (Store.WindowActive) Store.RefreshPresence();
            if (!Store.WindowActive) inactiveAt ??= DateTimeOffset.UtcNow;
            else {
                if (inactiveAt is { } t && DateTimeOffset.UtcNow - t > TimeSpan.FromMinutes(1) && loggedIn && HasAppLock && !Store.Demo) ShowPinScreen(true);
                inactiveAt = null;
                if (loggedIn && !Store.Demo) _ = Vice.Refresh();
            }
            if (Store.WindowActive && Store.OpenChatId != null) { Store.MarkRead(Store.OpenChatId); Notifications.ClearChat(Store.OpenChatId); }
        };
        Closed += (_, _) => { Store.Presence(false); Notifications.Shutdown(); };
        Store.Toast += ShowToast;
        Store.Notify += (c, t, b) =>
        {
            Notifications.Show(c, t, b);
        };
        Store.ChatsChanged += UpdateTitle;
        Store.NetState += _ => UpdateTitle();
        Api.SessionChanged += s => DispatcherQueue.TryEnqueue(() =>
        {
            if (s != null && loggedIn) { Realtime.UpdateToken(s.Access); return; }
            Route();
        });
        Route();
    }

    static bool ValidPin(string pin) => pin.Length == 4 && pin.All(c => c >= '0' && c <= '9');
    static string HashPin(string pin, byte[] salt) => Convert.ToBase64String(System.Security.Cryptography.Rfc2898DeriveBytes.Pbkdf2(pin, salt, 200000, System.Security.Cryptography.HashAlgorithmName.SHA256, 32));
    static bool CheckPin(string pin)
    {
        if (!ValidPin(pin)) return false;
        try {
            var parts = Prefs.Get("app_lock_v1")!.Split(':');
            return System.Security.Cryptography.CryptographicOperations.FixedTimeEquals(Convert.FromBase64String(parts[1]), Convert.FromBase64String(HashPin(pin, Convert.FromBase64String(parts[0]))));
        } catch { return false; }
    }
    public void ShowPinScreen(bool unlock = false)
    {
        if (pinLayer != null) { if (!unlock || pinUnlock) return; root.Children.Remove(pinLayer); pinLayer = null; }
        pinUnlock = unlock;
        if (unlock) Notifications.ClearAll();
        var overlay = new Grid { Background = T.Bg };
        pinLayer = overlay;
        Grid.SetRow(overlay, 1);
        root.Children.Add(overlay);
        host.Visibility = Visibility.Collapsed;
        var sp = new StackPanel { Width = 280, Spacing = 16, HorizontalAlignment = HorizontalAlignment.Center, VerticalAlignment = VerticalAlignment.Center };
        overlay.Children.Add(sp);
        var title = T.Txt("Блокировка Lumo", 24, bold: true);
        var note = T.Txt("", 14, T.Muted);
        var pw = new PasswordBox { MaxLength = 4, PlaceholderText = "4 цифры" };
        var err = T.Txt("", 13, T.Danger);
        var submit = T.Primary("Продолжить", () => {});
        var cancel = T.Primary("Закрыть", () => ClosePin());
        var off = T.Primary("Выключить блокировку", () => {});
        sp.Children.Add(title); sp.Children.Add(note); sp.Children.Add(pw); sp.Children.Add(err); sp.Children.Add(submit);
        if (!unlock) { sp.Children.Add(off); sp.Children.Add(cancel); }
        var step = unlock ? "unlock" : HasAppLock ? "old" : "new";
        string first = "";
        void ClosePin() { if (pinLayer == overlay) { root.Children.Remove(overlay); pinLayer = null; host.Visibility = Visibility.Visible; } }
        void Draw() {
            pw.Password = ""; err.Text = "";
            title.Text = step switch { "unlock" => "Введите код доступа", "old" => "Введите текущий код", "new" => "Придумайте код", _ => "Повторите код" };
            note.Text = "Четырёхзначный код хранится только на этом компьютере.";
            off.Visibility = step == "old" ? Visibility.Visible : Visibility.Collapsed;
            pw.Focus(FocusState.Programmatic);
        }
        bool Verify() {
            if (DateTimeOffset.UtcNow < nextPinAttempt) { err.Text = "Подождите перед повторной попыткой"; return false; }
            if (CheckPin(pw.Password)) { badPins = 0; return true; }
            if (++badPins >= 5) { nextPinAttempt = DateTimeOffset.UtcNow.AddSeconds(30); badPins = 0; }
            err.Text = "Неверный код"; pw.Password = ""; return false;
        }
        void Continue() {
            if (step == "unlock" || step == "old") {
                if (!Verify()) return;
                if (step == "unlock") { ClosePin(); return; }
                step = "new"; Draw(); return;
            }
            if (!ValidPin(pw.Password)) { err.Text = "Введите ровно 4 цифры"; return; }
            if (step == "new") { first = pw.Password; step = "again"; Draw(); return; }
            if (pw.Password != first) { step = "new"; Draw(); err.Text = "Коды не совпали"; return; }
            var salt = System.Security.Cryptography.RandomNumberGenerator.GetBytes(16);
            Prefs.Set("app_lock_v1", Convert.ToBase64String(salt) + ":" + HashPin(first, salt));
            ClosePin(); Store.Say("Блокировка включена");
        }
        submit.Click += (_, _) => Continue();
        off.Click += (_, _) => { if (step == "old" && Verify()) { Prefs.Remove("app_lock_v1"); ClosePin(); Store.Say("Блокировка выключена"); } };
        pw.KeyDown += (_, e) => { if (e.Key == Windows.System.VirtualKey.Enter) Continue(); };
        overlay.Loaded += (_, _) => pw.Focus(FocusState.Programmatic);
        Draw();
    }

    void UpdateTitle()
    {
        var n = Store.UnreadTotal;
        Title = n > 0 ? $"Lumo ({n})" : "Lumo";
        titleText.Text = loggedIn && Store.Started && !Realtime.IsOpen ? "Lumo · соединение…" : "Lumo";
    }

    void Route()
    {
        var want = Api.Session != null || Store.Demo;
        if (want == loggedIn && host.Children.Count > 0) return;
        loggedIn = want;
        if (!want) Notifications.ClearAll();
        if (!want && pinLayer != null) { root.Children.Remove(pinLayer); pinLayer = null; host.Visibility = Visibility.Visible; }
        shell?.Detach();
        host.Children.Clear();
        if (!want)
        {
            CallHost.I?.Detach();
            Store.Stop(); shell = null;
            host.Children.Add(new LoginView());
        }
        else
        {
            shell = new ShellView(this);
            host.Children.Add(shell);
            if (HasAppLock && !Store.Demo) ShowPinScreen(true);
            _ = StartAsync();
        }
        UpdateTitle();
    }

    async Task StartAsync()
    {
        await Store.Start();
        if (Store.Demo) { _ = DemoScript(); return; }
        await Vice.Refresh();
        CallHost.I?.Attach();
        if (E2E.Status == E2E.State.NeedRestore) Store.Say("Ключ недоступен. Восстановление — в настройках конфиденциальности.");
    }

    /// <summary>Демо-режим (LUMO_DEMO=1): открыть экраны по очереди и сохранить снимки окна — для проверки сборки</summary>
    async Task DemoScript()
    {
        var dir = Path.Combine(Prefs.Dir, "shots");
        Directory.CreateDirectory(dir);
        try
        {
            await Task.Delay(2500);
            await Capture(Path.Combine(dir, "0-list.png"));
            var first = Store.Chats.FirstOrDefault();
            if (first != null && shell != null && Environment.GetEnvironmentVariable("LUMO_TEST_CHAT_CLICK") == "1")
            {
                var point = shell.DemoTarget(first.Id);
                File.WriteAllText(Path.Combine(dir, "target.txt"), $"{Hwnd.ToInt64()} {point.X} {point.Y}");
                for (int i = 0; i < 80 && !shell.DemoChatVisible(first.Id); i++) await Task.Delay(150);
                if (!shell.DemoChatVisible(first.Id)) throw new InvalidOperationException("Chat row click did not render a message");
                File.WriteAllText(Path.Combine(dir, "clicked.txt"), "CHAT-CLICK-OK");
                foreach (var other in Store.Chats.Skip(1).Take(3))
                    Notifications.Show(other.Id, other.DisplayName, "Проверка уведомлений Люмо");
                await Task.Delay(800);
                File.WriteAllText(Path.Combine(dir, "notices.txt"), "ready");
                await Task.Delay(2000);
                Notifications.ClearAll();
            }
            else if (first != null) OpenChat(first.Id);
            await Task.Delay(2500);
            await Capture(Path.Combine(dir, "1-chat.png"));
            if (RoundVideo.DemoNote is {} note && await note.CheckDemo())
                File.WriteAllText(Path.Combine(dir,"video-ok.txt"),"Decoded cover and advanced playback");
            shell?.ShowSettings();
            await Task.Delay(1500);
            await Capture(Path.Combine(dir, "2-profile.png"));
            shell?.CloseSettings();
            Sheet.CloseTop();
            await Task.Delay(600);
            if (first != null) _ = Dialogs.ChatInfo(this, first);
            await Task.Delay(1500);
            await Capture(Path.Combine(dir, "3-info.png"));
            Sheet.CloseTop();
            await Task.Delay(600);
            if (Store.Chats.Count > 1) OpenChat(Store.Chats[1].Id);
            await Task.Delay(2500);
            await Capture(Path.Combine(dir, "4-group.png"));
            await DemoExtra(dir);
            if (Environment.GetEnvironmentVariable("LUMO_TEST_CHAT_CLICK") == "1") {
                Notifications.Show("idle-test","Люмо","Проверка ожидания мыши");
                await Task.Delay(11500);
                if (Notifications.VisibleCount != 1) throw new InvalidOperationException("Notice expired while idle");
                File.WriteAllText(Path.Combine(dir,"move.txt"),"ready");
                await Task.Delay(9000);
                if (Notifications.VisibleCount != 1) throw new InvalidOperationException("Notice expired early");
                await Task.Delay(3500);
                if (Notifications.VisibleCount == 0) File.WriteAllText(Path.Combine(dir,"notice-ok.txt"),"Idle > 11s, visible at 9s, hidden after 10s");
            }
        }
        catch (Exception e) { App.Log("demo: " + e); }
        File.WriteAllText(Path.Combine(dir, "done.txt"), "ok");
    }

    /// <summary>Дополнительные экраны демо (этапы 2–3)</summary>
    async Task DemoExtra(string dir)
    {
        if (Store.Chats.Count > 2) OpenChat(Store.Chats[2].Id);
        await Task.Delay(2000);
        await Capture(Path.Combine(dir, "6-bot.png"));
        if (shell?.DemoChatVisible("c3")!=true) throw new InvalidOperationException("Public read-only channel did not render");
        App.Log("READ-ONLY-CHANNEL-OK");
        if (Store.Chats.Count > 1) _ = Dialogs.Games(this, Store.Chats[1].Id);
        await Task.Delay(1500);
        await Capture(Path.Combine(dir, "7-games.png"));
        Sheet.CloseTop();
        await Task.Delay(500);
        shell?.ShowSettings("gifts");
        await Task.Delay(2500);
        await Capture(Path.Combine(dir, "8-settings.png"));
        shell?.ShowSettings("wallet");
        await Task.Delay(3500);
        await Capture(Path.Combine(dir, "13-wallet.png"));
        foreach (var key in new[] { "premium", "self", "profile" }) {
            shell?.ShowSettings(key);
            await Task.Delay(key == "premium" ? 3500 : 800);
            await Capture(Path.Combine(dir, key + ".png"));
        }
        shell?.ShowSettings("qr");
        await Task.Delay(3000);
        await Capture(Path.Combine(dir, "9-qr.png"));
        shell?.ShowSettings("look");
        await Task.Delay(3000);
        await Capture(Path.Combine(dir, "12-look.png"));
        shell?.ShowSettings("privacy");
        await Task.Delay(2500);
        await Capture(Path.Combine(dir, "10-privacy.png"));
        shell?.CloseSettings();
        await Task.Delay(500);
        foreach (var tab in new[] { 0,1,2 }) {
            shell?.ShowTab(tab);
            await Task.Delay(900);
            await Capture(Path.Combine(dir,"tab-" + tab + ".png"));
        }
        shell?.ShowSettings();
        await Task.Delay(1500);
        await Capture(Path.Combine(dir, "11-menu.png"));
        Sheet.CloseTop();
        await Task.Delay(500);
        CallHost.I?.DemoRing();
        await Task.Delay(2500);
        if (CallHost.I != null) await CallHost.I.Snapshot(Path.Combine(dir, "5-call.png"));
        await Capture(Path.Combine(dir, "5b-window.png"));
    }

    public async Task Capture(string path)
    {
        try
        {
            var rtb = new Microsoft.UI.Xaml.Media.Imaging.RenderTargetBitmap();
            await rtb.RenderAsync(root);
            var px = await rtb.GetPixelsAsync();
            var folder = await Windows.Storage.StorageFolder.GetFolderFromPathAsync(Path.GetDirectoryName(path)!);
            var file = await folder.CreateFileAsync(Path.GetFileName(path), Windows.Storage.CreationCollisionOption.ReplaceExisting);
            using var st = await file.OpenAsync(Windows.Storage.FileAccessMode.ReadWrite);
            var enc = await Windows.Graphics.Imaging.BitmapEncoder.CreateAsync(Windows.Graphics.Imaging.BitmapEncoder.PngEncoderId, st);
            enc.SetPixelData(Windows.Graphics.Imaging.BitmapPixelFormat.Bgra8, Windows.Graphics.Imaging.BitmapAlphaMode.Premultiplied,
                (uint)rtb.PixelWidth, (uint)rtb.PixelHeight, 96, 96, System.Runtime.InteropServices.WindowsRuntime.WindowsRuntimeBufferExtensions.ToArray(px));
            await enc.FlushAsync();
        }
        catch (Exception e) { App.Log("capture: " + e.Message); }
    }

    public void CloseChatView() => shell?.CloseChat();

    public void OpenChat(string chatId) { if (chatId != "call") shell?.Open(chatId); }

    public void BringToFront()
    {
        try { if (AppWindow.Presenter is Microsoft.UI.Windowing.OverlappedPresenter p && p.State == Microsoft.UI.Windowing.OverlappedPresenterState.Minimized) p.Restore(); } catch { }
        Activate();
    }

    CancellationTokenSource? toastCts;
    public async void ShowToast(string text)
    {
        toastText.Text = text;
        toast.Visibility = Visibility.Visible;
        toastCts?.Cancel(); var c = new CancellationTokenSource(); toastCts = c;
        try { await Task.Delay(2600, c.Token); } catch { return; }
        toast.Visibility = Visibility.Collapsed;
    }

}
