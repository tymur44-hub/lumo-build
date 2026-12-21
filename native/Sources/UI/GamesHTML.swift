// Сгенерировано web/build_games.py — страница игр вдвоём
let gamesHTML = #"""
<!doctype html>
<html lang="ru"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no,viewport-fit=cover">
<title>Игра</title>
<style>
:root{--bg:#0c0d1a;--panel:#15162c;--panel2:#1d1f3b;--line:rgba(255,255,255,.08);--text:#eef0ff;--muted:#8d90b8;--a1:#7c5cff;--a2:#22c1ff;--danger:#ff5b7a;--ok:#2bd67b;--gold:#f5b942;--cell:#23264a;--cell2:#2c2f58}
.light{--bg:#f6f5ff;--panel:#ffffff;--panel2:#efeefe;--line:rgba(20,20,60,.09);--text:#191a33;--muted:#6d6f93;--cell:#e9e7fb;--cell2:#d9d5f6}
*{box-sizing:border-box;-webkit-tap-highlight-color:transparent}
html,body{margin:0;height:100%;background:var(--bg);color:var(--text);font-family:-apple-system,BlinkMacSystemFont,"SF Pro Text",Roboto,"Segoe UI",Manrope,system-ui,sans-serif;overscroll-behavior:none;-webkit-user-select:none;user-select:none}
#app{min-height:100%;display:flex;flex-direction:column;padding:calc(env(safe-area-inset-top) + 10px) 16px calc(env(safe-area-inset-bottom) + 16px);max-width:560px;margin:0 auto}
.top{display:flex;align-items:center;gap:10px}
.top h1{flex:1;margin:0;font-size:18px;font-weight:800;text-align:center}
.ib{width:40px;height:40px;border-radius:50%;border:0;background:var(--panel);color:var(--text);display:grid;place-items:center;cursor:pointer;flex:none}
.ib svg{width:20px;height:20px}
.chip{display:inline-flex;align-items:center;gap:6px;padding:6px 11px;border-radius:999px;background:var(--panel);font-size:13px;font-weight:700;color:var(--gold)}
.chip svg{width:15px;height:15px}
.players{display:flex;align-items:center;gap:10px;margin-top:16px}
.pl{flex:1;min-width:0;display:flex;align-items:center;gap:10px;padding:10px 12px;border-radius:16px;background:var(--panel);border:2px solid transparent;transition:border-color .25s,box-shadow .25s}
.pl.r{flex-direction:row-reverse;text-align:right}
.pl.on{border-color:var(--a1);box-shadow:0 0 0 4px color-mix(in srgb,var(--a1) 18%,transparent)}
.pl .av{width:36px;height:36px;border-radius:50%;display:grid;place-items:center;font-weight:800;color:#fff;flex:none;background:linear-gradient(135deg,var(--a1),var(--a2))}
.pl .av.o{background:linear-gradient(135deg,#ff8a5b,#ff5b8a)}
.pl b{display:block;font-size:14px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.pl span{display:block;font-size:12px;color:var(--muted)}
.pl .mk{width:22px;height:22px;flex:none}
.vs{font-size:12px;font-weight:800;color:var(--muted)}
.status{margin:14px 0 4px;text-align:center;font-size:15px;font-weight:700;min-height:22px}
.status.me{color:var(--a1)}
.board-wrap{flex:1;display:flex;flex-direction:column;align-items:center;justify-content:center;padding:8px 0}
/* крестики-нолики */
.ttt{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));grid-template-rows:repeat(3,minmax(0,1fr));gap:8px;width:min(86vw,340px);height:min(86vw,340px)}
.ttt button{border:0;border-radius:18px;background:var(--panel);display:block;position:relative;cursor:pointer;padding:0;min-width:0;min-height:0;width:100%;height:100%;overflow:hidden;transition:transform .12s,background .2s}
.ttt button:active{transform:scale(.95)}
.ttt button.win{background:color-mix(in srgb,var(--a1) 26%,var(--panel))}
.ttt svg{position:absolute;left:18%;top:18%;width:64%;height:64%;overflow:visible}
.ttt .x line,.mk.x line{stroke:var(--a2);stroke-width:12;stroke-linecap:round}
.ttt .o circle,.mk.o circle{stroke:#ff6f8e;stroke-width:12;fill:none}
.mk.x line,.mk.o circle{stroke-width:14}
.draw line,.draw circle{stroke-dasharray:140;stroke-dashoffset:140;animation:dr .35s ease forwards}
.draw circle{stroke-dasharray:208;stroke-dashoffset:208;stroke-linecap:round}
.draw line+line{animation-delay:.15s}
@keyframes dr{to{stroke-dashoffset:0}}
/* шашки */
.ck{display:grid;grid-template-columns:repeat(8,1fr);width:min(94vw,440px);aspect-ratio:1;border-radius:14px;overflow:hidden;box-shadow:0 10px 30px rgba(0,0,0,.25)}
.ck div{position:relative;display:grid;place-items:center}
.ck .l{background:#e9dcc3}.ck .d{background:#8a5a3b}
.light .ck .l{background:#f1e6d0}.light .ck .d{background:#9b6a48}
.ck .d.hl{background:#a7743f}.ck .d.last{box-shadow:inset 0 0 0 3px rgba(255,214,102,.55)}
.ck .dot{position:absolute;width:30%;height:30%;border-radius:50%;background:rgba(124,92,255,.85);box-shadow:0 0 0 4px rgba(124,92,255,.25)}
.pc{width:78%;height:78%;border-radius:50%;display:grid;place-items:center;transition:transform .15s;box-shadow:0 3px 0 rgba(0,0,0,.35),inset 0 -3px 6px rgba(0,0,0,.18),inset 0 3px 5px rgba(255,255,255,.35)}
.pc.w{background:radial-gradient(circle at 35% 30%,#ffffff,#e4e1d6)}
.pc.b{background:radial-gradient(circle at 35% 30%,#4b4b57,#17171d)}
.pc.sel{transform:scale(1.1);box-shadow:0 0 0 3px var(--a1),0 6px 12px rgba(0,0,0,.35)}
.pc.can{animation:pul 1.6s ease-in-out infinite}
@keyframes pul{50%{box-shadow:0 0 0 3px rgba(124,92,255,.55),0 3px 0 rgba(0,0,0,.35)}}
.pc svg{width:58%;height:58%}
.pc.w svg{color:#b8892e}.pc.b svg{color:#f5c451}
/* морской бой */
.seaT{font-size:13px;font-weight:700;color:var(--muted);margin:6px 0;align-self:flex-start;width:min(92vw,400px);margin-left:auto;margin-right:auto}
.sea{display:grid;grid-template-columns:repeat(10,1fr);gap:3px;width:min(92vw,400px);aspect-ratio:1}
.sea.sm{width:min(60vw,250px);gap:2px}
.sea div{border-radius:5px;background:var(--cell);position:relative;display:grid;place-items:center}
.sea.big div.t{cursor:pointer}.sea.big div.t:hover{background:var(--cell2)}
.sea div.sh{background:color-mix(in srgb,var(--a1) 55%,var(--cell))}
.sea div.hit{background:#ff6f5b}.sea div.sunk{background:#b8344d}
.sea div.miss::after{content:"";width:22%;height:22%;border-radius:50%;background:var(--muted);opacity:.7}
.sea div.hit::after,.sea div.sunk::after{content:"";width:46%;height:46%;background:linear-gradient(45deg,transparent 42%,#fff 42%,#fff 58%,transparent 58%),linear-gradient(-45deg,transparent 42%,#fff 42%,#fff 58%,transparent 58%)}
/* --- живые эффекты --- */
.ttt{position:relative}
.ttt .wl{position:absolute;left:0;top:0;width:100%;height:100%;pointer-events:none;overflow:visible;z-index:2}
.wl line{stroke:#fff;stroke-width:10;stroke-linecap:round;filter:drop-shadow(0 0 8px rgba(255,255,255,.7));stroke-dasharray:1000;stroke-dashoffset:1000}
.wl.go line{animation:wl .45s cubic-bezier(.3,.7,.3,1) .15s forwards}.wl.done line{stroke-dashoffset:0}
@keyframes wl{to{stroke-dashoffset:0}}
.ttt button:active{transform:scale(.94)}
.pc.ghost{position:absolute;left:11%;top:11%;pointer-events:none}
#fx{position:fixed;inset:0;pointer-events:none;z-index:7;overflow:hidden}
#fx .sh{position:absolute;width:16px;height:16px;margin:-8px 0 0 -8px;border-radius:50%;background:radial-gradient(circle at 35% 30%,#fff,#9aa3b5 45%,#3a4252);box-shadow:0 4px 10px rgba(0,0,0,.45)}
#fx .rp{position:absolute;border:2px solid rgba(160,210,255,.9);border-radius:50%}
#fx .pt{position:absolute;width:7px;height:7px;margin:-3.5px 0 0 -3.5px;border-radius:50%}
#fx .fl{position:absolute;border-radius:50%;background:radial-gradient(circle,#fff 0,#ffd27a 30%,rgba(255,110,40,.6) 55%,rgba(255,80,20,0) 72%)}
.sea div.new::after{animation:pop .4s ease .34s both}
.sea div.new.hit,.sea div.new.sunk{animation:hitbg .45s ease .34s both}
@keyframes hitbg{0%{background:var(--cell)}}
.shake{animation:shk .45s cubic-bezier(.36,.07,.19,.97)}
@keyframes shk{10%,90%{transform:translateX(-1px)}20%,80%{transform:translateX(3px)}30%,50%,70%{transform:translateX(-5px)}40%,60%{transform:translateX(5px)}}
@keyframes pop{0%{transform:scale(.4);opacity:0}60%{transform:scale(1.15)}100%{transform:none}}
/* шахматы: деревянная доска, объёмные фигуры */
.chs{position:relative;width:min(94vw,440px);aspect-ratio:1;padding:14px;border-radius:16px;
 background:linear-gradient(145deg,#5a3a22,#3b2414 55%,#2a190d);box-shadow:0 18px 40px rgba(0,0,0,.4),inset 0 1px 0 rgba(255,255,255,.18),inset 0 -2px 4px rgba(0,0,0,.5)}
.chs .co{position:absolute;font-size:10px;font-weight:700;color:rgba(255,230,190,.65);pointer-events:none}
.chb{display:grid;grid-template-columns:repeat(8,1fr);grid-template-rows:repeat(8,1fr);width:100%;height:100%;border-radius:4px;overflow:hidden;box-shadow:0 0 0 2px rgba(0,0,0,.35),inset 0 0 18px rgba(0,0,0,.25)}
.chb>div{position:relative;display:grid;place-items:center}
.chb .l{background:linear-gradient(135deg,rgba(255,255,255,.12),rgba(0,0,0,.04)),repeating-linear-gradient(100deg,#ecd3a7 0 3px,#e6cb9c 3px 7px,#efd8ae 7px 9px)}
.chb .d{background:linear-gradient(135deg,rgba(255,255,255,.08),rgba(0,0,0,.08)),repeating-linear-gradient(80deg,#a3703f 0 4px,#9a6838 4px 7px,#a8753f 7px 10px)}
.chb .lm::before{content:"";position:absolute;inset:0;background:rgba(255,214,79,.42)}
.chb .sl::before{content:"";position:absolute;inset:0;background:rgba(124,92,255,.45)}
.chb .kc::after{content:"";position:absolute;inset:0;background:radial-gradient(circle,rgba(255,40,40,.85) 0,rgba(255,40,40,.35) 45%,transparent 72%)}
.chb .tg::after{content:"";position:absolute;width:30%;height:30%;border-radius:50%;background:rgba(40,30,20,.32)}
.chb .tg.cap::after{width:88%;height:88%;background:none;box-shadow:inset 0 0 0 5px rgba(40,30,20,.32)}
.cp{position:relative;z-index:1;width:92%;height:92%;display:block;filter:drop-shadow(0 3px 2px rgba(0,0,0,.45));transition:transform .15s;touch-action:none}
.cp svg{width:100%;height:100%;display:block}
.cp.lift{transform:scale(1.12) translateY(-6%);filter:drop-shadow(0 10px 8px rgba(0,0,0,.45))}
.cp.drag{position:fixed;z-index:10;pointer-events:none;transform:scale(1.25);filter:drop-shadow(0 14px 10px rgba(0,0,0,.45))}
.chtray{display:flex;align-items:center;gap:1px;min-height:22px;width:min(94vw,440px);margin:4px auto}
.chtray .cp{width:20px;height:20px;filter:drop-shadow(0 1px 1px rgba(0,0,0,.35))}
.chtray b{margin-left:6px;font-size:13px;color:var(--muted)}
.chmv{display:flex;gap:6px;overflow-x:auto;width:min(94vw,440px);margin:8px auto 0;padding-bottom:2px;scrollbar-width:none}
.chmv::-webkit-scrollbar{display:none}
.chmv span{flex:none;font-size:13px;padding:4px 8px;border-radius:8px;background:var(--panel);color:var(--muted)}
.chmv span.n{background:none;padding:4px 0 4px 4px}.chmv span:last-child{color:var(--text);background:color-mix(in srgb,var(--a1) 25%,var(--panel))}
.promo{position:fixed;inset:0;background:rgba(0,0,0,.45);display:flex;align-items:center;justify-content:center;z-index:9;animation:fade .2s}
.promo div{display:flex;gap:10px;padding:14px;border-radius:22px;background:var(--panel);box-shadow:0 20px 40px rgba(0,0,0,.4)}
.promo button{width:66px;height:66px;border:0;border-radius:16px;background:linear-gradient(135deg,#ecd3a7,#c9a06c);cursor:pointer;padding:6px}
.promo button:active{transform:scale(.94)}
@keyframes fade{from{opacity:0}}
.drawb{display:flex;align-items:center;gap:10px;margin-top:10px;padding:10px 12px;border-radius:16px;background:color-mix(in srgb,var(--gold) 18%,var(--panel));font-size:14px;font-weight:700}
.drawb span{flex:1}.drawb button{border:0;border-radius:12px;padding:8px 12px;font:inherit;font-weight:800;cursor:pointer}
/* таймер, статус соперника, реакции */
.clk{display:inline-block;margin-top:4px;padding:3px 8px;border-radius:9px;background:var(--panel2);font:800 15px/1.2 -apple-system,BlinkMacSystemFont,"SF Mono",Menlo,monospace;font-variant-numeric:tabular-nums;color:var(--text);letter-spacing:.5px}
.pl.on .clk{background:var(--a1);color:#fff}
.clk.low{background:#ff4d5e!important;color:#fff!important}.clk.low.tick{animation:clp 1s steps(2) infinite}
@keyframes clp{50%{opacity:.6}}
.clk.pz{opacity:.6}
.od{display:inline-block;width:8px;height:8px;border-radius:50%;margin-right:5px;vertical-align:1px;background:#8d90b8}
.od.on{background:#2bd67b;box-shadow:0 0 0 3px rgba(43,214,123,.22)}.od.game{background:#2bd67b;animation:odp 1.6s ease-in-out infinite}
@keyframes odp{50%{box-shadow:0 0 0 5px rgba(43,214,123,.12)}}
.leftb{display:flex;align-items:center;gap:10px;margin-top:10px;padding:11px 13px;border-radius:16px;background:color-mix(in srgb,#ff9f43 20%,var(--panel));font-size:14px;font-weight:700}
.leftb b{font-variant-numeric:tabular-nums;font-size:17px;color:#ff9f43}
.rbtn svg{width:22px;height:22px}
.rpick{position:fixed;left:50%;top:calc(env(safe-area-inset-top) + 58px);transform:translateX(-50%);display:grid;grid-template-columns:repeat(6,1fr);gap:4px;padding:8px;border-radius:20px;background:var(--panel);box-shadow:0 14px 40px rgba(0,0,0,.4);z-index:9;animation:rpi .22s cubic-bezier(.2,1.4,.4,1)}
@keyframes rpi{from{opacity:0;transform:translateX(-50%) scale(.85) translateY(-8px)}}
.rpick button{width:46px;height:46px;border:0;border-radius:14px;background:none;font-size:28px;cursor:pointer;padding:0}
.rpick button:active{transform:scale(.88)}
.rfly{position:fixed;z-index:8;width:76px;height:76px;pointer-events:none;margin:-38px 0 0 -38px}
.rfly img{width:100%;height:100%}.rfly span{font-size:56px;line-height:76px;display:block;text-align:center}
/* кнопки */
.acts{display:flex;gap:10px;margin-top:14px}
.btn{flex:1;height:52px;border:0;border-radius:16px;font:inherit;font-size:16px;font-weight:800;cursor:pointer;display:flex;align-items:center;justify-content:center;gap:8px;color:#fff;background:linear-gradient(135deg,var(--a1),var(--a2));transition:transform .12s,opacity .2s}
.btn:active{transform:scale(.97)}.btn[disabled]{opacity:.5}
.btn.ghost{background:var(--panel);color:var(--text)}.btn.red{background:var(--panel);color:var(--danger)}
.btn svg{width:20px;height:20px}
.res{margin-top:14px;padding:16px;border-radius:18px;text-align:center;background:var(--panel);animation:pop .45s ease}
.res b{display:block;font-size:22px}.res span{display:block;margin-top:4px;color:var(--muted);font-size:14px}
.res.win{background:linear-gradient(135deg,color-mix(in srgb,var(--a1) 30%,var(--panel)),color-mix(in srgb,var(--a2) 22%,var(--panel)))}
.err{position:fixed;left:50%;bottom:calc(env(safe-area-inset-bottom) + 24px);transform:translateX(-50%) translateY(20px);background:#1b1c30;color:#fff;padding:11px 16px;border-radius:14px;font-size:14px;opacity:0;transition:.25s;max-width:90vw;text-align:center;pointer-events:none;z-index:9}
.err.on{opacity:1;transform:translateX(-50%)}
.load{flex:1;display:grid;place-items:center;color:var(--muted)}
.sp{width:28px;height:28px;border:3px solid var(--line);border-top-color:var(--a1);border-radius:50%;animation:sp .8s linear infinite}
@keyframes sp{to{transform:rotate(360deg)}}
.ask{position:fixed;inset:0;background:rgba(0,0,0,.45);display:flex;align-items:flex-end;justify-content:center;padding:16px;opacity:0;transition:opacity .25s;z-index:8}
.ask.on{opacity:1}.askb{width:100%;max-width:420px;background:var(--panel);border-radius:22px;padding:18px;transform:translateY(30px);transition:transform .3s cubic-bezier(.2,.9,.3,1);margin-bottom:env(safe-area-inset-bottom)}
.ask.on .askb{transform:none}.askb b{display:block;font-size:18px}.askb span{display:block;color:var(--muted);margin-top:4px;font-size:14px}
.hint{text-align:center;color:var(--muted);font-size:13px;margin-top:8px}
</style></head>
<body><div id="app"><div class="load"><div class="sp"></div></div></div><div class="err" id="err"></div>
<script>
/*CFG*/
(function(){
var C=window.LUMO_GAME||{}; if(C.theme==='light') document.documentElement.classList.add('light');
var G=null, busy=false, sel=null, partial=[], lastVer=-1, timer=null, prevShots=0;
var $=function(q){return document.querySelector(q)};
var TITLES={ttt:'Крестики-нолики',checkers:'Шашки',sea:'Морской бой',chess:'Шахматы'};
var I={x:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round"><path d="M6 6l12 12M18 6 6 18"/></svg>',
 gem:'<svg viewBox="0 0 24 24" fill="currentColor"><path d="M6.5 3h11l4 6-9.5 12L2.5 9z" opacity=".9"/><path d="M2.5 9h19M9 3l3 6 3-6M12 9v12" stroke="#fff" stroke-opacity=".35" stroke-width="1" fill="none"/></svg>',
 crown:'<svg viewBox="0 0 24 24" fill="currentColor"><path d="M3 7l4.5 4L12 4l4.5 7L21 7l-2 12H5z"/></svg>',
 flag:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M5 21V4M5 4h11l-2 4 2 4H5"/></svg>',
 shuffle:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M16 3h5v5M4 20 21 3M21 16v5h-5M15 15l6 6M4 4l5 5"/></svg>',
 check:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12.5l4.5 4.5L19 7"/></svg>',
 play:'<svg viewBox="0 0 24 24" fill="currentColor"><path d="M7 4.5v15l13-7.5z"/></svg>',
 smile:'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9.2"/><path d="M8 14.2c1 1.4 2.4 2.1 4 2.1s3-.7 4-2.1"/><circle cx="9" cy="9.8" r="1.1" fill="currentColor" stroke="none"/><circle cx="15" cy="9.8" r="1.1" fill="currentColor" stroke="none"/></svg>'};
function esc(s){return String(s==null?'':s).replace(/[&<>"]/g,function(c){return{'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]})}
function toast(t){var e=$('#err');e.textContent=t;e.classList.add('on');clearTimeout(e._t);e._t=setTimeout(function(){e.classList.remove('on')},2600)}
function ask(t,sub,yes,fn){ var o=document.createElement('div'); o.className='ask'; o.innerHTML='<div class="askb"><b>'+esc(t)+'</b><span>'+esc(sub)+'</span><div class="acts"><button class="btn ghost" data-n>Отмена</button><button class="btn" style="background:var(--danger)" data-y>'+esc(yes)+'</button></div></div>';
  document.body.appendChild(o); requestAnimationFrame(function(){o.classList.add('on')});
  var done=function(){ o.classList.remove('on'); setTimeout(function(){o.remove()},250); };
  o.onclick=function(e){ if(e.target===o||e.target.hasAttribute('data-n')) done(); if(e.target.hasAttribute('data-y')){ done(); fn(); } }; }
/* свернуть игру вниз (приложение оставит её полоской внизу экрана) — если игра идёт и приложение это умеет */
function post(msg){ try{ if(window.webkit&&webkit.messageHandlers&&webkit.messageHandlers.lumo) return webkit.messageHandlers.lumo.postMessage(msg); }catch(e){}
  try{ if(window.LumoBridge&&LumoBridge.post) return LumoBridge.post(msg); }catch(e){} try{ parent.postMessage({lumoGame:msg},'*'); }catch(e){} }
function closeOrMin(){ if(C.mini&&G&&(G.status==='active'||G.status==='setup'||G.status==='invite')&&player()) return post('minimize'); close(); }
var lastInfo='';
function postInfo(){ if(!C.mini||!G) return; var t=TITLES[G.kind]||'Игра', s=G.status==='done'?'Партия окончена':G.status==='invite'?'Ждём соперника':G.status==='active'&&player()?(G.turn===G.me?'Ваш ход':'Ход соперника'):statusText();
  if(G.clock&&G.status==='active'){ var my=G.me===G.p1?'w':'b'; s+=' · '+fmtClock(G.clock[my]); }
  var m='info|'+t+'|'+s+'|'+G.kind; if(m!==lastInfo){ lastInfo=m; post(m); } }
function close(){ try{ if(window.webkit&&webkit.messageHandlers&&webkit.messageHandlers.lumo) return webkit.messageHandlers.lumo.postMessage('close'); }catch(e){}
  try{ if(window.LumoBridge) return LumoBridge.leave(); }catch(e){} try{ parent.postMessage({lumoGame:'close'},'*'); }catch(e){} }
function lum(n){var m=n%10,mm=n%100;return n+' '+(m===1&&mm!==11?'люмен':m>=2&&m<=4&&(mm<10||mm>=20)?'люмена':'люменов')}
function api(body){ return fetch(C.api,{method:'POST',headers:{'Content-Type':'application/json',apikey:C.apikey||'',Authorization:'Bearer '+C.token},body:JSON.stringify(body)})
  .then(function(r){ return r.json().then(function(j){ if(r.status===401) throw new Error('Сессия устарела — закройте и откройте игру заново'); if(j.error) throw new Error(j.error); return j; }); }); }
function act(body){ if(busy) return; busy=true; body.game_id=C.gameId; return api(body).then(function(g){ busy=false; set(g); }).catch(function(e){ busy=false; toast(e.message); poll(); }); }
function set(g){ G=g; lastVer=g.ver; render(); }
function poll(){ if(document.hidden||busy) return; api({action:'get',game_id:C.gameId}).then(function(g){ if(g.ver!==lastVer||!G) return set(g);
    // ход не менялся — обновляем только часы, статус соперника и реакции, без перерисовки доски
    var re=(G.opp_in_game!==g.opp_in_game)||(G.opp_online!==g.opp_online)||((G.opp_left_ms==null)!==(g.opp_left_ms==null))||(!!(G.clock&&G.clock.paused)!==!!(g.clock&&g.clock.paused));
    G.clock=g.clock; G.opp_in_game=g.opp_in_game; G.opp_online=g.opp_online; G.opp_left_ms=g.opp_left_ms; G.reacts=g.reacts; G._recv=Date.now(); G._flag=0; G._lflag=0;
    if(re&&!chDrag) render(); else { tickClocks(); showReacts(); } }).catch(function(e){ if(!G) $('#app').innerHTML='<div class="load">'+esc(e.message)+'</div>'; }); }
function startPoll(){ clearInterval(timer); timer=setInterval(poll,1500); }
document.addEventListener('visibilitychange',function(){ if(!document.hidden) poll(); });
window.lumoToken=function(t){ C.token=t; };

function me(){return G.me} function iAmP1(){return G.me===G.p1} function player(){return G.me===G.p1||G.me===G.p2}
function oppName(){return iAmP1()?G.p2n:G.p1n}
function statusText(){
  var g=G;
  if(g.status==='invite') return g.me===g.p1?'Ждём соперника…':'Вас приглашают сыграть';
  if(g.status==='declined') return 'Приглашение отклонено';
  if(g.status==='canceled') return 'Игра отменена';
  if(g.status==='setup') return (g.state.ready||{})[g.me]?'Ждём, пока соперник расставит корабли':player()?'Расставьте корабли':'Игроки расставляют корабли';
  if(g.status==='done') return '';
  if(!player()) return 'Ходит '+(g.turn===g.p1?g.p1n:g.p2n);
  return g.turn===g.me?'Ваш ход':'Ход соперника';
}
function mark(kind,isP1){ if(kind==='ttt') return isP1?'<svg class="mk x" viewBox="0 0 100 100"><line x1="20" y1="20" x2="80" y2="80"/><line x1="80" y1="20" x2="20" y2="80"/></svg>':'<svg class="mk o" viewBox="0 0 100 100"><circle cx="50" cy="50" r="32"/></svg>';
  if(kind==='checkers') return '<span class="pc '+(isP1?'w':'b')+'" style="width:22px;height:22px;flex:none"></span>';
  if(kind==='chess') return '<span class="cp" style="width:26px;height:26px;flex:none">'+chPiece(isP1?'K':'k')+'</span>'; return ''; }
function head(){
  var g=G, t1=g.status==='active'&&g.turn===g.p1, t2=g.status==='active'&&g.turn===g.p2;
  var sub=function(id,isP1){
    if(id===g.me) return 'Вы';
    if(g.status==='done'&&g.winner===id) return 'Победитель';
    if(id&&player()&&g.status!=='done'){ var st=g.opp_in_game?['game','в игре']:g.opp_online?['on','в сети']:['','не в сети']; return '<i class="od '+st[0]+'"></i>'+st[1]; }
    return isP1?'Создал игру':'Соперник'; };
  var clk=function(isP1){ if(!g.clock) return ''; return '<br><span class="clk" data-side="'+(isP1?'w':'b')+'">'+fmtClock(g.clock[isP1?'w':'b'])+'</span>'; };
  var p=function(id,nm,on,cls,isP1){ return '<div class="pl '+cls+(on?' on':'')+'" data-uid="'+esc(id||'')+'"><div class="av'+(isP1?'':' o')+'">'+esc((nm||'?').charAt(0).toUpperCase())+'</div><div style="min-width:0;flex:1"><b>'+esc(nm||'Ожидание…')+'</b><span>'+sub(id,isP1)+'</span>'+clk(isP1)+'</div>'+mark(g.kind,isP1)+'</div>'; };
  var canReact=player()&&(g.status==='active'||g.status==='setup');
  return '<div class="top"><button class="ib" id="gX" title="Свернуть">'+I.x+'</button><h1>'+TITLES[g.kind]+'</h1>'+(canReact?'<button class="ib rbtn" id="gR" title="Реакция">'+I.smile+'</button>':'')+(g.stake?'<span class="chip" title="Ставка каждого игрока">'+I.gem+g.stake+'</span>':(canReact?'':'<span style="width:40px"></span>'))+'</div>'+
   '<div class="players">'+p(g.p1,g.p1n,t1,'',true)+'<span class="vs">VS</span>'+p(g.p2,g.p2n,t2,'r',false)+'</div>'+
   '<div class="status'+(g.status==='active'&&g.turn===g.me?' me':'')+'">'+esc(statusText())+'</div>';
}
function result(){
  var g=G; if(g.status!=='done') return '';
  var bank=g.stake*2, win=g.winner===g.me, why={resign:' — соперник сдался',timeout:' — соперник не ходил больше суток',no_moves:'',fleet:'',line:'',mate:' — мат',time:' — у соперника кончилось время',abandon:' — соперник вышел из игры'}[g.result]||'';
  var drawWhy={stalemate:'Пат',material:'Недостаточно фигур для мата',fifty:'50 ходов без взятий',repetition:'Троекратное повторение',agreed:'По согласию',time_draw:'Время вышло, но матовать нечем'}[g.result];
  if(!g.winner) return '<div class="res"><b>Ничья'+(drawWhy?' · '+drawWhy:'')+'</b><span>'+(g.stake?'Ставки вернулись игрокам':'Хорошая партия')+'</span></div>';
  if(!player()) return '<div class="res"><b>Победил(а) '+esc(g.winner===g.p1?g.p1n:g.p2n)+'</b>'+(g.stake?'<span>Выигрыш: '+lum(bank)+'</span>':'')+'</div>';
  if(win) return '<div class="res win"><b>'+(g.result==='mate'?'Мат! ':'')+'Вы победили'+(g.result==='resign'?'':'!')+'</b><span>'+(g.stake?'Выигрыш: +'+lum(bank):'Отличная игра')+esc(g.result==='resign'||g.result==='timeout'||g.result==='time'||g.result==='abandon'?why:'')+'</span></div>';
  return '<div class="res"><b>Победил(а) '+esc(oppName())+'</b><span>'+(g.result==='time'?'У вас кончилось время. ':g.result==='abandon'?'Вы вышли из игры больше чем на 30 секунд. ':'')+(g.stake?'Ставка ушла сопернику':'В следующий раз получится')+'</span></div>';
}
function actions(){
  var g=G, h='';
  if(g.status==='invite'){
    if(g.me===g.p1) h='<button class="btn red" data-a="cancel">Отменить'+(g.stake?' и вернуть ставку':'')+'</button>';
    else h='<button class="btn ghost" data-a="decline">Отклонить</button><button class="btn" data-a="join">'+I.play+(g.stake?'Принять · '+g.stake:'Принять')+'</button>';
  } else if(g.status==='setup'&&player()&&!(g.state.ready||{})[g.me]){
    h='<button class="btn ghost" data-a="shuffle">'+I.shuffle+'Перемешать</button><button class="btn" data-a="ready">'+I.check+'Готов</button>';
  } else if((g.status==='active'||g.status==='setup')&&player()){
    var stale=g.status==='active'&&g.turn!==g.me&&Date.now()-new Date(g.updated_at).getTime()>864e5;
    h=(stale?'<button class="btn" data-a="claim">Забрать победу</button>':'')+(g.kind==='chess'&&g.status==='active'&&!(g.state&&g.state.draw)?'<button class="btn ghost" data-a="draw_offer">Ничья?</button>':'')+'<button class="btn red" data-a="resign">'+I.flag+'Сдаться</button>';
  } else if(g.status!=='active') h='<button class="btn ghost" id="gDone">Закрыть</button>';
  return h?'<div class="acts">'+h+'</div>':'';
}
/* ---- часы ---- */
function fmtClock(msv){ msv=Math.max(0,msv||0); var s=Math.ceil(msv/1000); if(msv<10000&&msv>0) return (msv/1000).toFixed(1).replace('.',','); var m=Math.floor(s/60); return m+':'+String(s%60).padStart(2,'0'); }
var clockTimer=null;
function tickClocks(){ clearInterval(clockTimer); if(!G) return;
  var upd=function(){ var el=Date.now()-(G._recv||Date.now());
    if(G.clock){ ['w','b'].forEach(function(sd){ var e=document.querySelector('.clk[data-side="'+sd+'"]'); if(!e) return;
      var v=G.clock[sd]-(G.clock.running===sd?el:0); e.textContent=fmtClock(v);
      e.classList.toggle('low',v<20000&&G.status==='active'); e.classList.toggle('tick',G.clock.running===sd&&v<10000); e.classList.toggle('pz',!!G.clock.paused);
      if(G.clock.running===sd&&v<=0&&!G._flag){ G._flag=1; poll(); } }); }
    var lb=document.getElementById('gLeft'); if(lb&&G.opp_left_ms!=null){ var lv=G.opp_left_ms-el; lb.textContent=fmtClock(lv); if(lv<=0&&!G._lflag){ G._lflag=1; poll(); } } };
  upd(); if(G.status==='active') clockTimer=setInterval(upd,100); }
/* ---- реакции во время игры ---- */
var REACTS=['👍','👏','😂','😮','😢','😡','🔥','❤️','🤝','🤔','😎','🎉'], seenReact={};
function reactPick(){ var o=document.querySelector('.rpick'); if(o){ o.remove(); return; }
  o=document.createElement('div'); o.className='rpick'; o.innerHTML=REACTS.map(function(e){return '<button>'+e+'</button>';}).join('');
  document.body.appendChild(o);
  o.onclick=function(ev){ var bt=ev.target.closest('button'); if(!bt) return; o.remove(); var e=bt.textContent;
    flyReact(G.me,e); seenReact[G.me]=Date.now()+1;
    api({action:'react',game_id:C.gameId,emoji:e}).catch(function(err){ toast(err.message); }); };
  setTimeout(function(){ document.addEventListener('click',function h(ev){ if(!ev.target.closest('.rpick')&&!ev.target.closest('#gR')){ var x=document.querySelector('.rpick'); if(x) x.remove(); document.removeEventListener('click',h); } }); },0); }
function emoCode(e){ return [].map.call(Array.from(e),function(c){return c.codePointAt(0).toString(16);}).join('_'); }
function flyReact(uid,e){
  var card=document.querySelector('.pl[data-uid="'+uid+'"]'), r=card?card.getBoundingClientRect():{left:innerWidth/2-20,top:120,width:40,height:40};
  var f=document.createElement('div'); f.className='rfly'; f.style.left=(r.left+r.width/2)+'px'; f.style.top=(r.top+r.height/2)+'px';
  var img=new Image(); img.src='https://fonts.gstatic.com/s/e/notoemoji/latest/'+emoCode(e)+'/512.webp';
  img.onerror=function(){ if(img.src.indexOf('_fe0f')>0){ img.src=img.src.replace(/_fe0f/g,''); return; } f.innerHTML='<span>'+e+'</span>'; };
  f.appendChild(img); document.body.appendChild(f);
  var dx=(Math.random()*60-30);
  f.animate([{transform:'scale(.2) translateY(0)',opacity:0},{transform:'scale(1.25) translateY(-20px)',opacity:1,offset:.18},{transform:'scale(1) translateY(-60px) translateX('+dx/2+'px)',opacity:1,offset:.65},{transform:'scale(.8) translateY(-140px) translateX('+dx+'px)',opacity:0}],{duration:2600,easing:'cubic-bezier(.2,.8,.3,1)'}).onfinish=function(){ f.remove(); };
  try{ navigator.vibrate&&navigator.vibrate(12); }catch(x){} }
function showReacts(){ var rs=G.reacts||{}; Object.keys(rs).forEach(function(uid){ if(uid===G.me) return; var t=new Date(rs[uid].at).getTime(); if(!(seenReact[uid]>=t)){ seenReact[uid]=t; flyReact(uid,rs[uid].e); } }); }
function render(){
  var g=G, body='';
  if(g.kind==='ttt') body=renderTTT(); else if(g.kind==='checkers') body=renderCk(); else if(g.kind==='chess') body=renderChess(); else body=renderSea();
  var stakeHint=g.status==='invite'&&g.stake?'<div class="hint">Каждый игрок ставит '+lum(g.stake)+'. Победитель забирает '+lum(g.stake*2)+', при ничьей ставки возвращаются.</div>':'';
  var leftB=G.opp_left_ms!=null&&G.status==='active'?'<div class="leftb"><span style="flex:1">Соперник вышел из игры. Часы стоят. Не вернётся — победа ваша через</span><b id="gLeft">'+fmtClock(G.opp_left_ms)+'</b></div>':'';
  $('#app').innerHTML=head()+leftB+'<div class="board-wrap">'+body+'</div>'+result()+stakeHint+actions();
  $('#gX').onclick=closeOrMin; var d=$('#gDone'); if(d) d.onclick=close;
  postInfo();
  var rb=$('#gR'); if(rb) rb.onclick=reactPick;
  G._recv=Date.now(); tickClocks(); showReacts();
  [].forEach.call(document.querySelectorAll('[data-a]'),function(b){ b.onclick=function(){ var a=b.dataset.a;
    if(a==='resign') return ask('Сдаться?',G.stake?'Ставка уйдёт сопернику.':'Победа достанется сопернику.','Сдаться',function(){ act({action:'resign'}); });
    if(a==='draw_offer') return ask('Предложить ничью?','Если соперник согласится, партия закончится вничью'+(G.stake?' и ставки вернутся.':'.'),'Предложить',function(){ act({action:'draw_offer'}); });
    act({action:a}); }; });
  bind();
  try{ fx(); }catch(e){}
}
/* ---- живые эффекты: движение шашек, линия победы, выстрелы ---- */
var fxCkBoard=null, fxCkKey=null, fxSeaKey=null, fxTttWin=null;
function fxLayer(){ var l=document.getElementById('fx'); if(!l){ l=document.createElement('div'); l.id='fx'; document.body.appendChild(l); } return l; }
function rnd(a,b){ return a+Math.random()*(b-a); }
function fx(){ if(G.kind==='checkers') fxCk(); else if(G.kind==='sea') fxSea(); else if(G.kind==='chess') fxChess(); else fxTtt(); }
function fxTtt(){
  var b=G.state.board, L=[[0,1,2],[3,4,5],[6,7,8],[0,3,6],[1,4,7],[2,5,8],[0,4,8],[2,4,6]], w=null;
  L.forEach(function(l){ if(b[l[0]]!=='.'&&b[l[0]]===b[l[1]]&&b[l[0]]===b[l[2]]) w=l; });
  var box=document.querySelector('.ttt'); if(!w||!box) return;
  var cells=box.querySelectorAll('button'), br=box.getBoundingClientRect();
  var c=function(i){ var e=cells[i]; return [e.offsetLeft+e.offsetWidth/2, e.offsetTop+e.offsetHeight/2]; }; br={width:box.clientWidth,height:box.clientHeight};
  var a=c(w[0]), z=c(w[2]), dx=z[0]-a[0], dy=z[1]-a[1], len=Math.hypot(dx,dy)||1, ex=dx/len*28, ey=dy/len*28;
  var key=w.join(','), fresh=fxTttWin!==key; fxTttWin=key;
  box.insertAdjacentHTML('beforeend','<svg class="wl '+(fresh?'go':'done')+'" viewBox="0 0 '+br.width+' '+br.height+'"><line x1="'+(a[0]-ex)+'" y1="'+(a[1]-ey)+'" x2="'+(z[0]+ex)+'" y2="'+(z[1]+ey)+'"/></svg>');
}
function ckCell(p){ return document.querySelector('.ck [data-r="'+p[0]+'"][data-c="'+p[1]+'"]'); }
function fxCk(){
  var b=G.state.board, last=G.state.last||[], key=JSON.stringify(last);
  if(fxCkKey===null){ fxCkKey=key; fxCkBoard=b; return; }   // первый показ — без анимации
  if(key===fxCkKey){ fxCkBoard=b; return; }
  var prev=fxCkBoard; fxCkKey=key; fxCkBoard=b;
  if(last.length<2) return;
  var dest=ckCell(last[last.length-1]), pc=dest&&dest.querySelector('.pc'); if(!pc) return;
  var dr=dest.getBoundingClientRect(), seg=last.length-1, frames=[];
  var pos=function(p){ var r=ckCell(p).getBoundingClientRect(); return [r.left-dr.left, r.top-dr.top]; };
  for(var i=0;i<seg;i++){
    var A=pos(last[i]), B=pos(last[i+1]), jump=Math.abs(last[i+1][0]-last[i][0])>1;
    frames.push({offset:i/seg, transform:'translate('+A[0]+'px,'+A[1]+'px) scale(1)', boxShadow:'0 3px 0 rgba(0,0,0,.35)'});
    frames.push({offset:(i+.5)/seg, transform:'translate('+((A[0]+B[0])/2)+'px,'+((A[1]+B[1])/2-(jump?14:6))+'px) scale('+(jump?1.22:1.1)+')', boxShadow:'0 14px 14px rgba(0,0,0,.35)'});
  }
  frames.push({offset:1, transform:'translate(0,0) scale(1)', boxShadow:'0 3px 0 rgba(0,0,0,.35)'});
  var D=Math.min(1600, 300*seg+80);
  pc.style.zIndex=3; pc.style.position='relative';
  var an=pc.animate(frames,{duration:D,easing:'cubic-bezier(.35,.1,.25,1)'}); an.onfinish=function(){ pc.style.zIndex=''; };
  // приземление: лёгкая отдача
  setTimeout(function(){ pc.animate([{transform:'scale(1.08,.92)'},{transform:'scale(1)'}],{duration:180,easing:'ease-out'}); },D);
  // сбитые шашки: исчезают в момент, когда через них перепрыгнули
  if(prev){ var from=last[0][0]*8+last[0][1];
    for(var i2=0;i2<seg;i2++){ var a2=last[i2], z2=last[i2+1], dr2=Math.sign(z2[0]-a2[0]), dc2=Math.sign(z2[1]-a2[1]);
      for(var r=a2[0]+dr2,c=a2[1]+dc2;r!==z2[0];r+=dr2,c+=dc2){ var idx=r*8+c; if(idx===from||prev[idx]==='.'||b[idx]!=='.') continue;
        (function(cell,ch,delay){ if(!cell) return; var g=document.createElement('span'); g.className='pc ghost '+ch.toLowerCase(); if(ch===ch.toUpperCase()) g.innerHTML=I.crown; cell.appendChild(g);
          var rot=rnd(-40,40); g.animate([{opacity:1,transform:'scale(1)'},{opacity:1,transform:'scale(1.12) translateY(-4px)',offset:.25},{opacity:0,transform:'scale(.2) translateY(-30px) rotate('+rot+'deg)'}],{duration:520,delay:delay,easing:'cubic-bezier(.4,0,.6,1)',fill:'both'}).onfinish=function(){ g.remove(); };
        })(ckCell([r,c]), prev[idx], (i2+.5)/seg*D);
      } } }
}
function seaCellEl(big,x,y){ return document.querySelector('.sea.'+(big?'big':'sm')+' [data-x="'+x+'"][data-y="'+y+'"]'); }
function fxSea(){
  var l=G.state.last, key=l?l.by+':'+l.x+':'+l.y+':'+((G.state.shots||{})[l.by]||[]).length:'';
  if(fxSeaKey===null){ fxSeaKey=key; return; } if(!l||key===fxSeaKey) return; fxSeaKey=key;
  var mine=l.by===G.me, cell=seaCellEl(mine,l.x,l.y); if(!cell) return;
  var r=cell.getBoundingClientRect(), cx=r.left+r.width/2, cy=r.top+r.height/2, L=fxLayer();
  // снаряд летит по дуге
  var sh=document.createElement('div'); sh.className='sh'; L.appendChild(sh);
  var sx=mine?innerWidth/2:cx+rnd(-40,40), sy=mine?innerHeight+20:-30;
  var T=360, k=[]; for(var i=0;i<=10;i++){ var t=i/10, x=sx+(cx-sx)*t, y=sy+(cy-sy)*t-Math.sin(t*Math.PI)*(mine?120:40); k.push({transform:'translate('+x+'px,'+y+'px) scale('+(mine?1.8-1.2*t:0.8+0.2*t)+')',offset:t}); }
  sh.animate(k,{duration:T,easing:'cubic-bezier(.45,.05,.55,.95)',fill:'both'}).onfinish=function(){ sh.remove(); boom(); };
  function boom(){
    if(l.h){
      var big=!!l.sunk, n=big?22:14;
      var f=document.createElement('div'); f.className='fl'; var fs=big?110:70; f.style.left=(cx-fs/2)+'px'; f.style.top=(cy-fs/2)+'px'; f.style.width=f.style.height=fs+'px'; L.appendChild(f);
      f.animate([{opacity:1,transform:'scale(.2)'},{opacity:.95,transform:'scale(1)',offset:.35},{opacity:0,transform:'scale(1.35)'}],{duration:big?650:480,easing:'ease-out'}).onfinish=function(){ f.remove(); };
      for(var i=0;i<n;i++){ var p=document.createElement('div'); p.className='pt'; var ang=rnd(0,Math.PI*2), sp=rnd(30,big?110:70), col=['#fff3b0','#ffb347','#ff6f3c','#5b5b66'][i%4]; p.style.background=col; p.style.left=cx+'px'; p.style.top=cy+'px'; L.appendChild(p);
        var dx=Math.cos(ang)*sp, dy=Math.sin(ang)*sp; p.animate([{transform:'translate(0,0) scale(1)',opacity:1},{transform:'translate('+dx*.6+'px,'+(dy*.6-10)+'px) scale(.9)',opacity:1,offset:.5},{transform:'translate('+dx+'px,'+(dy+40)+'px) scale(.3)',opacity:0}],{duration:rnd(500,big?1000:750),easing:'cubic-bezier(.2,.7,.4,1)'}).onfinish=function(){ this.effect.target.remove(); }; }
      var grid=cell.parentNode; grid.classList.remove('shake'); void grid.offsetWidth; grid.classList.add('shake');
      try{ navigator.vibrate&&navigator.vibrate(big?[30,40,30]:25); }catch(e){}
    } else {
      for(var j=0;j<3;j++){ var rp=document.createElement('div'); rp.className='rp'; rp.style.left=(cx-r.width/2)+'px'; rp.style.top=(cy-r.width/2)+'px'; rp.style.width=rp.style.height=r.width+'px'; L.appendChild(rp);
        rp.animate([{opacity:.9,transform:'scale(.3)'},{opacity:0,transform:'scale(2.4)'}],{duration:700,delay:j*120,easing:'ease-out',fill:'both'}).onfinish=function(){ this.effect.target.remove(); }; }
      for(var q=0;q<8;q++){ var d=document.createElement('div'); d.className='pt'; d.style.background='rgba(170,215,255,.95)'; d.style.left=cx+'px'; d.style.top=cy+'px'; L.appendChild(d);
        var a3=rnd(Math.PI*1.1,Math.PI*1.9), s3=rnd(14,34); d.animate([{transform:'translate(0,0)',opacity:1},{transform:'translate('+Math.cos(a3)*s3+'px,'+(Math.sin(a3)*s3-14)+'px)',opacity:1,offset:.45},{transform:'translate('+Math.cos(a3)*s3*1.4+'px,'+(Math.sin(a3)*s3+18)+'px) scale(.4)',opacity:0}],{duration:600,easing:'ease-out'}).onfinish=function(){ this.effect.target.remove(); }; }
    }
  }
}
/* ---- крестики-нолики ---- */
var tttLast='';
function renderTTT(){
  var b=G.state.board, w=null, L=[[0,1,2],[3,4,5],[6,7,8],[0,3,6],[1,4,7],[2,5,8],[0,4,8],[2,4,6]];
  L.forEach(function(l){ if(b[l[0]]!=='.'&&b[l[0]]===b[l[1]]&&b[l[0]]===b[l[2]]) w=l; });
  var h='<div class="ttt">';
  for(var i=0;i<9;i++){ var c=b[i], fresh=c!=='.'&&tttLast&&tttLast[i]==='.';
    h+='<button data-i="'+i+'" class="'+(w&&w.indexOf(i)>=0?'win':'')+'">'+(c==='x'?'<svg class="x'+(fresh?' draw':'')+'" viewBox="0 0 100 100"><line x1="18" y1="18" x2="82" y2="82"/><line x1="82" y1="18" x2="18" y2="82"/></svg>':c==='o'?'<svg class="o'+(fresh?' draw':'')+'" viewBox="0 0 100 100"><circle cx="50" cy="50" r="33"/></svg>':'')+'</button>'; }
  tttLast=b; return h+'</div>';
}
/* ---- шашки ---- */
function flip(){ return G.me===G.p2; }
function renderCk(){
  var b=G.state.board, myTurn=G.status==='active'&&G.turn===G.me, moves=myTurn?(G.moves||[]):[], last=G.state.last||[];
  var cand=moves.filter(function(m){ for(var k=0;k<partial.length;k++){ if(!m[k]||m[k][0]!==partial[k][0]||m[k][1]!==partial[k][1]) return false; } return true; });
  var dots={}, can={};
  if(partial.length) cand.forEach(function(m){ var n=m[partial.length]; if(n) dots[n[0]*8+n[1]]=1; });
  moves.forEach(function(m){ can[m[0][0]*8+m[0][1]]=1; });
  var lastSet={}; last.forEach(function(s){ lastSet[s[0]*8+s[1]]=1; });
  var h='<div class="ck">';
  for(var rr=0;rr<8;rr++) for(var cc=0;cc<8;cc++){
    var r=flip()?7-rr:rr, c=flip()?7-cc:cc, i=r*8+c, dark=(r+c)%2===1, p=b[i];
    var selHere=partial.length&&partial[0][0]===r&&partial[0][1]===c;
    var cur=partial.length&&partial[partial.length-1][0]===r&&partial[partial.length-1][1]===c;
    h+='<div class="'+(dark?'d':'l')+(cur&&partial.length>1?' hl':'')+(lastSet[i]?' last':'')+'" data-r="'+r+'" data-c="'+c+'">';
    if(p!=='.') h+='<span class="pc '+p.toLowerCase()+(selHere?' sel':'')+(!partial.length&&can[i]?' can':'')+'">'+(p===p.toUpperCase()?I.crown:'')+'</span>';
    if(dots[i]) h+='<span class="dot"></span>';
    h+='</div>';
  }
  h+='</div>';
  if(myTurn&&moves.length&&moves.some(function(m){return m.length>2||Math.abs(m[1][0]-m[0][0])>1&&b[m[0][0]*8+m[0][1]]===b[m[0][0]*8+m[0][1]].toLowerCase()})) h+='<div class="hint">Взятие обязательно</div>';
  return h;
}
function ckTap(r,c){
  var moves=G.moves||[]; if(G.status!=='active'||G.turn!==G.me) return;
  var starts=moves.filter(function(m){return m[0][0]===r&&m[0][1]===c});
  if(starts.length&&(!partial.length||partial.length===1)){ partial=[[r,c]]; return render(); }
  if(!partial.length) return;
  var next=partial.concat([[r,c]]);
  var cand=moves.filter(function(m){ if(m.length<next.length) return false; for(var k=0;k<next.length;k++) if(m[k][0]!==next[k][0]||m[k][1]!==next[k][1]) return false; return true; });
  if(!cand.length){ partial=[]; return render(); }
  var exact=cand.filter(function(m){return m.length===next.length});
  if(exact.length&&cand.length===exact.length){ partial=[]; return act({action:'move',path:next}); }
  partial=next; render();
}
/* ---- морской бой ---- */
function seaGrid(cls,cells,clickable){ var h='<div class="sea '+cls+'">'; for(var y=0;y<10;y++) for(var x=0;x<10;x++){ var k=cells[x*10+y]||''; h+='<div class="'+k+(clickable&&!k?' t':'')+'" data-x="'+x+'" data-y="'+y+'"></div>'; } return h+'</div>'; }
function renderSea(){
  var g=G, mineShips=g.myShips||[], shots=g.state.shots||{}, opp=g.me===g.p1?g.p2:g.p1;
  var own={}, enemy={};
  mineShips.forEach(function(s){ s.forEach(function(c){ own[c[0]*10+c[1]]='sh'; }); });
  (shots[opp]||[]).forEach(function(s){ var k=s.x*10+s.y; own[k]=s.s?'sunk':s.h?'hit':(own[k]?own[k]:'miss'); });
  var mineShots=shots[g.me]||[], last=g.state.last;
  mineShots.forEach(function(s){ enemy[s.x*10+s.y]=s.s?'sunk':s.h?'hit':'miss'; });
  if(g.oppShips) g.oppShips.forEach(function(s){ s.forEach(function(c){ var k=c[0]*10+c[1]; if(!enemy[k]) enemy[k]='sh'; }); });
  if(last&&last.by===g.me&&enemy[last.x*10+last.y]) enemy[last.x*10+last.y]+=' new';
  if(last&&last.by!==g.me&&own[last.x*10+last.y]) own[last.x*10+last.y]+=' new';
  if(!player()) return '<div class="hint">Морской бой идёт между '+esc(g.p1n)+' и '+esc(g.p2n||'…')+'</div>';
  if(g.status==='setup'||g.status==='invite') return '<div class="seaT">Ваш флот'+(g.status==='setup'&&!mineShips.length?' — нажмите «Перемешать»':'')+'</div>'+seaGrid('',own,false);
  var info='';
  if(last){ var whoMe=last.by===g.me; info='<div class="hint">'+(whoMe?(last.sunk?'Корабль потоплен! Стреляйте ещё':last.h?'Попадание! Стреляйте ещё':'Мимо'):(last.sunk?'Соперник потопил ваш корабль':last.h?'Соперник попал':'Соперник промахнулся'))+'</div>'; }
  return '<div class="seaT">Поле соперника</div>'+seaGrid('big',enemy,g.status==='active'&&g.turn===g.me)+info+'<div class="seaT" style="margin-top:12px">Ваш флот</div>'+seaGrid('sm',own,false);
}
/* ---- шахматы ---- */
var CH_PATHS={
 p:'<circle cx="50" cy="27" r="11"/><path d="M41 40h18c-1 2-2 3-4 4 2 9 6 17 11 26H34c5-9 9-17 11-26-2-1-3-2-4-4z"/><path d="M24 88v-5c0-4 3-7 7-8l4-2h30l4 2c4 1 7 4 7 8v5z"/>',
 r:'<path d="M28 18h9v7h7v-7h12v7h7v-7h9v15l-6 5H34l-6-5z"/><path d="M35 41h30l3 31H32z"/><path d="M27 74h46l3 4v10H24V78z"/>',
 n:'<path d="M30 74c1-12 6-20 15-27-6 0-11 3-16 8l-7-6c-2-3-2-6 0-9 7-11 17-20 29-23l3-9 5 9c11 6 18 19 18 36 0 8-1 14-3 21z"/><circle cx="47" cy="27" r="3" fill="var(--eye)" stroke="none"/><path d="M24 88v-5c0-4 3-7 7-8l3-1h33l3 1c4 1 7 4 7 8v5z"/>',
 b:'<circle cx="50" cy="10" r="5"/><path d="M50 15c-10 8-15 16-15 24 0 7 6 11 15 11s15-4 15-11c0-8-5-16-15-24z"/><path d="M53 24l-7 11" stroke="var(--eye)" stroke-width="3"/><path d="M42 52h16c0 8 3 15 7 21H35c4-6 7-13 7-21z"/><path d="M24 88v-5c0-4 3-7 7-8l4-2h30l4 2c4 1 7 4 7 8v5z"/>',
 q:'<circle cx="26" cy="20" r="5"/><circle cx="39" cy="13" r="5"/><circle cx="50" cy="10" r="5"/><circle cx="61" cy="13" r="5"/><circle cx="74" cy="20" r="5"/><path d="M27 25l6 22h34l6-22-11 13-6-20-6 20-6-20-6 20z"/><path d="M34 50h32c1 9 4 16 8 23H26c4-7 7-14 8-23z"/><path d="M24 88v-5c0-4 3-7 7-8l4-2h30l4 2c4 1 7 4 7 8v5z"/>',
 k:'<path d="M46 4h8v8h8v8h-8v9h-8v-9h-8v-8h8z"/><path d="M30 32c4-4 12-5 20-5s16 1 20 5c4 4 3 10-2 15H32c-5-5-6-11-2-15z"/><path d="M34 50h32c1 9 4 16 8 23H26c4-7 7-14 8-23z"/><path d="M24 88v-5c0-4 3-7 7-8l4-2h30l4 2c4 1 7 4 7 8v5z"/>'};
function chPiece(ch){ var w=ch===ch.toUpperCase(), t=ch.toLowerCase(), id='g'+(w?'w':'b');
  return '<svg viewBox="0 0 100 100" style="--eye:'+(w?'#6b5a40':'#d8c9a8')+'"><defs><linearGradient id="'+id+'" x1="0" y1="0" x2="1" y2="1">'+
   (w?'<stop offset="0" stop-color="#fffdf6"/><stop offset=".55" stop-color="#efe6d2"/><stop offset="1" stop-color="#c9b994"/>':'<stop offset="0" stop-color="#6c6672"/><stop offset=".5" stop-color="#2c2a31"/><stop offset="1" stop-color="#0d0c10"/>')+
   '</linearGradient></defs><g fill="url(#'+id+')" stroke="'+(w?'#6b5a40':'#000')+'" stroke-width="2.4" stroke-linejoin="round">'+CH_PATHS[t]+'</g>'+
   '<path d="M33 80h34" stroke="'+(w?'rgba(255,255,255,.8)':'rgba(255,255,255,.18)')+'" stroke-width="2" stroke-linecap="round"/></svg>'; }
var chSel=-1, chDrag=null, chPrevBoard=null, chPrevLast=null, chAudio=null;
function chFlip(){ return G.me===G.p2; }
function chTargets(from){ return (G.moves||[]).filter(function(m){return m[0]===from}).map(function(m){return m[1]}); }
function chMine(i){ var p=G.state.board[i]; if(p==='.') return false; var w=p===p.toUpperCase(); return (G.me===G.p1)===w; }
function chMyTurn(){ return G.status==='active'&&G.turn===G.me; }
function chVal(t){ return {p:1,n:3,b:3,r:5,q:9,k:0}[t]; }
function chTray(white){ // фигуры, которые потерял соперник этого цвета
  var start={p:8,n:2,b:2,r:2,q:1}, b=G.state.board, have={p:0,n:0,b:0,r:0,q:0};
  for(var i=0;i<64;i++){ var c=b[i]; if(c==='.') continue; var w=c===c.toUpperCase(); if(w===white) have[c.toLowerCase()]=(have[c.toLowerCase()]||0)+1; }
  var out='', score=0; ['q','r','b','n','p'].forEach(function(t){ var lost=Math.max(0,start[t]-(have[t]||0)); score+=lost*chVal(t); for(var k=0;k<lost;k++) out+='<span class="cp">'+chPiece(white?t.toUpperCase():t)+'</span>'; });
  return {html:out, score:score};
}
function renderChess(){
  var g=G, s=g.state, b=s.board, flip=chFlip(), tg={}, last=s.last||[];
  if(chSel>=0&&!chMyTurn()) chSel=-1;
  if(chSel>=0) chTargets(chSel).forEach(function(t){ tg[t]=1; });
  var h='', files='abcdefgh';
  // фигуры, взятые у каждой стороны (лоток над и под доской)
  var lostW=chTray(true), lostB=chTray(false), meW=g.me!==g.p2;
  var topLost=meW?lostW:lostB, botLost=meW?lostB:lostW, adv=lostB.score-lostW.score; // плюс у белых
  var topAdv=meW?(adv<0?-adv:0):(adv>0?adv:0), botAdv=meW?(adv>0?adv:0):(adv<0?-adv:0);
  h+='<div class="chtray">'+topLost.html+(topAdv?'<b>+'+topAdv+'</b>':'')+'</div>';
  h+='<div class="chs">';
  for(var k=0;k<8;k++){ var f=flip?files[7-k]:files[k], rk=flip?k+1:8-k;
    h+='<span class="co" style="bottom:1px;width:calc((100% - 28px)/8);left:calc(14px + (100% - 28px)/8*'+k+');text-align:center">'+f+'</span>';
    h+='<span class="co" style="left:4px;top:calc(14px + (100% - 28px)/8*'+k+' + (100% - 28px)/16 - 6px)">'+rk+'</span>'; }
  h+='<div class="chb">';
  for(var rr=0;rr<8;rr++) for(var cc=0;cc<8;cc++){
    var r=flip?7-rr:rr, c=flip?7-cc:cc, i=r*8+c, p=b[i], cls=(r+c)%2===0?'l':'d';
    if(last.indexOf(i)>=0) cls+=' lm'; if(i===chSel) cls+=' sl'; if(i===g.check) cls+=' kc';
    if(tg[i]) cls+=' tg'+(p!=='.'||(b[chSel]&&b[chSel].toLowerCase()==='p'&&(i&7)!==(chSel&7))?' cap':'');
    h+='<div class="'+cls+'" data-i="'+i+'">'+(p!=='.'?'<span class="cp'+(i===chSel?' lift':'')+'" data-p="'+i+'">'+chPiece(p)+'</span>':'')+'</div>';
  }
  h+='</div></div>';
  h+='<div class="chtray">'+botLost.html+(botAdv?'<b>+'+botAdv+'</b>':'')+'</div>';
  var san=s.san||[];
  if(san.length){ h+='<div class="chmv" id="chmv">'; for(var m=0;m<san.length;m++){ if(m%2===0) h+='<span class="n">'+(m/2+1)+'.</span>'; h+='<span>'+esc(san[m])+'</span>'; } h+='</div>'; }
  if(g.status==='active'&&s.draw&&player()){
    h+=s.draw===g.me?'<div class="drawb"><span>Вы предложили ничью — ждём ответа</span></div>'
      :'<div class="drawb"><span>Соперник предлагает ничью</span><button data-a="draw_decline" style="background:var(--panel);color:var(--text)">Нет</button><button data-a="draw_accept" style="background:var(--ok);color:#fff">Согласиться</button></div>';
  }
  setTimeout(function(){ var mv=document.getElementById('chmv'); if(mv) mv.scrollLeft=mv.scrollWidth; },0);
  return h;
}
function chMove(from,to){
  var p=G.state.board[from], lastRank=G.me===G.p1?0:7;
  chSel=-1;
  if(p&&p.toLowerCase()==='p'&&(to>>3)===lastRank){
    // превращение пешки — выбор фигуры
    var o=document.createElement('div'); o.className='promo'; var w=G.me===G.p1;
    o.innerHTML='<div>'+['q','r','b','n'].map(function(t){return '<button data-t="'+t+'">'+chPiece(w?t.toUpperCase():t)+'</button>';}).join('')+'</div>';
    document.body.appendChild(o);
    o.onclick=function(e){ var bt=e.target.closest('button'); o.remove(); if(bt) act({action:'move',from:from,to:to,promo:bt.dataset.t}); else render(); };
    return;
  }
  act({action:'move',from:from,to:to});
}
function chTap(i){
  if(!chMyTurn()){ if(player()&&G.status==='active') toast('Сейчас ход соперника'); return; }
  if(chSel>=0&&chTargets(chSel).indexOf(i)>=0) return chMove(chSel,i);
  if(chMine(i)&&chTargets(i).length){ chSel=i; chSound('pick'); return render(); }
  if(chMine(i)) toast('Этой фигурой сейчас ходить нельзя');
  chSel=-1; render();
}
function chBind(){
  [].forEach.call(document.querySelectorAll('.chb>div'),function(d){ d.onclick=function(){ if(chDrag&&chDrag.moved) return; chTap(+d.dataset.i); }; });
  // перетаскивание фигуры пальцем
  [].forEach.call(document.querySelectorAll('.chb .cp'),function(el){ el.onpointerdown=function(e){
    var i=+el.dataset.p; if(!chMyTurn()||!chMine(i)||!chTargets(i).length) return;
    var r=el.getBoundingClientRect(); chDrag={i:i,el:el,x0:e.clientX,y0:e.clientY,w:r.width,moved:false,ghost:null};
    el.setPointerCapture&&el.setPointerCapture(e.pointerId);
    el.onpointermove=function(ev){ if(!chDrag) return; var dx=ev.clientX-chDrag.x0, dy=ev.clientY-chDrag.y0;
      if(!chDrag.moved&&Math.hypot(dx,dy)<6) return;
      if(!chDrag.moved){ chDrag.moved=true; chSel=i; var gh=el.cloneNode(true); gh.className='cp drag'; gh.style.width=gh.style.height=chDrag.w+'px'; document.body.appendChild(gh); chDrag.ghost=gh; el.style.opacity='.25';
        chTargets(i).forEach(function(t){ var c=document.querySelector('.chb>div[data-i="'+t+'"]'); if(c) c.classList.add('tg'); }); }
      chDrag.ghost.style.left=(ev.clientX-chDrag.w/2)+'px'; chDrag.ghost.style.top=(ev.clientY-chDrag.w*.7)+'px'; };
    el.onpointerup=function(ev){ var d=chDrag; if(!d) return; el.onpointermove=null;
      if(d.ghost){ d.ghost.remove(); el.style.opacity=''; var tgt=document.elementFromPoint(ev.clientX,ev.clientY), cell=tgt&&tgt.closest&&tgt.closest('.chb>div');
        setTimeout(function(){ chDrag=null; },0);
        if(cell&&chTargets(d.i).indexOf(+cell.dataset.i)>=0){ chFx.skip=true; return chMove(d.i,+cell.dataset.i); }
        chSel=-1; render(); }
      else chDrag=null; };
  }; });
}
/* звук деревянной фигуры */
function chSound(kind){ try{ if(!chAudio) chAudio=new (window.AudioContext||window.webkitAudioContext)(); var A=chAudio, t=A.currentTime;
  var hit=function(at,f,vol,len){ var o=A.createOscillator(), g=A.createGain(), fl=A.createBiquadFilter(); o.type='triangle'; o.frequency.setValueAtTime(f,at); o.frequency.exponentialRampToValueAtTime(f*.55,at+len);
    fl.type='bandpass'; fl.frequency.value=f*1.6; fl.Q.value=2; g.gain.setValueAtTime(0,at); g.gain.linearRampToValueAtTime(vol,at+.004); g.gain.exponentialRampToValueAtTime(.0001,at+len);
    o.connect(fl); fl.connect(g); g.connect(A.destination); o.start(at); o.stop(at+len+.02); };
  if(kind==='pick') hit(t,900,.08,.05);
  else if(kind==='cap'){ hit(t,420,.35,.12); hit(t+.03,260,.25,.14); }
  else if(kind==='check'){ hit(t,520,.3,.1); hit(t+.12,700,.25,.1); }
  else { hit(t,520,.3,.09); hit(t+.012,300,.15,.08); }
  if(kind==='cap'||kind==='check'){ try{ navigator.vibrate&&navigator.vibrate(kind==='cap'?18:[12,40,12]); }catch(e){} }
 }catch(e){} }
/* ход соперника (и свой) — фигура плавно едет по доске */
var chFx={key:null,board:null,skip:false};
function fxChess(){
  var s=G.state, key=JSON.stringify(s.last||null)+':'+(s.san||[]).length;
  if(chFx.key===null){ chFx.key=key; chFx.board=s.board; return; }
  if(key===chFx.key){ chFx.board=s.board; return; }
  var prev=chFx.board; chFx.key=key; chFx.board=s.board;
  var last=s.last; if(!last) return;
  var from=last[0], to=last[1], captured=prev&&prev[to]!=='.';
  if(prev&&prev[from]&&prev[from].toLowerCase()==='p'&&(from&7)!==(to&7)&&prev[to]==='.') captured=true; // на проходе
  var san=(s.san||[]), note=san[san.length-1]||'';
  chSound(/[#+]$/.test(note)?'check':captured?'cap':'move');
  if(chFx.skip){ chFx.skip=false; return; }   // своё перетаскивание уже показало ход
  var slide=function(a,b,delay){ var A=document.querySelector('.chb>div[data-i="'+a+'"]'), B=document.querySelector('.chb>div[data-i="'+b+'"]'), pc=B&&B.querySelector('.cp'); if(!A||!pc) return;
    var ra=A.getBoundingClientRect(), rb=B.getBoundingClientRect(), dx=ra.left-rb.left, dy=ra.top-rb.top;
    pc.style.zIndex=4; pc.animate([{transform:'translate('+dx+'px,'+dy+'px) scale(1.12)',filter:'drop-shadow(0 12px 8px rgba(0,0,0,.4))'},{transform:'translate(0,0) scale(1)',filter:'drop-shadow(0 3px 2px rgba(0,0,0,.45))'}],{duration:320,delay:delay||0,easing:'cubic-bezier(.3,.7,.25,1)',fill:'backwards'}).onfinish=function(){ pc.style.zIndex=''; }; };
  slide(from,to,0);
  // рокировка: ладья едет следом
  var mover=s.board[to]; if(mover&&mover.toLowerCase()==='k'&&Math.abs(to-from)===2){ var rf=to>from?from+3:from-4, rt=to>from?from+1:from-1; slide(rf,rt,120); }
  if(captured&&prev){ var B=document.querySelector('.chb>div[data-i="'+to+'"]'); var victim=prev[to]!=='.'?prev[to]:null;
    if(B&&victim){ var gh=document.createElement('span'); gh.className='cp'; gh.style.position='absolute'; gh.style.zIndex=2; gh.innerHTML=chPiece(victim); B.appendChild(gh);
      gh.animate([{opacity:1,transform:'scale(1)'},{opacity:0,transform:'scale(.4) rotate('+(Math.random()*60-30)+'deg) translateY(-20px)'}],{duration:420,delay:200,easing:'ease-in',fill:'both'}).onfinish=function(){ gh.remove(); }; } }
}
function bind(){
  if(G.kind==='ttt') [].forEach.call(document.querySelectorAll('.ttt button'),function(b){ b.onclick=function(){ if(G.status!=='active') return; if(G.turn!==G.me) return toast(player()?'Сейчас ход соперника':'Вы не участвуете в игре'); if(G.state.board[+b.dataset.i]!=='.') return; act({action:'move',i:+b.dataset.i}); }; });
  if(G.kind==='checkers') [].forEach.call(document.querySelectorAll('.ck div'),function(d){ d.onclick=function(){ ckTap(+d.dataset.r,+d.dataset.c); }; });
  if(G.kind==='chess') chBind();
  if(G.kind==='sea') [].forEach.call(document.querySelectorAll('.sea.big div.t'),function(d){ d.onclick=function(){ if(G.turn!==G.me) return toast('Сейчас ход соперника'); act({action:'move',x:+d.dataset.x,y:+d.dataset.y}); }; });
}
if(!C.gameId){ $('#app').innerHTML='<div class="load">Игра не найдена</div>'; return; }
poll(); startPoll();
window.lumoGameTest=function(g){ clearInterval(timer); set(g); };
})();
</script>
</body></html>

"""#
