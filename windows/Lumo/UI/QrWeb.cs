using System.Text.Json.Nodes;
using Lumo.Core;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using QRCoder;
using Microsoft.Web.WebView2.Core;

namespace Lumo.UI;

/// <summary>
/// QR-код профиля для ПК: как в телефоне — фон, эмодзи «каплей жидкого стекла»,
/// только для просмотра (без «Поделиться»), ссылку можно скопировать.
/// </summary>
public sealed class QrWeb : Grid, IFillPage
{
    readonly WebView2 web = new() { DefaultBackgroundColor = Windows.UI.Color.FromArgb(255, 0x0E, 0x0F, 0x22) };
    bool ready;

    readonly ChatItem? peer;
    public QrWeb(ChatItem? peer = null)
    {
        this.peer = peer;
        Background = T.ChatBg;
        Children.Add(web);
        Loaded += async (_, _) => { if (!ready) await Init(); };
    }

    string Username => (peer == null ? Store.Me?.Username : peer.IsPrivate ? peer.PeerUsername : peer.Username) ?? "";
    string Link => "https://lumomess.ru/#@" + Username;

    async Task Init()
    {
        ready = true;
        try
        {
            await WebEnv.Setup(web);
            var cw = web.CoreWebView2;
            File.WriteAllText(Path.Combine(WebEnv.WebDir, "qr.html"), Html);
            cw.WebMessageReceived += (_, e) =>
            {
                var m = e.TryGetWebMessageAsString();
                if (m == "copy")
                {
                    var dp = new Windows.ApplicationModel.DataTransfer.DataPackage(); dp.SetText(Link);
                    Windows.ApplicationModel.DataTransfer.Clipboard.SetContent(dp);
                }
                else if (peer == null && m != null && m.StartsWith("pref:")) Prefs.Set("qr_style", m[5..]);
            };
            cw.NavigationCompleted += async (_, _) =>
            {
                var name = peer == null ? Store.Me?.Name : peer.DisplayName;
                var avatar = peer == null ? Store.Me?.AvatarUrl : peer.DisplayAvatar;
                using var gen = new QRCodeGenerator();
                using var data = gen.CreateQrCode(Link, QRCodeGenerator.ECCLevel.H);
                var logoPath = Path.Combine(AppContext.BaseDirectory, "Assets", "logo.png");
                var svg = new SvgQRCode(data).GetGraphic(10, "#14143A", "#FFFFFF", false);
                var j = new JsonObject
                {
                    ["name"] = name ?? "", ["user"] = Username, ["link"] = Link.Replace("https://", ""),
                    ["avatar"] = avatar != null ? Net.Px(avatar) : null,
                    ["initials"] = Fmt.Initials(name ?? "?"),
                    ["logo"] = File.Exists(logoPath) ? "data:image/png;base64," + Convert.ToBase64String(File.ReadAllBytes(logoPath)) : null,
                    ["qr"] = "data:image/svg+xml;base64," + Convert.ToBase64String(System.Text.Encoding.UTF8.GetBytes(svg)),
                    ["style"] = peer == null ? Prefs.Get("qr_style") : null,
                    ["peer"] = peer != null, ["tone"] = 18 + Math.Abs((peer?.DisplayColor ?? 0) % 12),
                };
                await cw.ExecuteScriptAsync("render(" + j.ToJsonString() + ")");
                if (Environment.GetEnvironmentVariable("LUMO_DEMO") == "1")
                {
                    await Task.Delay(1500);
                    try { var dir = Path.Combine(Prefs.Dir, "shots"); Directory.CreateDirectory(dir); using var fs = File.Create(Path.Combine(dir, "web-qr.png")); await cw.CapturePreviewAsync(CoreWebView2CapturePreviewImageFormat.Png, fs.AsRandomAccessStream()); } catch (Exception ex) { App.Log("capture: " + ex.Message); }
                }
            };
            cw.Navigate("https://lumo.web.local/qr.html");
        }
        catch (Exception e) { App.Log("qr web: " + e); Children.Add(T.Txt("Не удалось открыть QR-код: " + e.Message, 13, T.Danger)); }
    }

    const string Html = """
<!doctype html><html lang="ru"><head><meta charset="utf-8">
<style>
*{box-sizing:border-box}html,body{margin:0;height:100%;background:transparent;color:#eef0ff;font-family:"Segoe UI Variable Text","Segoe UI",sans-serif;-webkit-user-select:none;user-select:none}
body{display:flex;gap:28px;padding:6px 28px 28px;align-items:flex-start;flex-wrap:wrap}
.stage{position:relative;flex:1 1 420px;min-height:560px;border-radius:28px;display:flex;align-items:center;justify-content:center;overflow:hidden;transition:background 0s}
.bgl{position:absolute;inset:0;transition:opacity .6s ease}
.blob{position:absolute;width:340px;height:340px;border-radius:50%;filter:blur(60px);opacity:.45;background:#fff;animation:drift 12s ease-in-out infinite}
.blob.b2{width:260px;height:260px;right:-60px;bottom:-60px;animation-duration:15s;animation-direction:reverse}
@keyframes drift{0%,100%{transform:translate(-30%,-30%)}50%{transform:translate(10%,15%)}}
.card{position:relative;width:340px;background:#fff;border-radius:30px;padding:26px 26px 22px;text-align:center;color:#14163a;box-shadow:0 30px 70px rgba(0,0,0,.35);animation:pop .6s cubic-bezier(.2,.9,.3,1.3)}
@keyframes pop{from{transform:scale(.9) translateY(20px);opacity:0}}
.av{width:72px;height:72px;border-radius:50%;margin:-62px auto 8px;border:5px solid #fff;background:linear-gradient(135deg,#7c5cff,#22c1ff);display:flex;align-items:center;justify-content:center;color:#fff;font-weight:800;font-size:24px;overflow:hidden;box-shadow:0 8px 20px rgba(0,0,0,.2)}
.av img{width:100%;height:100%;object-fit:cover}
.nm{font-weight:900;font-size:21px}.un{color:#7276a0;font-size:15px;margin-top:2px}
.qr{position:relative;width:250px;height:250px;margin:16px auto 6px}.qr img{width:100%;height:100%}
.logo{position:absolute;left:50%;top:50%;width:40px;height:40px;margin:-20px;overflow:hidden;border-radius:15px;background:linear-gradient(135deg,#7c5cff,#22c1ff);border:4px solid #fff;display:flex;align-items:center;justify-content:center;color:#fff;font-weight:900;font-size:24px;font-style:italic}
.lk{font-size:12.5px;color:#7276a0;margin-top:6px}
.drop{position:absolute;top:-30px;right:-26px;width:84px;height:84px;border-radius:50%;display:flex;align-items:center;justify-content:center;font-size:42px;
 background:radial-gradient(circle at 35% 30%,rgba(255,255,255,.95),rgba(255,255,255,.35) 45%,rgba(255,255,255,.12) 70%);
 box-shadow:inset 0 -8px 18px rgba(255,255,255,.35),inset 0 6px 12px rgba(255,255,255,.7),0 14px 30px rgba(0,0,0,.25);backdrop-filter:blur(8px);border:1.5px solid rgba(255,255,255,.8)}
.drop::after{content:"";position:absolute;left:18px;top:12px;width:24px;height:12px;border-radius:50%;background:rgba(255,255,255,.9);filter:blur(1px);transform:rotate(-25deg)}
.drop.in{animation:liquid 1s cubic-bezier(.2,.9,.3,1.4) both,wobble 3.2s ease-in-out 1s infinite}
@keyframes liquid{0%{transform:scale(.1);border-radius:50%;filter:blur(8px)}35%{transform:scale(1.18,.86);filter:blur(0)}55%{transform:scale(.9,1.12)}75%{transform:scale(1.05,.96)}100%{transform:scale(1)}}
@keyframes wobble{0%,100%{transform:rotate(-5deg) scale(1)}25%{transform:rotate(3deg) scale(1.03,.97)}50%{transform:rotate(5deg) scale(.98,1.03)}75%{transform:rotate(-2deg) scale(1.02,.98)}}
.side{flex:0 1 330px;display:flex;flex-direction:column;gap:18px}
.box{background:#16173a;border-radius:20px;padding:16px}
.box h3{margin:0 0 12px;font-size:13px;color:#8d90b8;font-weight:600}
.sw{display:grid;grid-template-columns:repeat(4,1fr);gap:10px}
.sw button{height:48px;border-radius:14px;border:2px solid transparent;cursor:pointer;transition:transform .2s cubic-bezier(.2,.9,.3,1.4),border-color .2s}
.sw button:hover{transform:scale(1.07)}.sw button.on{border-color:#fff;transform:scale(1.08)}
.em{display:grid;grid-template-columns:repeat(6,1fr);gap:8px}
.em button{height:42px;border-radius:12px;border:0;background:#1d1f45;font-size:22px;cursor:pointer;color:#eef0ff;transition:transform .2s cubic-bezier(.2,.9,.3,1.4),background .2s}
.em button:hover{transform:scale(1.12)}.em button.on{background:#7c5cff}
.copy{border:0;border-radius:16px;padding:14px;font:700 15px inherit;font-family:inherit;color:#fff;background:linear-gradient(135deg,#7c5cff,#22c1ff);cursor:pointer;transition:transform .15s,box-shadow .2s;display:flex;align-items:center;justify-content:center;gap:8px}
.copy:hover{box-shadow:0 10px 26px rgba(124,92,255,.45)}.copy:active{transform:scale(.96)}
.hint{font-size:12px;color:#8d90b8;line-height:1.45}
.logo img{filter:grayscale(1) contrast(2.4);mix-blend-mode:screen}
body.peer{display:block;padding:0}.peer .stage{min-height:450px}.peer .side{margin-top:12px}.peer .box,.peer .hint{display:none}
body,body.peer{display:block;padding:0;max-width:640px;margin:auto}.stage,.peer .stage{height:clamp(366px,69vh,650px);min-height:0;border-radius:28px;background:#10131a}.blob,.nm,.av,.lk,.drop.in,.hint{display:none!important}
#pattern{position:absolute;inset:-30px;display:grid;grid-template-columns:repeat(6,1fr);place-items:center;font-size:24px;opacity:.24;pointer-events:none}
.card{display:flex;flex-direction:column;align-items:center;width:min(74%,53vh,360px);padding:9% 0 6%;border-radius:14% / 12%;box-shadow:0 12px 44px #0002}
.qr{order:-1;width:80%;height:auto;aspect-ratio:1;margin:0}.qr img{display:block}.un{max-width:94%;font-size:clamp(13px,3.8vh,25px);overflow-wrap:anywhere;font-weight:800;text-transform:uppercase;margin-top:12px}.logo{width:16%;height:16%;margin:-8%;border-radius:32%}
.side,.peer .side{margin:12px auto;width:100%;display:flex;flex-direction:column;gap:9px}.box{padding:12px 16px;border-radius:20px}.sw,.em{display:grid;grid-template-columns:repeat(auto-fit,minmax(31px,1fr));gap:7px}.sw button,.em button{width:30px;height:30px;font-size:20px}.copy{order:-1;width:100%;font-size:15px;font-weight:600}.peer .stage{height:calc(100vh - 70px)}.peer .card{padding:7% 0}
@media(prefers-reduced-motion:reduce){*{animation:none!important;transition:none!important}}
</style></head><body>
<div class="stage" id="stage"><div class="bgl" id="bgA"></div><div class="bgl" id="bgB" style="opacity:0"></div><div class="blob"></div><div class="blob b2"></div>
<div id="pattern"></div><div class="card"><div class="av" id="av"></div><div class="nm" id="nm"></div><div class="un" id="un"></div>
<div class="qr"><img id="qr" alt=""><div class="logo">L</div></div><div class="lk" id="lk"></div>
<div class="drop" id="drop" style="display:none"></div></div></div>
<div class="side">
<div class="box"><h3>Фон</h3><div class="sw" id="sw"></div></div>
<div class="box"><h3>Эмодзи</h3><div class="em" id="em"></div></div>
<button class="copy" id="copy"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="2.2" stroke-linecap="round"><path d="M10 14a5 5 0 007 0l3-3a5 5 0 00-7-7l-1 1"/><path d="M14 10a5 5 0 00-7 0l-3 3a5 5 0 007 7l1-1"/></svg><span id="ct">Скопировать ссылку</span></button>
<div class="hint">Покажите код собеседнику — он отсканирует его камерой в Lumo на телефоне и сразу откроет ваш профиль.</div>
</div>
<script>
const BG=["#26282a", "#35434b", "#545e73", "#70778a", "#868993", "#999ba3", "#a43d60", "#c13e64", "#bc424a", "#c75441", "#b65a41", "#ae673a", "#a25a30", "#ac5035", "#a96d20", "#a18024", "#89812e", "#6d8134", "#5d873b", "#4c8c42", "#358754", "#368879", "#317888", "#34678c", "#435b88", "#505781", "#635687", "#79578a", "#8e5985", "#975073"].map(c=>[c,c+"cb"]);
const EM=["🎄", "🍬", "☕️", "🎁", "⛄️", "🧸", "🎅", "🦌", "🔔", "🧦", "⭐️", "🕯️", "", "😘", "❤️", "🔥", "😎", "😲", "❄️", "🌸", "🎉", "🚀", "🏆", "👻", "💎", "🥰", "🤭", "✨", "🥳", "💜", "🌟", "😂", "🤩", "😍", "🫶", "🎵", "🌈", "👑", "🍀", "⚡️", "🦋", "🪐", "🌙", "🌷", "🐾", "🎈"];
let st={bg:0,emoji:''},cur='A';
const post=s=>{try{window.chrome.webview.postMessage(s)}catch(e){}};
function setBg(i,instant){const g=BG[i]||BG[0];const nx=cur==='A'?'B':'A';const el=document.getElementById('bg'+nx),old=document.getElementById('bg'+cur);
 document.querySelector('.logo').style.background=`linear-gradient(140deg,${g[0]},${g[1]})`;
 document.getElementById('un').style.color=g[0];
 el.style.background=`radial-gradient(circle at 50% 30%,#ffffff36,transparent 58%),linear-gradient(150deg,${g[0]},${g[1]})`;
 if(!instant&&!matchMedia('(prefers-reduced-motion: reduce)').matches)el.animate([{clipPath:'circle(0% at 50% 100%)'},{clipPath:'circle(150% at 50% 100%)'}],{duration:480,easing:'ease-out'});if(instant){el.style.transition='none';old.style.transition='none'}el.style.opacity=1;old.style.opacity=0;
 setTimeout(()=>{el.style.transition='';old.style.transition=''},30);cur=nx;
 document.querySelectorAll('#sw button').forEach((b,k)=>b.classList.toggle('on',k===i))}
function setEmoji(e){
 const pattern=document.getElementById('pattern');pattern.replaceChildren();
 if(e)for(let i=0;i<60;i++){let x=document.createElement('span');x.textContent=e;x.style.transform=`translate(${Math.floor(i/6)%2?25:0}px) rotate(${(i%5-2)*9}deg)`;pattern.append(x)}
const d=document.getElementById('drop');if(!e){d.style.display='none';d.classList.remove('in')}else{d.textContent=e;d.style.display='flex';d.classList.remove('in');void d.offsetWidth;d.classList.add('in')}
 document.querySelectorAll('#em button').forEach(b=>b.classList.toggle('on',b.dataset.e===e))}
function save(){post('pref:'+JSON.stringify(st))}
document.getElementById('sw').innerHTML=BG.map((g,i)=>`<button style="background:linear-gradient(140deg,${g[0]},${g[1]})" data-i="${i}"></button>`).join('');
document.getElementById('em').innerHTML=EM.map(e=>`<button data-e="${e}">${e||'<svg width=18 height=18 viewBox="0 0 24 24" fill=none stroke="#8d90b8" stroke-width=2.2><circle cx=12 cy=12 r=9 /><path d="M6 18L18 6"/></svg>'}</button>`).join('');
document.querySelectorAll('#sw button').forEach(b=>b.onclick=()=>{st.bg=+b.dataset.i;setBg(st.bg);save()});
document.querySelectorAll('#em button').forEach(b=>b.onclick=()=>{st.emoji=b.dataset.e;setEmoji(st.emoji);save()});
document.getElementById('copy').onclick=()=>{post('copy');const t=document.getElementById('ct');t.textContent='Ссылка скопирована';setTimeout(()=>t.textContent='Скопировать ссылку',1800)};
function render(d){
 document.getElementById('nm').textContent=d.name;document.getElementById('un').textContent='@'+d.user;document.getElementById('lk').textContent=d.link;
 document.getElementById('qr').src=d.qr;
 const logo=document.querySelector('.logo');
 if(d.logo){const img=new Image();img.src=d.logo;logo.replaceChildren(img);}
 if(!matchMedia('(prefers-reduced-motion: reduce)').matches)
   logo.animate([{transform:'scale(.91)'},{transform:'scale(1)'}],{duration:1100,direction:'alternate',iterations:Infinity,easing:'ease-in-out'});
 const av=document.getElementById('av');av.textContent=d.initials;if(d.avatar){const i=new Image();i.onload=()=>{av.textContent='';av.appendChild(i)};i.src=d.avatar}
 try{if(d.style)st=Object.assign(st,JSON.parse(d.style))}catch(e){}
 if(d.peer){document.body.classList.add('peer');st={bg:d.tone,emoji:''}}
 setBg(st.bg,true);setEmoji(st.emoji)}
</script></body></html>
""";
}
