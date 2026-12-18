using System.Diagnostics;
using System.Net;
using System.Net.NetworkInformation;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json.Nodes;

namespace Lumo.Core;

public static class Net
{
    public sealed class Route(string address, WebProxy? proxy = null, string? media = null)
    {
        public string? Media { get; } = media;
        public string Address { get; } = address;
        public WebProxy? Proxy { get; } = proxy;
        public HttpClient Client { get; } = new(new SocketsHttpHandler
        {
            Proxy = proxy, ConnectTimeout = TimeSpan.FromSeconds(12),
            PooledConnectionLifetime = TimeSpan.FromMinutes(5),
            AutomaticDecompression = DecompressionMethods.All
        }) { Timeout = TimeSpan.FromMinutes(5) };

        public string Url(string url)
        {
            foreach (var root in new[] { Config.SUPABASE, Config.PROXY })
                if (url.StartsWith(root + "/", StringComparison.OrdinalIgnoreCase))
                    return Address + url[root.Length..];
            return url;
        }
    }

    static readonly Route direct = new(Config.SUPABASE), mirror = new(Config.PROXY);
    static volatile Route current = Prefs.Get("net_base") == Config.PROXY ? mirror : direct;
    public static Route Current => current;
    public static string Base => current.Address;
    public static string? Px(string? url) => url == null ? null : current.Url(url);
    public static string MediaUrl(string url)
    {
        var route = current;
        var real = route.Url(url);
        return route.Media != null && real.StartsWith(Config.SUPABASE + "/storage/v1/object/public/", StringComparison.Ordinal)
            ? route.Media + real[Config.SUPABASE.Length..] : real;
    }
    public static event Action? Changed;
    static readonly object gate = new();
    static Task? picking;
    static long lastPick;
    static Process? helper;
    static Route? tunnel;
    static volatile bool available;
    public static string Status => !available ? "Соединение не проверено" :
        current.Proxy != null ? "Защищённый узел Люмо" :
        current == mirror ? "Зеркало Люмо" : "Прямое подключение";

    static Net()
    {
        NetworkChange.NetworkAddressChanged += (_, _) => { _ = Pick(true); };
    }

    public static Task Pick(bool force = false)
    {
        lock (gate)
        {
            if (picking is { IsCompleted: false }) return picking;
            if (!force && available && Environment.TickCount64 - lastPick < 20000)
                return Task.CompletedTask;
            lastPick = Environment.TickCount64;
            return picking = Task.Run(Choose);
        }
    }

    static async Task<bool> Ok(Route route)
    {
        try
        {
            using var timeout = new CancellationTokenSource(TimeSpan.FromSeconds(route.Proxy == null ? 8 : 12));
            using var rq = new HttpRequestMessage(HttpMethod.Get, route.Address + "/functions/v1/lumo/ping?kb=48");
            rq.Headers.TryAddWithoutValidation("apikey", Config.ANON);
            rq.Headers.TryAddWithoutValidation("Authorization", "Bearer " + Config.ANON);
            using var r = await route.Client.SendAsync(rq, timeout.Token);
            if (r.StatusCode != HttpStatusCode.OK) return false;
            var bytes = await r.Content.ReadAsByteArrayAsync(timeout.Token);
            return bytes.Length == 49152 && bytes.All(b => b == 120);
        }
        catch { return false; }
    }

    static async Task<Route?> CheckTunnel()
    {
        try
        {
            if (helper == null || helper.HasExited || tunnel == null)
            {
                helper?.Dispose();
                tunnel = null;
                var password = Convert.ToHexString(RandomNumberGenerator.GetBytes(32));
                var mediaKey = Convert.ToHexString(RandomNumberGenerator.GetBytes(32));
                var info = new ProcessStartInfo(Path.Combine(AppContext.BaseDirectory, "LumoTunnel.exe"))
                {
                    UseShellExecute = false, CreateNoWindow = true,
                    RedirectStandardInput = true, RedirectStandardOutput = true,
                    StandardInputEncoding = new UTF8Encoding(false)
                };
                helper = Process.Start(info)!;
                helper.Exited += (_, _) => { if (current.Proxy != null) _ = Pick(true); };
                helper.EnableRaisingEvents = true;
                using var timeout = new CancellationTokenSource(6000);
                var nodes = Prefs.GetSecret("tunnel_nodes") ?? "[]";
                var payload = new JsonObject { ["Password"] = password, ["MediaKey"] = mediaKey, ["Nodes"] = JsonNode.Parse(nodes) };
                await helper.StandardInput.WriteLineAsync(payload.ToJsonString().AsMemory(), timeout.Token);
                await helper.StandardInput.FlushAsync(timeout.Token);
                var line = await helper.StandardOutput.ReadLineAsync(timeout.Token);
                var ports = line?.Split(' ');
                if (ports?.Length != 2 || !ushort.TryParse(ports[0], out var port) || port == 0 ||
                    !ushort.TryParse(ports[1], out var mediaPort) || mediaPort == 0) throw new IOException();
                tunnel = new Route(Config.SUPABASE, new WebProxy($"socks5://127.0.0.1:{port}")
                {
                    Credentials = new NetworkCredential("lumo", password)
                }, $"http://127.0.0.1:{mediaPort}/{mediaKey}");
            }
            if (await Ok(tunnel)) return tunnel;
        }
        catch
        {
            try { helper?.Kill(); } catch { }
            Prefs.Remove("tunnel_nodes");
        }
        return null;
    }

    static void Select(Route route)
    {
        bool changed = route != current;
        current = route;
        available = true;
        if (changed) Prefs.Set("net_base", route.Address);
        Realtime.Post(() =>
        {
            if (changed) Realtime.ChangeRoute();
            Changed?.Invoke();
        });
    }

    static async Task Choose()
    {
        var secure = CheckTunnel();
        var a = Ok(direct);
        var p = Ok(mirror);
        var grace = Task.Delay(1800);
        var pending = new List<Task> { secure, a, p, grace };
        Route? fallback = null;
        while (pending.Count > 0)
        {
            var done = await Task.WhenAny(pending);
            pending.Remove(done);
            if (secure.IsCompletedSuccessfully && secure.Result != null)
            {
                Select(secure.Result);
                return;
            }
            if (done == p && p.Result) fallback = mirror;
            if (done == a && a.Result) fallback ??= direct;
            if (fallback != null && (grace.IsCompleted || secure.IsCompleted))
            {
                if (current != fallback || !available) Select(fallback);
                if (secure.IsCompleted && (fallback == mirror || p.IsCompleted && !pending.Contains(p))) return;
            }
        }
        if (fallback == null)
        {
            available = false;
            Realtime.Post(() => Changed?.Invoke());
        }
    }

    public static async Task RefreshNodes()
    {
        try
        {
            var result = await Api.Raw("GET", "/functions/v1/lumo-nodes");
            if (result?["nodes"] is JsonArray nodes && nodes.Count <= 256)
                Prefs.SetSecret("tunnel_nodes", nodes.ToJsonString());
        }
        catch { }
    }
}
