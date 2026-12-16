/* LUMO_CHANNEL_COMMENTS_20261216 */
/* Kept beside lxCfg/lxQuick inside the channel feature scope. */
async function lxComments(post){
  const c=cur();
  if(!c||(typeof lmWebSystemOfficial==="function"&&lmWebSystemOfficial(c))||!S.me?.id)return;
  document.querySelector('.lm-comments-overlay')?.remove();
  if(!document.getElementById('lm-comments-style')){
    const st=document.createElement('style');st.id='lm-comments-style';
    st.textContent=`
.lm-comments-overlay{position:fixed;inset:0;display:grid;place-items:center;padding:20px;box-sizing:border-box;z-index:99730;background:rgba(15,18,28,.48);backdrop-filter:blur(8px)}
.lm-comments{width:min(100%,660px);height:min(78dvh,740px);min-height:0;display:flex;flex-direction:column;overflow:hidden;background:var(--bg);color:var(--text);border:1px solid var(--line);border-radius:26px;box-shadow:0 24px 75px rgba(0,0,0,.26);box-sizing:border-box}
.lmc-header{flex:none;display:flex;align-items:center;gap:12px;padding:12px 16px 8px;justify-content:space-between}
.lmc-header>div{flex:1;min-width:0;text-align:center}.lmc-header h2{margin:0;font-size:18px;font-weight:650;line-height:1.3}.lmc-header small{display:block;color:var(--muted);font-size:12px;margin-top:3px}
.lmc-icon{flex:none;width:44px;height:44px;display:grid;place-items:center;border:0;border-radius:16px;background:var(--panel2);color:var(--text);cursor:pointer}.lmc-icon .i{width:20px;height:20px}.lmc-spacer{width:44px;flex:none}
.lmc-post{flex:none;margin:0 16px 12px;border-radius:16px;padding:10px 12px;background:var(--panel);display:flex;gap:10px;align-items:center;min-width:0;text-align:left;border-left:3px solid var(--a1)}
.lmc-post .av{width:38px;height:38px;flex:none;font-size:13px}.lmc-post>div:last-child{min-width:0;flex:1}.lmc-post b{display:block;color:var(--a1);font-size:13px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.lmc-post-summary{font-size:14px;line-height:1.4;margin-top:3px;white-space:normal;overflow:hidden;display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;overflow-wrap:anywhere}.lmc-post-summary svg{width:15px;height:15px;vertical-align:middle}
.lmc-feed{flex:1;min-height:0;overflow:auto;overscroll-behavior:contain;padding:16px;box-sizing:border-box;border-top:1px solid var(--line);display:flex;flex-direction:column;gap:12px;scrollbar-width:thin}
.lmc-row{display:flex;align-items:flex-end;gap:8px;max-width:100%;min-width:0}.lmc-row.own{justify-content:flex-end}.lmc-row .av{width:34px;height:34px;flex:none;font-size:13px;align-self:flex-end}.lmc-bubble{min-width:0;max-width:min(80%,460px);border-radius:18px;background:var(--panel);padding:9px 12px;text-align:left;overflow-wrap:anywhere}.lmc-row.own .lmc-bubble{background:color-mix(in srgb,var(--a1) 15%,var(--panel))}
.lmc-bubble b{font-size:13px;color:var(--a1);display:block;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;margin-bottom:4px}.lmc-body{white-space:pre-wrap;font-size:15px;line-height:1.45;user-select:text}.lmc-bubble time{display:block;text-align:right;font-size:11px;color:var(--muted);padding-top:4px}
.lmc-state{margin:auto;min-width:0;text-align:center;padding:24px;color:var(--muted);font-size:14px}.lmc-state b{display:block;color:var(--text);font-size:17px;margin:12px 0 6px}.lmc-state .i{width:40px;height:40px;color:var(--a1)}.lmc-retry{border:0;background:transparent;color:var(--a1);padding:8px;cursor:pointer;font:inherit}
.lmc-error{font-size:12px;text-align:center;color:var(--muted);padding:4px;flex:none}.lmc-error:empty{display:none}
.lmc-compose{flex:none;display:flex;align-items:flex-end;gap:8px;border-top:1px solid var(--line);padding:10px 12px max(10px,env(safe-area-inset-bottom));background:var(--panel)}.lmc-compose textarea{flex:1;min-width:0;box-sizing:border-box;resize:none;border:1px solid var(--line);border-radius:22px;padding:12px 15px;max-height:120px;height:46px;background:var(--panel2);color:var(--text);font:inherit;font-size:16px;outline:none;line-height:20px}.lmc-compose textarea:focus{border-color:var(--a1)}
.lmc-send{width:46px;height:46px;flex:none;border:0;border-radius:50%;background:var(--a1);color:white;display:grid;place-items:center;cursor:pointer}.lmc-send:disabled{opacity:.42;cursor:default}.lmc-send .i{width:20px;height:20px}
@media(max-width:800px){.lm-comments-overlay{padding:0;place-items:stretch;backdrop-filter:none}.lm-comments{height:100%;width:100%;max-width:none;border-radius:0;border:0}.lmc-header{padding-top:max(8px,env(safe-area-inset-top))}.lmc-feed{padding:12px}.lmc-post{margin:0 12px 10px}.lmc-bubble{max-width:82%}}
@media(prefers-reduced-motion:no-preference){.lm-comments{animation:lmc-enter .22s ease-out}@keyframes lmc-enter{from{opacity:0;transform:translateY(12px)}to{opacity:1;transform:translateY(0)}}}
`;document.head.append(st);
  }
  const owner=S.me.id,chatId=c.chat_id,postMsg=findMsg(post),previousFocus=document.activeElement;
  const overlay=document.createElement('div');overlay.className='lm-comments-overlay ov';
  overlay.innerHTML=`<section class="lm-comments" role="dialog" aria-modal="true" aria-labelledby="lmc-title"><header class="lmc-header"><button class="lmc-icon" data-lmc-close aria-label="Закрыть комментарии">${ic('back')}</button><div><h2 id="lmc-title">Комментарии</h2><small data-lmc-count>${esc(chatName(c))}</small></div><div class="lmc-spacer"></div></header>
  ${postMsg?`<div class="lmc-post">${chatAv(c)}<div><b>${esc(chatName(c))}</b><div class="lmc-post-summary">${previewOf(postMsg)}</div></div></div>`:''}
  <div class="lmc-feed" role="log" aria-label="Комментарии"><div class="lmc-state">Загрузка…</div></div><div class="lmc-error" role="status"></div><form class="lmc-compose"><textarea rows="1" maxlength="2000" aria-label="Комментарий" placeholder="Написать комментарий…"></textarea><button type="submit" class="lmc-send" aria-label="Отправить комментарий" disabled>${ic('up')}</button></form></section>`;
  document.body.append(overlay);
  const feed=overlay.querySelector('.lmc-feed'),input=overlay.querySelector('textarea'),sendBtn=overlay.querySelector('.lmc-send'),count=overlay.querySelector('[data-lmc-count]'),error=overlay.querySelector('.lmc-error');
  let timer=0,dead=false,loading=false,sending=false,loaded=false,lastSignature='',observer;
  const valid=()=>!dead&&overlay.isConnected&&S.me?.id===owner&&S.cur===chatId;
  const word=n=>n%100>=11&&n%100<=14?'комментариев':n%10===1?'комментарий':[2,3,4].includes(n%10)?'комментария':'комментариев';
  const fit=()=>{if(innerWidth<=800&&window.visualViewport){overlay.style.top=visualViewport.offsetTop+'px';overlay.style.height=visualViewport.height+'px';overlay.style.bottom='auto'}else{overlay.style.top='';overlay.style.height='';overlay.style.bottom=''}};
  const cleanup=()=>{if(dead)return;dead=true;clearInterval(timer);observer?.disconnect();document.removeEventListener('keydown',onKey,true);window.visualViewport?.removeEventListener('resize',fit);window.visualViewport?.removeEventListener('scroll',fit);window.removeEventListener('resize',fit);overlay.remove();if(previousFocus?.isConnected)previousFocus.focus({preventScroll:true})};
  function onKey(e){if(e.key==='Escape'){e.preventDefault();e.stopPropagation();cleanup()}else if(e.key==='Tab'){const all=[...overlay.querySelectorAll('button:not(:disabled),textarea')];if(e.shiftKey&&document.activeElement===all[0]){e.preventDefault();all.at(-1)?.focus()}else if(!e.shiftKey&&document.activeElement===all.at(-1)){e.preventDefault();all[0]?.focus()}}}
  const updateInput=()=>{input.style.height='46px';input.style.height=Math.min(120,Math.max(46,input.scrollHeight+2))+'px';sendBtn.disabled=sending||!input.value.trim()};
  const draw=(L,forceScroll)=>{
    const atBottom=!loaded||feed.scrollHeight-feed.scrollTop-feed.clientHeight<100;
    const signature=JSON.stringify(L.map(x=>[x.id,x.sender_id,x.body,x.created_at,S.profiles.get(x.sender_id)?.name,S.profiles.get(x.sender_id)?.avatar_url]));
    count.textContent=L.length+' '+word(L.length);LX.cmn.set(post,L.length);
    if(!loaded||signature!==lastSignature){
      const offset=feed.scrollTop;lastSignature=signature;
      feed.innerHTML=L.length?L.map(x=>{const own=x.sender_id===owner,p=S.profiles.get(x.sender_id)||{},name=own?'Вы':((S.alias&&S.alias.get(x.sender_id))||nm(x.sender_id));return `<article class="lmc-row${own?' own':''}">${own?'':avatar({name,avatar:p.avatar_url,color:p.color})}<div class="lmc-bubble"><b>${esc(name)}</b><div class="lmc-body">${esc(x.body||'')}</div><time>${x.created_at?esc(fmtT(x.created_at)):''}</time></div></article>`}).join(''):'<div class="lmc-state">'+ic('chat')+'<b>Пока нет комментариев</b>Начните обсуждение этой публикации.</div>';
      loaded=true;if(atBottom||forceScroll)feed.scrollTop=feed.scrollHeight;else feed.scrollTop=offset;
    }else if(forceScroll)feed.scrollTop=feed.scrollHeight;
  };
  const load=async(forceScroll=false)=>{
    if(!valid()){cleanup();return}if(loading)return;loading=true;
    try{const L=await rp('lm_comments',{p_post:post});if(!Array.isArray(L))throw Error('Не удалось загрузить комментарии');
      const ids=[...new Set(L.map(x=>x.sender_id))].filter(i=>i&&!S.profiles.has(i));if(ids.length)await profGet(ids).catch(()=>{});
      if(!valid())return;draw(L,forceScroll);error.textContent='';
    }catch(e){if(!valid())return;if(!loaded)feed.innerHTML='<div class="lmc-state">Не удалось загрузить комментарии<br><button class="lmc-retry">Повторить</button></div>';else error.textContent='Не удалось обновить комментарии';}
    finally{loading=false}
  };
  const send=async(e)=>{e?.preventDefault();const val=input.value.trim();if(sending||!val||!valid())return;sending=true;updateInput();
    try{await rp('lm_comment_add',{p_post:post,p_body:val});if(!valid())return;if(input.value.trim()===val)input.value='';while(loading&&valid())await new Promise(r=>setTimeout(r,60));if(valid()){await load(true);decorate()}}
    catch(e){if(valid())toast(e.message||'Не удалось отправить комментарий')}
    finally{sending=false;if(valid())updateInput()}
  };
  overlay.addEventListener('click',e=>{if(e.target===overlay||e.target.closest('[data-lmc-close]'))cleanup();else if(e.target.closest('.lmc-retry'))load()});
  overlay.querySelector('form').addEventListener('submit',send);
  input.addEventListener('input',updateInput);
  input.addEventListener('keydown',e=>{if(e.key==='Enter'&&!e.shiftKey&&!e.isComposing&&innerWidth>800){e.preventDefault();send()}});
  document.addEventListener('keydown',onKey,true);window.visualViewport?.addEventListener('resize',fit);window.visualViewport?.addEventListener('scroll',fit);window.addEventListener('resize',fit);fit();
  observer=new MutationObserver(()=>{if(!overlay.isConnected)cleanup()});observer.observe(document.body,{childList:true});
  timer=setInterval(()=>load(),5000);overlay.querySelector('[data-lmc-close]').focus({preventScroll:true});await load();
}
