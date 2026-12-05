using Lumo.Core;
using System.Text.Json.Nodes;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Media;

namespace Lumo.UI;

// Seasonal renderer removed. This compatibility facade only maintains the
// existing ordinary remote color palette and cannot activate a seasonal theme.
public static class Vice
{
    public static event Action? Changed;
    public const bool Available = false, On = false, Generic = false, Off = true;
    public const string Title = "", Description = "";
    public static JsonNode? Design => null;
    public static string? ImageUrl(string slot) => null;
    public static uint ColorValue(string key, uint fallback) => fallback;
    public static void SetOff(bool value) { }
    static string? signature;
    static bool refreshing;

    public static async Task Refresh()
    {
        if (refreshing) return;
        refreshing = true;
        try
        {
            // Old cached values are never read by this client.
            if (!string.IsNullOrEmpty(Prefs.Get("vice_id"))) Prefs.Set("vice_id", "");
            if (!string.IsNullOrEmpty(Prefs.Get("vice_until"))) Prefs.Set("vice_until", "");
            if (Prefs.Get("remote_event") != "{}") Prefs.Set("remote_event", "{}");
            var o = await Api.Rpc("lm_get_config");
            if (o == null) return;
            var palette = o.Get("look").Get("palette").Get("dark");
            var paletteText = palette?.ToJsonString() ?? "{}";
            if (Prefs.Get("remote_palette") != paletteText) Prefs.Set("remote_palette", paletteText);
            if (signature == paletteText) return;
            signature = paletteText;
            T.ApplyRemotePalette(palette);
            Changed?.Invoke();
        }
        catch (Exception ex) { App.Log("remote palette: " + ex.Message); }
        finally { refreshing = false; }
    }

    public static Brush OutBrush => T.Accent;
    public static FontFamily TitleFont => new("Segoe UI");
    public static UIElement Art(string slot, double? height = null) => new Grid { IsHitTestVisible = false };
    public static UIElement Sky() => Art("header");
    public static UIElement NightWall() => Art("wall");
    public static UIElement Plaque(string text) => T.Txt(text, 13, T.Muted);
    public static JsonObject CallDesign() => new() { ["legacy"] = false, ["active"] = false, ["image"] = null, ["bg"] = "#101A32", ["end"] = "#243B59", ["accent"] = "#7C5CFF" };
}
