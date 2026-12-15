/* LUMO_WEB_COMPOSE_CHANNEL_QR_20261215 */
;(function(){
  if(window.lumoComposeChannelQr) return;
  const css=document.createElement('style');css.id='lumo-compose-channel-qr-css';
  css.textContent=
  '.lmnativeOverlay{position:fixed;inset:0;z-index:100020;background:#0007;display:flex;justify-content:center;align-items:flex-end;overscroll-behavior:contain}.lmnativeSheet{box-sizing:border-box;width:min(100%,520px);height:min(92dvh,780px);background:var(--bg);color:var(--text);border-radius:28px 28px 0 0;display:flex;flex-direction:column;overflow:hidden;animation:lmnativeIn .25s cubic-bezier(.2,.8,.2,1);padding-bottom:env(safe-area-inset-bottom)}@media(min-width:801px){.lmnativeOverlay{align-items:center}.lmnativeSheet{border-radius:28px;height:min(88dvh,780px)}}@keyframes lmnativeIn{from{transform:translateY(25px);opacity:0}to{transform:none;opacity:1}}.lmnativeSheet *,.lmChannelMenu *{box-sizing:border-box}.lmnativeSheet button,.lmChannelMenu button{font:inherit;cursor:pointer;color:inherit;touch-action:manipulation;-webkit-tap-highlight-color:transparent}.lmnativeHead{display:grid;grid-template-columns:48px 1fr 48px;align-items:center;gap:8px;padding:12px 16px;flex:none}.lmnativeHead b{text-align:center;font-size:17px}.lmnativeClose{border:1px solid var(--line);background:var(--panel2,var(--panel));color:var(--a1)!important;border-radius:50%;width:44px;height:44px;display:grid;place-items:center}.lmnativeClose svg{width:20px;height:20px}.lmnativeBody{overflow:auto;overscroll-behavior:contain;padding:4px 14px 20px;flex:1;min-height:0}.lmnativeGroup{background:var(--panel2,var(--panel));border-radius:24px;overflow:hidden}.lmnativeRow{display:flex;align-items:center;text-align:left;width:100%;gap:12px;padding:11px 14px;min-height:64px;border:0;background:none;color:var(--text)}.lmnativeRow+.lmnativeRow{border-top:1px solid var(--line)}.lmnativeRow:active,.lmnativeClose:active,.lmChannelMenu button:active{background:rgba(127,127,127,.15)}.lmnativeRow .lmnativeGlyph{width:40px;height:40px;border-radius:12px;display:grid;place-items:center;color:white;flex:none}.lmnativeGlyph svg{width:22px;height:22px}.lmnativeRow .lmnativeText{flex:1;min-width:0}.lmnativeText b{display:block;font-size:16px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.lmnativeText small{display:block;font-size:13px;color:var(--muted);margin-top:3px}.lmnativeRow .av{width:42px!important;height:42px!important;flex:none}.lmnativeCaption{color:var(--muted);font-size:13px;font-weight:600;margin:22px 12px 8px}.lmnativeEmpty{color:var(--muted);font-size:14px;padding:16px;line-height:1.45}.lmChannelMenu{position:fixed;inset:0;z-index:100019;background:transparent}.lmChannelMenu .lmnativePopup{position:fixed;width:min(300px,calc(100vw - 20px));max-height:calc(100dvh - 24px);overflow:auto;border:1px solid var(--line);border-radius:20px;background:var(--panel2,var(--panel));color:var(--text);box-shadow:0 12px 40px #0005;padding:6px;animation:lmnativeIn .15s ease-out}.lmChannelMenu button{border:0;background:none;width:100%;min-height:46px;display:flex;align-items:center;text-align:left;gap:10px;padding:9px 12px;border-radius:12px;font-size:15px}.lmChannelMenu button span{flex:1}.lmChannelMenu button svg{width:19px;height:19px;flex:none}.lmChannelMenu button.red{color:#ff526b}.lmChannelMenu hr{border:0;border-top:1px solid var(--line);margin:4px 8px}.lmQrStage{position:relative;display:flex;justify-content:center;align-items:center;min-height:385px;padding:48px 28px 24px;border-radius:26px;overflow:hidden;transition:background .22s}.lmQrCard{position:relative;width:min(100%,310px);background:#fff;color:#14163a;border-radius:30px;text-align:center;padding:24px 20px 20px;box-shadow:0 18px 48px #0003}.lmQrCard>.av{width:70px!important;height:70px!important;margin:-59px auto 8px;border:4px solid white;box-shadow:0 5px 15px #0002}.lmQrCard b{display:block;font-size:21px;overflow-wrap:anywhere}.lmQrUser,.lmQrLink{color:#7276a0;font-size:14px;overflow-wrap:anywhere}.lmQrCode{position:relative;width:min(100%,250px);aspect-ratio:1;margin:10px auto 4px;display:grid;place-items:center}.lmQrCode svg{width:100%;height:100%;display:block}.lmQrCode .lmQrLogo{position:absolute;left:50%;top:50%;transform:translate(-50%,-50%);width:14%;aspect-ratio:1;display:grid;place-items:center;border:3px solid white;border-radius:10px;background:linear-gradient(135deg,#7c5cff,#22c1ff);color:#fff;font-size:20px;font-style:italic;font-weight:900}.lmQrEmoji{position:absolute;top:-20px;right:-12px;width:62px;height:62px;border-radius:50%;display:grid;place-items:center;font-size:32px;background:radial-gradient(circle at 30% 20%,#fffffff2,#ffffff33);border:1px solid #ffffffae;box-shadow:inset 0 4px 10px #fff8,0 6px 16px #0003}.lmQrOptions{background:var(--panel2,var(--panel));border-radius:20px;padding:12px;margin:12px 0}.lmQrSw,.lmQrEm{display:grid;grid-template-columns:repeat(8,1fr);gap:6px}.lmQrEm{grid-template-columns:repeat(9,1fr)}.lmQrSw button,.lmQrEm button{height:36px;border:2px solid transparent;border-radius:10px;min-width:0;background:var(--bg);padding:0;font-size:19px}.lmQrSw button.on,.lmQrEm button.on{border-color:var(--a1);box-shadow:0 0 0 1px var(--a1)}.lmQrActions{display:flex;gap:8px;margin:12px 0}.lmQrActions button{flex:1;min-height:46px;border:0;border-radius:24px;background:var(--panel2,var(--panel));font-weight:650}.lmQrActions button:last-child{background:linear-gradient(135deg,#7c5cff,#22c1ff);color:white}@media(prefers-reduced-motion:reduce){.lmnativeSheet,.lmChannelMenu .lmnativePopup{animation:none}.lmQrStage{transition:none}}';
  document.head.append(css);
  const el=(tag,cls,html)=>{const n=document.createElement(tag);if(cls)n.className=cls;if(html!==undefined)n.innerHTML=html;return n};
  const btn=(cls,html,fn)=>{const n=el('button',cls,html);n.type='button';n.onclick=fn;return n};
  /* LUMO_LIQUID_WAVE_20261215 */
  let active=null,menu=null;
  const reduced=()=>matchMedia('(prefers-reduced-motion: reduce)').matches;
  const motion=new WeakMap();let trigger=null,triggerTime=0;
  document.addEventListener('click',e=>{const b=e.target.closest?.('button,[role="button"],.ib,.lmsglass');if(b){const r=b.getBoundingClientRect();if(r.width&&r.height){trigger=r;triggerTime=performance.now()}}},true);
  function sourceRect(){return performance.now()-triggerTime<700?trigger:null}
  function stopMotion(n){const a=motion.get(n);if(a){a.cancel();motion.delete(n)}}
  function liquidOpen(n,from,duration=360){
    n.style.animation='none';stopMotion(n);if(reduced()||typeof n.animate!=='function')return;
    const r=n.getBoundingClientRect();if(!r.width||!r.height)return;
    const s=from&&from.width&&from.height?from:{left:r.left+r.width*.5-22,top:r.bottom-44,width:44,height:44};
    const dx=s.left+s.width/2-r.left-r.width/2,dy=s.top+s.height/2-r.top-r.height/2;
    const sx=Math.max(.055,Math.min(.92,s.width/r.width)),sy=Math.max(.055,Math.min(.92,s.height/r.height));
    const a=n.animate([
      {transform:'translate('+dx+'px,'+dy+'px) scale('+sx+','+sy+')',opacity:.25,clipPath:'inset(0 round 44px)',offset:0},
      {transform:'translate('+dx*.25+'px,'+dy*.25+'px) scale(.83,.76)',opacity:.95,clipPath:'inset(0 round 34px)',offset:.42},
      {transform:'translate(0,0) scale(1.012,1.008)',opacity:1,clipPath:'inset(0 round 20px)',offset:.79},
      {transform:'none',opacity:1,clipPath:'inset(0 round '+(n.classList.contains('lmqrFull')?'0':'20')+'px)',offset:1}
    ],{duration,easing:'cubic-bezier(.2,.72,.24,1)',fill:'none'});
    motion.set(n,a);a.finished.then(()=>{if(motion.get(n)===a)motion.delete(n)},()=>{});
  }
  function liquidClose(n,remove,duration=180){
    stopMotion(n);if(reduced()||typeof n.animate!=='function'){remove();return}
    const a=n.animate([{opacity:1,transform:'none'},{opacity:0,transform:'scale(.94,.88) translateY(9px)'}],{duration,easing:'cubic-bezier(.4,0,.8,1)',fill:'forwards'});
    motion.set(n,a);a.finished.then(remove,remove);
  }
  const liquidCSS=document.createElement('style');liquidCSS.id='lumo-liquid-wave-css';
  liquidCSS.textContent='.lmqrFull .lmqrPattern span{animation:none!important}.lmqrFull .lmqrPattern{animation:lmqrPatternDrift 8.5s ease-in-out infinite alternate;pointer-events:none}.lmqrWaveLayer{position:absolute;inset:0;pointer-events:none;overflow:hidden;z-index:0}.lmqrFull .lmqrMain{z-index:1}.lmqrFull .lmqrHead,.lmqrFull .lmqrFoot{z-index:2}.lmqrFull .lmqrTray{z-index:3}.lmnativeOverlay{animation:lmNativeDim .24s ease-out}@keyframes lmNativeDim{from{background:transparent}to{background:#0007}}@keyframes lmqrPatternDrift{from{transform:translateY(-3px)}to{transform:translateY(4px)}}@media(prefers-reduced-motion:reduce){.lmqrFull .lmqrPattern,.lmnativeOverlay{animation:none!important}}';
  document.head.append(liquidCSS);

  function sheet(title){
    active?.remove();const o=el('div','lmnativeOverlay'),s=el('section','lmnativeSheet'),h=el('div','lmnativeHead'),body=el('div','lmnativeBody');
    const before=document.activeElement,origin=sourceRect();const close=()=>{if(active!==o)return;active=null;o.style.pointerEvents='none';liquidClose(s,()=>o.remove());if(before?.isConnected)before.focus({preventScroll:true})};
    const x=btn('lmnativeClose',ic('x'),close);x.setAttribute('aria-label','Закрыть');h.append(x,el('b','',esc(title)),el('span'));s.append(h,body);o.append(s);s.setAttribute('role','dialog');s.setAttribute('aria-modal','true');s.setAttribute('aria-label',title);
    o.onclick=e=>{if(e.target===o)close()};document.body.append(o);active=o;liquidOpen(s,origin,380);return {o,s,h,body,close};
  }
  function row(icon,color,title,subtitle,fn){return btn('lmnativeRow','<span class="lmnativeGlyph" style="background:'+color+'">'+ic(icon)+'</span><span class="lmnativeText"><b>'+esc(title)+'</b><small>'+esc(subtitle)+'</small></span>'+ic('chevron'),fn)}
  function newChat(){
    if(!S.me)return;closeDrops();const d=sheet('Новый чат'),g=el('div','lmnativeGroup'),contacts=el('div','lmnativeGroup');
    const next=fn=>()=>{d.close();fn()};
    g.append(row('users','#2bd67b','Новая группа','Общение с несколькими людьми',next(()=>newChatFlow('group'))),
      row('mega','#ff8a3d','Новый канал','Публикации для подписчиков',next(()=>newChatFlow('channel'))),
      row('at','#7c5cff','Создать бота','Конструктор ботов и мини-приложений',next(()=>openByUsername('botfather'))),
      row('bookmark','#3a7bff','Избранное','Заметки для себя',next(()=>openDM(S.me.id))));
    d.body.append(g,el('div','lmnativeCaption','Контакты'),contacts);
    const draw=()=>{if(!d.o.isConnected)return;contacts.replaceChildren();const ids=[...new Set(S.contacts||[])].filter(id=>id!==S.me.id);
      if(!ids.length){contacts.append(el('div','lmnativeEmpty','Контактов пока нет — найдите людей через поиск на вкладке «Чаты»'));return}
      for(const id of ids){const p=S.profiles.get(id)||{},c=S.chats.find(x=>x.peer_id===id),name=S.alias.get(id)||p.name||c?.peer_name||'Пользователь';contacts.append(btn('lmnativeRow',avatar({name,avatar:p.avatar_url||c?.peer_avatar,color:p.color||c?.peer_color},'s',S.online.has(id))+'<span class="lmnativeText"><b>'+esc(name)+'</b><small>'+esc(lastSeen(p)||'')+'</small></span>',next(()=>openDM(id))))}
    };draw();Promise.resolve(loadContacts()).then(draw,()=>{});
  }
  function channelMenu(anchor,c){
    menu?.remove();closeDrops();const o=el('div','lmChannelMenu'),p=el('div','lmnativePopup');o.append(p);document.body.append(o);menu=o;
    const rect=anchor.getBoundingClientRect(),cid=c.chat_id,close=()=>{if(menu!==o)return;menu=null;o.style.pointerEvents='none';liquidClose(p,()=>o.remove(),150)};
    const pos=()=>{p.style.left=Math.max(10,Math.min(rect.right-p.offsetWidth,innerWidth-p.offsetWidth-10))+'px';p.style.top=Math.max(10,Math.min(rect.bottom+8,innerHeight-p.offsetHeight-10))+'px';liquidOpen(p,sourceRect()||rect,280)};
    const add=(icon,title,fn,red=false,sub=false)=>{const b=btn(red?'red':'','<span>'+esc(title)+'</span>'+ic(icon)+(sub?'›':''),()=>{if(cur()?.chat_id!==cid)return close();fn()});p.append(b)};
    const action=fn=>()=>{close();fn()};const sep=()=>p.append(el('hr'));
    const root=()=>{p.replaceChildren();add('search','Поиск по каналу',action(()=>{toggleInfo(false);$('#hSearch')?.click()}));add(c.muted?'bell':'belloff',c.muted?'Включить уведомления':'Без звука',action(toggleMute));
      if(S.me?.premium)add('palette','Оформление',()=>{p.replaceChildren();add('back','Назад',root);sep();add('palette','Цвет сообщений',action(()=>bubDlg(c)));pos()},false,true);
      add('shield','Управление чатом',()=>{p.replaceChildren();add('back','Назад',root);sep();add('pin',c.pinned?'Открепить чат':'Закрепить чат',action(togglePinChat));add('trash','Очистить историю',action(()=>clearChat(c)));sep();add('flag','Пожаловаться',action(()=>reportDlg({chat:cid,user:null})),true);add('logout',c.role==='owner'?'Удалить канал':'Отписаться',action(leaveChat),true);pos()},false,true);pos()
    };root();o.onclick=e=>{if(e.target===o)close()};
  }

  const BG=[["#6C5CE7","#A66CFF"],["#0FB9B1","#2D98DA"],["#FF6B9D","#FF9A5A"],["#20BF6B","#0FB9B1"],["#1E1F3B","#3B3F7A"],["#F7B731","#FA8231"],["#EB3B5A","#8854D0"],["#45AAF2","#A5B1FF"],["#26282a","#1c1e1f"],["#35434b","#273238"],["#545e73","#3f4656"],["#70778a","#545967"],["#868993","#64666e"],["#999ba3","#72747a"],["#a43d60","#7b2d48"],["#c13e64","#902e4b"],["#bc424a","#8d3137"],["#c75441","#953f30"],["#b65a41","#884330"],["#ae673a","#824d2b"],["#a25a30","#794324"],["#ac5035","#813c27"],["#a96d20","#7e5118"],["#a18024","#78601b"],["#89812e","#666022"],["#6d8134","#516027"],["#5d873b","#45652c"],["#4c8c42","#396931"],["#358754","#27653f"],["#368879","#28665a"],["#317888","#245a66"],["#34678c","#274d69"],["#435b88","#324466"],["#505781","#3c4160"],["#635687","#4a4065"],["#79578a","#5a4167"],["#8e5985","#6a4263"],["#975073","#713c56"]];
  const EM=["","😘","😇","🥰","🤭","✨","🎉","😎","🔥","🥳","💜","🌟","😂","🤩","😍","🫶","❤️","⭐","🚀","🌈","💎","🌸","👾","🎧","🐱","🍀","⚡","🦄"];
  const gradient=i=>'linear-gradient(135deg,'+BG[i].join(',')+')';
  async function myQr(){
    const me=S.me;if(!me?.username)return toast('Укажите имя пользователя');const link='https://lumomess.ru/#@'+me.username,key='lm_qr_style_'+me.id;
    let prefs={bg:0,emoji:'😘'};try{const v=JSON.parse(localStorage.getItem(key)||'{}');if(BG[v.bg])prefs.bg=v.bg;if(EM.includes(v.emoji))prefs.emoji=v.emoji}catch{}
    if(!document.getElementById('lmqr-mobile-parity-css')){const st=el('style');st.id='lmqr-mobile-parity-css';st.textContent='.lmqrFull{position:fixed;inset:0;z-index:100021;overflow:hidden;isolation:isolate;color:#fff;transition:background .35s ease;animation:lmnativeIn .25s ease-out}.lmqrFull *{box-sizing:border-box}.lmqrFull button{font:inherit;cursor:pointer;touch-action:manipulation;-webkit-tap-highlight-color:transparent}.lmqrPattern{position:absolute;inset:0;display:grid;grid-template-columns:repeat(10,1fr);grid-auto-rows:min(10vw,76px);align-items:center;text-align:center;pointer-events:none;overflow:hidden}.lmqrPattern span{opacity:.55;font-size:clamp(12px,3.8vw,22px);animation:lmqrFloat 8.5s ease-in-out infinite alternate}.lmqrPattern span:nth-child(3n){font-size:clamp(10px,2.7vw,16px)}@keyframes lmqrFloat{from{transform:translateY(-3px)}to{transform:translateY(4px)}}.lmqrMain{position:absolute;left:50%;top:46.5%;transform:translate(-50%,-50%);width:min(74vw,45dvh,360px);padding:10%;padding:clamp(14px,7vw,34px);background:#fff;border-radius:34px;text-align:center;color:#27334c;transition:top .28s cubic-bezier(.2,.8,.2,1);box-shadow:0 12px 35px #0001}.lmqrFull.trayOpen .lmqrMain{top:34%}.lmqrMain .lmqrCode{width:100%;aspect-ratio:1;display:grid;place-items:center}.lmqrCode svg{width:100%;height:100%;display:block}.lmqrMain b{display:block;font-size:18px;margin-top:8px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.lmqrHead,.lmqrFoot{position:absolute;left:0;right:0;display:flex;align-items:center;justify-content:space-between;padding:12px 14px;z-index:2}.lmqrHead{top:env(safe-area-inset-top)}.lmqrFoot{bottom:env(safe-area-inset-bottom)}.lmqrGlass,.lmqrGlassGroup{border:1px solid #ffffff60;background:#ffffff30;box-shadow:inset 0 1px 2px #ffffff80,0 5px 16px #0002;border-radius:999px;color:#fff;min-height:48px;display:inline-flex;align-items:center;justify-content:center}.lmqrGlass{padding:0 15px;gap:6px}.lmqrRound{width:48px;padding:0}.lmqrGlassGroup{overflow:hidden}.lmqrGlassGroup button{border:0;background:transparent;color:inherit;width:48px;height:48px;display:grid;place-items:center}.lmqrGlass svg,.lmqrGlassGroup svg{width:23px;height:23px}.lmqrGlass:active,.lmqrGlassGroup button:active{background:#ffffff60}.lmqrTray{position:absolute;bottom:0;left:6px;right:6px;z-index:3;height:39dvh;background:var(--panel);color:var(--text);border-radius:26px 26px 0 0;padding:0 10px env(safe-area-inset-bottom);display:flex;flex-direction:column;transform-origin:50% 100%;animation:lmqrTrayIn .25s cubic-bezier(.2,.9,.3,1)}@keyframes lmqrTrayIn{from{opacity:0;transform:scale(.3,.15)}to{opacity:1;transform:scale(1)}}.lmqrTrayHead{display:flex;align-items:center;justify-content:center;position:relative;min-height:48px;color:var(--muted);touch-action:none}.lmqrTrayHead button{position:absolute;right:4px;border:0;background:none;color:var(--muted);font-size:22px;width:40px;height:40px}.lmqrGrid{display:grid;grid-template-columns:repeat(6,1fr);gap:10px;padding:8px;overflow:auto;align-content:start;flex:1}.lmqrGrid button{border:2px solid transparent;aspect-ratio:1;min-width:0;border-radius:50%;background:transparent;color:var(--text);font-size:24px;padding:0}.lmqrGrid button.on{border-color:var(--a1)}.lmqrTray[hidden],.lmqrFoot[hidden]{display:none!important}@media(min-width:801px){.lmqrGrid{max-width:500px;width:100%;align-self:center}.lmqrPattern{grid-auto-rows:75px}}@media(prefers-reduced-motion:reduce){.lmqrFull,.lmqrPattern span,.lmqrTray{animation:none}.lmqrMain,.lmqrFull{transition:none}}';document.head.append(st)}
    active?.remove();const o=el('section','lmqrFull');o.setAttribute('role','dialog');o.setAttribute('aria-modal','true');o.setAttribute('aria-label','Мой QR-код');active=o;
    const pattern=el('div','lmqrPattern'),card=el('div','lmqrMain'),code=el('div','lmqrCode','<span>Загрузка…</span>'),user=el('b','',esc('@'+me.username.toUpperCase()));card.append(code,user);
    const head=el('div','lmqrHead'),foot=el('div','lmqrFoot'),tray=el('div','lmqrTray'),trayHead=el('div','lmqrTrayHead'),grid=el('div','lmqrGrid');tray.hidden=true;tray.append(trayHead,grid);
    let panel='',matrix=null;const origin=sourceRect();const close=()=>{if(active!==o)return;active=null;finishWave();o.style.pointerEvents='none';liquidClose(o,()=>o.remove(),190)};
    const glass=(label,icon,fn,round=true)=>{const b=btn('lmqrGlass'+(round?' lmqrRound':''),icon?ic(icon):esc(label),fn);b.setAttribute('aria-label',label);return b};
    let wave=null,painted=null;
    function fillPattern(target,value){
      target.replaceChildren();if(!value)return;
      const count=Math.min(220,Math.max(80,Math.ceil(innerHeight/Math.min(innerWidth/10,76))*10));
      const fragment=document.createDocumentFragment();for(let i=0;i<count;i++){const sp=el('span');sp.textContent=value;fragment.append(sp)}target.append(fragment)
    }
    function commitStyle(state){
      o.style.transition='none';o.style.background=gradient(state.bg);
      if(!painted||painted.emoji!==state.emoji)fillPattern(pattern,state.emoji);
      painted={...state};
    }
    function finishWave(){
      if(!wave)return;const w=wave;wave=null;w.animation.cancel();commitStyle(w.state);w.layer.remove()
    }
    function paint(animate=false){
      finishWave();const state={...prefs};
      if(!animate||!painted||reduced()||typeof o.animate!=='function'){commitStyle(state);return}
      if(state.bg===painted.bg&&state.emoji===painted.emoji)return;
      const r=o.getBoundingClientRect(),q=code.getBoundingClientRect();
      if(!r.width||!r.height){commitStyle(state);return}
      const x=Math.max(0,Math.min(r.width,q.left+q.width/2-r.left)),y=Math.max(0,Math.min(r.height,q.top+q.height/2-r.top));
      const far=Math.max(Math.hypot(x,y),Math.hypot(r.width-x,y),Math.hypot(x,r.height-y),Math.hypot(r.width-x,r.height-y))+16;
      const start=Math.min(far*.30,Math.max(18,Math.min(q.width,q.height)*.40));
      const layer=el('div','lmqrWaveLayer'),nextPattern=el('div','lmqrPattern');layer.style.background=gradient(state.bg);
      fillPattern(nextPattern,state.emoji);layer.append(nextPattern);pattern.after(layer);
      const at=(rx,ry)=>'ellipse('+rx+'px '+ry+'px at '+x+'px '+y+'px)';
      const animation=layer.animate([{clipPath:at(start,start),offset:0},{clipPath:at(far*.52,far*.45),offset:.42},{clipPath:at(far*1.04,far*1.04),offset:1}],{duration:570,easing:'cubic-bezier(.18,.67,.27,1)',fill:'both'});
      const w={layer,animation,state};wave=w;
      animation.finished.then(()=>{if(wave!==w)return;wave=null;commitStyle(state);layer.remove();animation.cancel()},()=>{});
    }
    function save(){try{localStorage.setItem(key,JSON.stringify(prefs))}catch{}}
    function showPanel(which){
      const previous=panel;panel=which;o.classList.toggle('trayOpen',!!which);foot.hidden=!!which;
      if(!which){if(previous){tray.style.pointerEvents='none';liquidClose(tray,()=>{if(!panel)tray.hidden=true;tray.style.pointerEvents=''})}return}
      tray.hidden=false;tray.style.pointerEvents='';stopMotion(tray);
      const colors=which==='Цвета',items=colors?BG:EM;
      const select=()=>{[...grid.children].forEach((b,i)=>{const on=colors?i===prefs.bg:items[i]===prefs.emoji;b.classList.toggle('on',on);b.setAttribute('aria-pressed',String(on))})};
      trayHead.replaceChildren(el('span','',esc(which)),btn('','×',()=>showPanel('')));grid.replaceChildren();
      items.forEach((v,i)=>{const b=btn('',colors?'':(v||'∅'),()=>{if(colors?prefs.bg===i:prefs.emoji===v)return;if(colors)prefs.bg=i;else prefs.emoji=v;paint(true);save();select()});if(colors)b.style.background=gradient(i);b.setAttribute('aria-label',colors?'Фон '+(i+1):v||'Без эмодзи');grid.append(b)});
      select();if(previous!==which)liquidOpen(tray,sourceRect(),340)
    }
    let y=0;trayHead.addEventListener('pointerdown',e=>{y=e.clientY;trayHead.setPointerCapture?.(e.pointerId)});trayHead.addEventListener('pointerup',e=>{if(e.clientY-y>45)showPanel('')});
    const copy=async()=>{try{await navigator.clipboard.writeText(link);toast('Ссылка скопирована')}catch{toast('Не удалось скопировать ссылку')}};
    async function shareImage(){
      if(!matrix)return toast('QR-код ещё загружается');try{
        const cv=document.createElement('canvas');cv.width=1080;cv.height=1440;const g=cv.getContext('2d'),n=matrix.getModuleCount(),gr=g.createLinearGradient(0,0,1080,1440);gr.addColorStop(0,BG[prefs.bg][0]);gr.addColorStop(1,BG[prefs.bg][1]);g.fillStyle=gr;g.fillRect(0,0,1080,1440);
        g.fillStyle='#fff';g.beginPath();if(g.roundRect)g.roundRect(120,220,840,1020,80);else g.rect(120,220,840,1020);g.fill();const unit=Math.floor(660/(n+8)),side=unit*(n+8),x=Math.floor((1080-side)/2),y=330+Math.floor((660-side)/2);g.fillStyle='#000';for(let r=0;r<n;r++)for(let c=0;c<n;c++)if(matrix.isDark(r,c))g.fillRect(x+(c+4)*unit,y+(r+4)*unit,unit,unit);
        g.textAlign='center';g.fillStyle='#14163a';g.font='bold 64px system-ui';g.fillText(me.name||'',540,1080,720);g.font='46px system-ui';g.fillStyle='#7276a0';g.fillText('@'+me.username,540,1150,720);g.fillStyle='#fff';g.font='40px system-ui';g.fillText('Lumo',540,1330);if(prefs.emoji){g.beginPath();g.arc(910,250,95,0,Math.PI*2);g.fill();g.font='100px system-ui';g.fillText(prefs.emoji,910,285)}
        const blob=await new Promise(r=>cv.toBlob(r,'image/png'));if(!blob)throw Error('image');const file=new File([blob],'lumo-qr.png',{type:'image/png'});if(navigator.share&&navigator.canShare?.({files:[file]})){try{await navigator.share({files:[file],title:'Мой QR-код Lumo'});return}catch(e){if(e.name==='AbortError')return}}
        const u=URL.createObjectURL(blob),a=el('a');a.href=u;a.download=file.name;document.body.append(a);a.click();a.remove();setTimeout(()=>URL.revokeObjectURL(u),1500)
      }catch{toast('Не удалось подготовить картинку')}
    }
    head.append(glass('Закрыть','x',close),glass('Сканировать QR-код',null,()=>{close();qrScan()},false));
    const group=el('div','lmqrGlassGroup');for(const [label,icon] of [['Цвета','palette'],['Эмодзи','smile']]){const b=btn('',ic(icon),()=>showPanel(label));b.setAttribute('aria-label',label);group.append(b)}
    foot.append(glass('Поделиться QR-кодом','share',shareImage),group,glass('Скопировать ссылку','link',copy));o.append(pattern,card,head,foot,tray);o.onclick=e=>{if(e.target===o||e.target===pattern)showPanel('')};document.body.append(o);paint();liquidOpen(o,origin,420);
    o.addEventListener('keydown',e=>{if(e.key==='Escape'&&panel){e.stopPropagation();showPanel('')}});
    try{await needLib('qr',()=>typeof window.qrcode==='function');if(!o.isConnected)return;const q=window.qrcode(0,'H');q.addData(link);q.make();matrix=q;const n=q.getModuleCount();let path='';for(let r=0;r<n;r++)for(let c=0;c<n;c++)if(q.isDark(r,c))path+='M'+(c+4)+' '+(r+4)+'h1v1h-1z';code.innerHTML='<svg role="img" aria-label="QR-код профиля" viewBox="0 0 '+(n+8)+' '+(n+8)+'" xmlns="http://www.w3.org/2000/svg"><rect width="100%" height="100%" fill="white"/><path fill="#000" d="'+path+'"/></svg>'}catch{if(o.isConnected)code.textContent='Не удалось загрузить QR-код'}
  }
  showMyQr=myQr;
  document.addEventListener('click',e=>{const t=e.target.closest?.('#tghead [data-h="new"],#newBtn,#iaMore');if(!t)return;if(t.id==='iaMore'){const c=cur();if(c?.type!=='channel'||window.lumoSystemChat?.isOfficial(c))return;e.preventDefault();e.stopImmediatePropagation();channelMenu(t,c);return}if(t.id==='newBtn'&&S.tab==='contacts')return;e.preventDefault();e.stopImmediatePropagation();newChat()},true);
  document.addEventListener('keydown',e=>{if(e.key!=='Escape')return;if(menu){const o=menu;menu=null;o.style.pointerEvents='none';liquidClose(o.querySelector('.lmnativePopup')||o,()=>o.remove(),150);e.stopImmediatePropagation()}else if(active){const tray=active.querySelector('.lmqrTray:not([hidden])');if(tray&&active.classList.contains('trayOpen')){tray.querySelector('button')?.click()}else{const o=active;const x=o.querySelector('.lmnativeClose,.lmqrHead button');if(x)x.click();else{o.remove();active=null}}e.stopImmediatePropagation()}},true);
  window.lumoComposeChannelQr={newChat,myQr};
})();
