using Lumo.Core;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Input;
using Microsoft.UI.Xaml.Media;

namespace Lumo.UI;

/// <summary>Полоса историй над списком чатов</summary>
public sealed class StoriesStrip : Grid
{
    readonly StackPanel row = new() { Orientation = Orientation.Horizontal, Spacing = 10, Padding = new Thickness(12, 2, 12, 8) };
    public event Action<int>? Open;

    static bool publishing;
    public static async Task Publish(MainWindow window)
    {
        if (publishing || Store.Demo || Store.MyId is not string me) return;
        publishing = true;
        MediaPlayerElement? video = null;
        try
        {
            var mode=await new Sheet{Title="Новая история",Content=T.Txt("Выберите готовый файл или добавьте текст, стикеры и музыку в редакторе."),PrimaryButtonText="Редактор",SecondaryButtonText=UiLanguage.Tr("Файл"),CloseButtonText=UiLanguage.Tr("Отмена")}.ShowAsync();
            if(mode==ContentDialogResult.None)return;
            if(mode==ContentDialogResult.Primary){await Actions.Run(()=>StoryEditor.Open(me));return;}
            var picker = new Windows.Storage.Pickers.FileOpenPicker();
            WinRT.Interop.InitializeWithWindow.Initialize(picker, window.Hwnd);
            foreach (var type in new[] { ".jpg", ".jpeg", ".png", ".mp4", ".mov" }) picker.FileTypeFilter.Add(type);
            var file = await picker.PickSingleFileAsync();
            if (file == null || Store.MyId != me) return;
            var ext = file.FileType.TrimStart('.').ToLowerInvariant();
            var isVideo = ext is "mp4" or "mov";
            var preview = new StackPanel { Spacing = 10 };
            if (isVideo)
            {
                video = new MediaPlayerElement { Height = 290, AreTransportControlsEnabled = true, Stretch = Stretch.Uniform };
                video.Source = Windows.Media.Core.MediaSource.CreateFromStorageFile(file);
                preview.Children.Add(video);
            }
            else
            {
                var image = new Microsoft.UI.Xaml.Media.Imaging.BitmapImage { DecodePixelHeight = 620 };
                using var input = await file.OpenReadAsync();
                await image.SetSourceAsync(input);
                preview.Children.Add(new Image { Source = image, Height = 290, Stretch = Stretch.Uniform });
            }
            var caption = new TextBox { PlaceholderText = "Добавить подпись", MaxLength = 500, TextWrapping = TextWrapping.Wrap };
            preview.Children.Add(caption);
            var audience = new ComboBox { Header = "Кто увидит историю", HorizontalAlignment = HorizontalAlignment.Stretch };
            audience.Items.Add("Мои контакты");
            audience.Items.Add("Близкие друзья");
            audience.Items.Add("Все");
            audience.SelectedIndex = 0;
            preview.Children.Add(audience);
            var pin = new CheckBox { Content = "Оставить в профиле через 24 часа" };
            preview.Children.Add(pin);
            var confirm = new Sheet { Title = "Новая история · 24 часа", Content = preview,
                PrimaryButtonText = UiLanguage.Tr("Опубликовать"), CloseButtonText = UiLanguage.Tr("Отмена") };
            if (await confirm.ShowAsync() != ContentDialogResult.Primary || Store.MyId != me) return;
            if (video != null) video.Source = null;
            var visibility = audience.SelectedIndex switch { 1 => "close", 2 => "all", _ => "contacts" };
            var mime = ext switch { "mov" => "video/quicktime", "mp4" => "video/mp4", "png" => "image/png", _ => "image/jpeg" };
            Store.Say("Загрузка истории…");
            var bytes = await File.ReadAllBytesAsync(file.Path);
            if (Store.MyId != me) return;
            var url = await Api.Upload(bytes, ext, mime);
            if (Store.MyId != me) return;
            await Api.Rpc("lm_story_add3", J.O(("p_kind", isVideo ? "video" : "image"), ("p_url", url),
                ("p_caption", caption.Text.Trim()), ("p_meta", new System.Text.Json.Nodes.JsonObject()), ("p_hours", 24),
                ("p_aud", visibility), ("p_allow", Array.Empty<string>()), ("p_pinned", pin.IsChecked == true)));
            Store.Say("История опубликована");
            await Store.LoadStories();
        }
        catch { Store.Say("Не удалось опубликовать историю. Проверьте формат и размер файла"); }
        finally
        {
            if (video != null) video.Source = null;
            publishing = false;
        }
    }

    public StoriesStrip()
    {
        Children.Add(new ScrollViewer
        {
            HorizontalScrollBarVisibility = ScrollBarVisibility.Hidden, HorizontalScrollMode = ScrollMode.Enabled,
            VerticalScrollBarVisibility = ScrollBarVisibility.Disabled, VerticalScrollMode = ScrollMode.Disabled, Content = row,
        });
        Store.StoriesChanged += Build;
        Build();
    }

    public void Detach() => Store.StoriesChanged -= Build;

    void Build()
    {
        row.Children.Clear();
        var list = Store.Stories;
        Visibility = Visibility.Visible;
        row.Children.Add(T.IconButton("\uE710", "Добавить историю", async () =>
        {
            if (App.Win is { } window) await Publish(window);
        }, 42, 18, T.A2));
        for (int i = 0; i < list.Count; i++)
        {
            var g = list[i];
            var sp = new StackPanel { Spacing = 4, Width = 62, Background = T.Transparent };
            var ring = new Border
            {
                Width = 58, Height = 58, CornerRadius = new CornerRadius(29), Padding = new Thickness(3), HorizontalAlignment = HorizontalAlignment.Center,
                BorderThickness = new Thickness(2.5), BorderBrush = g.UserId == Store.MyId ? T.Accent : g.Unseen ? T.Grad(0xFFFF9F1A, 0xFFFF3B8A) : T.B(0x33FFFFFF),
            };
            var av = new AvatarView(47); av.Set(g.UserId == Store.MyId ? "Вы" : g.Name, g.AvatarUrl, g.Color);
            ring.Child = av;
            sp.Children.Add(ring);
            var n = new TextBlock { Text = g.UserId == Store.MyId ? "Моя история" : g.Name.Split(' ')[0], FontSize = 11.5, Foreground = g.Unseen ? T.Text : T.Muted, TextTrimming = TextTrimming.CharacterEllipsis, HorizontalAlignment = HorizontalAlignment.Center, MaxWidth = 62 };
            sp.Children.Add(n);
            var idx = i;
            sp.Tapped += (_, _) => Open?.Invoke(idx);
            row.Children.Add(sp);
        }
    }
}

/// <summary>Просмотр историй: полоски прогресса, листание кликом по краям, Esc — закрыть</summary>
public sealed class StoryViewer : Grid
{
    readonly List<StoryGroup> groups;
    int gi, ii;
    readonly Grid stage = new() { Width = 420, Height = 746, CornerRadius = new CornerRadius(18), Background = T.B(0xFF000000), HorizontalAlignment = HorizontalAlignment.Center, VerticalAlignment = VerticalAlignment.Center };
    readonly StackPanel bars = new() { Orientation = Orientation.Horizontal, Spacing = 3, Margin = new Thickness(10, 10, 10, 0), VerticalAlignment = VerticalAlignment.Top };
    readonly StackPanel actions=new(){ Orientation=Orientation.Horizontal, Spacing=6, HorizontalAlignment=HorizontalAlignment.Center, VerticalAlignment=VerticalAlignment.Bottom, Margin=new Thickness(0,0,0,10) };
    readonly Grid media = new();
    readonly AvatarView av = new(34);
    readonly TextBlock name = T.Txt("", 14, T.White, bold: true, lines: 1), when = T.Txt("", 12, T.OutMuted, lines: 1), caption = T.Txt("", 14, T.White);
    readonly DispatcherTimer timer = new() { Interval = TimeSpan.FromMilliseconds(50) };
    DateTime started; double duration = 6;
    MediaPlayerElement? player;
    public event Action? Closed;

    public StoryViewer(List<StoryGroup> groups, int start, int? selected=null)
    {
        this.groups = groups; gi = start;
        Background = T.B(0xF2050610);
        stage.Children.Add(media);
        var sh = new LinearGradientBrush { StartPoint = new Windows.Foundation.Point(0, 0), EndPoint = new Windows.Foundation.Point(0, 1) };
        sh.GradientStops.Add(new GradientStop { Color = T.C(0x99000000), Offset = 0 });
        sh.GradientStops.Add(new GradientStop { Color = T.C(0x00000000), Offset = 1 });
        var shade = new Border { Height = 90, VerticalAlignment = VerticalAlignment.Top, Background = sh };
        stage.Children.Add(shade);
        stage.Children.Add(bars);
        var head = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 10, Margin = new Thickness(12, 22, 12, 0), VerticalAlignment = VerticalAlignment.Top };
        head.Children.Add(av);
        var hs = new StackPanel { VerticalAlignment = VerticalAlignment.Center }; hs.Children.Add(name); hs.Children.Add(when);
        head.Children.Add(hs);
        stage.Children.Add(head);
        caption.Margin = new Thickness(16, 0, 16, 68); caption.VerticalAlignment = VerticalAlignment.Bottom; caption.TextAlignment = TextAlignment.Center;
        stage.Children.Add(caption);
        // края — назад / вперёд
        var nav = new Grid();
        nav.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        nav.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(2, GridUnitType.Star) });
        var l = new Border { Background = T.Transparent }; l.Tapped += (_, e) => { e.Handled = true; Prev(); };
        var r = new Border { Background = T.Transparent }; r.Tapped += (_, e) => { e.Handled = true; Next(); };
        Grid.SetColumn(r, 1); nav.Children.Add(l); nav.Children.Add(r);
        nav.Margin = new Thickness(0, 70, 0, 0);
        stage.Children.Add(nav); stage.Children.Add(actions);
        Children.Add(new Viewbox{Child=stage,Stretch=Stretch.Uniform,MaxWidth=420,MaxHeight=746});
        Unloaded+=(_,_)=>{timer.Stop();StopPlayer();};
        var close = T.IconButton("\uE711", "Закрыть (Esc)", Close, 44, 16, T.White);
        close.HorizontalAlignment = HorizontalAlignment.Right; close.VerticalAlignment = VerticalAlignment.Top; close.Margin = new Thickness(16);
        Children.Add(close);
        Tapped += (_, e) => { if (e.OriginalSource == this) Close(); };
        var esc = new KeyboardAccelerator { Key = Windows.System.VirtualKey.Escape }; esc.Invoked += (_, e) => { e.Handled = true; Close(); }; KeyboardAccelerators.Add(esc);
        var right = new KeyboardAccelerator { Key = Windows.System.VirtualKey.Right }; right.Invoked += (_, e) => { e.Handled = true; Next(); }; KeyboardAccelerators.Add(right);
        var left = new KeyboardAccelerator { Key = Windows.System.VirtualKey.Left }; left.Invoked += (_, e) => { e.Handled = true; Prev(); }; KeyboardAccelerators.Add(left);
        timer.Tick += (_, _) => Tick();
        // первая непросмотренная в группе
        var g0 = groups[gi]; ii = Math.Max(0, g0.Items.FindIndex(x => selected.HasValue?x.Id==selected.Value:!x.Seen));
        Loaded += (_, _) => Show();
    }

    void Show()
    {
        var g = groups[gi]; var s = g.Items[ii];
        actions.Children.Clear();
        void Add(string title,Func<Task> work)=>actions.Children.Add(Actions.Btn(title,async()=>{
            timer.Stop();var paused=DateTime.UtcNow;var current=player?.MediaPlayer;
            current?.Pause();
            try{await work();}
            finally{if(IsLoaded && groups[gi].Items[ii].Id==s.Id){started+=DateTime.UtcNow-paused;current?.Play();timer.Start();}}
        }));
        if(s.UserId==Store.MyId)Add("Зрители",()=>StoryActions.Viewers(s.Id));
        else
        {
            Add("Ответить",()=>StoryActions.Send(s,false));
            Add("❤️",()=>Actions.Rpc("lm_story_react",("p_id",s.Id),("p_emoji","❤️")));
        }
        if(!s.Protected)Add("Поделиться",()=>StoryActions.Send(s,true));
        av.Set(g.Name, g.AvatarUrl, g.Color);
        name.Text = g.UserId == Store.MyId ? "Моя история" : g.Name;
        when.Text = Fmt.ListTime(s.CreatedAt) + (g.UserId == Store.MyId ? " · просмотров: " + s.Views : "");
        caption.Text = s.Caption;
        caption.Visibility = s.Caption.Length > 0 ? Visibility.Visible : Visibility.Collapsed;
        bars.Children.Clear();
        for (int k = 0; k < g.Items.Count; k++)
            bars.Children.Add(new ProgressBar { Width = (400 - 3 * (g.Items.Count - 1)) / (double)g.Items.Count, Height = 3, Minimum = 0, Maximum = 1, Value = k < ii ? 1 : 0, Foreground = T.White, Background = T.B(0x55FFFFFF) });
        StopPlayer();
        media.Children.Clear();
        duration = 6;
        if (s.Kind == "video")
        {
            player = new MediaPlayerElement { AutoPlay = true, Stretch = Stretch.Uniform, AreTransportControlsEnabled = false };
            player.Source = Windows.Media.Core.MediaSource.CreateFromUri(new Uri(Net.MediaUrl(s.MediaUrl)!));
            media.Children.Add(player);
            duration = 15;
        }
        else media.Children.Add(new Image { Source = T.Bitmap(s.MediaUrl), Stretch = Stretch.Uniform });
        started = DateTime.UtcNow;
        timer.Start();
        _ = Store.ViewStory(s);
    }

    void Tick()
    {
        var g = groups[gi];
        if (player?.MediaPlayer?.PlaybackSession is { } ps && ps.NaturalDuration.TotalSeconds > 0) duration = ps.NaturalDuration.TotalSeconds;
        var p = Math.Min(1, (DateTime.UtcNow - started).TotalSeconds / duration);
        if (bars.Children.Count > ii && bars.Children[ii] is ProgressBar pb) pb.Value = p;
        if (p >= 1) Next();
    }

    void Next()
    {
        var g = groups[gi];
        if (ii + 1 < g.Items.Count) { ii++; Show(); return; }
        if (gi + 1 < groups.Count) { gi++; ii = Math.Max(0, groups[gi].Items.FindIndex(x => !x.Seen)); Show(); return; }
        Close();
    }

    void Prev()
    {
        if (ii > 0) { ii--; Show(); return; }
        if (gi > 0) { gi--; ii = 0; Show(); return; }
        started = DateTime.UtcNow;
    }

    void StopPlayer()
    {
        if (player == null) return;
        try { player.MediaPlayer?.Pause(); player.Source = null; } catch { }
        player = null;
    }

    void Close()
    {
        timer.Stop(); StopPlayer();
        Closed?.Invoke();
        _ = Store.LoadStories();
    }
}
