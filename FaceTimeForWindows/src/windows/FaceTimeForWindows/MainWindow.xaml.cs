using System.IO;
using System.Net.Mail;
using Windows.UI;
using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Media;
using Microsoft.UI.Xaml.Media.Imaging;
using QRCoder;

namespace FaceTimeForWindows;

public sealed class MainWindow : Window
{
    private static readonly SolidColorBrush CardBrush = new(Color.FromArgb(255, 27, 29, 34));
    private static readonly SolidColorBrush MutedBrush = new(Color.FromArgb(255, 161, 161, 170));
    private readonly ContentControl _body = new() { HorizontalContentAlignment = HorizontalAlignment.Stretch, VerticalContentAlignment = VerticalAlignment.Stretch };
    private readonly BridgeService _bridge = new();
    private string _currentSection = "Recent";
    private WebView2? _activeWebView;

    public MainWindow()
    {
        Title = "FaceTime for Windows — 0.2.0";
        _bridge.ContactsUpdated += _ => DispatcherQueue.TryEnqueue(() => { if (_currentSection == "Contacts") _body.Content = BuildContacts(); });

        var layout = new Grid { Background = new SolidColorBrush(Color.FromArgb(255, 16, 17, 20)), RequestedTheme = ElementTheme.Dark };
        layout.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(252) });
        layout.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        var sidebar = new StackPanel { Spacing = 8, Padding = new Thickness(18, 24, 18, 18), Background = CardBrush };
        sidebar.Children.Add(new TextBlock { Text = "FaceTime", FontSize = 25, FontWeight = FontWeights.SemiBold, Margin = new Thickness(10, 0, 0, 18) });
        AddNavigation(sidebar, "Недавние", "Recent", BuildRecent);
        AddNavigation(sidebar, "Избранное", "Favorites", () => BuildSimplePage("Избранное", "Здесь будут контакты, которым вы звоните чаще всего."));
        AddNavigation(sidebar, "Контакты", "Contacts", BuildContacts);
        AddNavigation(sidebar, "Новый звонок", "NewCall", BuildNewCall);
        AddNavigation(sidebar, "FaceTime-ссылки", "Web", BuildFaceTimeWeb);
        AddNavigation(sidebar, "Подключить iPhone", "Pair", BuildPairing);
        AddNavigation(sidebar, "Настройки", "Settings", BuildSettings);
        sidebar.Children.Add(new TextBlock { Text = "Неофициальный клиент · 0.2.0", Foreground = MutedBrush, FontSize = 11, TextWrapping = TextWrapping.Wrap, Margin = new Thickness(8, 24, 0, 0) });
        Grid.SetColumn(sidebar, 0);
        var scroll = new ScrollViewer { Content = _body, VerticalScrollBarVisibility = ScrollBarVisibility.Auto, HorizontalScrollBarVisibility = ScrollBarVisibility.Auto };
        Grid.SetColumn(scroll, 1);
        layout.Children.Add(sidebar);
        layout.Children.Add(scroll);
        _body.Content = BuildRecent();
        Content = layout;
        Closed += (_, _) => { CloseWebView(); _ = _bridge.DisposeAsync(); };
    }

    private void AddNavigation(StackPanel sidebar, string label, string section, Func<UIElement> build)
    {
        var button = new Button { Content = label, HorizontalAlignment = HorizontalAlignment.Stretch, HorizontalContentAlignment = HorizontalAlignment.Left, Padding = new Thickness(12, 10, 12, 10) };
        button.Click += (_, _) =>
        {
            CloseWebView();
            _currentSection = section;
            try { _body.Content = build(); }
            catch (Exception ex) { _body.Content = Card("Не удалось открыть раздел", ex.Message); }
        };
        sidebar.Children.Add(button);
    }

    private void CloseWebView()
    {
        if (_activeWebView is null) return;
        try { _activeWebView.Close(); } catch { }
        _activeWebView = null;
    }

    private StackPanel NewPage(string title, string subtitle)
    {
        var stack = new StackPanel { Spacing = 18, Margin = new Thickness(36) };
        stack.Children.Add(new TextBlock { Text = title, FontSize = 32, FontWeight = FontWeights.SemiBold, Foreground = new SolidColorBrush(Color.FromArgb(255, 255, 255, 255)) });
        stack.Children.Add(new TextBlock { Text = subtitle, FontSize = 15, Foreground = MutedBrush, TextWrapping = TextWrapping.Wrap, MaxWidth = 900 });
        return stack;
    }

    private Border Card(string title, string description)
    {
        var content = new StackPanel { Spacing = 10 };
        content.Children.Add(new TextBlock { Text = title, FontSize = 20, FontWeight = FontWeights.SemiBold, Foreground = new SolidColorBrush(Color.FromArgb(255, 255, 255, 255)) });
        content.Children.Add(new TextBlock { Text = description, Foreground = MutedBrush, TextWrapping = TextWrapping.Wrap });
        return new Border { Background = CardBrush, CornerRadius = new CornerRadius(16), Padding = new Thickness(22), Child = content, MaxWidth = 900, HorizontalAlignment = HorizontalAlignment.Stretch };
    }

    private UIElement BuildRecent()
    {
        var page = NewPage("Недавние", "История звонков, совершённых через FaceTime for Windows.");
        page.Children.Add(Card("История пока не подключена", "В этой версии можно связать iPhone и синхронизировать контакты. Историю системных FaceTime-звонков Apple не открывает сторонним приложениям."));
        return page;
    }

    private UIElement BuildSimplePage(string title, string subtitle)
    {
        var page = NewPage(title, subtitle);
        page.Children.Add(Card("Пока пусто", "Избранное будет доступно после синхронизации контактов."));
        return page;
    }

    private UIElement BuildContacts()
    {
        var page = NewPage("Контакты", "Контакты с iPhone передаются только после разрешения на iPhone Companion.");
        var contacts = _bridge.Contacts;
        if (contacts.Count == 0)
        {
            page.Children.Add(Card("iPhone пока не подключён", "Откройте раздел «Подключить iPhone», отсканируйте QR-код приложением FaceTime Companion и разрешите доступ к контактам."));
            return page;
        }
        page.Children.Add(new TextBlock { Text = $"Синхронизировано контактов: {contacts.Count}", Foreground = MutedBrush });
        foreach (var contact in contacts)
        {
            var content = new StackPanel { Spacing = 8 };
            content.Children.Add(new TextBlock { Text = contact.Name, FontSize = 18, FontWeight = FontWeights.SemiBold, Foreground = new SolidColorBrush(Color.FromArgb(255, 255, 255, 255)) });
            var address = contact.Phones.FirstOrDefault() ?? contact.Emails.FirstOrDefault();
            content.Children.Add(new TextBlock { Text = address ?? "Нет номера или email", Foreground = MutedBrush });
            if (!string.IsNullOrWhiteSpace(address))
            {
                var actions = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 8 };
                var audio = new Button { Content = "Аудио" };
                var video = new Button { Content = "Видео" };
                var result = new TextBlock { Foreground = MutedBrush, VerticalAlignment = VerticalAlignment.Center };
                audio.Click += async (_, _) => await TriggerCallAsync(address, "audio", result);
                video.Click += async (_, _) => await TriggerCallAsync(address, "video", result);
                actions.Children.Add(audio); actions.Children.Add(video); actions.Children.Add(result);
                content.Children.Add(actions);
            }
            page.Children.Add(new Border { Background = CardBrush, CornerRadius = new CornerRadius(14), Padding = new Thickness(18), Margin = new Thickness(0, 0, 0, 8), Child = content, MaxWidth = 900 });
        }
        return page;
    }

    private UIElement BuildPairing()
    {
        var page = NewPage("Подключить iPhone", "Откройте FaceTime Companion на iPhone. Оба устройства должны быть подключены к одной сети Wi-Fi.");
        var qr = new Image { Width = 250, Height = 250, Stretch = Stretch.Uniform, HorizontalAlignment = HorizontalAlignment.Left };
        var status = new TextBlock { Text = "Запускаем защищённый канал сопряжения…", Foreground = MutedBrush, TextWrapping = TextWrapping.Wrap, MaxWidth = 650 };
        page.Children.Add(qr); page.Children.Add(status);
        page.Children.Add(Card("Безопасность соединения", "QR-код содержит одноразовый секрет и отпечаток TLS-сертификата. Пароль Apple ID не передаётся и не сохраняется."));
        _ = InitializePairingAsync(qr, status);
        return page;
    }

    private async Task InitializePairingAsync(Image qr, TextBlock status)
    {
        try
        {
            await _bridge.StartAsync();
            using var generator = new QRCodeGenerator();
            using var data = generator.CreateQrCode(_bridge.CreatePairingPayload(), QRCodeGenerator.ECCLevel.Q);
            var png = new PngByteQRCode(data).GetGraphic(8);
            var directory = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "FaceTimeForWindows");
            Directory.CreateDirectory(directory);
            var path = Path.Combine(directory, "pairing.png");
            File.WriteAllBytes(path, png);
            qr.Source = new BitmapImage(new Uri(path, UriKind.Absolute));
            status.Text = $"Отсканируйте QR-код в Companion. Компьютер: {_bridge.LocalAddress}:{_bridge.Port}";
        }
        catch (Exception ex) { status.Text = $"Не удалось запустить сопряжение: {ex.Message}"; }
    }

    private UIElement BuildNewCall()
    {
        var page = NewPage("Новый звонок", "Введите номер телефона или FaceTime email. Команда будет передана на подключённый iPhone.");
        var target = new TextBox { PlaceholderText = "Номер телефона или email", Width = 440, HorizontalAlignment = HorizontalAlignment.Left };
        var status = new TextBlock { Text = "Сначала подключите iPhone и оставьте Companion открытым на экране.", Foreground = MutedBrush, TextWrapping = TextWrapping.Wrap, MaxWidth = 650 };
        var buttons = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 12 };
        var audio = new Button { Content = "Аудиозвонок" };
        var video = new Button { Content = "Видеозвонок" };
        audio.Click += async (_, _) => await TriggerCallAsync(target.Text, "audio", status);
        video.Click += async (_, _) => await TriggerCallAsync(target.Text, "video", status);
        buttons.Children.Add(audio); buttons.Children.Add(video);
        page.Children.Add(target); page.Children.Add(buttons); page.Children.Add(status);
        return page;
    }

    private async Task TriggerCallAsync(string address, string kind, TextBlock status)
    {
        address = address.Trim();
        if (!IsValidFaceTimeAddress(address)) { status.Text = "Введите корректный номер телефона или email."; return; }
        var sent = await _bridge.SendCallAsync(address, kind);
        status.Text = sent
            ? "Команда передана iPhone. FaceTime должен открыться на телефоне."
            : "iPhone не подключён. Откройте Companion на iPhone и оставьте приложение активным.";
    }

    private static bool IsValidFaceTimeAddress(string address)
    {
        if (string.IsNullOrWhiteSpace(address)) return false;
        if (address.Contains('@')) return MailAddress.TryCreate(address, out var mail) && mail.Address == address;
        var allowed = address.All(c => char.IsDigit(c) || "+()-. ".Contains(c));
        var digits = address.Count(char.IsDigit);
        return allowed && digits >= 6 && digits <= 18;
    }

    private UIElement BuildFaceTimeWeb()
    {
        var page = NewPage("FaceTime-ссылки", "Вставьте официальную ссылку приглашения Apple FaceTime. Веб-режим встроен в окно приложения; поддержка WebView2 должна быть проверена на реальном вызове.");
        var input = new TextBox { PlaceholderText = "https://facetime.apple.com/...", Width = 560, HorizontalAlignment = HorizontalAlignment.Left };
        var status = new TextBlock { Text = "Только официальные ссылки facetime.apple.com.", Foreground = MutedBrush, TextWrapping = TextWrapping.Wrap };
        var browser = new WebView2 { Height = 520, MinWidth = 640 }; _activeWebView = browser;
        var open = new Button { Content = "Открыть FaceTime" };
        open.Click += async (_, _) =>
        {
            if (!Uri.TryCreate(input.Text.Trim(), UriKind.Absolute, out var uri) || uri.Scheme != "https" || uri.Host != "facetime.apple.com" || !uri.IsDefaultPort || !string.IsNullOrEmpty(uri.UserInfo))
            { status.Text = "Введите действительную ссылку https://facetime.apple.com/..."; return; }
            try
            {
                await browser.EnsureCoreWebView2Async();
                browser.CoreWebView2.Settings.AreDefaultContextMenusEnabled = false;
                browser.CoreWebView2.Settings.AreDevToolsEnabled = false;
                browser.Source = uri;
                status.Text = "Ссылка загружена во встроенном окне. Если Apple ограничивает WebView2, подключение может не пройти.";
            }
            catch (Exception ex) { status.Text = $"Не удалось открыть встроенный FaceTime: {ex.Message}"; }
        };
        page.Children.Add(input); page.Children.Add(open); page.Children.Add(status); page.Children.Add(browser);
        return page;
    }

    private UIElement BuildSettings()
    {
        var page = NewPage("Настройки", "Параметры приложения FaceTime for Windows.");
        page.Children.Add(Card("Безопасность", "Не вводите Apple ID, пароль или коды двухфакторной аутентификации в стороннее приложение."));
        page.Children.Add(Card("Подключение", "iPhone Companion должен оставаться открытым на экране, чтобы Windows могла передать команду запуска FaceTime. В фоне iOS может приостановить соединение."));
        page.Children.Add(Card("История звонков", "Системную историю FaceTime нельзя прочитать через публичный API. Приложение сможет хранить историю только собственных инициированных вызовов."));
        return page;
    }
}