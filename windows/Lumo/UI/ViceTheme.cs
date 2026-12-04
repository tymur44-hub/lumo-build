using Lumo.Core;
using System.Text.Json.Nodes;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Markup;
using Microsoft.UI.Xaml.Media;

namespace Lumo.UI;

/// <summary>
/// Временная тема «Vice Nights» (до 1 декабря): закат над океаном, неон, пальмы.
/// Основные формы и оформление Lumo остаются — тема только добавляет краски.
/// Срок задаёт сервер (lm_get_config → look.event), пользователь может отключить её в «Оформлении».
/// </summary>
public static class Vice
{
    public static event Action? Changed;
    static JsonNode? Read(string key) { try { return JsonNode.Parse(Prefs.Get(key) ?? "{}"); } catch { return null; } }
    static JsonNode? Event => Read("remote_event");
    public static JsonNode? Design => Available && Event.Get("design").Int("version") == 1 ? Event.Get("design") : null;
    public static bool Generic => Design != null;
    public static string Title => Event.Str("title") ?? "Vice Nights";
    public static string Description => Event.Str("description") ?? (Generic ? "Временное оформление Lumo" : "Закат, неон и пальмы");
    public static string? ImageUrl(string slot) { var v = Design.Get("images").Str(slot); return Uri.TryCreate(v, UriKind.Absolute, out var u) && u.Scheme == "https" ? u.AbsoluteUri : null; }
    public static uint ColorValue(string key, uint fallback) { var v = Design.Get("colors").Str(key)?.TrimStart('#'); return v != null && v.Length == 6 && uint.TryParse(v, System.Globalization.NumberStyles.HexNumber, null, out var n) ? 0xFF000000u | n : fallback; }
    public static bool Available
    {
        get
        {
            if (Environment.GetEnvironmentVariable("LUMO_DEMO") == "1") return true;   // скриншоты сборки
            if (Prefs.Get("vice_id") != "vice" && Event.Get("design").Int("version") != 1) return false;
            var start = Event.Str("starts_at"); var end = Prefs.Get("vice_until");
            if (!string.IsNullOrEmpty(start) && (!DateTimeOffset.TryParse(start, out var a) || a > DateTimeOffset.UtcNow)) return false;
            return string.IsNullOrEmpty(end) || (DateTimeOffset.TryParse(end, out var u) && u > DateTimeOffset.UtcNow);
        }
    }
    static string OffKey => Prefs.Get("vice_id") is { Length: > 0 } id && id != "vice" ? "event_off_" + id : "vice_off";
    public static bool Off => Prefs.GetBool(OffKey);
    public static bool On => Available && !Off;
    public static void SetOff(bool v) { Prefs.Set(OffKey, v); ApplyPalette(); Changed?.Invoke(); }
    static void ApplyPalette() {
        var p = Read("remote_palette") as JsonObject ?? new JsonObject();
        if (On && Design.Get("palette").Get("dark") is JsonObject e) foreach (var kv in e) p[kv.Key] = kv.Value?.DeepClone();
        T.ApplyRemotePalette(p);
    }
    static string? signature;

    /// <summary>Узнать у сервера, идёт ли тема (запоминается, работает и без сети)</summary>
    public static async Task Refresh()
    {
        try
        {
            var o = await Api.Rpc("lm_get_config");
            var e = o.Get("look").Get("event");
            var eventText = e?.ToJsonString() ?? "{}";
            var paletteText = o.Get("look").Get("palette").Get("dark")?.ToJsonString() ?? "{}";
            if (Prefs.Get("remote_event") != eventText) Prefs.Set("remote_event", eventText);
            if (Prefs.Get("remote_palette") != paletteText) Prefs.Set("remote_palette", paletteText);
            if (Prefs.Get("vice_id") != (e.Str("id") ?? "")) Prefs.Set("vice_id", e.Str("id") ?? "");
            if (Prefs.Get("vice_until") != (e.Str("until") ?? "")) Prefs.Set("vice_until", e.Str("until") ?? "");
            var sig = eventText + paletteText + On;
            if (signature != sig) { signature = sig; ApplyPalette(); Changed?.Invoke(); }
        }
        catch { }
    }

    public static Brush OutBrush => T.Grad(ColorValue("a1", 0xFFFF4F8B), ColorValue("a2", 0xFFFF8A3D));
    static UIElement AuroraArt() {
        var canvas = new Canvas { Width = 800, Height = 600 };
        var bands = new List<Microsoft.UI.Xaml.Shapes.Path>();
        for (int i = 0; i < 32; i++) {
            var p = new Microsoft.UI.Xaml.Shapes.Path { Stroke = T.B(i < 16 ? ColorValue("a1", 0xFF22DDB5) : ColorValue("a2", 0xFF7955EF)), StrokeThickness = 14, Opacity = .055 };
            bands.Add(p); canvas.Children.Add(p);
        }
        for (int j = 0; j < 3; j++) {
            var f = new PathFigure { StartPoint = new Windows.Foundation.Point(0,600), IsClosed = true };
            for (int i = 0; i <= 40; i++) f.Segments.Add(new LineSegment { Point = new Windows.Foundation.Point(i*20, 430+j*48+Math.Sin(i*.35+j)*25) });
            f.Segments.Add(new LineSegment { Point = new Windows.Foundation.Point(800,600) });
            var geo = new PathGeometry(); geo.Figures.Add(f);
            canvas.Children.Add(new Microsoft.UI.Xaml.Shapes.Path { Data = geo, Fill = T.B(j==0 ? 0xFF536D88u : j==1 ? 0xFF253D57u : 0xFF101E35u) });
        }
        var flakes = new List<Microsoft.UI.Xaml.Shapes.Ellipse>();
        for (int i=0;i<65;i++) { var f=new Microsoft.UI.Xaml.Shapes.Ellipse { Width=2+i%4, Height=2+i%4, Fill=T.B(0xFFFFFFFF), Opacity=.42 }; flakes.Add(f); canvas.Children.Add(f); }
        var clock=System.Diagnostics.Stopwatch.StartNew();
        var timer=new DispatcherTimer { Interval=TimeSpan.FromMilliseconds(50) };
        void Frame() {
            double t=clock.Elapsed.TotalSeconds;
            for(int j=0;j<bands.Count;j++) {
                var f=new PathFigure { StartPoint=new Windows.Foundation.Point(0,80+j*3+Math.Sin(t*.32+j/16)*45) };
                for(int i=1;i<=32;i++) f.Segments.Add(new LineSegment { Point=new Windows.Foundation.Point(i*25,80+j*3+Math.Sin(i/32.0*6+t*.32+j/16)*45) });
                var geo=new PathGeometry();geo.Figures.Add(f);bands[j].Data=geo;
            }
            for(int i=0;i<flakes.Count;i++){double x=(i*73.37+Math.Sin(t*.6+i)*12+800)%800; double y=(i*49.7+t*(10+i%6*5))%600; Canvas.SetLeft(flakes[i],x); Canvas.SetTop(flakes[i],y); double edge=Math.Min(1,Math.Min(x/100.0,(800-x)/100.0)); double vertical=Math.Min(1,Math.Min(y/90.0,(600-y)/130.0)); flakes[i].Opacity=.48*edge*vertical;}
        }
        timer.Tick += (_,_) => Frame();
        canvas.Loaded += (_,_) => { Frame(); if(new Windows.UI.ViewManagement.UISettings().AnimationsEnabled) timer.Start(); };
        canvas.Unloaded += (_,_) => timer.Stop();
        var art = new Grid { IsHitTestVisible = false }; art.Children.Add(new Viewbox { Stretch=Stretch.UniformToFill, Child=canvas, IsHitTestVisible=false }); art.Children.Add(new Border { Height=110, VerticalAlignment=VerticalAlignment.Top, Background=new LinearGradientBrush { StartPoint=new Windows.Foundation.Point(0,0), EndPoint=new Windows.Foundation.Point(0,1), GradientStops={ new GradientStop { Color=Windows.UI.Color.FromArgb(255,8,13,32), Offset=0 }, new GradientStop { Color=Windows.UI.Color.FromArgb(150,8,13,32), Offset=.45 }, new GradientStop { Color=Windows.UI.Color.FromArgb(0,8,13,32), Offset=1 } } } }); art.Children.Add(new Border { Height=145, VerticalAlignment=VerticalAlignment.Bottom, Background=new LinearGradientBrush { StartPoint=new Windows.Foundation.Point(0,0), EndPoint=new Windows.Foundation.Point(0,1), GradientStops={ new GradientStop { Color=Windows.UI.Color.FromArgb(0,8,13,32), Offset=0 }, new GradientStop { Color=Windows.UI.Color.FromArgb(170,8,13,32), Offset=.6 }, new GradientStop { Color=Windows.UI.Color.FromArgb(255,8,13,32), Offset=1 } } } }); return art;
    }
    public static UIElement Art(string slot, double? height = null) {
        var g = new Grid { Background = T.Grad(ColorValue("bg", 0xFF101A32), ColorValue("end", 0xFF243B59)), IsHitTestVisible = false };
        if (height is double h) { g.Height = h; g.VerticalAlignment = VerticalAlignment.Top; }
        var url = ImageUrl(slot) ?? ImageUrl("wall");
        if (url != null && T.Bitmap(url, 1600) is { } bitmap) g.Children.Add(new Image { Source = bitmap, Stretch = Stretch.UniformToFill });
        if (Prefs.Get("vice_id") == "aurora") g.Children.Add(AuroraArt());
        return g;
    }
    public static JsonObject CallDesign() => new() { ["legacy"] = On && !Generic, ["active"] = On && Generic, ["image"] = On ? ImageUrl("call") ?? ImageUrl("wall") : null, ["bg"] = "#" + (ColorValue("bg", 0xFF101A32) & 0xFFFFFF).ToString("X6"), ["end"] = "#" + (ColorValue("end", 0xFF243B59) & 0xFFFFFF).ToString("X6"), ["accent"] = "#" + (ColorValue("a1", 0xFF7C5CFF) & 0xFFFFFF).ToString("X6") };
    public static FontFamily TitleFont => new(Generic ? "Segoe UI Variable Display, Segoe UI" : "Bahnschrift SemiBold Condensed, Bahnschrift, Segoe UI");

    const string Ns = "xmlns='http://schemas.microsoft.com/winfx/2006/xaml/presentation'";

    /// <summary>Небо на закате за шапкой списка чатов: солнце, город и пальмы, плавно уходит в фон</summary>
    public static UIElement Sky() => Generic ? Art("header", 230) : Safe(() => (UIElement)XamlReader.Load($@"
<Grid {Ns} Height='230' VerticalAlignment='Top' IsHitTestVisible='False'>
  <Rectangle>
    <Rectangle.Fill>
      <LinearGradientBrush StartPoint='0,0' EndPoint='0,1'>
        <GradientStop Color='#2A0F52' Offset='0'/><GradientStop Color='#8A2C8F' Offset='0.38'/><GradientStop Color='#FF4F8B' Offset='0.66'/>
        <GradientStop Color='#FF9A3D' Offset='0.86'/><GradientStop Color='#FFD36B' Offset='1'/>
      </LinearGradientBrush>
    </Rectangle.Fill>
  </Rectangle>
  <Viewbox Stretch='UniformToFill' VerticalAlignment='Bottom'>
    <Canvas Width='390' Height='230'>
      <Ellipse Canvas.Left='140' Canvas.Top='140' Width='110' Height='110'>
        <Ellipse.Fill><LinearGradientBrush StartPoint='0,0' EndPoint='0,1'><GradientStop Color='#FFE58A' Offset='0'/><GradientStop Color='#FF8A3D' Offset='1'/></LinearGradientBrush></Ellipse.Fill>
      </Ellipse>
      <Rectangle Canvas.Left='140' Canvas.Top='200' Width='110' Height='3' Fill='#D9FF4F8B'/>
      <Rectangle Canvas.Left='140' Canvas.Top='212' Width='110' Height='4' Fill='#D9FF4F8B'/>
      <Path Fill='#1A0B33' Data='M0 230 L0 194 L28 194 L28 176 L46 176 L46 190 L68 190 L68 152 L84 152 L84 190 L118 190 L118 182 L140 182 L140 202 L242 202 L242 160 L256 160 L256 138 L268 138 L268 160 L284 160 L284 186 L322 186 L322 170 L346 170 L346 192 L390 192 L390 230 Z'/>
      <Path Stroke='#120826' StrokeThickness='5' StrokeStartLineCap='Round' StrokeEndLineCap='Round' Data='M40 230 C42 196 44 150 52 112'/>
      <Path Stroke='#120826' StrokeThickness='4.5' StrokeStartLineCap='Round' StrokeEndLineCap='Round' Data='M52 112 C38 104 22 108 10 118 M52 112 C64 100 84 100 96 108 M52 112 C46 96 34 88 22 88 M52 112 C66 112 80 122 86 134 M52 112 C40 118 30 130 28 144'/>
      <Path Stroke='#120826' StrokeThickness='5' StrokeStartLineCap='Round' StrokeEndLineCap='Round' Data='M342 230 C340 200 336 168 328 134'/>
      <Path Stroke='#120826' StrokeThickness='4.5' StrokeStartLineCap='Round' StrokeEndLineCap='Round' Data='M328 134 C316 124 300 126 290 136 M328 134 C340 120 358 120 370 128 M328 134 C322 118 310 110 298 110 M328 134 C342 136 352 146 358 158'/>
    </Canvas>
  </Viewbox>
  <Rectangle Height='80' VerticalAlignment='Bottom'>
    <Rectangle.Fill>
      <LinearGradientBrush StartPoint='0,0' EndPoint='0,1'><GradientStop Color='#0013142A' Offset='0'/><GradientStop Color='#FF13142A' Offset='1'/></LinearGradientBrush>
    </Rectangle.Fill>
  </Rectangle>
</Grid>"));

    /// <summary>Ночная сцена для фона переписки: градиент, неоновая сетка и пальма</summary>
    public static UIElement NightWall() => Generic ? Art("wall") : Safe(() => (UIElement)XamlReader.Load($@"
<Grid {Ns} IsHitTestVisible='False'>
  <Rectangle>
    <Rectangle.Fill>
      <LinearGradientBrush StartPoint='0,0' EndPoint='0,1'>
        <GradientStop Color='#1A0B3A' Offset='0'/><GradientStop Color='#2B0F4F' Offset='0.45'/><GradientStop Color='#4A1559' Offset='0.72'/><GradientStop Color='#6B1D55' Offset='1'/>
      </LinearGradientBrush>
    </Rectangle.Fill>
  </Rectangle>
  <Viewbox Stretch='UniformToFill'>
    <Canvas Width='800' Height='800' Opacity='0.85'>
      <Path Stroke='#2E2FD6D0' StrokeThickness='1' Data='M0 500 L800 500 M0 520 L800 520 M0 550 L800 550 M0 590 L800 590 M0 640 L800 640 M0 700 L800 700 M0 770 L800 770'/>
      <Path Stroke='#29FF4F8B' StrokeThickness='1' Data='M400 500 L400 800 M370 500 L190 800 M340 500 L-20 800 M430 500 L610 800 M460 500 L820 800 M310 500 L-230 800 M490 500 L1030 800'/>
      <Path Stroke='#2EFF9A3D' StrokeThickness='7' StrokeStartLineCap='Round' StrokeEndLineCap='Round' Data='M640 500 C640 420 634 340 620 250'/>
      <Path Stroke='#2EFF9A3D' StrokeThickness='6' StrokeStartLineCap='Round' StrokeEndLineCap='Round' Data='M620 250 C600 236 572 240 556 258 M620 250 C640 228 672 228 692 242 M620 250 C610 222 590 210 570 212 M620 250 C646 254 662 274 668 296 M620 250 C602 262 588 284 586 306'/>
    </Canvas>
  </Viewbox>
</Grid>"));

    static UIElement Safe(Func<UIElement> f)
    {
        try { return f(); }
        catch (Exception e) { App.Log("vice: " + e.Message); return new Grid { IsHitTestVisible = false }; }
    }

    /// <summary>Плашка-«стикер» для даты, как на загрузочных экранах: жёлтая, с обводкой и тенью</summary>
    public static UIElement Plaque(string text)
    {
        if (Generic) return new Border { Background = T.B(ColorValue("badge", 0xFF5279B5)), CornerRadius = new CornerRadius(10), Padding = new Thickness(11, 4, 11, 4), HorizontalAlignment = HorizontalAlignment.Center, Child = T.Txt(text, 13, T.B(ColorValue("badge_text", 0xFFFFFFFF)), bold: true) };
        var g = new Grid { HorizontalAlignment = HorizontalAlignment.Center, Margin = new Thickness(0, 10, 0, 6), RenderTransformOrigin = new Windows.Foundation.Point(0.5, 0.5), RenderTransform = new RotateTransform { Angle = -2 } };
        g.Children.Add(new Border { Background = T.B(0xFF0C0620), CornerRadius = new CornerRadius(7), Margin = new Thickness(3, 3, -3, -3) });
        var tb = new TextBlock { Text = text.ToUpperInvariant(), FontFamily = TitleFont, FontSize = 14, Foreground = T.B(0xFF140A2E), CharacterSpacing = 60 };
        g.Children.Add(new Border { Background = T.B(0xFFFFD36B), CornerRadius = new CornerRadius(7), Padding = new Thickness(11, 3, 11, 4), Child = tb });
        return g;
    }
}
