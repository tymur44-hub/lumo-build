// Lumo Web • glass and shared mobile actions, loaded inside the application closure.
const lmGlass = (() => {
 P.share ||= '<path d="M12 15V2m-4 4 4-4 4 4M8 10H6a2 2 0 0 0-2 2v8a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-8a2 2 0 0 0-2-2h-2"/>';
 P.refresh ||= '<path d="M20 11a8 8 0 1 0-2 6M20 5v6h-6"/>';
 const node=(tag,cls='',text)=>{const x=document.createElement(tag);x.className=cls;if(text!=null)x.textContent=text;return x};
 const button=(label,fn,icon)=>{const b=node('button','gl-action');b.type='button';b.title=label;b.setAttribute('aria-label',label);if(icon)b.innerHTML=ic(icon);if(!b.innerHTML)b.textContent=label;b.onclick=fn;return b};
 const reduced=matchMedia('(prefers-reduced-motion: reduce)');
 // Use the rendered gradient stops, not a list of profile palette IDs.
 function profileInk(hero,nav){
  const gradient=hero.querySelector(':scope > .tgbg > div')?.style.backgroundImage||'';
  const colors=Array.from(gradient.matchAll(/rgb[a]?\(\s*(\d+)[, ]+\s*(\d+)[, ]+\s*(\d+)|#([0-9a-f]{6})\b/ig),m=>
   m[4]?m[4].match(/../g).map(x=>parseInt(x,16)):m.slice(1,4).map(Number));
  delete nav.dataset.ink;delete hero.dataset.ink;
  if(!hero.classList.contains('tgsty')||colors.length<2)return;
  const ink=t=>{
   const channel=colors[0].map((x,i)=>{
    const v=(x*(1-t)+colors[colors.length-1][i]*t)/255;
    return v<=.04045?v/12.92:((v+.055)/1.055)**2.4;
   });
   const light=.2126*channel[0]+.7152*channel[1]+.0722*channel[2];
   return (light+.05)/.05>=1.05/(light+.05)?'black':'white';
  };
  nav.dataset.ink=ink(.08);
  hero.dataset.ink=ink(.68);
 }
 const css=node('style');css.dataset.lumoOwn='1';css.textContent=`
 .lmpf-profile-view.gl-peer .lmpf-hero:not(.tgsty){background:linear-gradient(152deg,color-mix(in srgb,var(--a1) 23%,var(--bg)),transparent 68%),linear-gradient(200deg,color-mix(in srgb,var(--a2) 28%,var(--bg)),transparent 80%)}
 .gl-peer .gl-landscape{position:absolute;inset:-22px;background:center/cover;filter:blur(19px);opacity:.28;pointer-events:none;z-index:-1;mask-image:linear-gradient(black,transparent 90%)}
 .gl-peer .lmpf-hero:not(.expanded):before{content:"";position:absolute;z-index:-1;width:min(78%,290px);height:84px;left:50%;top:calc(var(--lmpf-nav-h) + 24px);translate:-50% 0;rotate:-14deg;border:1px solid #ffffff9e;border-radius:100%;pointer-events:none}
 .gl-peer .lmpf-hero:not(.expanded) .lmpf-portrait{box-shadow:0 0 0 3px #ffffffcc,0 0 0 6px var(--a1),0 12px 32px #32299433;margin-bottom:19px}
 .gl-peer .lmpf-portrait{transition:width .42s cubic-bezier(.22,.91,.27,1.12),height .42s cubic-bezier(.22,.91,.27,1.12),border-radius .4s,box-shadow .3s}
 .gl-peer .lmpf-hero h2{font-size:clamp(23px,6.8vw,30px);letter-spacing:-.7px;overflow-wrap:anywhere}
 .gl-peer .lmpf-actions{gap:7px;margin-top:18px}
 .gl-peer .lmpf-action,.gl-peer .gl-mute,.gl-peer .lmpf-tabs,.gl-peer .lmpf-card{background:linear-gradient(150deg,#ffffff21,transparent 64%),color-mix(in srgb,var(--panel) 70%,transparent);border:1px solid #ffffff4f;box-shadow:inset 0 1px 1px #ffffff40,0 5px 16px #2c21630b;backdrop-filter:blur(18px) saturate(155%);-webkit-backdrop-filter:blur(18px) saturate(155%);color:var(--text)}
 .gl-peer .lmpf-actions .lmpf-action{padding:9px 0;border-radius:21px;min-height:70px;justify-content:center;transition:scale .28s cubic-bezier(.2,1.5,.4,1);font-size:clamp(11px,3.2vw,13px)}
 .gl-peer .lmpf-actions .lmpf-action:active{scale:.91}
 .gl-peer .lmpf-actions .lmpf-action:first-child{background:var(--out);color:white}
 .gl-peer .lmpf-actions .lmpf-actionicon{height:27px;width:28px;border:none;box-shadow:none;background:none!important;color:inherit}
 .gl-peer .lmpf-actionicon svg{width:24px;height:24px}
 .lmpf-profile-view [data-ink=black]{--pf-ink:#000;--pf-glass:rgba(255,255,255,.62)}
 .lmpf-profile-view [data-ink=white]{--pf-ink:#fff;--pf-glass:rgba(12,14,30,.59)}
 .lmpf-profile-view .lmpf-hero[data-ink] :is(h2,.lmpf-status,.tgmus),
 .lmpf-profile-view>.lmpf-nav.over-color[data-ink] :is(.lmpf-btn,.lmpf-navname){color:var(--pf-ink)!important}
 .lmpf-profile-view>.lmpf-nav.over-color[data-ink] .lmpf-btn,
 .lmpf-profile-view .lmpf-hero[data-ink] .tgmus,
 .lmpf-profile-view .lmpf-hero[data-ink] .lmpf-actions .lmpf-action:not(:first-child){
  background:linear-gradient(145deg,#ffffff18,transparent 58%),var(--pf-glass)!important;color:var(--pf-ink)!important}
 .lmpf-profile-view .lmpf-hero[data-ink] .tgmus .tx span{opacity:1;color:inherit}
 .lmpf-profile-view .lmpf-hero[data-ink] .tgmus .pb{background:white;color:black}
 .lmpf-profile-view.gl-peer .lmpf-hero:not(.tgsty) .lmpf-action:not(:first-child){color:var(--text)}
 .lmpf-profile-view.gl-peer .lmpf-actions .lmpf-action:first-child{background:linear-gradient(140deg,#6145d8,#345bcc);color:#fff}
 .lmpf-profile-view .lmpf-actions .lmpf-action span,.lmpf-profile-view .lmpf-action svg,.lmpf-profile-view .lmpf-nav .lmpf-btn svg{color:inherit}
 .gl-peer .lmpf-key{font-size:13px;color:var(--muted);text-transform:none}
 .gl-peer .lmpf-value{font-size:16px;overflow-wrap:anywhere}
 .gl-peer .gl-mute{width:min(calc(100% - 28px),652px);margin:0 auto;border-radius:22px;display:flex;align-items:center;gap:12px;padding:13px 16px;font-weight:550;cursor:pointer}
 .gl-peer .gl-mute i{display:flex;margin-left:auto;padding:3px;width:47px;background:var(--muted);border-radius:24px}
 .gl-peer .gl-mute i:after{content:"";background:white;border-radius:50%;width:23px;height:23px;transition:translate .26s cubic-bezier(.2,1.3,.4,1)}
 .gl-peer .gl-mute[aria-checked=true] i{background:var(--a1)}
 .gl-peer .gl-mute[aria-checked=true] i:after{translate:18px 0}
 .gl-peer .lmpf-tabs-card{background:none;padding:0}
 .gl-peer .lmpf-tabs button.on{background:var(--panel);color:var(--a1)}
 @media(prefers-reduced-motion:no-preference){.gl-peer .lmpf-hero:before{animation:glOrbit 10s ease-in-out infinite alternate}}
 @keyframes glOrbit{to{rotate:9deg}}
 @media(prefers-reduced-motion:reduce){.gl-peer *{transition:none!important;animation:none!important}}
 #mw .m>.b{box-sizing:border-box;min-width:0;max-width:min(80%,560px);overflow-wrap:anywhere}
 #mw .m:has(.gl-post)>.b{max-width:min(80%,calc(100% - 50px),560px)}
 #mw .m>.b :is(.ph,.file,.voice,.cap,.fw,.reply,.txt,.fn,.callm,.wave,.rxs,.vn){min-width:0;max-width:100%;box-sizing:border-box}
 #mw .m>.b .ph{display:block;object-fit:contain}
 #mw .m>.b .voice{width:min(252px,64cqw)}
 #mw .voice .pp{flex:none}
 #mw .b .fw{white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
 #mw .b .meta:not(.ov){display:inline-flex;align-items:center;flex:none;gap:3px;white-space:nowrap;max-width:100%}
 #mw .b .gl-quote{display:flex;align-items:center;gap:8px;max-width:100%;box-sizing:border-box;margin-bottom:5px;border-left:3px solid currentColor;padding:8px;background:#8882e629;color:inherit;border-radius:10px;text-align:left;font-weight:600;cursor:pointer}
 #mw .b .gl-quote svg{flex:none}

 :is(#tabs,#chathead #who,#chathead .ib,#composer .ib,#tghead .gb,#lmsrch-close,.lmqrGlass,.lmqrGlassGroup,.lmpf-nav button,.lmsglass,.gl-action,.gl-banner,#cmenu .rx,#cmenu .drop,.gl-picker,.gl-batch){
 --gl-base:color-mix(in srgb,var(--panel) 64%,transparent);
 background:radial-gradient(120% 90% at var(--gl-x,14%) 0%,#ffffff32,transparent 58%),linear-gradient(155deg,#ffffff10,transparent 55%,#ffffff14),var(--gl-base)!important;
 -webkit-backdrop-filter:blur(19px) saturate(170%)!important;backdrop-filter:blur(19px) saturate(170%)!important;
 box-shadow:inset 0 1px 1px #ffffff76,inset 0 -1px 1px #ffffff29,0 4px 18px #13133b17!important;border:1px solid #ffffff30!important;
 }
 .lmqrGlass,.lmqrGlassGroup,.gl-view .gl-action{--gl-base:#14153166!important;color:#fff!important}
 :is(.gl-action,.gl-pick,.gl-chip,#chathead button,#tabs button,#tghead button,#lmsrch-close,#cmenu button){touch-action:manipulation;cursor:pointer;transition:scale .16s ease}
 :is(.gl-action,.gl-pick,.gl-chip,#chathead button,#tabs button,#tghead button,#cmenu button):active{scale:.93}
 #lmsrch-close{position:relative!important;z-index:9;pointer-events:auto!important;flex:0 0 46px;min-height:46px}
 #side.lmsrch-active #qbox{position:relative;z-index:10;pointer-events:auto}
 #cmenu{width:min(360px,calc(100vw - 16px));max-height:calc(100dvh - 16px);overflow:auto;border-radius:22px;animation:gl-in .14s ease-out}
 #cmenu .drop{display:grid!important;grid-template-columns:repeat(2,minmax(0,1fr));width:100%!important;max-height:none!important;position:static!important;border-radius:22px}
 #cmenu .drop button{white-space:normal!important;text-align:left;min-height:44px;font-size:14px;padding:7px;line-height:1.16;gap:7px}
 #cmenu .rx{display:flex;flex-wrap:wrap;justify-content:space-evenly;width:100%;margin-bottom:5px}
 #cmenu .rx button{min-width:0;width:clamp(31px,10vw,40px);padding:0;animation:gl-in .2s ease-out}
 #cmenu .rx button:hover{scale:1.14}
 #msgs{mask-image:linear-gradient(transparent,#000 13px,#000 calc(100% - 17px),transparent);padding-block:16px}
 #vnrec{backdrop-filter:blur(26px);-webkit-backdrop-filter:blur(26px);background:#10112377!important}
 #vnrec .vbtns{z-index:3;pointer-events:auto}
 #sendbtn.rec{translate:0 var(--gl-drag,0px);scale:var(--gl-zoom,1);transition:translate .09s,scale .1s}
 #recbar:not(.hidden){animation:gl-in .18s ease-out}
 .gl-view,.gl-sheet{position:fixed;inset:0;z-index:2147483600;background:#08091aef;color:white;display:flex;flex-direction:column;align-items:center;padding:max(12px,env(safe-area-inset-top)) 14px max(14px,env(safe-area-inset-bottom));gap:14px;animation:gl-in .19s ease-out}
 .gl-view>img,.gl-view>iframe{width:100%;min-height:0;flex:1;object-fit:contain;display:block;border:0;border-radius:18px}
 .gl-view>img{touch-action:pinch-zoom}
 .gl-view>iframe{background:white}
 .gl-bar,.gl-batch{display:flex;gap:10px;align-items:center;justify-content:center;width:100%}
 .gl-bar b{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;text-align:center}
 .gl-action{border-radius:24px;min-width:44px;height:44px;padding:0 12px;color:inherit;display:inline-flex;align-items:center;justify-content:center;font:inherit}
 .gl-action svg{width:21px;height:21px}
 .gl-sheet{z-index:2147483602;background:#06061573;justify-content:center;padding-inline:8px}
 .gl-picker{display:flex;flex-direction:column;width:min(460px,100%);height:min(76dvh,670px);border-radius:28px;padding:15px;gap:12px;color:var(--text);--gl-base:color-mix(in srgb,var(--panel) 91%,transparent)!important}
 #mw .m:has(>.gl-post)>.b{max-width:calc(100% - 48px);min-width:0}
 #mw .b .meta:not(.ov){white-space:nowrap;flex-shrink:0;font-variant-numeric:tabular-nums;line-height:15px}
 #mw .b>.meta:not(.ov):not(.lm-channel-time){margin-right:-2px;margin-left:7px}
 #mw .meta svg{flex:none;overflow:visible}
 #mw .reacts{max-width:100%;box-sizing:border-box;overflow:visible;row-gap:5px}
 #mw .reacts .rc{max-width:100%;box-sizing:border-box;overflow:visible;line-height:1.35}
 #mw .reacts .rc .e{display:inline-flex;align-items:center;line-height:1.4}
 @media(prefers-reduced-motion:no-preference){
  #mw .rc .e,#mw .meta svg.rd{animation:gl-pop .28s ease-out}
  @keyframes gl-pop{0%{transform:scale(.62)}65%{transform:scale(1.13)}100%{transform:scale(1)}}
 }
 .gl-sheet,.gl-sheet *,.gl-view,.gl-view *{box-sizing:border-box}
 .gl-sheet,.gl-view{font-family:system-ui,sans-serif}
 .gl-grid .gl-pick[aria-pressed=true]:after{color:white}
 .gl-post{display:grid;place-items:center;flex:0 0 38px;align-self:flex-end;height:38px;border:0;border-radius:50%;background:#20233863;backdrop-filter:blur(12px);color:white;cursor:pointer}
 .gl-post svg{width:20px;height:20px}
 .gl-post:active,.gl-grid .gl-pick:active{transform:scale(.91)}
 .gl-sheet.gl-bottom{justify-content:flex-end;align-items:center;padding:0}
 .gl-bottom .gl-picker{width:min(540px,100%);height:min(61dvh,590px);transition:height .25s ease;border-radius:32px 32px 0 0;padding:16px 12px max(14px,env(safe-area-inset-bottom))}
 .gl-bottom .gl-picker.gl-expanded{height:min(93dvh,900px)}
 .gl-grid{display:grid;grid-template-columns:repeat(5,minmax(0,1fr));align-content:start;gap:12px 3px;padding:4px 0}
 .gl-grid .gl-pick{position:relative;flex-direction:column;padding:2px;gap:6px;min-height:0;border-radius:15px;transition:transform .16s}
 .gl-grid .gl-pick span:last-child{white-space:normal;display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;overflow-wrap:anywhere;font-size:12px;line-height:14px}
 .gl-grid .av,.gl-story-icon{height:clamp(43px,13vw,60px)!important;width:clamp(43px,13vw,60px)!important;border-radius:50%;display:grid;place-items:center}
 .gl-story-icon{background:linear-gradient(145deg,#65caff,#1982ee);color:white;font-size:28px}
 .gl-repost,.gl-bottom .gl-send{background:var(--out);box-shadow:inset 0 1px 1px #ffffff77,0 5px 16px #684dec29}
 .gl-bottom .gl-send{border-radius:24px;padding:14px;border:1px solid #ffffff44}
 .gl-send.gl-copy:before{content:"";display:inline-block;background:currentColor;mask:url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' fill='none' stroke='black' stroke-linecap='round' stroke-width='2.4'%3E%3Cpath d='M9 15l6-6M11 6l2-2a5 5 0 017 7l-2 2M13 18l-2 2a5 5 0 01-7-7l2-2'/%3E%3C/svg%3E") center/contain;width:21px;height:21px;vertical-align:-5px;margin-right:8px}
 #tgst .gl-card{position:absolute;inset:0;width:100%;height:100%;object-fit:contain;touch-action:none;cursor:grab}
 #tgst .gl-reset,#stv .gl-source{position:absolute;z-index:18;padding:11px 16px;border:1px solid #ffffff4a;backdrop-filter:blur(16px);background:#292546a8;color:white;border-radius:32px;cursor:pointer;font-weight:600}
 #tgst .gl-reset{top:10px;left:10px}
 #stv .gl-source{left:50%;top:50%;translate:-50% -50%;white-space:nowrap;box-shadow:0 6px 26px #0003;animation:glBloom .2s ease-out}
 @keyframes glBloom{from{opacity:0;scale:.85}}
 #stv .sthn,#stv .sthead .av,#mw .sn,#mw .fw{cursor:pointer}
 .gl-grid .gl-pick{padding-inline:0}
 .gl-grid .gl-pick span:last-child{font-size:clamp(10px,2.95vw,12px);letter-spacing:-.22px}
 .gl-bottom .gl-bar{position:relative}
 .gl-bottom .gl-bar b{font-size:17px}
 .gl-bottom .gl-bar small{display:block;color:var(--muted);font-size:12px;margin-top:3px;font-weight:450;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
 .gl-bottom .gl-picker{gap:10px}
 .gl-bottom .gl-find{border-radius:24px;padding:4px 10px}
 .gl-bottom .gl-find input{min-width:72px}
 .gl-bottom .gl-find .gl-chip{max-width:145px}
 .gl-grid .gl-pick[aria-pressed=true]{background:none;color:var(--a1)}
 .gl-grid .gl-pick span:last-child{padding-block:1px}
 .gl-grid .gl-pick:not([aria-pressed]) span{white-space:normal;overflow-wrap:normal}
 .gl-grid .gl-pick:not([aria-pressed]) .gl-story-icon{font-size:24px}
 #toast{z-index:2147483605!important;pointer-events:none}

 .gl-grid .gl-pick:after{display:none}
 .gl-grid .gl-pick[aria-pressed=true]:after{display:grid;position:absolute;top:clamp(28px,9vw,42px);right:6%;border:2px solid var(--panel);width:18px;height:18px}
 .gl-grid .gl-pick[aria-pressed=true] .av{outline:2px solid var(--accent);outline-offset:2px}
 .gl-caption{border:0;border-radius:24px;padding:12px 16px;font-size:16px;background:var(--panel2);color:var(--text)}
 .gl-caption[hidden]{display:none}
 @media(max-width:355px){.gl-grid{grid-template-columns:repeat(4,minmax(0,1fr))}}
 @media(prefers-reduced-motion:reduce){.gl-bottom .gl-picker{transition:none}}
 .gl-find,.gl-chip,.gl-pick{background:var(--panel2);border:0;color:var(--text);border-radius:22px;display:flex;align-items:center;gap:6px;min-width:0}
 .gl-find{padding:5px 10px;flex-wrap:wrap;overflow:auto;max-height:128px;flex-shrink:0}
 .gl-find input{flex:1;min-width:100px;width:100%;border:0;background:none;color:inherit;font:inherit;font-size:16px;padding:8px}
 .gl-chip{background:var(--act,var(--hover));padding:3px 9px 3px 3px}
 .gl-chip .av{width:27px!important;height:27px!important;font-size:12px!important}
 .gl-options{flex:1;overflow:auto;overscroll-behavior:contain}
 .gl-pick{width:100%;padding:8px;background:transparent;gap:12px;min-height:52px;font:inherit}
 .gl-pick:hover,.gl-pick[aria-pressed=true]{background:var(--hover)}
 .gl-pick span,.gl-chip span{overflow:hidden;text-overflow:ellipsis;white-space:nowrap;max-width:100%}
 .gl-pick:after{content:'';border:1.5px solid var(--muted);border-radius:100%;width:21px;height:21px;flex:none;margin-left:auto;display:grid;place-items:center}
 .gl-pick[aria-pressed=true]:after{content:'✓';background:var(--accent);border-color:transparent;color:white}
 .gl-send{background:var(--accent);color:white;border:0;padding:13px;border-radius:24px;font-size:16px;font-weight:650;cursor:pointer}
 .gl-send:disabled,.gl-action:disabled{opacity:.55}
 #app #side .gl-batch{
  position:absolute;width:auto;z-index:28;bottom:calc(9px + env(safe-area-inset-bottom));left:calc(var(--lm-rail,0px) + 9px);right:9px;
  min-height:54px;padding:4px 9px;box-sizing:border-box;border-radius:32px;gap:2px;justify-content:space-between;
  color:var(--text);--gl-base:color-mix(in srgb,var(--panel) 86%,transparent);
  opacity:0;translate:0 115%;scale:.93;pointer-events:none;
  transition:translate .28s cubic-bezier(.2,.87,.28,1.12),scale .23s ease-out,opacity .16s ease-out
 }
 #app #side.gl-edit .gl-batch{opacity:1;translate:0;scale:1;pointer-events:auto}
 #app #side .gl-batch button{
  background:none;border:0;border-radius:22px;padding:0 6px;min-height:44px;min-width:0;white-space:nowrap;
  font:600 clamp(12px,3.55vw,14px)/1.1 system-ui;color:color-mix(in srgb,var(--a1) 76%,var(--text));touch-action:manipulation;cursor:pointer;transition:opacity .15s,scale .14s
 }
 #app #side .gl-batch button:last-child{color:var(--danger,#f04154)}
 #app #side .gl-batch button:disabled{opacity:.42;cursor:default}
 #app #side .gl-batch button:not(:disabled):active{scale:.93;background:var(--hover)}
 #app #side #tghead .ed{justify-content:center;min-width:88px;padding-inline:9px;touch-action:manipulation}
 #app #side #tghead .ed[aria-pressed=true]{color:var(--a1)}
 #app #side #tghead :is(.pair,.cmp),#app #side #tabs{transition:opacity .17s ease,scale .24s ease,translate .24s ease}
 #app #side.gl-edit #tghead :is(.pair,.cmp){opacity:0;scale:.76;pointer-events:none}
 #app #side.gl-edit #tghead .mid{pointer-events:none}
 #app #side.gl-edit #list{padding-bottom:calc(80px + env(safe-area-inset-bottom))!important;scroll-padding-bottom:80px}
 @media(max-width:1099px){
  #app #side.gl-edit #tabs{opacity:0!important;translate:0 100%;scale:.93;pointer-events:none}
  #app #side .gl-batch{left:9px}
 }
 @media(max-width:350px){#app #side .gl-batch{padding-inline:6px}#app #side .gl-batch button{padding-inline:3px}}
 #app #side #list .row[data-chat],#app #side #list .pinb[data-pin]{position:relative}
 #app #side #list .row[data-chat]>.av,#app #side #list .row[data-chat] :is(.nm,.pv){transition:translate .245s cubic-bezier(.2,.83,.26,1)}
 #app #side.gl-edit #list .row[data-chat]>.av,#app #side.gl-edit #list .row[data-chat] :is(.nm,.pv){translate:34px 0}
 #app #side.gl-edit #list .row[data-chat] :is(.nm,.pv){margin-right:34px}
 #app #side #list :is(.row[data-chat],.pinb[data-pin])::before{
  content:'';box-sizing:border-box;position:absolute;z-index:2;display:grid;place-items:center;
  left:11px;top:50%;width:23px;height:23px;border:1.6px solid color-mix(in srgb,var(--muted) 55%,transparent);
  border-radius:50%;pointer-events:none;translate:-28px -50%;scale:.55;opacity:0;
  transition:translate .245s cubic-bezier(.2,.83,.26,1),opacity .16s,background-color .13s,scale .21s cubic-bezier(.24,.86,.3,1.36)
 }
 #app #side #list .pinb[data-pin]::before{left:3px;top:47px;background:var(--panel);box-shadow:0 0 0 2px var(--panel)}
 #app #side.gl-edit #list [aria-checked]::before{translate:0 -50%;opacity:1;scale:1}
 #app #side.gl-edit #list [aria-checked=true]::before{
  background:var(--a1) url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24'%3E%3Cpath fill='none' stroke='white' stroke-linejoin='round' stroke-linecap='round' stroke-width='3' d='m5 12 4 4 10-10'/%3E%3C/svg%3E") center/19px no-repeat;border-color:transparent;scale:1.06
 }
 #app #side.gl-edit #list .row.on[aria-checked=false]{background:transparent}
 #app #side.gl-edit #list [aria-checked=true]{background:color-mix(in srgb,var(--a1) 11%,transparent)}
 #app #side.gl-edit #list [aria-checked]:active::before{scale:.82}
 @media(prefers-reduced-motion:reduce){
  #app #side .gl-batch,#app #side #tghead :is(.pair,.cmp),#app #side #tabs,#app #side #list :is(.row,.pinb)::before,#app #side #list .row[data-chat] :is(.nm,.pv,.av){transition:none!important}
 }
 #app #side #list .ncard:not(.tgl){
  display:grid;grid-template-columns:minmax(0,1fr) auto auto;gap:7px;padding:12px;
 }
 #app #side #list .ncard:not(.tgl) .nci{display:none}
 #app #side #list .ncard:not(.tgl) .tx{overflow-wrap:anywhere}
 #app #side #list .ncard:not(.tgl) .tx b{font-size:14px}
 #app #side #list .ncard:not(.tgl) .ncon{font-size:13px;padding:10px 12px}
 #app #side #qbox input{min-width:0;text-overflow:ellipsis}
 @media(max-width:350px),(min-width:761px) and (max-width:1099px){
  #app #side #list .ncard:not(.tgl){margin-inline:8px;gap:5px;padding:10px}
  #app #side #list .ncard:not(.tgl) .ncon{padding-inline:9px}
 }
 .lmqrCode{position:relative}
 .lmqrCode .gl-logo{position:absolute;inset:41%;width:18%;height:18%;border:3px solid white;border-radius:32%;background:var(--gl-logo);animation:gl-pulse 2.4s ease-in-out infinite}
 .lmqrCode .gl-logo:before{content:'';position:absolute;inset:16%;background:white;clip-path:polygon(0 100%,10% 70%,0 50%,3% 30%,18% 10%,50% 0,80% 10%,98% 30%,100% 52%,90% 72%,70% 88%,48% 91%,28% 86%);mask:radial-gradient(circle at 27% 46%,transparent 7%,black 8%),radial-gradient(circle at 50% 46%,transparent 7%,black 8%),radial-gradient(circle at 73% 46%,transparent 7%,black 8%);mask-composite:intersect}
 @keyframes gl-pulse{50%{scale:.91;rotate:-6deg}}
 @keyframes gl-in{from{opacity:0;translate:0 9px;scale:.98}}
 .lmw-card{animation:none!important;transform-origin:center;will-change:transform}
 .lmw-card.is-reverse>*{transform:rotateY(180deg)}
 .gl-stack{position:fixed;right:16px;bottom:18px;width:min(340px,90vw);display:grid;gap:8px;z-index:99810;max-height:78dvh;overflow:auto;border-radius:24px}
 .gl-stack>.gl-action{justify-self:end}
 .gl-banner{color:var(--text);padding:14px;text-align:left;display:grid;gap:6px;border-radius:22px;animation:gl-in .32s ease;cursor:pointer}
 .gl-banner span,.gl-banner b{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
 .gl-meter{display:flex;gap:3px;height:26px;align-items:center;justify-content:center}
 .gl-meter i{width:3px;border-radius:4px;background:currentColor;height:4px;transition:height .09s}
 @media(prefers-reduced-motion:reduce){.gl-view,.gl-sheet,.gl-banner,.gl-logo,#cmenu,#cmenu button,#recbar{animation:none!important;transition:none!important}}
 @media(prefers-reduced-transparency:reduce),(forced-colors:active){:is(#tabs,#chathead #who,.gl-action,.gl-picker,.gl-banner,#cmenu .drop,#cmenu .rx){background:var(--panel)!important;color:var(--text)!important;backdrop-filter:none!important}}
 `;
 document.head.append(css);
 // Project reference https://github.com/prabinpebam/liquid-glass-for-web
 // Refract the edge of a circular lens only, never the glyph or text.
 if(!reduced.matches&&!matchMedia('(prefers-reduced-transparency: reduce)').matches&&window.chrome&&CSS.supports('backdrop-filter','url(#gl-lens)')){
  const canvas=node('canvas');canvas.width=canvas.height=64;const ctx=canvas.getContext('2d');
  if(ctx){
   const image=ctx.createImageData(64,64);
   for(let i=0;i<4096;i++){
    const x=(i%64-31.5)/32,y=(Math.floor(i/64)-31.5)/32,r=Math.hypot(x,y);
    const k=108*Math.exp(-((r-.85)**2)/.013);
    image.data.set([128-x*k,128-y*k,128,255],i*4);
   }
   ctx.putImageData(image,0,0);
   const defs=node('div');defs.innerHTML='<svg width="0" height="0" style="position:absolute" aria-hidden="true"><filter id="gl-lens" x="0%" y="0%" width="100%" height="100%" color-interpolation-filters="sRGB"><feImage href="'+canvas.toDataURL()+'" width="100%" height="100%" preserveAspectRatio="none" result="map"/><feDisplacementMap in="SourceGraphic" in2="map" scale="8" xChannelSelector="R" yChannelSelector="G"/></filter></svg>';document.body.append(defs);
   css.sheet.insertRule('body :is(#chathead .ib,.lmqrRound,.gl-view .gl-action,#lmsrch-close,.lmscircle){backdrop-filter:blur(10px) saturate(165%) url(#gl-lens)!important}',css.sheet.cssRules.length);
  }
 }
 document.addEventListener('pointermove',e=>{
  if(reduced.matches||e.pointerType!=='mouse')return;
  const b=e.target.closest?.('.gl-action,#tabs,#chathead .ib,#tghead .gb,.lmqrGlass');
  if(b){const r=b.getBoundingClientRect();b.style.setProperty('--gl-x',100*(e.clientX-r.left)/r.width+'%')}
 },{passive:true});
 function download(blob,name){
  const a=node('a');a.href=URL.createObjectURL(blob);a.download=name;document.body.append(a);a.click();a.remove();setTimeout(()=>URL.revokeObjectURL(a.href),30000)
 }
 function contact(name,number,username){
  const safe=String(name).replace(/[\r\n]/g,' ').replace(/[\\,;]/g,c=>'\\'+c);
  const fields=['BEGIN:VCARD','VERSION:3.0','FN:'+safe,'N:;'+safe+';;;','TEL;TYPE=CELL:'+number];
  if(/^[a-z0-9_]+$/i.test(username||''))fields.push('URL:https://lumomess.ru/#profile='+username);
  download(new Blob([fields.concat('END:VCARD','').join('\r\n')],{type:'text/vcard'}),'Lumo.vcf')
 }
 async function allowed(c){
  if(!c||lmWebSystemOfficial(c)||c.protected)return false;
  if(c.type==='private')return true;
  try{const r=await sb.from('lm_chats').select('protected').eq('id',c.chat_id).single();return !r.error&&r.data?.protected===false}catch{return false}
 }
 async function profileLink(){
  const match=location.hash.match(/^#profile=([a-z0-9_]{3,32})$/i),owner=S.me?.id;
  if(!match||!owner)return;
  const username=match[1].toLowerCase();
  const {data}=await sb.rpc('lm_search',{q:username});
  if(owner!==S.me?.id||location.hash!==match[0])return;
  const user=data?.find(u=>u.kind==='user'&&u.username?.toLowerCase()===username);
  if(user)window.lumoNativeProfile.open(user.id,S.chats.find(c=>c.peer_id===user.id));
  else toast('Профиль недоступен')
 }
 addEventListener('hashchange',profileLink);
 const postId=()=>Number(location.hash.match(/^#(?:@[\w]+|c=[\w-]+)\/(\d+)$/)?.[1])||0;
 async function openPost(id,post){
  await openChat(id);
  if(!Number.isSafeInteger(post)||post<=0)return;
  while(S.cur===id&&S.more.get(id)){
   const list=S.msgs.get(id)||[],first=list.find(x=>x.id>0);
   if(!first||first.id<=post||list.some(x=>x.id===post))break;
   await loadMessages(id,first.id);if(S.cur!==id)return;
   if(S.msgs.get(id)?.find(x=>x.id>0)?.id===first.id)break
  }
  if(S.cur!==id)return;
  const list=S.msgs.get(id)||[],row=list.find(x=>x.id===post);
  if(!row||row.deleted)return toast('Пост недоступен');
  renderMsgs();let target=post;
  if(row.meta?.album&&!document.querySelector('#mw .m[data-id="'+post+'"]'))target=list.find(x=>x.meta?.album===row.meta.album&&x.sender_id===row.sender_id&&document.querySelector('#mw .m[data-id="'+x.id+'"]'))?.id||post;
  await jumpTo(target)
 }
 document.addEventListener('click',async e=>{
  const b=e.target.closest?.('.gl-post');if(!b)return;
  e.preventDefault();e.stopImmediatePropagation();
  const c=cur(),m=findMsg(+b.closest('.m').dataset.id);
  if(!m||S.sel||m.deleted||m.chat_id!==c?.chat_id)return;
  if(!await allowed(c))return toast('Пересылка недоступна');
  if(c===cur())picker([m],null,c)
 },true);
 function canvas(w,h){const c=node('canvas');c.width=w;c.height=h;return c}
 async function picture(url){
  const img=new Image();img.crossOrigin='anonymous';img.src=url;await img.decode();return img
 }
 function cover(g,img,x,y,w,h,r=0){
  const k=Math.max(w/img.width,h/img.height),a=img.width*k,b=img.height*k;
  g.save();g.beginPath();g.roundRect(x,y,w,h,r);g.clip();g.drawImage(img,x+(w-a)/2,y+(h-b)/2,a,b);g.restore()
 }
 async function background(css){
  const wall=canvas(900,1600),g=wall.getContext('2d'),layer=$('#chat>.lmpf-wall-layer'),pic=layer?.firstElementChild;
  const bg=pic?.style.backgroundImage||getComputedStyle($('#chat')).backgroundImage;
  g.fillStyle=css('--chatbg');g.fillRect(0,0,900,1600);
  if(bg.startsWith('url(')){
   const img=await picture(bg.slice(4,-1).replace(/^"|"$/g,''));
   g.save();if(pic?.style.filter)g.filter='blur(30px)';cover(g,img,-50,-80,1000,1760);g.restore()
  }else if(bg.includes('1.2px')){
   g.fillStyle='rgba(128,128,170,.22)';
   for(let x=18;x<900;x+=42)for(let y=18;y<1600;y+=42){g.beginPath();g.arc(x,y,3,0,7);g.fill()}
  }else if(bg.includes('repeating-linear')){
   g.strokeStyle='rgba(128,128,170,.07)';g.lineWidth=5;
   for(let y=0;y<2600;y+=46){g.beginPath();g.moveTo(0,y);g.lineTo(900,y-900);g.stroke()}
  }else if(bg.includes('radial-gradient')){
   for(const [x,y,col] of [[738,1152,'rgba(124,92,255,.16)'],[162,352,'rgba(255,91,138,.16)']]){
    const f=g.createRadialGradient(x,y,0,x,y,1000);f.addColorStop(0,col);f.addColorStop(1,'transparent');g.fillStyle=f;g.fillRect(0,0,900,1600)
   }
  }else if(bg.includes('linear-gradient')){
   const colors=bg.match(/rgba?\([^)]+\)|#[\da-f]{6}/ig)||[];
   if(colors.length>=2){const f=g.createLinearGradient(0,0,bg.includes('160deg')?580:0,1600);f.addColorStop(0,colors[0]);f.addColorStop(1,colors[1]);g.fillStyle=f;g.fillRect(0,0,900,1600)}
  }
  g.globalAlpha=Number(layer?.lastElementChild?.style.opacity)||0;g.fillStyle='#000';g.fillRect(0,0,900,1600);return wall
 }
 async function repost(c,m,items){
  const style=getComputedStyle($('#chat')),css=k=>style.getPropertyValue(k).trim(),wall=await background(css);
  const media=items.filter(x=>['image','video','video_note'].includes(x.kind)).slice(0,4);
  const images=await Promise.all(media.map(async x=>{
   if(x.kind==='image'||x.meta?.thumb)return picture(x.meta?.thumb||x.media_url);
   const frame=await videoThumb(await (await fetch(x.media_url)).blob(),0.1);if(!frame)throw Error('video');return createImageBitmap(frame)
  }));
  const g=canvas(690,1400).getContext('2d'),lines=[],limit=images.length?10:23;
  g.font='37px system-ui';
  for(const para of items.map(x=>x.body).filter(Boolean).join('\n').slice(0,4000).split('\n')){
   let line='';
   for(const word of para.split(/(\s+)/)){
    if(line&&g.measureText(line+word).width>634){lines.push(line);line=''}
    for(const ch of word){if(g.measureText(line+ch).width>634){lines.push(line);line=''}line+=ch}
   }
   if(line)lines.push(line)
  }
  if(lines.length>limit){lines.length=limit;lines[limit-1]=lines[limit-1].slice(0,-1)+'…'}
  const h=161+(images.length?654:0)+lines.length*46;
  g.fillStyle=css('--in');g.beginPath();g.roundRect(0,0,690,h,46);g.fill();
  g.fillStyle=css('--a1')||'#886aff';g.font='bold 34px system-ui';g.fillText(chatName(c),110,65,543);
  g.beginPath();g.arc(59,51,33,0,7);g.fill();g.fillStyle='white';g.fillText(chatName(c).charAt(0),47,63,29);
  if(c.avatar_url)try{cover(g,await picture(c.avatar_url),26,18,66,66,33)}catch{}
  images.forEach((img,i)=>{
   const w=images.length===1?634:314,x=28+i%2*320,y=102+Math.floor(i/2)*320;
   cover(g,img,x,y,w,w,media[i].kind==='video_note'?w/2:24);
   if(media[i].kind!=='image'){
    g.fillStyle='#0007';g.beginPath();g.arc(x+w/2,y+w/2,48,0,7);g.fill();g.fillStyle='white';g.fillText('▶',x+w/2-12,y+w/2+12)
   }
   img.close?.()
  });
  g.font='37px system-ui';g.fillStyle=css('--text');lines.forEach((l,i)=>g.fillText(l,28,(images.length?790:136)+46*i,634));
  g.fillStyle=css('--muted');g.font='27px system-ui';g.textAlign='right';g.fillText(fmtT(new Date(m.created_at)),660,h-22);
  const card=canvas(690,h);card.getContext('2d').drawImage(g.canvas,0,0);
  const src={chat:c.chat_id,message:m.id,x:.5,y:.5,w:690/900,h:h/1600,angle:0};
  const frame=canvas(900,1600),ctx=frame.getContext('2d');
  function paint(){
   ctx.drawImage(wall,0,0);ctx.save();ctx.translate(src.x*900,src.y*1600);ctx.rotate(src.angle*Math.PI/180);
   ctx.drawImage(card,-src.w*450,-src.h*800,src.w*900,src.h*1600);ctx.restore()
  }
  paint();const blob=await new Promise(r=>frame.toBlob(r,'image/jpeg',.95));
  if(!blob)throw Error();
  return {file:new File([blob],'post.jpg',{type:blob.type}),frame,src,paint}
 }
 function mountPost(ed,draft){
  const {frame,src,paint}=draft,pv=ed.querySelector('.pv'),im=pv.querySelector('img'),pts=new Map();
  im.hidden=true;frame.className='gl-card';pv.prepend(frame);
  const clamp=(n,min,max)=>Math.max(min,Math.min(n,max));
  function zoom(k){const w=clamp(src.w*k,.22,2.4);src.h*=w/src.w;src.w=w}
  function pose(){
   const [a,b]=pts.values();
   return b?[(a.x+b.x)/2,(a.y+b.y)/2,Math.hypot(a.x-b.x,a.y-b.y),Math.atan2(b.y-a.y,b.x-a.x)]:[a.x,a.y,0,0]
  }
  frame.onpointerdown=e=>{if(pts.size<2){frame.setPointerCapture(e.pointerId);pts.set(e.pointerId,e)}};
  frame.onlostpointercapture=frame.onpointerup=frame.onpointercancel=e=>pts.delete(e.pointerId);
  frame.onpointermove=e=>{
   if(!pts.has(e.pointerId))return;const a=pose();pts.set(e.pointerId,e);const b=pose();
   const k=Math.min(frame.clientWidth/900,frame.clientHeight/1600);
   src.x=clamp(src.x+(b[0]-a[0])/(900*k),.05,.95);src.y=clamp(src.y+(b[1]-a[1])/(1600*k),.05,.95);
   if(a[2]>1){zoom(b[2]/a[2]);src.angle+=(b[3]-a[3])*180/Math.PI}paint()
  };
  frame.onwheel=e=>{e.preventDefault();if(e.shiftKey)src.angle+=e.deltaY*.1;else zoom(Math.exp(-e.deltaY*.001));paint()};
  const reset=node('button','gl-reset','Сбросить');pv.append(reset);
  reset.onclick=()=>{zoom((690/900)/src.w);Object.assign(src,{angle:0,x:.5,y:.5});paint()};
  frame.title='Перетащите пост. Колесо — размер, Shift и колесо — поворот'
 }
 function hitPost(d,s,e,setPause,close){
  const r=s.meta?.repost;if(!r||!Number.isSafeInteger(r.message)||r.message<1||!/^[a-z0-9-]+$/i.test(r.chat))return false;
  const old=d.querySelector('.gl-source');if(old){old.remove();setPause(false);return true}
  const rect=d.querySelector('.stmedia img')?.getBoundingClientRect();if(!rect)return false;
  const w=Math.min(rect.width,rect.height*9/16),h=w*16/9,a=r.angle*Math.PI/180;
  const x=e.clientX-rect.x-rect.width/2-(r.x-.5)*w,y=e.clientY-rect.y-rect.height/2-(r.y-.5)*h;
  if(!(Math.abs(x*Math.cos(a)+y*Math.sin(a))<=r.w*w/2&&Math.abs(y*Math.cos(a)-x*Math.sin(a))<=r.h*h/2))return false;
  setPause(true);
  const b=node('button','gl-source','Перейти к сообщению');b.dataset.sa='source';d.querySelector('.stin').append(b);
  b.onclick=()=>{close();setTab('chats');if(S.chatMap.has(r.chat))openPost(r.chat,r.message);else joinPrompt(r.chat,'channel','Канал Люмо',r.message)};
  return true
 }
 function storyLabel(meta){
  const id=Number(meta.story?.id);
  if(!Number.isSafeInteger(id)||id<1)return '';
  return '<button class="gl-quote" data-story="'+id+'">'+ic('image')+'История</button>'
 }
 function storyText(m){
  if(!m.meta?.story?.id||m.meta.story.mode)return m.body;
  return (m.body||'').replace(/^↩[︎️]? Ответ на историю(?: «[^»]*»)?\s*:\s*/u,'')
 }
 function profile(id){if(id)window.lumoNativeProfile.open(id,S.chats.find(c=>c.peer_id===id))}
 document.addEventListener('click',e=>{
  const t=e.target;
  if(t.closest('.gl-picker'))return;
  const quote=t.closest('#mw .gl-quote');
  if(quote&&!S.sel){
   e.stopImmediatePropagation();const mid=Number(quote.dataset.story);
   const item=ST.list.find(x=>x.id===mid);
   if(item&&ST.by.has(item.user_id))openStories(item.user_id,mid);else toast('История больше недоступна');
   return
  }
  const person=t.closest('#mw [data-user],#mw .fw'),row=t.closest('#side .row[data-chat] .av'),channel=t.closest('#mw .sn');
  if(S.sel||document.querySelector('#side.gl-edit')||(!person&&!row&&!channel))return;
  const c=row?S.chatMap.get(row.closest('[data-chat]').dataset.chat):cur();
  const id=person?(person.dataset.user||findMsg(+t.closest('.m')?.dataset.id)?.meta?.forward_author_id):c?.peer_id;
  if(!id&&(!c||person||lmWebSystemOfficial(c)))return;
  e.stopImmediatePropagation();e.preventDefault();
  if(id)profile(id);else if(c.chat_id===S.cur)toggleInfo(true);else openChat(c.chat_id).then(()=>toggleInfo(true))
 },true);
 function picker(messages,link,src=cur()){
  if(!link&&(!src||lmWebSystemOfficial(src)||messages.some(m=>m.deleted||m.id<=0)))return;
  const owner=S.me?.id;if(!owner||$('.gl-sheet'))return;
  const overlay=node('div','gl-sheet'),box=node('section','gl-picker'),head=node('div','gl-bar'),chips=node('div','gl-find'),q=node('input'),options=node('div','gl-options'),go=node('button','gl-send');
  box.setAttribute('role','dialog');box.setAttribute('aria-modal','true');
  q.placeholder='Имя или чат';q.setAttribute('aria-label','Поиск получателей');
  let busy=false;const picked=new Set(),hide=node('input');hide.type='checkbox';
  const close=()=>{if(!busy)overlay.remove()};
  overlay.onclick=e=>{if(e.target===overlay)close()};overlay.dismiss=close;
  head.append(node('b','',link?'Отправить ссылку':'Кому переслать'),button('Закрыть',close,'x'));
  const eligible=c=>c&&!lmWebSystemOfficial(c)&&(!post||c.chat_id!==src.chat_id)&&(c.type!=='channel'||['owner','admin'].includes(c.role));
  const post=!link&&messages.length===1&&src.type==='channel'?messages[0]:null;
  if(post?.meta?.album){
   const list=S.msgs.get(post.chat_id)||[],i=list.findIndex(m=>m.id===post.id);
   const matches=m=>m&&!m.deleted&&m.id>0&&m.meta?.album===post.meta.album&&m.sender_id===post.sender_id&&['image','video'].includes(m.kind);
   if(i>=0&&matches(post)){
    let a=i,b=i;while(matches(list[a-1]))a--;while(matches(list[b+1]))b++;
    messages=list.slice(a,b+1)
   }
  }
  const url=post?'https://lumomess.ru/#'+(src.is_public&&src.username?'@'+src.username:'c='+src.chat_id)+'/'+post.id:'';
  const note=node('input','gl-caption');note.placeholder='Подпись…';note.hidden=true;
  const title=node('b','','Поделиться');
  let visits={};try{visits=JSON.parse(localStorage.getItem('lm_web_org_v1:'+owner)||'{}').visits||{}}catch{}
  const score=c=>c.type==='private'&&c.peer_id===owner?Infinity:(+visits[c.chat_id]||0)+(S.msgs.get(c.chat_id)||[]).filter(m=>m.sender_id===owner&&!m.deleted).length;
  const ranked=S.chats.filter(eligible).map(c=>[c,score(c)]).sort((a,b)=>b[1]-a[1]).map(x=>x[0]);
  const copy=async()=>{try{await navigator.clipboard.writeText(url);close();toast('Ссылка скопирована')}catch{q.value=url;q.select()}};
  if(post){
   overlay.classList.add('gl-bottom');options.classList.add('gl-grid');
   head.replaceChildren(button('Закрыть',close,'x'),title,button('Поделиться ссылкой',async()=>{
    if(!navigator.share)return copy();try{await navigator.share({title:chatName(src)+' · Люмо',text:chatName(src)+' · Люмо',url})}catch(e){if(e.name!=='AbortError')await copy()}
   },'share'));
   const expand=()=>box.classList.add('gl-expanded');
   options.onscroll=()=>{if(options.scrollTop>1)expand()};q.onfocus=expand;
   let start;box.ontouchstart=e=>{start=e.touches[0].clientY};
   box.ontouchmove=e=>{const dy=e.touches[0].clientY-start;if(dy<-22)expand();if(dy>50&&!options.scrollTop)box.classList.remove('gl-expanded')};
  }
  const saved=node('button','gl-pick'),bookmark=node('b','gl-story-icon');bookmark.innerHTML='<svg width="23" height="25" viewBox="0 0 24 24" fill="white"><path d="M5 4a2 2 0 0 1 2-2h10a2 2 0 0 1 2 2v18l-7-5-7 5z"/></svg>';saved.append(bookmark,node('span','','Избранное'));
  saved.onclick=async()=>{
   if(busy)return;busy=true;
   try{
    const {data:id,error}=await sb.rpc('lm_open_dm',{p_other:owner});if(error||!id)throw Error();
    await loadChats();if(S.me?.id!==owner||!S.chatMap.has(id))throw Error();
    ranked.unshift(S.chatMap.get(id));picked.add(id);draw()
   }catch{toast('Не удалось открыть Избранное')}finally{busy=false;go.disabled=!picked.size&&!post}
  };
  const story=node('button','gl-pick');story.append(node('b','gl-story-icon gl-repost','⇄'),node('span','','Репост в истории'));
  story.onclick=async()=>{
   if(busy)return;busy=true;
   try{
    if(!await allowed(src))throw Error();
    story.disabled=true;story.lastChild.textContent='Готовим пост…';
    const draft=await repost(src,post,messages);
    if(owner===S.me?.id){overlay.remove();addStory(draft.file,draft)}
   }catch{toast('Не удалось открыть редактор')}finally{busy=false;story.disabled=false;story.lastChild.textContent='Репост в истории'}
  };
  const recipient=(c,chip)=>{
   const id=c.chat_id,name=chatName(c),b=node('button',chip?'gl-chip':'gl-pick');
   b.innerHTML=chatAv(c,'s');b.append(node('span','',name));b.setAttribute('aria-pressed',String(picked.has(id)));
   if(chip){b.append('×');b.setAttribute('aria-label','Убрать '+name)}
   b.onclick=()=>{if(busy)return;if(!picked.delete(id))picked.add(id);q.value='';draw();q.scrollIntoView({block:'nearest'})};return b
  };
  function draw(){
   chips.querySelectorAll('button').forEach(b=>b.remove());
   const query=q.value.trim().toLowerCase().replace(/^@/,'');options.replaceChildren();
   for(const id of picked){const c=S.chatMap.get(id);if(c)chips.insertBefore(recipient(c,true),q)}
   if(post&&src.is_public&&!query)options.append(story);
   if(post&&!query&&!ranked.some(c=>c.type==='private'&&c.peer_id===owner))options.append(saved);
   for(const c of ranked)if([chatName(c),c.peer_username||''].some(s=>s.toLowerCase().includes(query)))options.append(recipient(c,false));
   if(!options.childElementCount)options.textContent='Ничего не найдено';
   go.textContent=picked.size?'Отправить · '+picked.size:'Выберите получателей';go.disabled=(!picked.size&&!post)||busy;
   go.classList.toggle('gl-copy',!!post&&!picked.size);if(post){note.hidden=!picked.size;q.placeholder='Поиск';title.replaceChildren('Поделиться',node('small','',picked.size?[...picked].map(id=>chatName(S.chatMap.get(id))).join(', '):'Выберите чаты'));if(!picked.size)go.textContent='Скопировать ссылку'}
  }
  chips.append(q);q.oninput=draw;box.append(head,chips,options);
  if(post)box.append(note);else if(!link){const l=node('label');l.append(hide,' Скрыть автора');box.append(l)}
  box.append(go);overlay.append(box);document.body.append(overlay);draw();
  go.onclick=async()=>{
   if(busy||S.me?.id!==owner)return;
   if(!picked.size)return post?copy():undefined;
   busy=true;go.disabled=true;go.textContent='Отправляем…';
   try{
    if(!link&&!await allowed(src))throw Error('Пересылка недоступна');
    const rows=link?[{kind:'text',body:link}]:messages.map(m=>({kind:m.kind,body:m.body,media_url:m.media_url,meta:m.meta,forwarded_from:hide.checked?null:m.forwarded_from||(src.type==='channel'?src.title:profName(m.sender_id))}));
    if(post&&messages.length>1){
     const album=crypto.randomUUID();
     for(const row of rows)row.meta={...row.meta,album}
    }
    if(post&&note.value.trim())rows.push({kind:'text',body:note.value.trim()});
    for(const id of picked)for(const row of rows){
     if(S.me?.id!==owner||!eligible(S.chatMap.get(id)))throw Error('Чат недоступен');
     if(!await insertMsg({...row},id))throw Error('Не всё отправлено. Проверьте переписки')
    }
    toast('Отправлено')
   }catch(e){toast(e.message)}finally{busy=false;close()}
  }
 }
 function view(url,m,web=false,source=cur()){
  const wrap=node('section','gl-view'),bar=node('div','gl-bar'),foot=node('div','gl-bar'),content=node(web?'iframe':'img');
  const close=()=>wrap.remove();wrap.dismiss=close;wrap.setAttribute('role','dialog');wrap.setAttribute('aria-modal','true');
  bar.append(button('Закрыть',close,'x'),node('b','',web?new URL(url).hostname:'Фото'));
  wrap.append(bar,content,foot);document.body.append(wrap);wrap.onclick=e=>{if(e.target===wrap)close()};
  if(web){
   content.setAttribute('sandbox','allow-forms allow-scripts allow-popups');content.referrerPolicy='no-referrer';content.title='Веб-страница';
   const external=button('Открыть в браузере',()=>window.open(url,'_blank','noopener,noreferrer'));
   external.innerHTML='<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><circle cx="12" cy="12" r="10"/><path d="M17 7l-3.5 6.5L7 17l3.5-6.5Z"/></svg>';
   foot.append(button('Обновить',()=>{content.src=url},'refresh'),button('Отправить ссылку в Люмо',()=>picker([],url),'fwd'),button('Поделиться ссылкой',async()=>{
    try{if(navigator.share)await navigator.share({url});else{await navigator.clipboard.writeText(url);toast('Ссылка скопирована')}}catch(e){if(e.name!=='AbortError')toast('Не удалось поделиться')}
   },'share'),external);
   bar.append(button('Скопировать ссылку',async()=>{try{await navigator.clipboard.writeText(url);toast('Ссылка скопирована')}catch{toast('Копирование недоступно')}},'copy'));
   wrap.append(node('small','','Если сайт не открылся, нажмите на компас'));content.src=url;return
  }
  content.alt='Фото';content.src=url;const owner=S.me?.id;
  const permission=m?allowed(source):Promise.resolve(!source||!lmWebSystemOfficial(source));
  permission.then(ok=>{
   if(!wrap.isConnected||!ok||S.me?.id!==owner)return;
   let file;
   async function load(){
    if(file)return file;
    const r=await fetch(url);if(!r.ok)throw Error();
    const blob=await r.blob();const type=blob.type.split(';')[0];
    if(!/^image\/(png|jpeg|webp|gif|avif|heic)$/i.test(type))throw Error();
    return file=new File([blob],'Lumo.'+type.split('/')[1].replace('jpeg','jpg'),{type})
   }
   const save=async()=>{try{const f=await load();download(f,f.name)}catch{toast('Не удалось сохранить снимок')}};
   bar.append(button('Сохранить',save,'dl'));
   if(m&&m.id>0&&!m.deleted)foot.append(button('Переслать в Люмо',()=>picker([m],null,source),'fwd'));
   foot.append(button('Поделиться фото',async()=>{
    try{
     const f=await load();
     if(navigator.canShare?.({files:[f]}))await navigator.share({files:[f]});
     else if(window.ClipboardItem&&navigator.clipboard?.write){
      const cv=node('canvas');cv.width=content.naturalWidth;cv.height=content.naturalHeight;
      const bitmap=await createImageBitmap(f);cv.getContext('2d').drawImage(bitmap,0,0);bitmap.close();
      const png=await new Promise(r=>cv.toBlob(r));await navigator.clipboard.write([new ClipboardItem({'image/png':png})]);toast('Фото скопировано')
     }else await save()
    }catch(e){if(e.name!=='AbortError')toast('Не удалось поделиться. Попробуйте сохранить фото')}
   },'share'))
  })
 }
 document.addEventListener('keydown',e=>{const d=$('.gl-sheet')||$('.gl-view');if(d&&e.key==='Escape'){e.stopImmediatePropagation();d.dismiss()}},true);
 function browser(url){try{const u=new URL(url);if(/^https?:$/.test(u.protocol)&&!u.username&&!u.password)view(u.href,null,true)}catch{toast('Неверная ссылка')}}
 document.addEventListener('click',e=>{
  const a=e.target.closest?.('#mw .txt a[href],#mw .cap a[href]');
  if(!a||e.defaultPrevented||e.metaKey||e.ctrlKey||e.shiftKey||e.altKey||e.button||S.sel||a.download||!/^https?:$/.test(a.protocol)||a.origin===location.origin||/(^|\.)yoomoney\.ru$/i.test(a.hostname))return;
  e.preventDefault();e.stopImmediatePropagation();browser(a.href)
 },true);
 function rotate(card,jewel){
  let start,angle=0,frame,skip=false;
  const draw=a=>{
   angle=a;const back=Math.cos(a*Math.PI/180)<0;
   card.classList.toggle('is-reverse',back);card.setAttribute('aria-pressed',String(back));jewel.hidden=back;
   const tr='perspective(950px) rotateY('+a+'deg)';card.style.transform=tr;
   if(!back){jewel.style.transformOrigin=(card.clientWidth/2-jewel.offsetLeft)+'px center';jewel.style.transform=tr}
  };
  function settle(goal){
   cancelAnimationFrame(frame);const t=performance.now(),from=angle;
   function step(now){const f=reduced.matches?1:Math.min(1,Math.max(0,(now-t)/375));draw(goal+(from-goal)*(1-f)**3);if(f<1)frame=requestAnimationFrame(step);else draw(goal%360)}
   frame=requestAnimationFrame(step)
  }
  card.onpointerdown=e=>{if(!e.isPrimary||e.button)return;cancelAnimationFrame(frame);skip=false;start={x:e.clientX,a:angle,id:e.pointerId};card.setPointerCapture?.(e.pointerId)};
  card.onpointermove=e=>{if(start?.id!==e.pointerId)return;const dx=e.clientX-start.x;if(Math.abs(dx)>6)skip=true;if(skip)draw(start.a+dx*245/card.clientWidth)};
  card.onpointerup=card.onpointercancel=card.onlostpointercapture=e=>{if(start?.id!==e.pointerId)return;start=null;if(skip||e.type!=='pointerup')settle(Math.round(angle/180)*180)};
  card.onclick=e=>{if(!skip||!e.detail)settle(Math.round(angle/180)*180+180);skip=false};
 }
 let editing=null;
 function edit(){
  if(editing)return editing.finish();
  if(S.tab!=='chats'||!S.me)return;
  const side=$('#side'),list=$('#list'),toggle=$('#tghead [data-h="ed"]'),tabs=$('#tabs'),owner=S.me.id;
  const chosen=new Set(),events=new AbortController(),{signal}=events;
  const selector='#list [data-chat],#list [data-pin]',idOf=r=>r.dataset.chat||r.dataset.pin;
  const wide=matchMedia('(min-width:1100px)');
  const bar=side.querySelector('.gl-batch')||node('div','gl-batch');
  bar.setAttribute('role','toolbar');bar.setAttribute('aria-label','Действия с чатами');
  const action=(label,kind)=>{
   const b=node('button','',label);b.type='button';b.dataset.action=kind;
   b.addEventListener('click',()=>request(kind),{signal});return b
  };
  const read=action('Прочитать все','read'),archive=action('В архив','archive'),remove=action('Удалить','delete');
  bar.replaceChildren(read,archive,remove);if(!bar.isConnected)side.append(bar);
  let busy=false,folder=S.folder;
  const current=()=>!signal.aborted&&S.me?.id===owner&&S.tab==='chats';
  const unavailable=c=>!c||lmWebSystemOfficial(c);
  const canRemove=c=>!unavailable(c)&&(c.type==='private'||c.role!=='owner');
  const controls=[...side.querySelectorAll('#tghead .pair,#tghead .cmp,#tghead .mid')];
  function navigation(){tabs.inert=!wide.matches}
  function finish(force=false){
   if(signal.aborted||(busy&&!force))return;
   events.abort();observer.disconnect();editing=null;
   side.classList.remove('gl-edit');bar.inert=true;tabs.inert=false;
   for(const el of controls)el.inert=false;
   toggle.textContent='Изменить';toggle.setAttribute('aria-pressed','false');toggle.disabled=false;
   list.querySelectorAll('[aria-checked]').forEach(r=>{
    r.removeAttribute('aria-checked');r.removeAttribute('role');
    r.setAttribute('aria-haspopup','dialog');r.setAttribute('aria-keyshortcuts','Shift+F10')
   });
  }
  function update(){
   const count=chosen.size;
   read.textContent=count?'Прочитать':'Прочитать все';
   archive.textContent=folder==='archive'?'Вернуть':'В архив';
   read.disabled=busy;archive.disabled=busy||!count;
   remove.disabled=busy||!count||![...chosen].some(id=>canRemove(S.chatMap.get(id)));
   toggle.disabled=busy;bar.setAttribute('aria-busy',String(busy))
  }
  function sync(){
   if(!current())return finish(true);
   if(folder!==S.folder){folder=S.folder;chosen.clear()}
   const visible=new Set();
   for(const r of list.querySelectorAll('[data-chat],[data-pin]')){
    const id=idOf(r);if(!S.chatMap.has(id))continue;
    visible.add(id);r.setAttribute('role','checkbox');r.removeAttribute('aria-haspopup');r.removeAttribute('aria-keyshortcuts');
    r.setAttribute('aria-checked',String(chosen.has(id)))
   }
   for(const id of chosen)if(!visible.has(id))chosen.delete(id);
   update()
  }
  function request(kind){
   if(busy||!current())return;
   let ids=[...chosen];
   if(kind==='read'&&!ids.length)ids=S.chats.filter(c=>c.unread>0).map(c=>c.chat_id);
   if(kind==='delete'){
    ids=ids.filter(id=>canRemove(S.chatMap.get(id)));if(!ids.length)return;
    const desc=ids.length===1?'«'+chatName(S.chatMap.get(ids[0]))+'»':'выбранные чаты ('+ids.length+')';
    confirmBox('Удалить '+desc+' у себя? Вы выйдете из выбранных групп и каналов. Ваши собственные каналы и группы сохранятся.','Удалить',()=>apply(kind,ids))
   }else apply(kind,ids)
  }
  async function apply(kind,ids){
   if(busy||!current())return;
   busy=true;update();let changed=false,failed=false;
   try{
    if(kind==='archive'){
     const key='lm_web_org_v1:'+owner,o=JSON.parse(localStorage.getItem(key)||'{}'),archived=new Set(o.archived||[]);
     for(const id of ids)folder==='archive'?archived.delete(id):archived.add(id);
     o.archived=[...archived];localStorage.setItem(key,JSON.stringify(o))
    }else if(kind==='read'){
     const rows=ids.map(id=>S.chatMap.get(id)).filter(c=>c?.unread>0);
     for(let i=0;i<rows.length&&current();i+=6){
      await Promise.all(rows.slice(i,i+6).map(async c=>{
       const last=c.last_at,at=new Date((Date.parse(last)||Date.now())+1).toISOString();
       try{
        const {error}=await sb.from('lm_members').update({last_read_at:at}).eq('chat_id',c.chat_id).eq('user_id',owner);
        if(error)throw error;
        const live=S.chatMap.get(c.chat_id);
        if(current()&&live&&live.last_at===last){live.unread=0;live.last_read_at=at}
       }catch{failed=true}
      }))
     }
    }else if(kind==='delete'){
     for(const id of ids){
      if(!current())return;
      const c=S.chatMap.get(id);if(!canRemove(c))continue;
      if(c.type==='private'){
       const {error}=await sb.rpc('lm_clear_chat',{p_chat:id});if(error)throw error
      }
      if(!current())return;
      const {error}=await sb.from('lm_members').delete().eq('chat_id',id).eq('user_id',owner);
      if(error)throw error;
      changed=true;if(current()&&S.cur===id)closeChat()
     }
    }
   }catch{failed=true}finally{
    finish(true);
    if(S.me?.id===owner){
     if(changed)await loadChats();else{renderList();updateTitle()}
     if(failed)toast('Не все действия выполнены. Проверьте список чатов')
    }
   }
  }
  const observer=new MutationObserver(sync);
  observer.observe(list,{childList:true,attributes:true,attributeFilter:['class']});
  editing={finish};toggle.textContent='Готово';toggle.setAttribute('aria-pressed','true');
  bar.inert=false;controls.forEach(el=>el.inert=true);navigation();
  wide.addEventListener('change',navigation,{signal});
  sync();void bar.offsetHeight;side.classList.add('gl-edit');
  window.addEventListener('click',e=>{
   const row=e.target.closest?.(selector);
   if(!row){
    if(e.target.closest?.('#tabs,#qbox,#main,#tghead [data-h="new"]'))finish();
    return
   }
   e.stopImmediatePropagation();e.preventDefault();if(busy||!current())return;
   const id=idOf(row);if(!S.chatMap.has(id))return;
   if(!chosen.delete(id))chosen.add(id);
   row.setAttribute('aria-checked',String(chosen.has(id)));update()
  },{capture:true,signal});
  for(const name of ['pointerdown','touchstart','contextmenu'])window.addEventListener(name,e=>{
   if(e.target.closest?.(selector)){e.stopImmediatePropagation();if(name==='contextmenu')e.preventDefault()}
  },{capture:true,signal});
  window.addEventListener('keydown',e=>{
   if(document.querySelector('.ov'))return;
   if(e.key==='Escape'){e.stopImmediatePropagation();finish()}
   if((e.key===' '||e.key==='Enter')&&e.target.closest?.(selector)){e.preventDefault();e.target.click()}
  },{capture:true,signal});
  $('#q').addEventListener('focus',()=>finish(),{signal})
 }
 let meterStop;
 function meter(){
  meterStop?.();meterStop=null;
  const host=$('#cui .cinfo');if(C.st!=='active'||C.video||C.muted||!host||!C.local)return;
  try{
   const ctx=new (window.AudioContext||window.webkitAudioContext)();
   let timer;meterStop=()=>{clearInterval(timer);ctx.close().catch(()=>{})};
   const src=ctx.createMediaStreamSource(C.local),an=ctx.createAnalyser();an.fftSize=256;src.connect(an);ctx.resume().catch(()=>{});
   const data=new Uint8Array(an.frequencyBinCount),bar=node('div','gl-meter');host.append(bar);
   for(let i=0;i<9;i++)bar.append(node('i'));
   timer=setInterval(()=>{if(!bar.isConnected||C.st!=='active'||C.muted){meterStop?.();bar.remove();return}
    an.getByteFrequencyData(data);[...bar.children].forEach((el,i)=>el.style.height=4+data[1+Math.abs(4-i)*2+i%2]/12+'px')
   },85)
  }catch{meterStop?.()}
 }
 let stack,lastMove=0;
 function dismiss(b){
  clearTimeout(b.timer);b.disabled=true;
  const finish=()=>{b.remove();if(!stack)return;const n=stack.childElementCount-1;if(!n){stack.remove();stack=null}else stack.firstChild.textContent=n>1?'Закрыть все':'Закрыть'};
  if(!reduced.matches&&b.animate)b.animate([{opacity:1},{opacity:0,translate:'12px 0'}],{duration:280}).finished.then(finish,finish);else finish()
 }
 function arm(b){if(!b.timer)b.timer=setTimeout(()=>dismiss(b),10000)}
 addEventListener('pointermove',()=>{lastMove=Date.now();stack?.querySelectorAll('.gl-banner').forEach(arm)},{passive:true});
 function notify(title,text,click){
  if(!stack){stack=node('aside','gl-stack');document.body.append(stack);stack.append(button('Закрыть',()=>stack?.querySelectorAll('.gl-banner').forEach(dismiss)))}
  const owner=S.me?.id,b=node('button','gl-banner');b.append(node('b','',title),node('span','',text));
  b.onclick=()=>{dismiss(b);if(owner===S.me?.id)click()};stack.append(b);
  if(stack.childElementCount>2)stack.firstChild.textContent='Закрыть все';
  if(Date.now()-lastMove<10000)arm(b);stack.scrollTop=stack.scrollHeight
 }
 function resetDrag(){btn.style.removeProperty('--gl-drag');btn.style.removeProperty('--gl-zoom')}
 function cancel(){
  clearTimeout(holdT);holdT=null;pressed=false;touchId=null;downXY=null;resetDrag();
  if(R.on&&!R.locked)stopRec(false)
 }
 window.addEventListener('blur',()=>{if(pressed)cancel()});
 btn.addEventListener('lostpointercapture',e=>{if(e.pointerType!=='touch'&&pressed)cancel()});
 return {profileInk,storyLabel,storyText,mountPost,hitPost,profile,profileLink,openPost,postId,picker,contact,view,browser,edit,rotate,notify,meter,resetDrag,allowed,cancel}
})();
