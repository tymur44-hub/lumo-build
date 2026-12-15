/* LUMO_WINTER_LIGHTS_2027
 * Local, lightweight seasonal ornament for the existing web interface.
 * No external assets, no runtime style service, no per-frame JS.
 */
;(function(){
  const side=document.getElementById('side');
  if(!side||document.getElementById('lmwinter-lights'))return;
  const KEY='lm_web_winter_lights_2027';
  const DEFAULTS={enabled:true,motion:true};
  let prefs={...DEFAULTS};
  try{
    const x=JSON.parse(localStorage.getItem(KEY)||'null');
    if(x&&typeof x==='object'){
      if(typeof x.enabled==='boolean')prefs.enabled=x.enabled;
      if(typeof x.motion==='boolean')prefs.motion=x.motion;
    }
  }catch{}
  const colors=['#ffc66d','#f2998e','#9bddb3','#f8db95','#a9b5ff','#f4bd6a','#eb8f91','#a5dabb','#ffd68a','#b3baff','#f0a895','#fed88b'];
  function garlandSVG(){
    const lights=[],glow=[];
    // Exact quadratic-curve positions: every lamp hangs from the wire.
    for(let i=0;i<colors.length;i++){
      const x=14+i*30.18;
      const t=(x%180)/180;
      const y=3+32*t*(1-t);
      const c=colors[i],tilt= i%3===0?-8:i%3===1?6:0;
      const tr='translate('+x.toFixed(2)+' '+y.toFixed(2)+') rotate('+tilt+')';
      glow.push('<g transform="'+tr+'"><ellipse cx="0" cy="8" rx="8" ry="7" fill="'+c+'" opacity=".14"/><ellipse cx="0" cy="8" rx="5.6" ry="5.6" fill="'+c+'" opacity=".12"/></g>');
      lights.push('<g transform="'+tr+'"><path d="M0 0v3.4" stroke="#698779" stroke-width="1"/><rect x="-1.7" y="2.6" width="3.4" height="2.6" rx=".7" fill="#718579"/><ellipse cx="0" cy="8" rx="2.9" ry="4.3" fill="'+c+'"/><ellipse cx="-.8" cy="6.8" rx=".72" ry="1.5" fill="#fff" opacity=".8"/></g>');
    }
    return '<svg viewBox="0 0 360 26" preserveAspectRatio="xMidYMid meet" aria-hidden="true" focusable="false" xmlns="http://www.w3.org/2000/svg"><path class="lmwinter-wire" d="M0 3 Q90 19 180 3 Q270 19 360 3" fill="none" stroke="#698779" stroke-width="1"/><g class="lmwinter-glow">'+glow.join('')+'</g><g>'+lights.join('')+'</g></svg>';
  }
  const css=document.createElement('style');css.id='lmwinter-lights';
  css.textContent=String.raw`
#lmwinter-strip{display:none;box-sizing:border-box;flex:0 0 auto;width:100%;height:calc(24px + env(safe-area-inset-top,0px));padding:env(safe-area-inset-top,0px) 7px 0;overflow:hidden;pointer-events:none;user-select:none;isolation:isolate}
#side.lmwinter-visible:not(.lmsrch-active)>#lmwinter-strip{display:block}
#lmwinter-strip svg{display:block;width:100%;height:24px;max-width:560px;margin:0 auto;overflow:hidden}
#side.lmwinter-visible:not(.lmsrch-active)>#tghead{padding-top:6px!important}
#side.lmwinter-visible:not(.lmsrch-active)>#tophead{padding-top:8px!important}
#side.lmwinter-visible:not(.lmsrch-active):not([data-lmwinter-tab="chats"])>#qbox{padding-top:6px!important}
#side.lmwinter-visible #lmwinter-strip{background:radial-gradient(ellipse at 20% 0%,rgba(255,195,100,.045),transparent 66%),radial-gradient(ellipse at 83% 0%,rgba(168,181,255,.065),transparent 68%)}
.lmwinter-wire{opacity:.82}
.lmwinter-glow{opacity:.8}
body.lmwinter-motion #lmwinter-strip .lmwinter-glow{animation:lmwinter-breathe 5.4s ease-in-out infinite}
@keyframes lmwinter-breathe{0%,100%{opacity:.48}50%{opacity:.96}}
body.lmwinter-inactive #lmwinter-strip .lmwinter-glow{animation-play-state:paused!important}
@media(max-width:800px){#app.inchat #side #lmwinter-strip .lmwinter-glow{animation-play-state:paused!important}}
@media(prefers-reduced-motion:reduce){#lmwinter-strip .lmwinter-glow{animation:none!important}}
#side.lmwinter-visible #list>.stbar .stit:first-child .stav{outline:1.5px solid #d5b16b;outline-offset:1px}
body.lmwinter-enabled #lxg .lxsec::before{content:"✧";color:#d5b16b;margin-right:6px;font-size:15px}
.lmwinter-settings{padding:0!important;overflow:hidden}
.lmwinter-settings-intro{display:flex;gap:12px;align-items:center;padding:13px 14px 12px}
.lmwinter-settings-icon{width:42px;height:42px;border-radius:14px;background:linear-gradient(145deg,#69548a,#3a365e);color:#ffe0a2;display:grid;place-items:center;flex:none;font-size:24px}
.lmwinter-settings-intro b{display:block;font-size:15px;color:var(--text);line-height:1.35}
.lmwinter-settings-intro small{display:block;color:var(--muted);font-size:12px;margin-top:3px;line-height:1.4}
.lmwinter-settings-preview{height:28px;padding:0 8px;overflow:hidden;background:var(--bg);pointer-events:none;margin:0 12px 8px;border-radius:9px}
.lmwinter-settings-preview svg{width:100%;height:28px;display:block}
.lmwinter-option{display:flex;width:100%;align-items:center;justify-content:space-between;gap:12px;padding:12px 14px;border:0;border-top:1px solid var(--line);background:transparent;color:var(--text);font:inherit;text-align:left;cursor:pointer;min-height:50px}
.lmwinter-option:focus-visible{outline:2px solid var(--a1);outline-offset:-3px}
.lmwinter-option:disabled{opacity:.45;cursor:default}
.lmwinter-option span:first-child{min-width:0;font-size:14px}
.lmwinter-option small{display:block;font-size:12px;color:var(--muted);margin-top:3px}
.lmwinter-switch{width:43px;height:25px;border-radius:20px;position:relative;background:var(--panel2);border:1px solid var(--line);flex:none}
.lmwinter-switch::after{content:"";position:absolute;left:3px;top:3px;width:17px;height:17px;border-radius:50%;background:#fff;box-shadow:0 1px 3px #0002;transition:transform .18s ease}
.lmwinter-option[aria-checked="true"] .lmwinter-switch{background:var(--a1);border-color:transparent}
.lmwinter-option[aria-checked="true"] .lmwinter-switch::after{transform:translateX(18px)}
@media(prefers-reduced-motion:reduce){.lmwinter-switch::after{transition:none}}
`;
  document.head.append(css);
  const strip=document.createElement('div');strip.id='lmwinter-strip';strip.setAttribute('aria-hidden','true');strip.innerHTML=garlandSVG();side.prepend(strip);
  function visible(tab,page){
    return prefs.enabled&&(tab==='chats'||tab==='calls'||tab==='contacts'||(tab==='settings'&&(page==='main'||!page||page==='look')));
  }
  function sync(){
    const tab=S.tab||'chats',page=SP.page||'main';
    side.dataset.lmwinterTab=tab;
    side.classList.toggle('lmwinter-visible',visible(tab,page));
    document.body.classList.toggle('lmwinter-enabled',prefs.enabled);
    document.body.classList.toggle('lmwinter-motion',prefs.enabled&&prefs.motion);
    document.body.classList.toggle('lmwinter-inactive',document.hidden);
  }
  function save(key){
    if(key!=='enabled'&&key!=='motion')return;
    if(key==='motion'&&!prefs.enabled)return;
    prefs={...prefs,[key]:!prefs[key]};
    try{localStorage.setItem(KEY,JSON.stringify(prefs))}catch{}
    sync();updateOptions();
  }
  function updateOptions(){
    const box=document.getElementById('lmwinter-settings');if(!box)return;
    for(const b of box.querySelectorAll('[data-lmwinter-option]')){
      const k=b.dataset.lmwinterOption;
      b.setAttribute('aria-checked',String(!!prefs[k]));
      b.disabled=k==='motion'&&!prefs.enabled;
    }
  }
  function settingsCard(){
    if(S.tab!=='settings'||SP.page!=='look')return;
    const pane=document.getElementById('pane'),box=pane?.querySelector('.spage');
    if(!box||box.querySelector('#lmwinter-settings'))return;
    const title=document.createElement('div');title.className='sethdr';title.textContent='Новогоднее оформление';
    const group=document.createElement('section');group.className='setgrp lmwinter-settings';group.id='lmwinter-settings';
    group.innerHTML='<div class="lmwinter-settings-intro"><span class="lmwinter-settings-icon" aria-hidden="true">✧</span><div><b>Winter Lights 2027</b><small>Праздничные детали без изменения темы.</small></div></div><div class="lmwinter-settings-preview" aria-hidden="true">'+garlandSVG()+'</div><button type="button" class="lmwinter-option" role="switch" data-lmwinter-option="enabled" aria-label="Новогоднее оформление"><span>Праздничные детали<small>Гирлянда и золотые акценты</small></span><i class="lmwinter-switch" aria-hidden="true"></i></button><button type="button" class="lmwinter-option" role="switch" data-lmwinter-option="motion" aria-label="Мягкое свечение"><span>Мягкое свечение<small>Медленное изменение яркости</small></span><i class="lmwinter-switch" aria-hidden="true"></i></button>';
    const anchor=box.querySelector('.lkprev')||box.querySelector('.lmsintro')||box.querySelector('.sphead')||box.querySelector('.lmsbar');
    if(anchor)anchor.after(title,group);else box.prepend(title,group);
    group.addEventListener('click',e=>{const b=e.target.closest('button[data-lmwinter-option]');if(!b||b.disabled)return;e.stopPropagation();save(b.dataset.lmwinterOption)});
    updateOptions();
  }
  const beforeTab=setTab;
  setTab=function(){const r=beforeTab.apply(this,arguments);sync();return r};
  const beforeSettings=renderSettings;
  renderSettings=function(){const r=beforeSettings.apply(this,arguments);sync();settingsCard();return r};
  document.addEventListener('visibilitychange',sync);
  sync();
})();
