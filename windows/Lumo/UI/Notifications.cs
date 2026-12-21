using System.Runtime.InteropServices;
using Lumo.Core;
using Microsoft.UI.Windowing;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Media;
using Microsoft.UI.Xaml.Media.Animation;
using Windows.Graphics;

namespace Lumo.UI;

public static class Notifications
{
    static MainWindow? win;
    static NoticeWindow? popup;
    [DllImport("user32.dll")] static extern bool GetCursorPos(out PointInt32 p);
    static PointInt32? cursor;
    static long lastMove = -60000;
    static DispatcherTimer? idleSample;
    internal static int VisibleCount => popup?.Count ?? 0;
    public static void Init(MainWindow w)
    {
        win = w;
        ObservePointer();
        idleSample = new DispatcherTimer { Interval = TimeSpan.FromSeconds(1) };
        idleSample.Tick += (_,_) => { if (VisibleCount == 0) ObservePointer(); };
        idleSample.Start();
    }
    static void ObservePointer()
    {
        if (!GetCursorPos(out var p)) return;
        if (cursor is {} old && (old.X != p.X || old.Y != p.Y)) {
            lastMove = Environment.TickCount64;
            popup?.ResumeCountdown(lastMove);
        }
        cursor = p;
    }

    public static void Show(string chatId, string title, string body)
    {
        var owner = win;
        var account = Store.MyId;
        if (owner == null || account == null) return;
        owner.DispatcherQueue.TryEnqueue(() =>
        {
            if (owner != win || account != Store.MyId || !Prefs.GetBool("notify_on", true)) return;
            if (chatId != "call" && Store.WindowActive && Store.OpenChatId == chatId &&
                WebOverlay.I is not { Mode: "game", Minimized: false }) return;
            try
            {
                if (!Store.WindowActive && Prefs.GetBool("notify_flash", true)) Flash(owner.Hwnd);
                var privateMode = owner.NoticesLocked;
                var text = privateMode || (!Prefs.GetBool("notify_preview", true) && chatId != "call")
                    ? (chatId == "call" ? "Входящий звонок" : "Новое сообщение") : body;
                popup ??= new NoticeWindow(owner);
                popup.Add(chatId, privateMode ? "Люмо" : title, text, privateMode);
            }
            catch (Exception ex) { App.Log("Lumo notice: " + ex.Message); }
        });
    }

    public static void ClearChat(string chatId) => popup?.Remove(chatId);
    public static void ClearAll() => popup?.Clear();
    public static void Shutdown()
    {
        idleSample?.Stop(); idleSample = null; cursor = null;
        win = null;
        var current = popup;
        popup = null;
        current?.Clear();
        current?.Close();
    }

    // One non-activating window keeps the stack visible when the main window is minimized.
    sealed class NoticeWindow : Window
    {
        readonly MainWindow owner;
        readonly StackPanel stack = new() { Spacing = 6, Padding = new Thickness(8) };
        readonly Button clear = new() { Height = 32, CornerRadius = new CornerRadius(16), Padding = new Thickness(14, 0, 14, 0) };
        sealed class Entry(string id, Grid card, long until)
        {
            public string Id => id;
            public Grid Card => card;
            public long Until = until;
            public bool Leaving;
        }
        readonly List<Entry> entries = new();
        public int Count => entries.Count;
        public void ResumeCountdown(long now)
        {
            foreach (var e in entries)
                if (e.Until == long.MaxValue) e.Until = now + 10000;
        }
        readonly DispatcherTimer timer = new() { Interval = TimeSpan.FromMilliseconds(200) };
        bool hovering;
        const int Limit = 5;

        public NoticeWindow(MainWindow main)
        {
            owner = main;
            Title = "Люмо";
            var presenter = (OverlappedPresenter)AppWindow.Presenter;
            presenter.IsResizable = false;
            presenter.IsMinimizable = false;
            presenter.IsMaximizable = false;
            presenter.SetBorderAndTitleBar(false, false);
            presenter.IsAlwaysOnTop = true;
            AppWindow.IsShownInSwitchers = false;
            var hwnd = WinRT.Interop.WindowNative.GetWindowHandle(this);
            const int ExStyle = -20;
            var style = GetWindowLongPtr(hwnd, ExStyle).ToInt64();
            SetWindowLongPtr(hwnd, ExStyle, new IntPtr(style | 0x08000000L | 0x80L));
            var top = new Grid { Height = 32 };
            var brand = T.Txt("Люмо", 14, T.A2, bold: true);
            brand.Margin = new Thickness(10, 0, 0, 0);
            brand.VerticalAlignment = VerticalAlignment.Center;
            top.Children.Add(brand);
            clear.HorizontalAlignment = HorizontalAlignment.Right;
            clear.Click += (_, _) => Clear();
            T.Fill(clear, T.Panel2, T.Selected);
            top.Children.Add(clear);
            stack.Children.Add(top);
            stack.PointerEntered += (_, _) => hovering = true;
            stack.PointerExited += (_, _) => hovering = false;
            Content = new Border { Background = T.Bg, Child = stack };
            timer.Tick += (_, _) =>
            {
                ObservePointer();
                foreach (var entry in entries.ToArray()) {
                    if (entry.Leaving || entry.Until == long.MaxValue) continue;
                    if (hovering) entry.Until = Environment.TickCount64 + 10000;
                    else if (entry.Until <= Environment.TickCount64) FadeOut(entry);
                }
            };
            AppWindow.Closing += (_, e) => { if (win != null) { e.Cancel = true; Clear(); } };
        }

        public void Add(string id, string title, string body, bool masked)
        {
            var card = new Grid { Height = 76, Background = T.Panel2, CornerRadius = new CornerRadius(18) };
            card.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            card.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
            var row = new Grid { ColumnSpacing = 10 };
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
            row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            var chat = masked ? null : Store.Chat(id);
            var avatar = new AvatarView(42);
            avatar.Set(title, chat?.DisplayAvatar, chat?.DisplayColor ?? 0, false);
            avatar.VerticalAlignment = VerticalAlignment.Center;
            row.Children.Add(avatar);
            var labels = new StackPanel { Spacing = 3, VerticalAlignment = VerticalAlignment.Center };
            labels.Children.Add(T.Txt(title, 14, T.Text, bold: true, lines: 1));
            labels.Children.Add(T.Txt(body.ReplaceLineEndings(" "), 13, T.Muted, lines: 2));
            Grid.SetColumn(labels, 1);
            row.Children.Add(labels);
            var open = new Button { Content = row, HorizontalAlignment = HorizontalAlignment.Stretch,
                HorizontalContentAlignment = HorizontalAlignment.Stretch, Padding = new Thickness(10, 5, 2, 5),
                VerticalAlignment = VerticalAlignment.Stretch, BorderThickness = new Thickness(0), CornerRadius = new CornerRadius(18) };
            T.Fill(open, T.Transparent, T.Selected);
            open.Click += (_, _) =>
            {
                Remove(id);
                owner.BringToFront();
                if (id == "call") CallHost.I?.Expand();
                else { WebOverlay.I?.Minimize(); owner.OpenChat(id); }
            };
            card.Children.Add(open);
            var close = T.IconButton("\uE711", "Закрыть", () =>
            {
                entries.RemoveAll(e => e.Card == card);
                LayoutCards(false);
            }, 30, 12);
            close.Margin = new Thickness(0, 4, 5, 0);
            close.VerticalAlignment = VerticalAlignment.Top;
            Grid.SetColumn(close, 1);
            card.Children.Add(close);
            ObservePointer();
            var now = Environment.TickCount64;
            entries.Add(new Entry(id,card,now - lastMove < 10000 ? now + 10000 : long.MaxValue));
            card.Opacity = 0;
            if (entries.Count > Limit) entries.RemoveAt(0);
            LayoutCards(true);
            timer.Start();
        }

        public void Remove(string id)
        {
            if (entries.RemoveAll(e => e.Id == id) != 0) LayoutCards(false);
        }

        public void Clear()
        {
            entries.Clear();
            LayoutCards(false);
        }

        void FadeOut(Entry e)
        {
            e.Leaving = true;
            var sb = new Storyboard();
            var fade = new DoubleAnimation { To = 0, Duration = TimeSpan.FromMilliseconds(320) };
            Storyboard.SetTarget(fade,e.Card);
            Storyboard.SetTargetProperty(fade,"Opacity");
            sb.Children.Add(fade);
            sb.Completed += (_,_) => { if (entries.Remove(e)) LayoutCards(false); };
            sb.Begin();
        }

        void LayoutCards(bool arriving)
        {
            while (stack.Children.Count > 1) stack.Children.RemoveAt(stack.Children.Count - 1);
            if (entries.Count == 0)
            {
                hovering = false;
                timer.Stop();
                AppWindow.Hide();
                return;
            }
            var area = DisplayArea.GetFromWindowId(owner.AppWindow.Id, DisplayAreaFallback.Primary).WorkArea;
            var scale = Math.Max(1.0, GetDpiForWindow(owner.Hwnd) / 96.0);
            int capacity = Math.Clamp((int)((area.Height / scale - 78) / 82), 1, Limit);
            if (entries.Count > capacity) entries.RemoveRange(0, entries.Count - capacity);
            clear.Content = entries.Count == 1 ? "Закрыть" : "Закрыть всё";
            foreach (var e in entries) stack.Children.Add(e.Card);
            int w = Math.Min(area.Width - 16, (int)Math.Ceiling(366 * scale));
            int h = (int)Math.Ceiling((48 + 82 * entries.Count) * scale);
            AppWindow.MoveAndResize(new RectInt32(area.X + area.Width - w - 12, area.Y + area.Height - h - 12, w, h));
            AppWindow.Show(false);
            if (!arriving) return;
            var sb = new Storyboard();
            var fade = new DoubleAnimation { From = 0, To = 1, Duration = TimeSpan.FromMilliseconds(285) };
            Storyboard.SetTarget(fade,entries[^1].Card);
            Storyboard.SetTargetProperty(fade,"Opacity");
            sb.Children.Add(fade);
            foreach (var entry in entries)
            {
                var transform = new TranslateTransform();
                entry.Card.RenderTransform = transform;
                var slide = new DoubleAnimation { From = entry.Card == entries[^1].Card ? 26 : 82, To = 0,
                    Duration = TimeSpan.FromMilliseconds(285), EasingFunction = new CubicEase { EasingMode = EasingMode.EaseOut } };
                Storyboard.SetTarget(slide, transform);
                Storyboard.SetTargetProperty(slide, "Y");
                sb.Children.Add(slide);
            }
            sb.Begin();
        }

        [DllImport("user32.dll", EntryPoint = "GetWindowLongPtrW")] static extern IntPtr GetWindowLongPtr(IntPtr h, int index);
        [DllImport("user32.dll", EntryPoint = "SetWindowLongPtrW")] static extern IntPtr SetWindowLongPtr(IntPtr h, int index, IntPtr value);
        [DllImport("user32.dll")] static extern uint GetDpiForWindow(IntPtr hwnd);
    }

    [StructLayout(LayoutKind.Sequential)]
    struct FLASHWINFO { public uint cbSize; public IntPtr hwnd; public uint dwFlags; public uint uCount; public uint dwTimeout; }
    [DllImport("user32.dll")] static extern bool FlashWindowEx(ref FLASHWINFO pwfi);

    /// <summary>Мигнуть кнопкой на панели задач, пока окно не в фокусе</summary>
    public static void Flash(IntPtr hwnd)
    {
        try
        {
            var f = new FLASHWINFO { cbSize = (uint)Marshal.SizeOf<FLASHWINFO>(), hwnd = hwnd, dwFlags = 2 | 12, uCount = 3, dwTimeout = 0 };
            FlashWindowEx(ref f);
        }
        catch { }
    }
}
