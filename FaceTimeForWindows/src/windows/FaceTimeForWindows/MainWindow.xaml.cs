using Windows.UI;
using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Media;

namespace FaceTimeForWindows;

public sealed class MainWindow : Window
{
    private static readonly SolidColorBrush CardBrush = new(Color.FromArgb(255, 27, 29, 34));
    private static readonly SolidColorBrush MutedBrush = new(Color.FromArgb(255, 161, 161, 170));

    private readonly ContentControl _body = new()
    {
        HorizontalContentAlignment = HorizontalAlignment.Stretch,
        VerticalContentAlignment = VerticalAlignment.Stretch
    };

    private WebView2? _activeWebView;

    public MainWindow()
    {
        Title = "FaceTime for Windows — 0.1.2";
        var layout = new Grid { Background = new SolidColorBrush(Color.FromArgb(255, 16, 17, 20)), RequestedTheme = ElementTheme.Dark };
        layout.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(252) });
        layout.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        var sidebar = new StackPanel { Spacing = 8, Padding = new Thickness(18, 24, 18, 18), Background = CardBrush };
        sidebar.Children.Add(new TextBlock { Text = "FaceTime", FontSize = 25, FontWeight = FontWeights.SemiBold, Margin = new Thickness(10, 0, 0, 18) });
        AddNavigation(sidebar, "Недавние", BuildRecent);
        AddNavigation(sidebar, "Избранное", () => BuildSimplePage("Избранное", "Здесь будут контакты, которым вы звоните чаще всего."));
        AddNavigation(sidebar, "Контакты", BuildContacts);
        AddNavigation(sidebar, "Новый звонок", BuildNewCall);
        AddNavigation(sidebar, "FaceTime-ссылки", BuildFaceTimeWeb);
        AddNavigation(sidebar, "Подключить iPhone", BuildPairing);
        AddNavigation(sidebar, "Настройки", BuildSettings);
        sidebar.Children.Add(new TextBlock { Text = "Неофициальный клиент · 0.1.2", Foreground = MutedBrush, FontSize = 11, TextWrapping = TextWrapping.Wrap, Margin = new Thickness(8, 24, 0, 0) });
        Grid.SetColumn(sidebar, 0);
        var scroll = new ScrollViewer { Content = _body, VerticalScrollBarVisibility = ScrollBarVisibility.Auto, HorizontalScrollBarVisibility = ScrollBarVisibility.Auto };
        Grid.SetColumn(scroll, 1);
        layout.Children.Add(sidebar);
        layout.Children.Add(scroll);
        _body.Content = BuildRecent();
        Content = layout;
        Closed += (_, _) => CloseWebView();
    }

    private void AddNavigation(StackPanel sidebar, string label, Func<UIElement> build)
    {
        var button = new Button { Content = label, HorizontalAlignment = HorizontalAlignment.Stretch, HorizontalContentAlignment = HorizontalAlignment.Left, Padding = new Thickness(12, 10, 12, 10) };
        button.Click += (_, _) =>
        {
            CloseWebView();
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
        page.Children.Add(Card("Пока нет звонков", "Подключите iPhone, чтобы настроить запуск настоящих FaceTime-вызовов. История с самого iPhone не доступна сторонним приложениям через публичный API Apple."));
        return page;
    }

    private UIElement BuildSimplePage(string title, string subtitle)
    {
        var page = NewPage(title, subtitle);
        page.Children.Add(Card("Пока пусто", "После подключения iPhone и настройки синхронизации здесь появятся ваши данные."));
        return page;
    }

    private UIElement BuildContacts()
    {
        var page = NewPage("Контакты", "Контакты будут передаваться с iPhone после установки Companion и выдачи разрешения на доступ.");
        page.Children.Add(Card("iPhone пока не подключён", "Синхронизация контактов ещё не активна в этой сборке."));
        return page;
    }

    private UIElement BuildPairing()
    {
        var page = NewPage("Подключить iPhone", "Сопряжение будет использовать одноразовый код и защищённое соединение.");
        page.Children.Add(Card("Подготовка сопряжения", "Для реального подключения необходимо развернуть bridge-сервер и установить iPhone Companion. Серверные адреса и ключи Apple не запрашиваются в этом приложении."));
        return page;
    }

    private UIElement BuildNewCall()
    {
        var page = NewPage("Новый звонок", "Выберите контакт с iPhone или введите номер / FaceTime email.");
        var target = new TextBox { PlaceholderText = "Номер телефона или email", Width = 440, HorizontalAlignment = HorizontalAlignment.Left };
        var status = new TextBlock { Text = "Вызов пока не отправлен: сначала необходимо подключить iPhone Companion.", Foreground = MutedBrush, TextWrapping = TextWrapping.Wrap, MaxWidth = 620 };
        var buttons = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 12 };
        var audio = new Button { Content = "Аудиозвонок" };
        var video = new Button { Content = "Видеозвонок" };
        audio.Click += (_, _) => status.Text = "Вызов не отправлен. Подключение iPhone Companion ещё не настроено.";
        video.Click += (_, _) => status.Text = "Вызов не отправлен. Подключение iPhone Companion ещё не настроено.";
        buttons.Children.Add(audio);
        buttons.Children.Add(video);
        page.Children.Add(target);
        page.Children.Add(buttons);
        page.Children.Add(status);
        return page;
    }

    private UIElement BuildFaceTimeWeb()
    {
        var page = NewPage("FaceTime-ссылки", "Вставьте официальную ссылку приглашения Apple FaceTime. Веб-режим встроен в окно приложения; поддержка WebView2 должна быть проверена на реальном вызове.");
        var input = new TextBox { PlaceholderText = "https://facetime.apple.com/...", Width = 560, HorizontalAlignment = HorizontalAlignment.Left };
        var status = new TextBlock { Text = "Только официальные ссылки facetime.apple.com.", Foreground = MutedBrush, TextWrapping = TextWrapping.Wrap };
        var browser = new WebView2 { Height = 520, MinWidth = 640 };
        _activeWebView = browser;
        var open = new Button { Content = "Открыть FaceTime" };
        open.Click += async (_, _) =>
        {
            if (!Uri.TryCreate(input.Text.Trim(), UriKind.Absolute, out var uri) || uri.Scheme != "https" || uri.Host != "facetime.apple.com" || !uri.IsDefaultPort || !string.IsNullOrEmpty(uri.UserInfo))
            {
                status.Text = "Введите действительную ссылку https://facetime.apple.com/...";
                return;
            }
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
        page.Children.Add(input);
        page.Children.Add(open);
        page.Children.Add(status);
        page.Children.Add(browser);
        return page;
    }

    private UIElement BuildSettings()
    {
        var page = NewPage("Настройки", "Параметры приложения FaceTime for Windows.");
        page.Children.Add(Card("Безопасность", "Не вводите Apple ID, пароль или коды двухфакторной аутентификации в стороннее приложение. Авторизация Apple остаётся на доверенном устройстве."));
        page.Children.Add(Card("Состояние сборки", "Ранняя Windows-сборка интерфейса. Сопряжение с iPhone и запуск нативных вызовов Apple ещё требуют отдельной интеграции и тестирования."));
        return page;
    }
}