/* LUMO_WEB_DESKTOP_FLOW_20261216 */
;(function(){
  const app=$('#app'),side=$('#side'),mw=$('#mw'),msgs=$('#msgs');
  if(!app||!side||!mw||!msgs||document.getElementById('lm-desktop-flow'))return;
  const css=document.createElement('style');css.id='lm-desktop-flow';
  css.textContent=`
/* Video notes use a real, animated layout size; the video and ring follow it. */
#msgs{container-type:inline-size}
#mw .b.vnb{min-width:0;max-width:min(86%,520px)}
#mw .vn{width:min(224px,56vw);width:min(224px,56cqw);max-width:100%;height:auto;aspect-ratio:1;transition:width .34s cubic-bezier(.22,.85,.25,1),filter .2s ease;outline:none}
#mw .vn.lm-vn-playing{width:min(370px,78vw,max(260px,calc(100dvh - 160px)));width:min(370px,78cqw,max(260px,calc(100dvh - 160px)))}
#mw .vn video{width:100%;height:100%;aspect-ratio:1;object-fit:cover;border-radius:50%}
#mw .vn svg.ring{inset:-6px;width:calc(100% + 12px);height:calc(100% + 12px)}
#mw .vn .muteic{pointer-events:none}
#mw .vn:focus-visible{outline:2px solid var(--a1);outline-offset:7px;border-radius:50%}
#lm-desktop-resizer{display:none}
@media(min-width:801px){
  #app #side{flex:none;width:clamp(310px,33vw,390px);min-width:0;min-height:0}
  #app #main{min-width:0;min-height:0}
  #app #side #list .row{padding-left:12px;gap:11px}
  #app #side #list .row .av{width:50px;height:50px;font-size:19px;margin:6px 0}
  #app #side #list .row .av .on{width:12px;height:12px}
  #app #side #list .row .mid{padding:8px 12px 8px 0;min-width:0}
  #app #side #list .row .t1 .nm{font-size:15px}
  #app #side #list .row .t1 time{font-size:12px}
  #app #side #list .row .t1 time svg{width:15px;height:15px}
  #app #side #list .row .t2{font-size:13px;margin-top:3px}
  #app #side #folders button{font-size:14px!important;padding:10px 12px 12px!important}
  #app #chathead{min-height:62px;padding:8px 18px;gap:12px}
  #app #main #mw,#app #main #composer .wrap{max-width:900px}
  #app #main #mw{padding-inline:clamp(14px,2.2vw,32px)}
  #app #main #composer{padding:10px 18px 14px}
  #app #main #msgs{padding-top:14px}
  #app #main #chat.cin{animation:lm-desktop-chat-in .2s ease-out}
  @keyframes lm-desktop-chat-in{from{opacity:.55}to{opacity:1}}
}
@media(min-width:1100px){
  /* Desktop workspace: persistent navigation, independent scroll areas and a resizable chat column. */
  #app{--lm-rail:76px}
  #app #side{width:clamp(396px,var(--lm-desktop-width,31vw),min(560px,44vw));padding-left:var(--lm-rail);isolation:isolate}
  #app #side::before{content:'';position:absolute;inset:0 auto 0 0;width:calc(var(--lm-rail) - 1px);background:var(--panel2);border-right:1px solid var(--line);pointer-events:none;z-index:-1}
  #app #side #tabs{left:8px!important;right:auto!important;top:18px;bottom:auto;width:60px;transform:none;padding:0!important;gap:9px!important;flex-direction:column;border:0;border-radius:0!important;background:none!important;box-shadow:none!important;backdrop-filter:none;-webkit-backdrop-filter:none}
  #app #side #tabs::before,#app #side #tabs::after,#app #side #tabs .tind{display:none!important}
  #app #side #tabs button{flex:none;width:60px;min-height:62px;gap:5px;border-radius:16px;padding:8px 1px!important}
  #app #side #tabs button:hover{background:var(--hover)!important}
  #app #side #tabs button.on{background:var(--active)!important;color:var(--a1)!important}
  #app #side #tabs button:focus-visible{outline:2px solid var(--a1);outline-offset:2px}
  #app #side #tabs .tl{display:block;font-size:10px;font-weight:650;line-height:1.15}
  #app #side #tabs .ti{height:30px}
  #app #side #tabs .ti svg{width:25px;height:25px}
  #app #side #tabs .badge{top:3px!important;left:calc(50% + 5px)!important}
  #app #side #list,#app #side #pane{padding-bottom:18px!important;min-height:0;overscroll-behavior:contain}
  #app #side #pane .spage.lmsflow{padding-bottom:24px!important}
  #app #side #list .row{margin:2px 6px;border-radius:12px;padding-left:9px}
  #app #side #list .row.on{background:var(--active)}
  #app #side #list .row .mid{border-bottom-color:transparent}
  #app #side #list .row:active{transform:none}
  #app #side #tghead .mid b{font-size:18px}
  #app #side #tghead .gb{height:36px}
  #app #side #tghead .ed{padding-inline:12px;font-size:14px}
  #app #side #tghead .pair button{width:34px;height:36px}
  #app #side #tghead .cmp{width:38px;height:38px}
  #app #side #qbox{padding-inline:12px}
  #app #side #qbox .search{height:40px}
  #app #side #qbox input{font-size:14px}
  #app #side #lm-desktop-resizer{display:block;position:absolute;top:0;bottom:0;right:-4px;width:9px;z-index:24;cursor:col-resize;touch-action:none;outline:none;background:transparent}
  #app #side #lm-desktop-resizer::after{content:'';position:absolute;width:3px;inset:0 auto 0 3px;border-radius:3px;background:transparent;transition:background .15s}
  #app #side #lm-desktop-resizer:hover::after,#app #side #lm-desktop-resizer:focus-visible::after,#app.lm-desktop-resizing #lm-desktop-resizer::after{background:var(--a1)}
  #app.lm-desktop-resizing,#app.lm-desktop-resizing *{cursor:col-resize!important;user-select:none!important}
  #app #main #mw,#app #main #composer .wrap{max-width:960px}
  #app #main #mw .b:not(.vnb){max-width:min(75%,560px)}
  #app #main #composer .wrap{gap:10px}
  #app #main #composer .cbox{min-width:0}
  #app #info:not(.lmsys-profile){flex:none;width:clamp(280px,23vw,340px)}
}
@media(min-width:1100px) and (max-width:1439px){
  #app #info:not(.lmsys-profile){position:absolute;inset:0 0 0 auto;z-index:30;box-shadow:var(--shadow)}
}
@media(prefers-reduced-motion:reduce){#mw .vn,#app #chat.cin{transition:none!important;animation:none!important}}
`;
  document.head.append(css);

  const desktop=matchMedia('(min-width:1100px)'),reduce=matchMedia('(prefers-reduced-motion:reduce)');
  const grip=document.createElement('div');grip.id='lm-desktop-resizer';grip.tabIndex=0;
  grip.setAttribute('role','separator');grip.setAttribute('aria-orientation','vertical');
  grip.setAttribute('aria-label','Изменить ширину списка чатов');grip.setAttribute('aria-controls','list');
  side.append(grip);
  const key='lm_desktop_sidebar_width_v1';
  const clampWidth=n=>Math.round(Math.max(396,Math.min(560,innerWidth*.44,n)));
  const setWidth=n=>{app.style.setProperty('--lm-desktop-width',clampWidth(n)+'px');refreshGrip()};
  const refreshGrip=()=>{
    const width=Math.round(side.getBoundingClientRect().width);
    grip.setAttribute('aria-valuemin','396');grip.setAttribute('aria-valuemax',String(Math.floor(Math.min(560,innerWidth*.44))));
    grip.setAttribute('aria-valuenow',String(width));
  };
  const saveWidth=()=>{try{localStorage.setItem(key,String(Math.round(side.getBoundingClientRect().width)))}catch{}};
  try{const saved=Number(localStorage.getItem(key));if(Number.isFinite(saved)&&saved>=396&&saved<=560)app.style.setProperty('--lm-desktop-width',saved+'px')}catch{}
  let drag=null,frame=0,lastX=0;
  function endDrag(e,cancel=false){
    if(!drag||e&&e.pointerId!==drag.id)return;
    const d=drag;drag=null;cancelAnimationFrame(frame);frame=0;
    if(cancel){if(d.old)app.style.setProperty('--lm-desktop-width',d.old);else app.style.removeProperty('--lm-desktop-width')}
    else{setWidth(d.width+lastX-d.x);saveWidth()}
    app.classList.remove('lm-desktop-resizing');try{if(grip.hasPointerCapture(d.id))grip.releasePointerCapture(d.id)}catch{}
    moveFolderInd();refreshGrip();
  }
  grip.addEventListener('pointerdown',e=>{
    if(!desktop.matches||e.button!==0||drag)return;e.preventDefault();
    drag={id:e.pointerId,x:e.clientX,width:side.getBoundingClientRect().width,old:app.style.getPropertyValue('--lm-desktop-width')};
    lastX=e.clientX;app.classList.add('lm-desktop-resizing');grip.setPointerCapture(e.pointerId);
  });
  grip.addEventListener('pointermove',e=>{
    if(!drag||e.pointerId!==drag.id)return;lastX=e.clientX;
    if(!frame)frame=requestAnimationFrame(()=>{frame=0;if(drag)setWidth(drag.width+lastX-drag.x)});
  });
  grip.addEventListener('pointerup',e=>{lastX=e.clientX;endDrag(e)});
  grip.addEventListener('pointercancel',e=>endDrag(e,true));
  grip.addEventListener('lostpointercapture',e=>endDrag(e,true));
  grip.addEventListener('dblclick',()=>{app.style.removeProperty('--lm-desktop-width');try{localStorage.removeItem(key)}catch{}refreshGrip();moveFolderInd()});
  grip.addEventListener('keydown',e=>{
    if(!desktop.matches)return;
    let n=side.getBoundingClientRect().width;
    if(e.key==='ArrowLeft')n-=16;else if(e.key==='ArrowRight')n+=16;else if(e.key==='Home')n=396;else if(e.key==='End')n=560;else return;
    e.preventDefault();setWidth(n);saveWidth();moveFolderInd();
  });
  window.addEventListener('resize',()=>{if(!desktop.matches&&drag)endDrag(null,true);if(desktop.matches)refreshGrip()});
  if(typeof ResizeObserver==='function')new ResizeObserver(()=>{if(desktop.matches){refreshGrip();moveFolderInd()}}).observe(side);

  // The actual video remains in its message; no duplicate player or competing audio.
  const boxFor=id=>mw.querySelector('[data-vn="'+Number(id)+'"]');
  function paint(id){
    const box=boxFor(id);if(!box)return;
    const v=box.querySelector('video');if(!v)return;
    const current=playing?.type==='vn'&&playing.id===Number(id)&&playing.el===v;
    const active=!!(current&&!v.paused&&!v.ended);
    box.classList.toggle('lm-vn-playing',active);
    const overlay=box.querySelector('.muteic');if(overlay)overlay.style.opacity=active?'0':'1';
    const ring=box.querySelector('.ring circle'),dur=durOf(v,id);
    if(ring)ring.style.strokeDashoffset=current&&dur>0?String(773*(1-Math.max(0,Math.min(1,v.currentTime/dur)))):'773';
    box.setAttribute('aria-label',active?'Пауза видеосообщения':'Воспроизвести видеосообщение');
    box.setAttribute('aria-pressed',String(active));
  }
  updVnUI=paint;
  function decorate(){
    for(const box of mw.querySelectorAll('[data-vn]')){
      if(!box.hasAttribute('role')){box.setAttribute('role','button');box.tabIndex=0}
      paint(box.dataset.vn);
    }
  }
  const previousRestore=restoreMedia;
  restoreMedia=function(){
    const result=previousRestore.apply(this,arguments);
    if(!window.lumoMessagePlayer?.owns(playing)&&playing?.type==='vn'&&boxFor(playing.id)?.querySelector('video')!==playing.el)stopPlaying();
    decorate();return result;
  };
  const previousOpen=openChat;
  openChat=function(id){
    if(S.cur!==id&&playing?.type==='vn'&&!window.lumoMessagePlayer?.owns(playing))stopPlaying();
    return previousOpen.apply(this,arguments);
  };
  let scrollSerial=0;
  function revealVideo(id,v){
    const serial=++scrollSerial;
    const scroll=()=>{
      if(serial!==scrollSerial||playing?.el!==v||v.paused||!v.isConnected)return;
      const box=boxFor(id);if(box)box.scrollIntoView({block:'nearest',behavior:reduce.matches?'auto':'smooth'});
    };
    requestAnimationFrame(scroll);
    if(!reduce.matches)setTimeout(scroll,350);
  }
  playVn=function(id){
    id=Number(id);const box=boxFor(id),v=box?.querySelector('video');
    if(!v||S.sel)return;
    if(playing?.type==='vn'&&playing.id===id&&playing.el===v&&!v.paused){
      ++scrollSerial;v.pause();paint(id);return;
    }
    const resume=playing?.type==='vn'&&playing.id===id&&playing.el===v;
    if(!resume){
      stopPlaying();lsMark(findMsg(id));v.muted=false;v.loop=false;
      try{v.currentTime=0}catch{}
      playing={id,el:v,type:'vn'};
    }
    let failed=false;
    const owned=()=>playing?.type==='vn'&&playing.id===id&&playing.el===v;
    const fail=()=>{
      if(failed||!owned())return;failed=true;++scrollSerial;stopPlaying();paint(id);toast('Не удалось воспроизвести видеосообщение');
    };
    v.ontimeupdate=()=>{if(owned())paint(id)};
    v.onplay=()=>{if(owned()){paint(id);revealVideo(id,v)}};
    v.onpause=()=>{if(owned())paint(id)};
    v.onended=()=>{if(!owned())return;++scrollSerial;stopPlaying();paint(id);playNextVoice(id)};
    v.onerror=fail;
    const start=v.play();paint(id);
    if(start?.catch)start.catch(err=>{
      if(!owned()||err?.name==='AbortError')return;
      if(err?.name==='NotAllowedError'&&!v.muted){v.muted=true;v.play().catch(fail)}else fail();
    });
  };
  mw.addEventListener('keydown',e=>{
    if(e.key!=='Enter'&&e.key!==' ')return;const box=e.target.closest?.('[data-vn]');
    if(!box||S.sel)return;e.preventDefault();playVn(box.dataset.vn);
  });
  decorate();
})();
