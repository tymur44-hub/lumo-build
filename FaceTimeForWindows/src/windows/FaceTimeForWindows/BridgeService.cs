using System.Collections.Concurrent;
using System.Net;
using System.Net.Sockets;
using System.Net.WebSockets;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using System.Text;
using System.Text.Json;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Server.Kestrel.Https;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace FaceTimeForWindows;

public sealed record BridgeContact(string Id, string Name, string[] Phones, string[] Emails);
public sealed record BridgeCallCommand(string Type, string Kind, string Address);

public sealed class BridgeService : IAsyncDisposable
{
    private readonly ConcurrentDictionary<Guid, WebSocket> _clients = new();
    private readonly object _contactsLock = new();
    private List<BridgeContact> _contacts = new();
    private WebApplication? _app;
    private X509Certificate2? _certificate;
    private byte[] _tokenBytes = Array.Empty<byte>();

    public string LocalAddress { get; private set; } = "127.0.0.1";
    public int Port { get; private set; }
    public string Token { get; private set; } = "";
    public string Fingerprint { get; private set; } = "";
    public bool IsRunning { get; private set; }
    public event Action<IReadOnlyList<BridgeContact>>? ContactsUpdated;
    public IReadOnlyList<BridgeContact> Contacts { get { lock (_contactsLock) return _contacts.ToArray(); } }

    public string CreatePairingPayload()
    {
        if (!IsRunning) throw new InvalidOperationException("The iPhone bridge has not started.");
        return JsonSerializer.Serialize(new { baseUrl = $"https://{LocalAddress}:{Port}/", token = Token, fingerprint = Fingerprint });
    }

    public async Task StartAsync()
    {
        if (IsRunning) return;
        LocalAddress = GetLocalIPv4();
        if (IPAddress.TryParse(LocalAddress, out var ip) && IPAddress.IsLoopback(ip))
            throw new InvalidOperationException("Подключите компьютер и iPhone к одной сети Wi-Fi.");
        Port = GetAvailablePort();
        _tokenBytes = RandomNumberGenerator.GetBytes(32);
        Token = Convert.ToHexString(_tokenBytes).ToLowerInvariant();
        _certificate = CreateCertificate(IPAddress.Parse(LocalAddress));
        Fingerprint = Convert.ToHexString(SHA256.HashData(_certificate.RawData)).ToLowerInvariant();

        var builder = WebApplication.CreateBuilder(new WebApplicationOptions { ContentRootPath = AppContext.BaseDirectory, EnvironmentName = Environments.Production });
        builder.Logging.ClearProviders();
        builder.WebHost.ConfigureKestrel(options => options.ListenAnyIP(Port, listen => listen.UseHttps(_certificate)));
        _app = builder.Build();
        _app.UseWebSockets();
        _app.MapPost("/api/contacts", async context =>
        {
            if (!IsAuthorized(context)) { context.Response.StatusCode = 401; return; }
            try
            {
                var incoming = await JsonSerializer.DeserializeAsync<List<BridgeContact>>(context.Request.Body, new JsonSerializerOptions { PropertyNameCaseInsensitive = true });
                var safe = (incoming ?? new()).Where(x => !string.IsNullOrWhiteSpace(x.Name)).Take(5000).ToList();
                lock (_contactsLock) _contacts = safe;
                ContactsUpdated?.Invoke(Contacts);
                await context.Response.WriteAsJsonAsync(new { received = safe.Count });
            }
            catch { context.Response.StatusCode = 400; }
        });
        _app.Map("/api/commands", HandleCommandsAsync);
        await _app.StartAsync();
        IsRunning = true;
    }

    public async Task<bool> SendCallAsync(string address, string kind)
    {
        if (!IsRunning || _clients.IsEmpty) return false;
        var bytes = JsonSerializer.SerializeToUtf8Bytes(new BridgeCallCommand("call", kind, address), new JsonSerializerOptions { PropertyNamingPolicy = JsonNamingPolicy.CamelCase });
        var sent = 0;
        foreach (var item in _clients.ToArray())
        {
            try
            {
                if (item.Value.State != WebSocketState.Open) { _clients.TryRemove(item.Key, out _); continue; }
                await item.Value.SendAsync(new ArraySegment<byte>(bytes), WebSocketMessageType.Text, true, CancellationToken.None);
                sent++;
            }
            catch { _clients.TryRemove(item.Key, out _); }
        }
        return sent > 0;
    }

    private bool IsAuthorized(HttpContext context)
    {
        var supplied = context.Request.Headers["Authorization"].ToString();
        if (supplied.StartsWith("Bearer ", StringComparison.OrdinalIgnoreCase)) supplied = supplied[7..];
        if (string.IsNullOrWhiteSpace(supplied)) supplied = context.Request.Query["token"].ToString();
        var candidate = Encoding.UTF8.GetBytes(supplied);
        return candidate.Length == _tokenBytes.Length && CryptographicOperations.FixedTimeEquals(candidate, _tokenBytes);
    }

    private async Task HandleCommandsAsync(HttpContext context)
    {
        if (!IsAuthorized(context)) { context.Response.StatusCode = 401; return; }
        if (!context.WebSockets.IsWebSocketRequest) { context.Response.StatusCode = 400; return; }
        var socket = await context.WebSockets.AcceptWebSocketAsync();
        var id = Guid.NewGuid();
        _clients[id] = socket;
        try
        {
            var buffer = new byte[256];
            while (socket.State == WebSocketState.Open && !context.RequestAborted.IsCancellationRequested)
            {
                var result = await socket.ReceiveAsync(new ArraySegment<byte>(buffer), context.RequestAborted);
                if (result.MessageType == WebSocketMessageType.Close) break;
            }
        }
        catch { }
        finally
        {
            _clients.TryRemove(id, out _);
            try { if (socket.State == WebSocketState.Open || socket.State == WebSocketState.CloseReceived) await socket.CloseAsync(WebSocketCloseStatus.NormalClosure, "Disconnected", CancellationToken.None); } catch { }
            socket.Dispose();
        }
    }

    private static string GetLocalIPv4()
    {
        try
        {
            using var socket = new Socket(AddressFamily.InterNetwork, SocketType.Dgram, ProtocolType.Udp);
            socket.Connect(new IPEndPoint(IPAddress.Parse("1.1.1.1"), 53));
            return ((IPEndPoint)socket.LocalEndPoint!).Address.ToString();
        }
        catch
        {
            return Dns.GetHostEntry(Dns.GetHostName()).AddressList.FirstOrDefault(x => x.AddressFamily == AddressFamily.InterNetwork && !IPAddress.IsLoopback(x))?.ToString() ?? "127.0.0.1";
        }
    }

    private static int GetAvailablePort()
    {
        var listener = new TcpListener(IPAddress.Any, 0);
        listener.Start();
        var port = ((IPEndPoint)listener.LocalEndpoint).Port;
        listener.Stop();
        return port;
    }

    private static X509Certificate2 CreateCertificate(IPAddress address)
    {
        using var rsa = RSA.Create(2048);
        var request = new CertificateRequest($"CN=FaceTimeForWindows-{address}", rsa, HashAlgorithmName.SHA256, RSASignaturePadding.Pkcs1);
        var san = new SubjectAlternativeNameBuilder();
        san.AddIpAddress(address);
        san.AddDnsName("localhost");
        request.CertificateExtensions.Add(san.Build());
        request.CertificateExtensions.Add(new X509BasicConstraintsExtension(false, false, 0, false));
        request.CertificateExtensions.Add(new X509KeyUsageExtension(X509KeyUsageFlags.DigitalSignature | X509KeyUsageFlags.KeyEncipherment, false));
        request.CertificateExtensions.Add(new X509EnhancedKeyUsageExtension(new OidCollection { new Oid("1.3.6.1.5.5.7.3.1") }, false));
        return request.CreateSelfSigned(DateTimeOffset.UtcNow.AddMinutes(-1), DateTimeOffset.UtcNow.AddDays(7));
    }

    public async ValueTask DisposeAsync()
    {
        foreach (var item in _clients.ToArray())
        {
            try { if (item.Value.State == WebSocketState.Open) await item.Value.CloseAsync(WebSocketCloseStatus.EndpointUnavailable, "Windows app closing", CancellationToken.None); } catch { }
        }
        _clients.Clear();
        if (_app is not null) { try { await _app.StopAsync(); } catch { } await _app.DisposeAsync(); _app = null; }
        _certificate?.Dispose();
        _certificate = null;
        IsRunning = false;
    }
}