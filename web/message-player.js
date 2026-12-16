/* LUMO_WEB_MESSAGE_PLAYER_20261216 */
;(function(){
  const app=$('#app'),side=$('#side'),chat=$('#chat'),mw=$('#mw'),msgs=$('#msgs'),list=$('#list');
  if(!app||!side||!chat||!mw||!msgs||!list||window.lumoMessagePlayer)return;
  const css=document.createElement('style');css.id='lm-message-player-style';
  css.textContent=`
#lm-message-player{position:relative;display:flex;align-items:center;gap:8px;flex:none;min-width:0;margin:5px 12px 8px;padding:7px 9px 10px;border:1px solid var(--line);border-radius:20px;overflow:hidden;background:color-mix(in srgb,var(--panel) 91%,var(--a1) 9%);box-shadow:0 3px 12px rgba(0,0,0,.07);z-index:3;isolation:isolate;animation:lm-message-player-in .22s cubic-bezier(.2,.8,.25,1)}
#lm-message-player[hidden]{display:none!important}
#lm-message-player.lmmp-chat{margin:2px 12px 7px;background:color-mix(in srgb,var(--panel) 89%,var(--a1) 11%);border-radius:19px}
#lm-message-player button{font:inherit;cursor:pointer;flex:none;color:var(--text);border:0}
#lm-message-player button:focus-visible{outline:2px solid var(--a1);outline-offset:2px}
#lm-message-player .lmmp-play{display:grid;place-items:center;width:37px;height:37px;border-radius:13px;background:var(--accent);color:#fff}
#lm-message-player .lmmp-play svg{width:19px;height:19px}
#lm-message-player .lmmp-title{display:flex;align-items:center;gap:8px;text-align:left;flex:1;min-width:0;align-self:stretch;border-radius:10px;padding:0 2px;background:none}
#lm-message-player .lmmp-labels{flex:1;min-width:0;display:grid;gap:2px;line-height:1.15}
#lm-message-player .lmmp-name,#lm-message-player .lmmp-kind{overflow:hidden;text-overflow:ellipsis;white-space:nowrap;display:block}
#lm-message-player .lmmp-name{font-size:14px;font-weight:700}
#lm-message-player .lmmp-kind{font-size:11.5px;font-weight:500;color:var(--muted)}
#lm-message-player .lmmp-preview{display:none;flex:none;width:34px;height:34px;border-radius:50%;overflow:hidden;background:var(--panel2)}
#lm-message-player .lmmp-preview.lmmp-has-video{display:block}
#lm-message-player .lmmp-preview video{display:block;width:100%;height:100%;border-radius:50%;object-fit:cover;pointer-events:none}
#lm-message-player .lmmp-rate{min-width:42px;height:34px;border-radius:12px;padding:0 6px;background:var(--panel2);color:var(--text);font-size:12px;font-weight:750;font-variant-numeric:tabular-nums}
#lm-message-player .lmmp-close{width:32px;height:34px;display:grid;place-items:center;border-radius:11px;background:transparent;color:var(--muted)}
#lm-message-player .lmmp-close svg{width:19px;height:19px}
#lm-message-player .lmmp-close:hover,#lm-message-player .lmmp-rate:hover,#lm-message-player .lmmp-title:hover{background:var(--hover)}
#lm-message-player .lmmp-progress{position:absolute;inset:auto 10px 4px;height:3px;border-radius:4px;overflow:hidden;background:var(--line);pointer-events:none}
#lm-message-player .lmmp-progress i{display:block;height:100%;width:100%;transform-origin:left;transform:scaleX(0);background:var(--accent);border-radius:4px;transition:transform .16s linear}
@media(min-width:801px){#lm-message-player.lmmp-chat{width:calc(100% - 36px);max-width:960px;margin:2px auto 8px}}
@media(max-width:360px){#lm-message-player{gap:6px;margin-inline:8px;padding-inline:7px}#lm-message-player .lmmp-preview{width:28px;height:28px}#lm-message-player .lmmp-play{width:34px;height:34px}#lm-message-player .lmmp-rate{min-width:36px;padding:0 3px}#lm-message-player .lmmp-close{width:28px}}
@keyframes lm-message-player-in{from{opacity:0;transform:translateY(-5px) scale(.99)}to{opacity:1;transform:none}}
@media(prefers-reduced-motion:reduce){#lm-message-player,#lm-message-player .lmmp-progress i{animation:none!important;transition:none!important}}
`;
  document.head.append(css);
  const el=(tag,cls)=>{const n=document.createElement(tag);if(cls)n.className=cls;return n};
  const p=el('section');p.id='lm-message-player';p.hidden=true;p.setAttribute('aria-label','Плеер сообщений');
  const button=(cls,label)=>{const b=el('button',cls);b.type='button';b.setAttribute('aria-label',label);return b};
  const play=button('lmmp-play','Воспроизвести'),title=button('lmmp-title','Открыть сообщение');
  const preview=el('span','lmmp-preview'),labels=el('span','lmmp-labels'),name=el('strong','lmmp-name'),kind=el('span','lmmp-kind');
  labels.append(name,kind);title.append(preview,labels);
  const speed=button('lmmp-rate','Скорость воспроизведения'),close=button('lmmp-close','Закрыть плеер'),progress=el('span','lmmp-progress'),fill=el('i');
  close.innerHTML=ic('x');progress.append(fill);progress.setAttribute('aria-hidden','true');p.append(play,title,speed,close,progress);
  side.insertBefore(p,list);
  const rates=[1,1.25,1.5,2],rateKey='lm_message_playback_speed_v1';
  let active=null,rate=1,revision=0,paintedIcon='';
  try{const saved=Number(localStorage.getItem(rateKey));if(rates.includes(saved))rate=saved}catch{}
  const owns=a=>!!(active&&a&&a===playing&&a.el===active.media&&active.uid===S.me?.id);
  const alive=s=>active===s&&owns(playing);
  function sourceBox(s){return s&&S.cur===s.chatId?mw.querySelector('[data-vn="'+s.id+'"]'):null}
  function nameOf(m,c){
    if(m.sender_id===S.me?.id)return S.me?.name||'Вы';
    return S.alias?.get(m.sender_id)||S.profiles?.get(m.sender_id)?.name||
      (c?.peer_id===m.sender_id?c.peer_name:'')||m.sender_name||c?.title||'Пользователь';
  }
  function host(){
    const inside=!!S.cur&&app.classList.contains('inchat')&&!chat.classList.contains('hidden');
    const parent=inside?chat:side,target=inside?($('#pinbar')||msgs):list;
    if(p.parentNode!==parent||p.nextSibling!==target){
      // Moving the whole bar can also cause older browsers to pause its preview.
      const moving=active&&active.type==='vn'&&active.media.parentNode===preview&&alive(active)?active:null;
      const serial=moving?++moving.move:0;if(moving)moving.moving=true;
      if(p.isConnected&&parent.isConnected&&typeof parent.moveBefore==='function'){try{parent.moveBefore(p,target)}catch{parent.insertBefore(p,target)}}
      else parent.insertBefore(p,target);
      if(moving)setTimeout(()=>{if(!alive(moving)||moving.move!==serial)return;moving.moving=false;if(moving.want&&moving.media.paused&&!moving.media.ended)requestPlay(moving,false)},90);
    }
    p.classList.toggle('lmmp-chat',inside);
  }
  function updateMessage(s){
    if(!s)return;
    try{if(s.type==='voice')updVoiceUI(s.id);else updVnUI(s.id)}catch{}
  }
  function updatePanel(){
    const s=active;
    if(!s||!alive(s)){p.hidden=true;return}
    host();p.hidden=false;preview.classList.toggle('lmmp-has-video',s.type==='vn'&&s.media.parentNode===preview);
    const icon=s.media.paused?'play':'pause';
    if(icon!==paintedIcon){paintedIcon=icon;play.innerHTML=ic(icon);play.setAttribute('aria-label',icon==='play'?'Воспроизвести':'Пауза')}
    const nm=nameOf(s.msg,S.chatMap?.get(s.chatId));
    if(name.textContent!==nm)name.textContent=nm;
    const type=s.type==='vn'?'Видеосообщение':'Голосовое сообщение';
    if(kind.textContent!==type)kind.textContent=type;
    title.setAttribute('aria-label',nm+'. '+type+'. Открыть сообщение');
    const r=String(rate).replace('.',',')+'×';if(speed.textContent!==r)speed.textContent=r;
    speed.setAttribute('aria-label','Скорость '+r+'. Изменить скорость');
    const d=duration(s);const value=d?Math.max(0,Math.min(1,s.media.currentTime/d)):0;
    fill.style.transform='scaleX('+value+')';
  }
  function duration(s){const d=s.media.duration;return Number.isFinite(d)&&d>0?d:Number(s.msg.meta?.dur)||0}
  function seek(s,f){
    if(!Number.isFinite(f))return;
    const d=duration(s);if(d>0){try{s.media.currentTime=Math.max(0,Math.min(d-.05,f*d));return}catch{}}
    s.seek=f;
  }
  function setRate(s){try{s.media.playbackRate=rate}catch{}}
  function requestPlay(s,notify=true){
    if(!alive(s))return;s.want=true;setRate(s);
    try{
      const r=s.media.play();r?.catch(e=>{
        if(!alive(s)||!s.want||e?.name==='AbortError')return;
        if(!s.media.paused)return;s.want=false;updateMessage(s);updatePanel();
        if(notify)toast('Нажмите воспроизведение ещё раз');
      });
    }catch{if(alive(s)){s.want=false;updatePanel();if(notify)toast('Не удалось воспроизвести сообщение')}}
    updateMessage(s);updatePanel();
  }
  function toggle(s){
    if(!alive(s))return;
    if(!s.media.paused||s.want){s.want=false;s.media.pause();updateMessage(s);updatePanel()}
    else requestPlay(s);
  }
  function moveVideo(s,parent,before=null){
    if(!alive(s)||s.type!=='vn'||s.media.parentNode===parent)return;
    const media=s.media,wasWanted=s.want&&!media.ended;
    s.moving=true;const moved=++s.move;
    if(media.isConnected&&parent.isConnected&&typeof parent.moveBefore==='function'){
      try{parent.moveBefore(media,before)}catch{parent.insertBefore(media,before)}
    }else parent.insertBefore(media,before);
    if(wasWanted&&media.paused)requestPlay(s,false);
    setTimeout(()=>{
      if(!alive(s)||s.move!==moved)return;
      s.moving=false;
      if(s.want&&media.paused&&!media.ended)requestPlay(s,false);
      updateMessage(s);updatePanel();
    },90);
  }
  function park(s){
    if(!alive(s)||s.type!=='vn'||s.media.parentNode===preview)return;
    const old=s.media.parentNode;
    host();p.hidden=false;
    if(old?.matches?.('[data-vn]')&&old.isConnected){
      const placeholder=s.media.cloneNode(false);placeholder.muted=true;placeholder.loop=false;placeholder.removeAttribute('autoplay');placeholder.preload='metadata';
      old.insertBefore(placeholder,s.media);
    }
    moveVideo(s,preview);
    updateMessage(s);updatePanel();
  }
  function syncVideo(s){
    if(!alive(s)||s.type!=='vn')return;
    const box=sourceBox(s);
    if(!box){park(s);return}
    if(s.media.parentNode!==box){
      const placeholder=box.querySelector('video');
      moveVideo(s,box,placeholder||box.firstChild);
      if(placeholder&&placeholder!==s.media)placeholder.remove();
    }
    updateMessage(s);
  }
  function finish(s,advance=false){
    if(!s||active!==s)return;
    active=null;revision++;if(playing?.el===s.media)playing=null;
    s.want=false;s.media.onplay=s.media.onpause=s.media.onended=s.media.ontimeupdate=s.media.onerror=s.media.onloadedmetadata=null;
    try{s.media.pause();if(s.type==='vn'){s.media.muted=true;s.media.currentTime=0}}catch{}
    if(s.type==='vn'&&s.media.parentNode===preview)s.media.remove();preview.classList.remove('lmmp-has-video');
    if(s.type==='voice'){try{s.media.removeAttribute('src');s.media.load()}catch{}}
    p.hidden=true;updateMessage(s);
    if(advance&&S.me?.id===s.uid&&S.cur===s.chatId)playNextVoice(s.id);
  }
  function begin(m,type,media,at){
    if(!m||m.deleted||!S.me?.id||!S.cur)return;
    stopPlaying();window.lumoWebMedia?.stopMusic?.();
    const s={id:Number(m.id),chatId:S.cur,uid:S.me.id,msg:m,type,media,want:false,moving:false,move:0,seek:null};
    active=s;playing={id:s.id,el:media,type};revision++;
    if(type==='vn'){media.muted=false;media.loop=false;media.playsInline=true;try{media.currentTime=0}catch{}}
    else{media.preload='auto'}
    lsMark(m);setRate(s);
    media.onloadedmetadata=()=>{if(!alive(s))return;if(s.seek!=null){const f=s.seek;s.seek=null;seek(s,f)}updatePanel()};
    media.ontimeupdate=()=>{if(alive(s)){updateMessage(s);updatePanel()}};
    media.onplay=()=>{if(alive(s)){s.want=true;updateMessage(s);updatePanel()}};
    media.onpause=()=>{if(alive(s)){if(!s.moving)s.want=false;updateMessage(s);updatePanel()}};
    media.onended=()=>{if(alive(s))finish(s,true)};
    media.onerror=()=>{if(alive(s)){finish(s);toast('Не удалось воспроизвести сообщение')}};
    if(at!=null)seek(s,at);
    updatePanel();requestPlay(s);
    if(type==='voice')markRead();
    return s;
  }
  const previousStop=stopPlaying;
  stopPlaying=function(){if(active){finish(active);return}return previousStop.apply(this,arguments)};
  playVoice=function(id,at){
    if(S.sel)return;id=Number(id);const s=active;
    if(alive(s)&&s.type==='voice'&&s.id===id&&s.chatId===S.cur){if(at!=null){seek(s,at);requestPlay(s)}else toggle(s);return}
    const m=findMsg(id);if(!m||m.deleted||!m.media_url)return;
    begin(m,'voice',new Audio(pxu(m.media_url)),at);
  };
  playVn=function(id){
    if(S.sel)return;id=Number(id);const s=active;
    if(alive(s)&&s.type==='vn'&&s.id===id&&s.chatId===S.cur){syncVideo(s);toggle(s);if(s.want)reveal(s);return}
    const box=mw.querySelector('[data-vn="'+id+'"]'),media=box?.querySelector('video'),m=findMsg(id);
    if(!media||!m||m.deleted)return;
    const n=begin(m,'vn',media);if(n)reveal(n);
  };
  function reveal(s){
    const show=()=>{if(alive(s)&&s.want&&S.cur===s.chatId)sourceBox(s)?.scrollIntoView({block:'nearest',behavior:matchMedia('(prefers-reduced-motion:reduce)').matches?'auto':'smooth'})};
    requestAnimationFrame(show);setTimeout(show,350);
  }
  play.onclick=()=>{if(active)toggle(active)};
  speed.onclick=()=>{if(!active)return;rate=rates[(rates.indexOf(rate)+1)%rates.length];setRate(active);try{localStorage.setItem(rateKey,String(rate))}catch{}updatePanel()};
  close.onclick=()=>stopPlaying();
  title.onclick=async()=>{
    const s=active;if(!alive(s))return;const rev=revision;
    if(S.cur!==s.chatId){try{await openChat(s.chatId)}catch{return}}
    if(alive(s)&&revision===rev&&S.cur===s.chatId)try{await jumpTo(s.id)}catch{}
  };
  const oldRestore=restoreMedia;
  restoreMedia=function(){
    if(active&&alive(active))syncVideo(active);
    const r=oldRestore.apply(this,arguments);
    if(active&&alive(active)){updateMessage(active);updatePanel()}
    return r;
  };
  const oldOpen=openChat;
  openChat=function(id){
    if(active&&alive(active)&&active.type==='vn')park(active);
    const r=oldOpen.apply(this,arguments);
    updatePanel();
    if(r?.then)r.then(()=>{if(active&&alive(active)){syncVideo(active);updatePanel()}},()=>{if(active&&alive(active)){syncVideo(active);updatePanel()}});
    return r;
  };
  const oldClose=closeChat;
  closeChat=function(){
    if(active&&alive(active)&&active.type==='vn')park(active);
    const r=oldClose.apply(this,arguments);updatePanel();return r;
  };
  window.lumoMessagePlayer={owns};
  new MutationObserver(()=>{if(active){if(!alive(active))finish(active);else{updatePanel();if(active.type==='vn'&&(!active.media.isConnected||sourceBox(active)&&active.media.parentNode!==sourceBox(active)))syncVideo(active)}}}).observe(app,{attributes:true,attributeFilter:['class']});
  // Account changes, removals and list mutations must not leak playback across sessions.
  setInterval(()=>{
    if(!active)return;
    const s=active;if(!alive(s)){finish(s);return}
    const known=S.msgs?.get(s.chatId)?.find(m=>Number(m.id)===s.id);
    if(known?.deleted||S.hidden?.has?.(s.id)){finish(s);return}
    if(s.type==='vn'&&!s.media.isConnected)syncVideo(s);
    updatePanel();
  },500);
})();
