using System.Globalization;
using Lumo.Core;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Windows.Devices.Geolocation;

namespace Lumo.UI;

static class LocationCard
{
    const string Live = "Геопозиция в реальном времени\nlumo://live-location/";
    const string Point = "https://maps.apple.com/?ll=";
    static readonly Dictionary<string, CancellationTokenSource> active = new();
    static bool busy;

    public static void Halt()
    {
        foreach (var token in active.Values) token.Cancel();
        active.Clear();
    }

    static async Task Stop(string id)
    {
        if (active.Remove(id, out var token)) token.Cancel();
        try
        {
            if ((await Api.Rpc("lm_live_location_stop", J.O(("p_id", id))))?.GetValue<bool>() == true) return;
        }
        catch { }
        Store.Say("Сервер не подтвердил остановку трансляции");
    }

    public static async Task Share(string chat)
    {
        if (busy || Store.MyId is not string me || Store.Demo) return;
        var target = Store.Chat(chat);
        if (target == null) return;
        busy = true;
        string? pending = null;
        try
        {
            var canStream = !target.IsChannel && !target.PeerBot && (!target.IsPrivate || target.PeerId != null);
            var choice = await new Sheet
            {
                Title = "Геопозиция",
                Content = T.Txt("Получатель · " + target.DisplayName + (canStream ?
                    "\n\nТрансляция обновляет координаты 15 минут, пока Люмо открыт. Остановить её можно в сообщении." : "")),
                PrimaryButtonText = "Отправить точку", SecondaryButtonText = canStream ? "В эфир на 15 мин" : "",
                CloseButtonText = "Отмена", Width = 510
            }.ShowAsync();
            if (choice == ContentDialogResult.None || me != Store.MyId) return;
            if (await Geolocator.RequestAccessAsync() != GeolocationAccessStatus.Allowed)
            {
                Store.Say("Разрешите доступ к местоположению в параметрах Windows");
                return;
            }
            var locator = new Geolocator { DesiredAccuracy = PositionAccuracy.High };
            var position = await locator.GetGeopositionAsync(TimeSpan.FromSeconds(10), TimeSpan.FromSeconds(25));
            if (me != Store.MyId || Store.OpenChatId != chat) return;
            var point = position.Coordinate.Point.Position;
            if (choice == ContentDialogResult.Primary)
            {
                var coords = FormattableString.Invariant($"{point.Latitude:F6},{point.Longitude:F6}");
                await Store.Send(chat, "text", "📍 Геопозиция\n" + Point + coords);
                return;
            }
            var result = await Api.Rpc("lm_live_location_start", J.O(("p_chat", chat), ("p_minutes", 15)));
            if (!Guid.TryParse(result?.GetValue<string>(), out var key)) throw new InvalidOperationException();
            pending = key.ToString();
            if (me != Store.MyId || Store.OpenChatId != chat || !await Store.Send(chat, "text", Live + pending) || me != Store.MyId) return;
            var source = new CancellationTokenSource(TimeSpan.FromMinutes(15));
            active[pending] = source;
            _ = Broadcast(locator, position, pending, me, source);
            pending = null;
        }
        catch { Store.Say("Не удалось поделиться геопозицией"); }
        finally
        {
            busy = false;
            if (pending != null && Store.MyId == me) await Stop(pending);
        }
    }

    static async Task Broadcast(Geolocator locator, Geoposition pos, string id, string me, CancellationTokenSource source)
    {
        try
        {
            while (!source.IsCancellationRequested && Store.MyId == me)
            {
                var p = pos.Coordinate.Point.Position;
                var reply = await Api.Rpc("lm_live_location_update", J.O(("p_id", id), ("p_lat", p.Latitude),
                    ("p_lng", p.Longitude), ("p_accuracy", pos.Coordinate.Accuracy)));
                if (reply?.GetValue<bool>() != true) break;
                await Task.Delay(15000, source.Token);
                pos = await locator.GetGeopositionAsync(TimeSpan.FromSeconds(10), TimeSpan.FromSeconds(25));
            }
        }
        catch (OperationCanceledException) { }
        catch { if (!source.IsCancellationRequested) Store.Say("Передача геопозиции прервана"); }
        finally
        {
            if (active.ContainsKey(id) && Store.MyId == me) await Stop(id);
            source.Dispose();
        }
    }

    public static FrameworkElement? Make(Message m)
    {
        if (m.Body is not string body) return null;
        string? id = null;
        double lat = 0, lng = 0;
        if (body.StartsWith(Live) && Guid.TryParse(body[Live.Length..], out var key)) id = key.ToString();
        else
        {
            var line = body.Split('\n').Last();
            if (!body.StartsWith("📍 ") || !line.StartsWith(Point)) return null;
            var parts = line[Point.Length..].Split(',');
            if (parts.Length != 2 || !double.TryParse(parts[0], NumberStyles.Float, CultureInfo.InvariantCulture, out lat)
                || !double.TryParse(parts[1], NumberStyles.Float, CultureInfo.InvariantCulture, out lng)
                || !(Math.Abs(lat) <= 90 && Math.Abs(lng) <= 180)) return null;
        }
        var card = new StackPanel { Spacing = 6, MaxWidth = 250 };
        card.Children.Add(T.Txt(id == null ? body.Split('\n')[0] : "Геопозиция в реальном времени", 14, T.White, true, 2));
        var status = T.Txt("", 12, T.White);
        var map = new Button { Content = "Открыть в Яндекс Картах", IsEnabled = id == null };
        map.Click += async (_, _) =>
        {
            try { await Windows.System.Launcher.LaunchUriAsync(new Uri(FormattableString.Invariant($"https://yandex.ru/maps/?pt={lng:F6},{lat:F6}&z=16"))); }
            catch { Store.Say("Не удалось открыть карту"); }
        };
        if (id == null) { card.Children.Add(map); return card; }
        card.Children.Add(status);
        card.Children.Add(map);
        var stop = new Button { Content = "Остановить трансляцию", Visibility = Visibility.Collapsed };
        card.Children.Add(stop);
        CancellationTokenSource? poll = null;
        stop.Click += async (_, _) =>
        {
            stop.IsEnabled = false;
            await Stop(id);
            stop.IsEnabled = true;
        };
        card.Unloaded += (_, _) => poll?.Cancel();
        card.Loaded += async (_, _) =>
        {
            poll?.Cancel();
            using var lifetime = new CancellationTokenSource();
            poll = lifetime;
            var account = Store.MyId;
            try
            {
                while (!lifetime.IsCancellationRequested && Store.MyId == account)
                {
                    try
                    {
                        var row = await Api.Rpc("lm_live_location_read", J.O(("p_id", id), ("p_chat", m.ChatId)));
                        if (lifetime.IsCancellationRequested || account != Store.MyId) return;
                        var live = row.Bool("active");
                        stop.Visibility = live && m.SenderId == account ? Visibility.Visible : Visibility.Collapsed;
                        map.IsEnabled = false;
                        status.Text = row == null ? "Нет доступа" : "Трансляция завершена";
                        if (!live) break;
                        status.Text = "Ожидание координат";
                        if (row.Dbl("lat") is double a && row.Dbl("lng") is double b && Math.Abs(a) <= 90 && Math.Abs(b) <= 180)
                        {
                            lat = a; lng = b; map.IsEnabled = true;
                            status.Text = "Обновлено " + row.Date("updated_at")?.ToLocalTime().ToString("HH:mm:ss");
                        }
                    }
                    catch { if (!lifetime.IsCancellationRequested) { status.Text = "Нет связи"; map.IsEnabled = false; } }
                    await Task.Delay(8000, lifetime.Token);
                }
            }
            catch (OperationCanceledException) { }
            finally { if (poll == lifetime) poll = null; }
        };
        return card;
    }
}
