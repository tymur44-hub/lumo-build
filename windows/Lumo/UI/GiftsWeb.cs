using System.Text.Json.Nodes;
using Lumo.Core;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.Web.WebView2.Core;

namespace Lumo.UI;

/// <summary>
/// Подарки для ПК: живая страница (анимированные подарки, блики, конфетти) во встроенном веб-движке.
/// Покупка, скрытие, продажа и баланс — через сообщения странице и обратно.
/// </summary>
public sealed class GiftsWeb : Grid, IFillPage
{
    readonly WebView2 web = new() { DefaultBackgroundColor = Windows.UI.Color.FromArgb(255, 0x0E, 0x0F, 0x22) };
    readonly string? to;
    readonly Action openWallet;
    readonly Action? done;
    (string Id, string Name, string Rarity)? preview;
    bool ready;
    bool purchasing;
    bool closeAfterCelebration;

    public GiftsWeb(string? to, Action openWallet, Action? done = null)
    {
        this.to = to; this.openWallet = openWallet; this.done = done;
        Background = T.ChatBg;
        Children.Add(web);
        Loaded += async (_, _) => { if (!ready) await Init(); };
    }

    public static async Task ShowPreview(string id, string name, string rarity)
    {
        var sheet = new Sheet { Title = name, Width = 480 };
        sheet.Content = new GiftsWeb(null, () => { }, () => sheet.Hide()) { Height = 410, preview = (id, name, rarity) };
        await sheet.ShowAsync();
    }

    async Task Init()
    {
        ready = true;
        try
        {
            await WebEnv.Setup(web);
            var cw = web.CoreWebView2;
            File.WriteAllText(Path.Combine(WebEnv.WebDir, "gifts.html"), Html);
            cw.WebMessageReceived += async (_, e) => await OnMsg(e.TryGetWebMessageAsString());
            cw.NavigationCompleted += async (_, _) =>
            {
                if (preview is { } gift)
                {
                    if (Gifts.Svg(gift.Id) == null)
                    {
                        try { await Gifts.LoadCatalog(); }
                        catch (Exception e) { App.Log("gift preview: " + e.Message); }
                    }
                    await cw.ExecuteScriptAsync("window.lumo && lumo.preview(" + GiftJson(gift.Id, gift.Name, gift.Rarity).ToJsonString() + ")");
                    return;
                }
                await Push();
                if (Environment.GetEnvironmentVariable("LUMO_DEMO") == "1")
                {
                    await Task.Delay(1500);
                    try
                    {
                        var dir = Path.Combine(Prefs.Dir, "shots");
                        Directory.CreateDirectory(dir);
                        using (var fs = File.Create(Path.Combine(dir, "web-gifts.png")))
                            await cw.CapturePreviewAsync(CoreWebView2CapturePreviewImageFormat.Png, fs.AsRandomAccessStream());
                        if (Environment.GetEnvironmentVariable("LUMO_DEMO_GIFTS") != "1") return;
                        if (!await DemoImageReady(".stage img")) return;
                        await cw.ExecuteScriptAsync("document.querySelector('.stage').click()");
                        if (!await DemoImageReady("#gift-preview[open] img")) return;
                        using (var fs = File.Create(Path.Combine(dir, "web-gift-preview.png")))
                            await cw.CapturePreviewAsync(CoreWebView2CapturePreviewImageFormat.Png, fs.AsRandomAccessStream());
                        File.WriteAllText(Path.Combine(dir, "gifts-ok.txt"), "ok");
                    }
                    catch (Exception ex) { App.Log("capture: " + ex.Message); }
                }
            };
            cw.Navigate("https://lumo.web.local/gifts.html");
        }
        catch (Exception e) { App.Log("gifts web: " + e); Children.Add(T.Txt("Не удалось открыть подарки: " + e.Message, 13, T.Danger)); }
    }

    async Task<bool> DemoImageReady(string selector)
    {
        var target = JsonValue.Create(selector)!.ToJsonString();
        for (var i = 0; i < 20; i++)
        {
            var ready = await web.CoreWebView2.ExecuteScriptAsync("Boolean(document.querySelector(" + target + ")?.naturalWidth)");
            if (ready == "true") return true;
            await Task.Delay(250);
        }
        return false;
    }

    static JsonObject GiftJson(string id, string name, string rarity)
    {
        var j = new JsonObject { ["id"] = id, ["name"] = name, ["rarity"] = rarity, ["rarityName"] = Gifts.RarityName(rarity) };
        var svg = Gifts.Svg(id) ?? Gifts.BundledSvg(id);
        if (svg != null) j["svg"] = svg;

        // PNG используется, если SVG отсутствует или не декодируется.
        var pngFile = Path.Combine(AppContext.BaseDirectory, "Assets", "gifts", "gift_" + id + ".png");
        try
        {
            if (File.Exists(pngFile))
                j["img"] = "data:image/png;base64," + Convert.ToBase64String(File.ReadAllBytes(pngFile));
            else if (string.IsNullOrWhiteSpace(svg))
                App.Log("gift artwork missing: " + id);
        }
        catch (Exception e) { App.Log("gift artwork " + id + ": " + e.Message); }
        return j;
    }

    /// <summary>Отправить странице свежие данные: каталог, мои подарки, баланс</summary>
    public async Task Push(string? celebrate = null, JsonNode? receipt = null, string? recipient = null)
    {
        try
        {
            await Gifts.LoadCatalog();
            var bal = Store.Demo ? 200 : await Gifts.Balance();
            var mine = to == null && !Store.Demo ? await Gifts.Owned(null) : new List<OwnedGift>();
            await Store.LoadProfiles(mine.Where(x => x.From != null).Select(x => x.From!).Distinct().ToList());
            var cat = new JsonArray();
            foreach (var g in Gifts.Catalog)
            {
                var j = GiftJson(g.Id, g.Name, g.Rarity);
                j["price"] = g.Price; j["supply"] = g.Supply; j["left"] = g.Left;
                cat.Add(j);
            }
            var my = new JsonArray();
            foreach (var g in mine)
            {
                var j = GiftJson(g.GiftId, g.Name, g.Rarity);
                j["owned"] = g.Id; j["serial"] = g.Serial; j["supply"] = g.Supply; j["hidden"] = g.Hidden;
                j["from"] = g.From != null ? Store.DisplayName(g.From) : null; j["sell"] = g.Price;
                my.Add(j);
            }
            JsonObject? celebration = null;
            if (celebrate != null && Gifts.Catalog.FirstOrDefault(g => g.Id == celebrate) is Gift selected)
            {
                celebration = GiftJson(selected.Id, selected.Name, selected.Rarity);
                celebration["serial"] = receipt.Int("serial") ?? 0;
                celebration["supply"] = receipt.Int("supply") ?? selected.Supply;
                celebration["recipient"] = recipient != null ? Store.DisplayName(recipient) : null;
            }
            var data = new JsonObject
            {
                ["to"] = to != null ? Store.DisplayName(to) : null,
                ["balance"] = bal, ["catalog"] = cat, ["mine"] = my, ["celebrate"] = celebration,
            };
            await web.CoreWebView2.ExecuteScriptAsync("window.lumo && lumo.render(" + data.ToJsonString() + ")");
        }
        catch (Exception e) { App.Log("gifts push: " + e.Message); try { await web.CoreWebView2.ExecuteScriptAsync("window.lumo && lumo.error(" + JsonValue.Create(e.Message)!.ToJsonString() + ")"); } catch { } }
    }

    async Task OnMsg(string? raw)
    {
        if (raw == null) return;
        JsonNode? m; try { m = JsonNode.Parse(raw); } catch { return; }
        var t = m.Str("t");
        switch (t)
        {
            case "wallet": openWallet(); break;
            case "previewDone": if (preview != null) done?.Invoke(); break;
            case "celebrationDone":
                if (closeAfterCelebration) { closeAfterCelebration = false; done?.Invoke(); }
                break;
            case "buy":
            {
                var g = Gifts.Catalog.FirstOrDefault(x => x.Id == m.Str("id")); if (g == null) return;
                var target = to;
                if (target == null) { target = await Gifts.PickRecipient(); if (target == null) { await Push(); return; } if (target == "") target = null; }
                if (purchasing) return;
                purchasing = true;
                try
                {
                    JsonNode? receipt = null;
                    var ok = await Gifts.Buy(g, target, r => receipt = r);
                    closeAfterCelebration = ok && to != null && done != null;
                    await Push(ok ? g.Id : null, receipt, target);
                }
                finally { purchasing = false; }
                break;
            }
            case "hide":
            {
                try { await Api.Rpc("lm_gift_hide", new JsonObject { ["p_owned_id"] = m.Int("id"), ["p_hidden"] = m.Bool("hidden") }); } catch (Exception e) { Store.Say(e.Message); }
                await Push(); break;
            }
            case "sell":
            {
                if (App.Win == null || !await Dialogs.Confirm(App.Win, "Продать подарок?", "Продать", "Люмены вернутся на баланс")) { await Push(); return; }
                try { var r = await Api.Rpc("lm_gift_sell", new JsonObject { ["p_owned_id"] = m.Int("id") }); Store.Say("Продано · +" + (r.Int("refund") ?? 0) + " люменов"); }
                catch (Exception e) { Store.Say(e.Message); }
                await Push(); break;
            }
        }
    }

    const string Html = """
<!doctype html><html lang="ru"><head><meta charset="utf-8">
<style>
:root{--bg:#0e0f22;--panel:#16173a;--panel2:#1d1f45;--text:#eef0ff;--muted:#8d90b8;--a1:#7c5cff;--a2:#22c1ff;--gold:#f5b942}
*{box-sizing:border-box}html,body{margin:0;background:transparent;color:var(--text);font-family:"Segoe UI Variable Text","Segoe UI",sans-serif;-webkit-user-select:none;user-select:none}
body{padding:6px 28px 40px;overflow-x:hidden}
.top{display:flex;align-items:center;gap:16px;margin-bottom:18px}
.top h2{margin:0;font-size:15px;font-weight:600;color:var(--muted);flex:1}
.top h2 b{color:var(--text)}
.bal{display:flex;align-items:center;gap:8px;padding:9px 14px 9px 10px;border-radius:16px;background:linear-gradient(135deg,rgba(245,185,66,.18),rgba(245,185,66,.06));border:1px solid rgba(245,185,66,.35);cursor:pointer;transition:transform .18s,box-shadow .18s}
.bal:hover{transform:translateY(-1px);box-shadow:0 6px 24px rgba(245,185,66,.25)}.bal:active{transform:scale(.96)}
.bal .n{font-weight:800;font-size:17px;color:var(--gold)}.bal .l{font-size:11px;color:var(--muted);line-height:1}.bal .ar{color:var(--muted);font-size:14px;margin-left:2px}
.gem{width:22px;height:22px;filter:drop-shadow(0 0 6px rgba(255,154,61,.55))}
.tabs{position:relative;display:inline-flex;background:var(--panel);border-radius:14px;padding:4px;margin-bottom:20px}
.tabs button{position:relative;z-index:1;border:0;background:none;color:var(--muted);font-weight:600;font-size:14px;font-family:inherit;padding:9px 20px;cursor:pointer;transition:color .2s}
.tabs button.on{color:#fff}.tabs .ind{position:absolute;top:4px;bottom:4px;border-radius:11px;background:linear-gradient(135deg,var(--a1),var(--a2));transition:left .35s cubic-bezier(.2,.9,.3,1.2),width .35s cubic-bezier(.2,.9,.3,1.2)}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(190px,1fr));gap:16px}
.card{position:relative;border-radius:22px;padding:14px 14px 16px;background:var(--panel);overflow:hidden;cursor:default;transition:transform .25s cubic-bezier(.2,.9,.3,1.3),box-shadow .25s;opacity:0;transform:translateY(16px) scale(.97);animation:in .5s cubic-bezier(.2,.9,.3,1.1) forwards}
.card:hover{transform:translateY(-4px) scale(1.02);box-shadow:0 14px 40px rgba(0,0,0,.45),0 0 0 1px rgba(255,255,255,.07)}
@keyframes in{to{opacity:1;transform:none}}
.stage{position:relative;width:100%;aspect-ratio:1;border:0;padding:0;background:transparent;cursor:pointer;border-radius:18px;display:flex;align-items:center;justify-content:center;overflow:hidden;box-shadow:0 8px 24px rgba(0,0,0,.35)}
.stage:focus-visible{outline:2px solid var(--a2);outline-offset:3px}
.stage.noart::before{content:"";position:absolute;inset:-40%;background:radial-gradient(circle at 50% 50%,rgba(255,255,255,.28),transparent 55%);animation:pulse 3.2s ease-in-out infinite}
@keyframes pulse{0%,100%{opacity:.55;transform:scale(.9)}50%{opacity:1;transform:scale(1.05)}}
.stage img{position:absolute;inset:0;width:100%;height:100%;object-fit:contain}
body.preview-only>.top,body.preview-only>.tabs,body.preview-only>#list{display:none}
.gift-preview{max-height:calc(100vh - 16px);max-width:calc(100vw - 16px);box-sizing:border-box;padding:16px;border:0;border-radius:22px;background:var(--panel);color:var(--text);text-align:center}
.gift-preview::backdrop{background:rgba(5,6,15,.8)}
.gift-preview .picture{width:min(380px,75vw,max(100px,calc(100vh - 112px)));aspect-ratio:1;display:grid;place-items:center;overflow:hidden;border-radius:18px;margin:auto}
.gift-preview img{width:100%;height:100%;object-fit:contain}
.gift-preview h2{margin:8px 0;font-size:17px}
.gift-preview button{border:0;border-radius:10px;padding:8px 18px;background:var(--panel2);color:var(--text);cursor:pointer}
@keyframes float{0%,100%{transform:translateY(0) rotate(-2deg)}50%{transform:translateY(-9px) rotate(2deg)}}

.shine::after{content:"";position:absolute;top:0;left:-60%;width:40%;height:100%;background:linear-gradient(100deg,transparent,rgba(255,255,255,.35),transparent);transform:skewX(-18deg);animation:shine 3.8s ease-in-out infinite}
@keyframes shine{0%,60%{left:-60%}100%{left:130%}}
.spark{position:absolute;width:4px;height:4px;border-radius:50%;background:#fff;opacity:0;animation:tw 2.4s ease-in-out infinite}
@keyframes tw{0%,100%{opacity:0;transform:scale(.4)}50%{opacity:.9;transform:scale(1)}}
.r-common{background:linear-gradient(140deg,#3b3f7a,#5a5f9a)}.r-rare{background:linear-gradient(140deg,#1d6fb8,#45aaf2)}.r-epic{background:linear-gradient(140deg,#6a3fc0,#a66cff)}
.r-legendary{background:linear-gradient(140deg,#e08a16,#f7c948)}.r-mythic{background:linear-gradient(140deg,#c8235a,#ff7ab6)}.r-ultra{background:linear-gradient(140deg,#0fb9b1,#7c5cff,#ff5bd1);background-size:200% 200%;animation:hue 6s ease infinite}
@keyframes hue{0%,100%{background-position:0% 50%}50%{background-position:100% 50%}}
.name{font-weight:700;font-size:15px;margin:12px 2px 2px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.meta{display:flex;align-items:center;gap:6px;font-size:12px;color:var(--muted);margin:0 2px}
.pill{font-size:10.5px;font-weight:700;padding:3px 8px;border-radius:9px;color:#fff;text-transform:uppercase;letter-spacing:.3px}
.bar{height:4px;border-radius:2px;background:rgba(255,255,255,.08);margin:10px 2px 0;overflow:hidden}.bar i{display:block;height:100%;border-radius:2px;background:linear-gradient(90deg,var(--a1),var(--a2))}
.buy{display:flex;align-items:center;justify-content:center;gap:7px;width:100%;margin-top:12px;border:0;border-radius:14px;padding:10px;font-weight:700;font-size:14px;font-family:inherit;color:#fff;background:linear-gradient(135deg,var(--a1),var(--a2));cursor:pointer;transition:transform .15s,filter .15s,box-shadow .2s}
.buy:hover{filter:brightness(1.12);box-shadow:0 8px 22px rgba(124,92,255,.45)}.buy:active{transform:scale(.95)}
.buy[disabled]{background:var(--panel2);color:var(--muted);cursor:default;box-shadow:none;filter:none}
.buy .gem{width:17px;height:17px;filter:none}
.serial{position:absolute;top:10px;right:10px;z-index:2;font-size:11px;font-weight:800;padding:3px 8px;border-radius:9px;background:rgba(0,0,0,.45);backdrop-filter:blur(6px)}
.hidden .stage{filter:grayscale(.7) brightness(.6)}.hid{position:absolute;top:10px;left:10px;z-index:2;font-size:11px;padding:3px 8px;border-radius:9px;background:rgba(0,0,0,.45)}
.acts{display:flex;gap:8px;margin-top:12px}.acts button{flex:1;border:0;border-radius:12px;padding:9px 6px;font-weight:600;font-size:12.5px;font-family:inherit;color:var(--text);background:var(--panel2);cursor:pointer;transition:background .15s,transform .15s}
.acts button:hover{background:#262856}.acts button:active{transform:scale(.95)}.acts .sell{color:#ffcf6a}
.empty{text-align:center;padding:60px 20px;color:var(--muted)}.empty .big{width:120px;height:120px;margin:0 auto 14px;animation:float 3.6s ease-in-out infinite}
.empty b{display:block;color:var(--text);font-size:17px;margin-bottom:6px}
.load{display:flex;gap:6px;justify-content:center;padding:60px}.load i{width:9px;height:9px;border-radius:50%;background:var(--a1);animation:dot 1s infinite ease-in-out}.load i:nth-child(2){animation-delay:.15s}.load i:nth-child(3){animation-delay:.3s}
@keyframes dot{0%,100%{transform:scale(.5);opacity:.4}50%{transform:scale(1);opacity:1}}
canvas#fx{position:fixed;inset:0;pointer-events:none;z-index:50}
.gift-reveal{position:fixed;inset:0;z-index:1000;background:radial-gradient(ellipse at 50% 40%,var(--glow),#05060f 75%);display:flex;flex-direction:column;align-items:center;justify-content:center;overflow:hidden;color:white;cursor:pointer;perspective:700px}
.gift-reveal canvas{position:absolute;inset:0;width:100%;height:100%;pointer-events:none}
.gift-reveal .object{position:absolute;left:50%;top:40%;width:min(250px,46vw,42vh);aspect-ratio:1;display:grid;place-items:center;will-change:transform,opacity;transform:translate(-50%,-50%) scale(.2);opacity:0}
.gift-reveal .object img{width:100%;height:100%;object-fit:contain;border-radius:20px}
.gift-reveal .label{position:absolute;top:calc(40% + min(125px,23vw,21vh) + 18px);left:12px;right:12px;text-align:center;opacity:0;font-size:14px;color:#ffffffbf}
.gift-reveal .label h2{margin:8px 0;font-size:clamp(20px,4.6vw,32px);font-weight:900;color:#fff;line-height:1.15}
.gift-reveal .label h2 span{display:inline-block;opacity:0;transform:translateY(12px);white-space:pre}
.gift-reveal .number{display:inline-block;margin:4px;padding:8px 18px;border-radius:30px;background:var(--glow);font-size:17px;font-weight:700;color:white;opacity:0}
.gift-reveal .recipient{margin-top:8px;color:#ffffffcc}
.gift-reveal .skip{position:absolute;bottom:15px;left:0;right:0;text-align:center;color:#ffffff80;font-size:12px}
.toast{position:fixed;left:50%;bottom:30px;transform:translate(-50%,40px);opacity:0;padding:12px 20px;border-radius:16px;background:linear-gradient(135deg,var(--a1),var(--a2));font-weight:700;box-shadow:0 10px 30px rgba(0,0,0,.4);transition:all .4s cubic-bezier(.2,.9,.3,1.3);z-index:60}
.toast.on{transform:translate(-50%,0);opacity:1}
.err{color:#ff7a90;padding:30px;text-align:center}
</style></head><body>
<div class="top"><h2 id="who">Коллекционные подарки за люмены</h2>
<div class="bal" id="bal" title="Открыть люмены"><svg class="gem" viewBox="0 0 24 24"><defs><linearGradient id="lg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#ffe08a"/><stop offset=".5" stop-color="#ff9a3d"/><stop offset="1" stop-color="#ff5e8a"/></linearGradient></defs><polygon points="12.00,0.48 21.98,6.24 21.98,17.76 12.00,23.52 2.02,17.76 2.02,6.24" fill="url(#lg)" stroke="rgba(255,255,255,.4)" stroke-width="1.08" stroke-linejoin="round"/><polygon points="12.00,5.04 13.27,10.73 18.96,12.00 13.27,13.27 12.00,18.96 10.73,13.27 5.04,12.00 10.73,10.73" fill="#fff"/></svg>
<div><div class="n" id="balN">…</div><div class="l">люменов</div></div><span class="ar">›</span></div></div>
<div class="tabs" id="tabs"><span class="ind" id="ind"></span><button data-t="shop" class="on">Магазин</button><button data-t="mine">Мои подарки</button></div>
<div id="list"><div class="load"><i></i><i></i><i></i></div></div>
<dialog id="gift-preview" class="gift-preview" aria-labelledby="gift-preview-title">
 <div class="picture"></div><h2 id="gift-preview-title"></h2>
 <form method="dialog"><button autofocus>Закрыть</button></form>
</dialog>
<canvas id="fx"></canvas><div class="toast" id="toast"></div>
<script>
const gem='<svg class="gem" viewBox="0 0 24 24"><polygon points="12.00,0.48 21.98,6.24 21.98,17.76 12.00,23.52 2.02,17.76 2.02,6.24" fill="url(#lg)" stroke="rgba(255,255,255,.5)" stroke-width="1.08" stroke-linejoin="round"/><polygon points="12.00,5.04 13.27,10.73 18.96,12.00 13.27,13.27 12.00,18.96 10.73,13.27 5.04,12.00 10.73,10.73" fill="#fff"/></svg>';
const post=o=>{try{window.chrome.webview.postMessage(JSON.stringify(o))}catch(e){}};
let D=null,tab='shop';
const fmt=n=>Number(n).toLocaleString('ru-RU');
const esc=s=>String(s??'').replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
const rare=r=>['legendary','mythic','ultra'].includes(r);
function sparks(r){if(!rare(r))return'';let s='';for(let i=0;i<7;i++)s+=`<span class="spark" style="left:${8+Math.random()*84}%;top:${8+Math.random()*80}%;animation-delay:${(Math.random()*2.4).toFixed(2)}s"></span>`;return s}
const placeholder='<svg viewBox="0 0 24 24" width="80" height="80"><path fill="#fff" d="M20 7h-2.2A3 3 0 0012 3.8 3 3 0 006.2 7H4a1 1 0 00-1 1v3a1 1 0 001 1h1v8a1 1 0 001 1h12a1 1 0 001-1v-8h1a1 1 0 001-1V8a1 1 0 00-1-1z"/></svg>';
function art(g,animated=false,lazy=false){
 const loading=lazy?' loading="lazy"':'';
 if(g.img&&!g.svg)return `<img class="gift-picture"${loading} src="${esc(g.img)}" alt="">`;
 if(!g.svg)return placeholder;
 let svg=g.svg;
 const end=animated?-1:svg.lastIndexOf('</svg>');
 if(end>=0)svg=svg.slice(0,end)+'<style>svg,svg *{animation-play-state:paused!important;animation-delay:-.8s!important;animation-fill-mode:both!important}</style>'+svg.slice(end);
 return `<img class="gift-picture"${loading} src="data:image/svg+xml,${encodeURIComponent(svg)}" data-fallback="${esc(g.img)}" alt="">`;
}
document.addEventListener('error',e=>{
 const img=e.target;
 if(!(img instanceof HTMLImageElement)||!img.classList.contains('gift-picture'))return;
 if(img.dataset.fallback){img.src=img.dataset.fallback;delete img.dataset.fallback}
 else img.outerHTML=placeholder;
},true);
function stage(g,i){
 const classes=g.svg||g.img?'stage':`stage noart r-${esc(g.rarity)} ${rare(g.rarity)?"shine":""}`;
 return `<button type="button" class="${classes}" data-preview="${i}" aria-label="Открыть подарок: ${esc(g.name)}">${g.svg||g.img?'':sparks(g.rarity)}${art(g,!matchMedia('(prefers-reduced-motion: reduce)').matches,true)}</button>`;
}
const previewDialog=document.getElementById('gift-preview');
const previewPicture=previewDialog.querySelector('.picture');
function previewGift(g){
 previewPicture.innerHTML=art(g,!matchMedia('(prefers-reduced-motion: reduce)').matches);
 document.getElementById('gift-preview-title').textContent=g.name;
 if(!previewDialog.open)previewDialog.showModal();
}
previewDialog.addEventListener('close',()=>{
 if(previewDialog.open)return;
 previewPicture.replaceChildren();
 if(document.body.classList.contains('preview-only'))post({t:'previewDone'});
});
document.getElementById('list').addEventListener('click',e=>{
 const button=e.target.closest('[data-preview]');
 if(button)previewGift((tab==='shop'?D.catalog:D.mine)[Number(button.dataset.preview)]);
});
function indicator(){const b=document.querySelector('.tabs button.on');const ind=document.getElementById('ind');ind.style.left=b.offsetLeft+'px';ind.style.width=b.offsetWidth+'px'}
document.querySelectorAll('.tabs button').forEach(b=>b.onclick=()=>{tab=b.dataset.t;document.querySelectorAll('.tabs button').forEach(x=>x.classList.toggle('on',x===b));indicator();draw()});
document.getElementById('bal').onclick=()=>post({t:'wallet'});
function draw(){
 const L=document.getElementById('list');if(!D){return}
 if(tab==='shop'){
  if(!D.catalog.length){L.innerHTML='<div class="empty"><b>Магазин пуст</b>Скоро здесь появятся новые подарки</div>';return}
  L.innerHTML='<div class="grid">'+D.catalog.map((g,i)=>{const sold=g.supply>0&&g.left<=0,can=!sold&&D.balance>=g.price;
   const pct=g.supply>0?Math.max(3,Math.round(g.left/g.supply*100)):100;
   return `<div class="card" style="animation-delay:${i*45}ms">${stage(g,i)}
   <div class="name">${esc(g.name)}</div><div class="meta"><span class="pill r-${g.rarity}">${esc(g.rarityName)}</span>${g.supply>0?`<span>осталось ${fmt(g.left)} из ${fmt(g.supply)}</span>`:''}</div>
   ${g.supply>0?`<div class="bar"><i style="width:${pct}%"></i></div>`:''}
   <button class="buy" data-id="${esc(g.id)}" ${can?'':'disabled'} title="${can?'':(sold?'':'Не хватает люменов')}">${sold?'Раскуплено':gem+fmt(g.price)}</button></div>`}).join('')+'</div>';
  L.querySelectorAll('.buy:not([disabled])').forEach(b=>b.onclick=()=>{b.disabled=true;b.innerHTML='<span class="load" style="padding:0"><i></i><i></i><i></i></span>';post({t:'buy',id:b.dataset.id})});
 }else{
  if(!D.mine.length){L.innerHTML=`<div class="empty"><div class="big">${art({})}</div><b>Пока нет подарков</b>Купите первый в магазине — он появится здесь и в вашем профиле</div>`;return}
  L.innerHTML='<div class="grid">'+D.mine.map((g,i)=>`<div class="card ${g.hidden?'hidden':''}" style="animation-delay:${i*45}ms"><span class="serial">№${fmt(g.serial)}${g.supply?' из '+fmt(g.supply):''}</span>${g.hidden?'<span class="hid">скрыт</span>':''}
   ${stage(g,i)}
   <div class="name">${esc(g.name)}</div><div class="meta">${g.from?'от '+esc(g.from):esc(g.rarityName)}</div>
   <div class="acts"><button data-a="hide" data-id="${g.owned}" data-h="${g.hidden?0:1}">${g.hidden?'Показать':'Скрыть'}</button>${g.sell?`<button class="sell" data-a="sell" data-id="${g.owned}">Продать · ${fmt(g.sell)}</button>`:''}</div></div>`).join('')+'</div>';
  L.querySelectorAll('.acts button').forEach(b=>b.onclick=()=>{b.disabled=true;post(b.dataset.a==='hide'?{t:'hide',id:+b.dataset.id,hidden:b.dataset.h==='1'}:{t:'sell',id:+b.dataset.id})});
 }
}
function toast(t){const e=document.getElementById('toast');e.textContent=t;e.classList.add('on');setTimeout(()=>e.classList.remove('on'),2200)}
function confetti(){const c=document.getElementById('fx'),x=c.getContext('2d');c.width=innerWidth;c.height=innerHeight;
 const cols=['#7c5cff','#22c1ff','#f5b942','#ff5b8a','#3ee0a0','#fff'];const P=[];for(let i=0;i<160;i++)P.push({x:c.width/2,y:c.height*0.45,vx:(Math.random()-.5)*16,vy:-Math.random()*15-4,s:Math.random()*7+4,r:Math.random()*6,vr:(Math.random()-.5)*.4,c:cols[i%cols.length],l:1});
 let f=0;(function step(){x.clearRect(0,0,c.width,c.height);P.forEach(p=>{p.vy+=.45;p.vx*=.99;p.x+=p.vx;p.y+=p.vy;p.r+=p.vr;p.l-=.008;x.save();x.globalAlpha=Math.max(0,p.l);x.translate(p.x,p.y);x.rotate(p.r);x.fillStyle=p.c;x.fillRect(-p.s/2,-p.s/4,p.s,p.s/2);x.restore()});if(++f<160)requestAnimationFrame(step);else x.clearRect(0,0,c.width,c.height)})()}
let activeReveal=null;
function celebrateGift(g){
 if(activeReveal)activeReveal();
 const colors={pearl:'#35d6e8',comet:'#ff8a3d',crystal:'#7d8dff',key:'#ffc247',flower:'#c066ff',pumpkin:'#ff8a21',crown:'#ff2ec4',aurora_star:'#22ddb5'};
 const hex=colors[g.id]||'#b069ff', gifting=!!g.recipient, total=gifting?6.2:5.6, reduced=matchMedia('(prefers-reduced-motion: reduce)').matches;
 const overlay=document.createElement('div');overlay.className='gift-reveal';overlay.style.setProperty('--glow',hex+'47');
 overlay.setAttribute('role','dialog');overlay.setAttribute('aria-label','Подарок: '+g.name);
 overlay.innerHTML='<canvas></canvas><div class="object"></div><div class="label"><div class="heading"></div><h2></h2><div class="number"></div><div class="recipient"></div></div><div class="skip">Нажмите, чтобы закрыть</div>';
 const object=overlay.querySelector('.object'),label=overlay.querySelector('.label'),heading=overlay.querySelector('.heading'),name=overlay.querySelector('h2'),num=overlay.querySelector('.number'),recipient=overlay.querySelector('.recipient');
 object.innerHTML=art(g,!reduced);
 heading.textContent=gifting?'Подарок отправлен':'Ваш подарок';
 for(const ch of Array.from(g.name||'Подарок')){const span=document.createElement('span');span.textContent=ch;name.appendChild(span)}
 const letters=Array.from(name.children);
 num.textContent=g.serial>0?('№'+g.serial+(g.supply>0?' из '+g.supply:'')):'';
 recipient.textContent=gifting?'Получатель: '+g.recipient:'';
 document.body.appendChild(overlay);
 const cv=overlay.querySelector('canvas'),ctx=cv.getContext('2d'),dpr=Math.min(1.5,devicePixelRatio||1);
 let W=0,H=0,m=0,cx=0,cy=0;
 function resize(){W=overlay.clientWidth;H=overlay.clientHeight;m=Math.min(W,H);cx=W/2;cy=H*.4;cv.width=Math.max(1,Math.round(W*dpr));cv.height=Math.max(1,Math.round(H*dpr));if(ctx)ctx.setTransform(dpr,0,0,dpr,0,0)}
 resize();window.addEventListener('resize',resize);
 const clamp=x=>Math.max(0,Math.min(1,x)),rand=(a,b)=>a+Math.random()*(b-a);
 const sparks=Array.from({length:48},()=>({a:rand(0,Math.PI*2),r:rand(.55,1.05),s:rand(1.5,4),d:Math.random()}));
 const conf=Array.from({length:40},()=>({x:Math.random(),v:rand(.25,.75),w:rand(.4,1.4),ph:rand(0,6.28),sz:rand(5,11),col:[hex,'#fff','#ffc247','#ff6fb5'][Math.floor(Math.random()*4)]}));
 let raf=0,timer=0,closed=false,start=performance.now();
 function close(){if(closed)return;closed=true;cancelAnimationFrame(raf);clearTimeout(timer);window.removeEventListener('resize',resize);document.removeEventListener('keydown',key);overlay.remove();if(activeReveal===close)activeReveal=null;post({t:'celebrationDone'})}
 function key(e){if(e.key==='Escape'){e.preventDefault();close()}}
 document.addEventListener('keydown',key);overlay.onclick=close;activeReveal=close;
 function dot(x,y,r,col,a){if(!ctx||a<=0)return;ctx.globalAlpha=clamp(a);ctx.fillStyle=col;ctx.beginPath();ctx.arc(x,y,Math.max(.1,r),0,Math.PI*2);ctx.fill()}
 function frame(now){
  if(closed)return;const t=(now-start)/1000;if(t>=total){close();return}
  if(ctx){ctx.clearRect(0,0,W,H);
   if(t<1.4){const k=t/1.4;for(const p of sparks){const r=m*.55*p.r*Math.pow(1-k,1.6),a=p.a+k*5*(1+p.d);dot(cx+Math.cos(a)*r,cy+Math.sin(a)*r,p.s,hex,.2+.8*k)}dot(cx,cy,m*.10*(.3+.7*k),hex,.45*k);dot(cx,cy,m*.045*(.3+.7*k),'#fff',k)}
   else {const a=t-1.4,fade=clamp(a/.8)*(gifting?clamp(1-Math.max(0,t-3.8)/1.2):1);
    ctx.globalAlpha=.35*clamp(1-a/.55);ctx.fillStyle='#fff';ctx.fillRect(0,0,W,H);
    for(let i=0;i<2;i++){const k=clamp((a-i*.18)/1.3);if(k>0&&k<1){ctx.globalAlpha=(1-k)*.8;ctx.strokeStyle=hex;ctx.lineWidth=6*(1-k)+1;ctx.beginPath();ctx.arc(cx,cy,m*(.1+.85*k),0,Math.PI*2);ctx.stroke()}}
    for(let i=0;i<14;i++){const ang=i*Math.PI*2/14+a*.3,len=m*(.55+.1*Math.sin(a*2+i));const x=cx+Math.cos(ang)*len,y=cy+Math.sin(ang)*len;const gr=ctx.createLinearGradient(cx,cy,x,y);gr.addColorStop(0,hex);gr.addColorStop(1,hex+'00');ctx.globalAlpha=.25*fade;ctx.strokeStyle=gr;ctx.lineWidth=5+2*(i%3);ctx.beginPath();ctx.moveTo(cx,cy);ctx.lineTo(x,y);ctx.stroke()}
    for(let i=0;i<sparks.length;i+=2){const p=sparks[i],ang=p.a+a*(.8+p.d),r=m*(.22+.2*p.r),al=(.4+.6*Math.abs(Math.sin(a*4+p.d*9)))*fade,x=cx+Math.cos(ang)*r,y=cy+Math.sin(ang)*r*.8;dot(x,y,p.s*2,hex,al*.35);dot(x,y,p.s*.8,'#fff',al)}
    if(a>.15){const ca=a-.15;for(const f of conf){const y=cy-m*.15+ca*f.v*m*.55-m*.18*(1-Math.min(1,ca*2));if(y>H+20)continue;const x=f.x*W+Math.sin(ca*3*f.w+f.ph)*28;ctx.save();ctx.translate(x,y);ctx.rotate(ca*3.5*f.w+f.ph);ctx.globalAlpha=clamp(1-ca/4.5);ctx.fillStyle=f.col;ctx.fillRect(0,0,f.sz*.6,f.sz);ctx.restore()}}
    if(gifting){const b=(t-3.55)/1.1;if(b>=0&&b<=1)for(let i=0;i<28;i++){const p=sparks[i],ang=i*Math.PI*2/28+p.d,r=m*.5*b*(.5+p.d);dot(cx+Math.cos(ang)*r,H*.08+Math.sin(ang)*r,4*(1-b)+1,hex,1-b)}}
   }ctx.globalAlpha=1;
  }
  const appear=clamp((t-.98)/1.1),fly=gifting?clamp((t-3)/.9):0,ease=fly*fly,sc=(.2+.8*(1-Math.pow(1-appear,3)))*(1-.8*ease);
  object.style.opacity=String(appear*(fly>=1?0:1));object.style.transform='translate(-50%,-50%) translateY('+(-ease*H*.85)+'px) rotateY('+((1-appear)*540)+'deg) scale('+sc+')';
  const a=t-1.9;label.style.opacity=String(a<0?0:gifting?clamp(1-Math.max(0,t-5.4)/.5):1);
  letters.forEach((el,i)=>{const k=clamp((a-i*.06)/.5);el.style.opacity=String(k);el.style.transform='translateY('+((1-k)*12)+'px)'});
  const pk=clamp((a-.6)/.5);num.style.opacity=String(pk);num.style.transform='scale('+(.8+.2*pk)+')';recipient.style.opacity=String(pk);
  raf=requestAnimationFrame(frame);
 }
 if(reduced){object.style.opacity='1';object.style.transform='translate(-50%,-50%)';label.style.opacity='1';letters.forEach(el=>{el.style.opacity='1';el.style.transform='none'});num.style.opacity='1';timer=setTimeout(close,1800)}
 else {raf=requestAnimationFrame(frame);timer=setTimeout(close,total*1000+100)}
}

window.lumo={preview(g){document.body.classList.add('preview-only');previewGift(g)},render(d){D=d;
 document.getElementById('balN').textContent=fmt(d.balance);
 document.getElementById('who').innerHTML=d.to?'Подарок для <b>'+esc(d.to)+'</b>':'Коллекционные подарки за люмены';
 document.getElementById('tabs').style.display=d.to?'none':'inline-flex';
 if(d.to)tab='shop';
 indicator();draw();
 if(d.celebrate){celebrateGift(d.celebrate)}},
 error(m){document.getElementById('list').innerHTML='<div class="err">'+esc(m)+'</div>'}};
addEventListener('resize',indicator);setTimeout(indicator,50);
</script></body></html>
""";
}
