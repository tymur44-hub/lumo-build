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
  const colors=['#ffc147','#ff646b','#52e2a2','#ffd36c','#8c9dff','#ffb54c','#ff7488','#53dfb5','#ffe07b','#a393ff','#ff8a70','#ffce68'];
  function garlandSVG(){
    const lights=[], phases=[[],[],[],[]];
    // Four staggered groups keep the wave inexpensive even on mobile.
    for(let i=0;i<colors.length;i++){
      const x=14+i*30.18;
      const t=(x%180)/180;
      const y=4+32*t*(1-t);
      const c=colors[i],tilt=i%3===0?-8:i%3===1?6:0;
      const tr='translate('+x.toFixed(2)+' '+y.toFixed(2)+') rotate('+tilt+')';
      lights.push('<g transform="'+tr+'"><path d="M0 0v3.5" stroke="#698779" stroke-width="1.3"/><rect x="-2.4" y="2.6" width="4.8" height="3.3" rx="1" fill="#75897c"/><ellipse cx="0" cy="10" rx="4.3" ry="6.1" fill="'+c+'" opacity=".65"/><ellipse cx="-1" cy="8" rx="1" ry="2" fill="#fff" opacity=".65"/></g>');
      phases[i%4].push('<g transform="'+tr+'"><ellipse cx="0" cy="10" rx="12" ry="12" fill="'+c+'" opacity=".08"/><ellipse cx="0" cy="10" rx="8.5" ry="9" fill="'+c+'" opacity=".15"/><ellipse cx="0" cy="10" rx="5.6" ry="7" fill="'+c+'" opacity=".23"/><ellipse cx="0" cy="10" rx="4.3" ry="6.1" fill="'+c+'"/><ellipse cx="-1.1" cy="8" rx="1.2" ry="2.2" fill="#fff" opacity=".92"/></g>');
    }
    const star=(x,y,s)=>'<g transform="translate('+x+' '+y+') scale('+s+')" fill="#ffe1a0"><path d="M0-5Q.9-.9 5 0Q.9.9 0 5Q-.9.9 -5 0Q-.9-.9 0-5Z"/><circle cx="7" cy="-4" r="1" opacity=".7"/></g>';
    return '<svg viewBox="0 0 360 36" preserveAspectRatio="xMidYMid meet" aria-hidden="true" focusable="false" xmlns="http://www.w3.org/2000/svg"><path class="lmwinter-wire" d="M0 4 Q90 20 180 4 Q270 20 360 4" fill="none" stroke="#698779" stroke-width="1.3"/><g>'+lights.join('')+'</g>'+phases.map((group,i)=>'<g class="lmwinter-glow lmwinter-phase-'+i+'">'+group.join('')+'</g>').join('')+'<g opacity=".8">'+star(60,29,.65)+star(180,26,.8)+star(300,29,.65)+'</g></svg>';
  }
  const css=document.createElement('style');css.id='lmwinter-lights';
  css.textContent=String.raw`
#lmwinter-strip{display:none;box-sizing:border-box;flex:0 0 auto;width:100%;height:calc(34px + env(safe-area-inset-top,0px));padding:env(safe-area-inset-top,0px) 7px 0;overflow:hidden;pointer-events:none;user-select:none;isolation:isolate}
#side.lmwinter-visible:not(.lmsrch-active)>#lmwinter-strip{display:block}
#lmwinter-strip svg{display:block;width:100%;height:34px;max-width:560px;margin:0 auto;overflow:hidden}
#side.lmwinter-visible:not(.lmsrch-active)>#tghead{padding-top:6px!important}
#side.lmwinter-visible:not(.lmsrch-active)>#tophead{padding-top:8px!important}
#side.lmwinter-visible:not(.lmsrch-active):not([data-lmwinter-tab="chats"])>#qbox{padding-top:6px!important}
#side.lmwinter-visible #lmwinter-strip{background:radial-gradient(ellipse at 20% 0%,rgba(255,195,100,.085),transparent 66%),radial-gradient(ellipse at 83% 0%,rgba(168,181,255,.095),transparent 68%)}
.lmwinter-wire{opacity:.82}
.lmwinter-glow{opacity:.9}
body.lmwinter-motion #lmwinter-strip .lmwinter-glow{animation:lmwinter-wave 4.8s ease-in-out infinite}
#lmwinter-strip .lmwinter-phase-0{animation-delay:0s!important}
#lmwinter-strip .lmwinter-phase-1{animation-delay:-3.6s!important}
#lmwinter-strip .lmwinter-phase-2{animation-delay:-2.4s!important}
#lmwinter-strip .lmwinter-phase-3{animation-delay:-1.2s!important}
@keyframes lmwinter-wave{0%,100%{opacity:.22}25%{opacity:.66}50%{opacity:1}75%{opacity:.54}}
body.lmwinter-inactive #lmwinter-strip .lmwinter-glow{animation-play-state:paused!important}
@media(max-width:800px){#app.inchat #side #lmwinter-strip .lmwinter-glow{animation-play-state:paused!important}}
@media(prefers-reduced-motion:reduce){#lmwinter-strip .lmwinter-glow{animation:none!important}}
#side.lmwinter-visible #list>.stbar .stit:first-child .stav{outline:1.5px solid #d5b16b;outline-offset:1px}
body.lmwinter-enabled #lxg .lxsec::before{content:"✧";color:#d5b16b;margin-right:6px;font-size:15px}
#side.lmwinter-visible:not(.lmsrch-active) #tabs{--lmwinter-sprig:url("data:image/svg+xml,%3Csvg%20xmlns%3D%22http%3A%2F%2Fwww.w3.org%2F2000%2Fsvg%22%20width%3D%2248%22%20height%3D%2225%22%20viewBox%3D%220%200%2048%2025%22%3E%3Cg%20fill%3D%22none%22%20stroke-linecap%3D%22round%22%3E%3Cpath%20d%3D%22M3%2022Q20%209%2044%205%22%20stroke%3D%22%23789a7d%22%20stroke-width%3D%221.5%22%2F%3E%3Cpath%20d%3D%22M12%2017l-3-10m7%207-1-11m7%208%203-9m4%208%208-7M15%2015l12%205m-6-8%2012%204m-5-7%2012%202%22%20stroke%3D%22%234eaf86%22%20stroke-width%3D%222%22%2F%3E%3Cpath%20d%3D%22M12%2017l-3-10m13%204%203-9m4%208%208-7%22%20stroke%3D%22%23a1d5b5%22%20stroke-width%3D%22.7%22%2F%3E%3C%2Fg%3E%3Ccircle%20cx%3D%2225%22%20cy%3D%2214%22%20r%3D%222.8%22%20fill%3D%22%23f17477%22%2F%3E%3Ccircle%20cx%3D%2231%22%20cy%3D%2216%22%20r%3D%222.4%22%20fill%3D%22%23e1ae57%22%2F%3E%3Ccircle%20cx%3D%2229%22%20cy%3D%229%22%20r%3D%222.1%22%20fill%3D%22%23f18f85%22%2F%3E%3Cpath%20d%3D%22M43%2013v8m-4-4h8%22%20stroke%3D%22%23ffe0a2%22%20stroke-width%3D%221.1%22%20stroke-linecap%3D%22round%22%2F%3E%3C%2Fsvg%3E")}
#side.lmwinter-visible:not(.lmsrch-active) #tabs::before,#side.lmwinter-visible:not(.lmsrch-active) #tabs::after{content:"";position:absolute;top:-11px;width:43px;height:23px;background:var(--lmwinter-sprig) center/contain no-repeat;pointer-events:none;z-index:2;opacity:.92}
#side.lmwinter-visible:not(.lmsrch-active) #tabs::before{left:10px}
#side.lmwinter-visible:not(.lmsrch-active) #tabs::after{right:10px;transform:scaleX(-1)}
#side.lmwinter-visible:not(.lmsrch-active) #tghead .cmp{box-shadow:0 0 0 1px rgba(255,213,127,.56),0 0 13px rgba(255,195,100,.15)}
body.lmwinter-enabled #empty>.pill::before{content:"✦";display:inline-block;color:#d9b677;margin-right:8px;font-size:13px}
@media(max-width:340px){#side.lmwinter-visible #tabs::before,#side.lmwinter-visible #tabs::after{width:34px;height:18px;top:-8px}}
/* GOLDEN_HOLIDAY_DOCK_2027 — decorate original icon nodes, never replace navigation. */
body.lmwinter-enabled #side:not(.lmsrch-active) #tabs button[data-tab]>.ti{position:relative;isolation:isolate;overflow:visible}
body.lmwinter-enabled #side:not(.lmsrch-active) #tabs button[data-tab]>.ti::after{content:"";position:absolute;left:50%;top:50%;width:40px;height:40px;transform:translate(-50%,-50%);background:var(--lmwinter-dock-art) center/contain no-repeat;z-index:1;pointer-events:none}
body.lmwinter-enabled #tabs button[data-tab="chats"]>.ti{--lmwinter-dock-art:url("data:image/svg+xml,%3Csvg%20xmlns%3D%22http%3A%2F%2Fwww.w3.org%2F2000%2Fsvg%22%20width%3D%2240%22%20height%3D%2240%22%20viewBox%3D%220%200%2040%2040%22%3E%3Cpath%20d%3D%22M5%208Q20%2015%2035%208%22%20stroke%3D%22%23638c72%22%20stroke-width%3D%221.2%22%20stroke-linecap%3D%22round%22%20fill%3D%22none%22%2F%3E%3Cg%20transform%3D%22translate(8%209.26)%22%3E%3Cpath%20d%3D%22M0%200v1.8%22%20stroke%3D%22%2356866e%22%20stroke-width%3D%22.75%22%2F%3E%3Crect%20x%3D%22-1%22%20y%3D%221%22%20width%3D%222%22%20height%3D%221.5%22%20rx%3D%22.45%22%20fill%3D%22%23557563%22%2F%3E%3Cellipse%20cy%3D%224.3%22%20rx%3D%221.9%22%20ry%3D%222.7%22%20fill%3D%22%23ffbb57%22%20stroke%3D%22%23735d47%22%20stroke-width%3D%22.3%22%2F%3E%3Cellipse%20cx%3D%22-.4%22%20cy%3D%223.5%22%20rx%3D%22.5%22%20ry%3D%22.8%22%20fill%3D%22%23fff%22%20opacity%3D%22.8%22%2F%3E%3C%2Fg%3E%3Cg%20transform%3D%22translate(13.6%2010.862844444444445)%22%3E%3Cpath%20d%3D%22M0%200v1.8%22%20stroke%3D%22%2356866e%22%20stroke-width%3D%22.75%22%2F%3E%3Crect%20x%3D%22-1%22%20y%3D%221%22%20width%3D%222%22%20height%3D%221.5%22%20rx%3D%22.45%22%20fill%3D%22%23557563%22%2F%3E%3Cellipse%20cy%3D%224.3%22%20rx%3D%221.9%22%20ry%3D%222.7%22%20fill%3D%22%23ed787e%22%20stroke%3D%22%23735d47%22%20stroke-width%3D%22.3%22%2F%3E%3Cellipse%20cx%3D%22-.4%22%20cy%3D%223.5%22%20rx%3D%22.5%22%20ry%3D%22.8%22%20fill%3D%22%23fff%22%20opacity%3D%22.8%22%2F%3E%3C%2Fg%3E%3Cg%20transform%3D%22translate(19.2%2011.490044444444443)%22%3E%3Cpath%20d%3D%22M0%200v1.8%22%20stroke%3D%22%2356866e%22%20stroke-width%3D%22.75%22%2F%3E%3Crect%20x%3D%22-1%22%20y%3D%221%22%20width%3D%222%22%20height%3D%221.5%22%20rx%3D%22.45%22%20fill%3D%22%23557563%22%2F%3E%3Cellipse%20cy%3D%224.3%22%20rx%3D%221.9%22%20ry%3D%222.7%22%20fill%3D%22%2387d9a7%22%20stroke%3D%22%23735d47%22%20stroke-width%3D%22.3%22%2F%3E%3Cellipse%20cx%3D%22-.4%22%20cy%3D%223.5%22%20rx%3D%22.5%22%20ry%3D%22.8%22%20fill%3D%22%23fff%22%20opacity%3D%22.8%22%2F%3E%3C%2Fg%3E%3Cg%20transform%3D%22translate(24.799999999999997%2011.1416)%22%3E%3Cpath%20d%3D%22M0%200v1.8%22%20stroke%3D%22%2356866e%22%20stroke-width%3D%22.75%22%2F%3E%3Crect%20x%3D%22-1%22%20y%3D%221%22%20width%3D%222%22%20height%3D%221.5%22%20rx%3D%22.45%22%20fill%3D%22%23557563%22%2F%3E%3Cellipse%20cy%3D%224.3%22%20rx%3D%221.9%22%20ry%3D%222.7%22%20fill%3D%22%23ffd990%22%20stroke%3D%22%23735d47%22%20stroke-width%3D%22.3%22%2F%3E%3Cellipse%20cx%3D%22-.4%22%20cy%3D%223.5%22%20rx%3D%22.5%22%20ry%3D%22.8%22%20fill%3D%22%23fff%22%20opacity%3D%22.8%22%2F%3E%3C%2Fg%3E%3Cg%20transform%3D%22translate(30.4%209.817511111111113)%22%3E%3Cpath%20d%3D%22M0%200v1.8%22%20stroke%3D%22%2356866e%22%20stroke-width%3D%22.75%22%2F%3E%3Crect%20x%3D%22-1%22%20y%3D%221%22%20width%3D%222%22%20height%3D%221.5%22%20rx%3D%22.45%22%20fill%3D%22%23557563%22%2F%3E%3Cellipse%20cy%3D%224.3%22%20rx%3D%221.9%22%20ry%3D%222.7%22%20fill%3D%22%23a59aff%22%20stroke%3D%22%23735d47%22%20stroke-width%3D%22.3%22%2F%3E%3Cellipse%20cx%3D%22-.4%22%20cy%3D%223.5%22%20rx%3D%22.5%22%20ry%3D%22.8%22%20fill%3D%22%23fff%22%20opacity%3D%22.8%22%2F%3E%3C%2Fg%3E%3Cpath%20d%3D%22M31%200.7999999999999998%20Q31.8%203.2%2034.2%204%20Q31.8%204.8%2031%207.2%20Q30.2%204.8%2027.8%204%20Q30.2%203.2%2031%200.7999999999999998Z%22%20fill%3D%22%23ffdb8d%22%20stroke%3D%22%23b48136%22%20stroke-width%3D%22.45%22%20stroke-linejoin%3D%22round%22%2F%3E%3C%2Fsvg%3E")}
body.lmwinter-enabled #tabs button[data-tab="calls"]>.ti{--lmwinter-dock-art:url("data:image/svg+xml,%3Csvg%20xmlns%3D%22http%3A%2F%2Fwww.w3.org%2F2000%2Fsvg%22%20width%3D%2240%22%20height%3D%2240%22%20viewBox%3D%220%200%2040%2040%22%3E%3Cpath%20d%3D%22M23%206Q30%204%2035%2010L32%2012Q28%208%2024%209Z%22%20fill%3D%22%23e5b66e%22%20stroke%3D%22%23b48136%22%20stroke-width%3D%22.45%22%2F%3E%3Cpath%20d%3D%22M25%206.7Q30%205.7%2033%209.5%22%20stroke%3D%22%23fff1c1%22%20stroke-width%3D%22.9%22%20fill%3D%22none%22%20stroke-linecap%3D%22round%22%2F%3E%3Cpath%20d%3D%22M33%2014.4%20Q33.8%2017.2%2036.6%2018%20Q33.8%2018.8%2033%2021.6%20Q32.2%2018.8%2029.4%2018%20Q32.2%2017.2%2033%2014.4Z%22%20fill%3D%22%23ffdb8d%22%20stroke%3D%22%23b48136%22%20stroke-width%3D%22.45%22%20stroke-linejoin%3D%22round%22%2F%3E%3Cpath%20d%3D%22M27.5%2021.1%20Q28.3%2022.2%2029.4%2023%20Q28.3%2023.8%2027.5%2024.9%20Q26.7%2023.8%2025.6%2023%20Q26.7%2022.2%2027.5%2021.1Z%22%20fill%3D%22%23ffdb8d%22%20stroke%3D%22%23b48136%22%20stroke-width%3D%22.45%22%20stroke-linejoin%3D%22round%22%2F%3E%3C%2Fsvg%3E")}
body.lmwinter-enabled #tabs button[data-tab="settings"]>.ti{--lmwinter-dock-art:url("data:image/svg+xml,%3Csvg%20xmlns%3D%22http%3A%2F%2Fwww.w3.org%2F2000%2Fsvg%22%20width%3D%2240%22%20height%3D%2240%22%20viewBox%3D%220%200%2040%2040%22%3E%3Cpath%20d%3D%22M18.5%207C15.5%204%2011%201%209.4%204.4%207.3%209.2%2013.8%2012%2018.5%209.2L20%208.3%2021.5%209.2C26.2%2012%2032.7%209.2%2030.6%204.4%2029%201%2024.5%204%2021.5%207Z%22%20fill%3D%22%23e5a56a%22%20stroke%3D%22%23a56c39%22%20stroke-width%3D%22.7%22%20stroke-linejoin%3D%22round%22%2F%3E%3Cpath%20d%3D%22M18%209%2014%2015%2019%2013%2020%209M22%209%2026%2015%2021%2013%2020%209%22%20fill%3D%22%23e4a36a%22%20stroke%3D%22%23ac733a%22%20stroke-width%3D%22.45%22%2F%3E%3Cpath%20d%3D%22M10.8%205.5Q14%205.2%2017.5%208.2M29.2%205.5Q26%205.2%2022.5%208.2%22%20stroke%3D%22%23ffe0a2%22%20stroke-width%3D%22.9%22%20fill%3D%22none%22%20stroke-linecap%3D%22round%22%2F%3E%3Crect%20x%3D%2217.7%22%20y%3D%225.6%22%20width%3D%224.6%22%20height%3D%225.3%22%20rx%3D%221.5%22%20fill%3D%22%23ffd897%22%20stroke%3D%22%23c18d42%22%20stroke-width%3D%22.55%22%2F%3E%3C%2Fsvg%3E")}
body.lmwinter-enabled #side:not(.lmsrch-active) #tabs button.on>.ti::before{content:"";position:absolute;left:50%;top:50%;width:39px;height:39px;transform:translate(-50%,-50%);border-radius:50%;border:1px solid rgba(233,184,99,.48);background:radial-gradient(circle,rgba(255,209,127,.13),rgba(255,194,88,.045) 60%,transparent 73%);z-index:-1;pointer-events:none}
body.lmwinter-enabled #tabs .badge{z-index:3}
body.lmwinter-motion #side:not(.lmsrch-active) #tabs button.on>.ti::before{animation:lmwinter-dock-glow 4.2s ease-in-out infinite}
@keyframes lmwinter-dock-glow{0%,100%{opacity:.42}50%{opacity:1}}
body.lmwinter-inactive #tabs button.on>.ti::before{animation-play-state:paused!important}
@media(max-width:800px){#app.inchat #tabs button.on>.ti::before{animation-play-state:paused!important}}
@media(prefers-reduced-motion:reduce){#tabs button.on>.ti::before{animation:none!important}}
.lmwinter-settings{padding:0!important;overflow:hidden}
.lmwinter-settings-intro{display:flex;gap:12px;align-items:center;padding:13px 14px 12px}
.lmwinter-settings-icon{width:42px;height:42px;border-radius:14px;background:linear-gradient(145deg,#69548a,#3a365e);color:#ffe0a2;display:grid;place-items:center;flex:none;font-size:24px}
.lmwinter-settings-intro b{display:block;font-size:15px;color:var(--text);line-height:1.35}
.lmwinter-settings-intro small{display:block;color:var(--muted);font-size:12px;margin-top:3px;line-height:1.4}
.lmwinter-settings-preview{height:38px;padding:0 8px;overflow:hidden;background:var(--bg);pointer-events:none;margin:0 12px 8px;border-radius:9px}
.lmwinter-settings-preview svg{width:100%;height:36px;display:block}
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
    group.innerHTML='<div class="lmwinter-settings-intro"><span class="lmwinter-settings-icon" aria-hidden="true">✧</span><div><b>Winter Lights 2027</b><small>Праздничные детали без изменения темы.</small></div></div><div class="lmwinter-settings-preview" aria-hidden="true">'+garlandSVG()+'</div><button type="button" class="lmwinter-option" role="switch" data-lmwinter-option="enabled" aria-label="Новогоднее оформление"><span>Праздничные детали<small>Гирлянда, веточки и иконки Golden Holiday</small></span><i class="lmwinter-switch" aria-hidden="true"></i></button><button type="button" class="lmwinter-option" role="switch" data-lmwinter-option="motion" aria-label="Мягкое свечение"><span>Мягкое свечение<small>Мягкая волна огоньков и сияние иконок</small></span><i class="lmwinter-switch" aria-hidden="true"></i></button>';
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
