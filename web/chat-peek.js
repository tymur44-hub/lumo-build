/* LUMO_WEB_CHAT_PEEK_20261215 */
;(function(){
 if(window.lumoChatPeek)return;
 const st=document.createElement('style');st.id='lumo-chat-peek-css';
 st.textContent='#list [data-chat],#list [data-pin]{-webkit-touch-callout:none;touch-action:pan-y;user-select:none;-webkit-user-select:none}#list .pinrow [data-pin]{touch-action:pan-x pan-y}#list .lmpeekPress{transform:scale(.97,.94);transition:transform .13s ease;filter:brightness(.96)}.lmpeekOverlay{position:fixed;inset:0;z-index:100025;display:flex;align-items:center;justify-content:center;padding:max(8px,env(safe-area-inset-top)) 13px max(8px,env(safe-area-inset-bottom));background:#0007;overscroll-behavior:contain}.lmpeekOverlay *{box-sizing:border-box}.lmpeekStack{width:min(100%,520px);max-height:100%;display:flex;flex-direction:column;gap:8px;min-height:0;filter:drop-shadow(0 10px 22px #0003);transform-origin:center}.lmpeekPanel{height:min(59dvh,calc(100dvh - 260px));min-height:120px;display:flex;flex-direction:column;overflow:hidden;border:1px solid #ffffff24;border-radius:27px;background:var(--bg);color:var(--text);flex-shrink:1}.lmpeekHead{display:flex;align-items:center;gap:10px;padding:9px 13px;min-height:58px;background:var(--panel);flex:none;border:0;border-bottom:1px solid var(--line);color:var(--text);text-align:left;width:100%;cursor:pointer;font:inherit}.lmpeekHead .av{width:38px!important;height:38px!important;flex:none}.lmpeekTitle{min-width:0;flex:1}.lmpeekTitle b,.lmpeekTitle small{display:block;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.lmpeekTitle b{font-size:16px}.lmpeekTitle small{color:var(--muted);font-size:12px;margin-top:3px}.lmpeekHead svg{width:20px;height:20px}.lmpeekMsgs{flex:1;min-height:0;overflow:auto;overscroll-behavior:contain;padding:10px 11px;background:var(--chatbg,var(--bg));display:flex;flex-direction:column;gap:5px;scrollbar-width:thin;touch-action:pan-y}.lmpeekMsgs:before{content:"";flex:1 0 0}.lmpeekMsg{display:flex;justify-content:flex-start;flex:none}.lmpeekMsg.mine{justify-content:flex-end}.lmpeekBubble{max-width:84%;padding:8px 10px;border-radius:17px 17px 17px 5px;background:var(--panel2,var(--panel));color:var(--text);font-size:14px;line-height:1.35;overflow-wrap:anywhere;white-space:pre-wrap;min-width:0}.lmpeekMsg.mine .lmpeekBubble{border-radius:17px 17px 5px 17px;background:var(--a1);color:white}.lmpeekSender{font-size:12px;font-weight:650;color:var(--a2);margin-bottom:3px}.lmpeekTime{float:right;font-size:10px;opacity:.7;margin:5px 0 0 8px;white-space:nowrap}.lmpeekDate,.lmpeekState{align-self:center;color:var(--muted);font-size:12px;text-align:center;padding:5px 10px;border-radius:14px;background:var(--panel);flex:none}.lmpeekState{margin:auto;line-height:1.4}.lmpeekMedia{display:flex;align-items:center;gap:7px;min-width:0;white-space:normal}.lmpeekMedia svg{width:18px;height:18px;flex:none}.lmpeekImage{display:block;width:min(210px,100%);max-height:155px;object-fit:cover;border-radius:11px;margin-bottom:5px;background:var(--panel)}.lmpeekFoot{flex:none;padding:7px 12px;min-height:44px;background:var(--panel);display:flex;gap:10px;align-items:center;color:var(--muted);font-size:14px;border:0;border-top:1px solid var(--line);cursor:pointer;text-align:left;width:100%;font-family:inherit}.lmpeekFoot span{flex:1}.lmpeekFoot svg{width:20px;height:20px}.lmpeekActions{flex:none;background:var(--panel);border-radius:24px;padding:4px 0;border:1px solid #ffffff24;overflow:auto;max-height:42dvh;scrollbar-width:thin;touch-action:pan-y}.lmpeekActions button{height:43px;min-height:43px;width:100%;display:flex;justify-content:space-between;align-items:center;gap:14px;padding:0 16px;border:0;background:transparent;color:var(--text);font-family:inherit;font-size:15px;font-weight:500;text-align:left;cursor:pointer;touch-action:manipulation}.lmpeekActions button+button{border-top:1px solid var(--line)}.lmpeekActions button svg{width:19px;height:19px;flex:none}.lmpeekActions button.red{color:#ff536b}.lmpeekActions button:active,.lmpeekHead:active,.lmpeekFoot:active{background:rgba(127,127,127,.16)}.lmpeekActions button:focus-visible,.lmpeekHead:focus-visible,.lmpeekFoot:focus-visible{outline:2px solid var(--a1);outline-offset:-3px}.lmpeekActions .lmpeekNote{font-size:13px;color:var(--muted);padding:10px 16px}.lmpeekOverlay .lmpeekPanel.expanding{height:100%;border-radius:0}.lmpeekOverlay.expanding{padding:0;background:var(--bg)}.lmpeekOverlay.expanding .lmpeekStack{width:100%;height:100%}.lmpeekOverlay.expanding .lmpeekActions{display:none}.lmpeekOverlay.expanding .lmpeekPanel{flex:1;max-height:none;transition:height .24s ease,border-radius .24s ease}@media(max-height:460px){.lmpeekPanel{height:calc(100dvh - 155px)}.lmpeekActions{max-height:135px}.lmpeekHead{min-height:46px}.lmpeekFoot{min-height:35px}}@media(prefers-reduced-motion:reduce){#list .lmpeekPress,.lmpeekOverlay.expanding .lmpeekPanel{transition:none!important}}';
 st.textContent+=' #app.lmpeekDirect #side,#app.lmpeekDirect #main,#app.lmpeekDirect #chat,#app.lmpeekDirect #chat.cin{transition:none!important;animation:none!important} .lmpeekOverlay.expanding .lmpeekPanel{transition:none!important;transform-origin:center}';
 st.textContent+=' .lmpeekOverlay,.lmpeekOverlay *{-webkit-user-select:none!important;user-select:none!important;-webkit-touch-callout:none}.lmpeekMsgs{cursor:pointer;touch-action:pan-y}.lmpeekMsgs img{-webkit-user-drag:none}.lmpeekOverlay.lmpeekOpening{background:transparent;pointer-events:auto}.lmpeekOverlay.lmpeekOpening .lmpeekStack{filter:none!important;transform:none!important;max-height:none}.lmpeekOverlay.lmpeekOpening .lmpeekPanel{position:fixed;flex:none;min-height:0;max-height:none;transition:none!important;transform-origin:top left;will-change:transform;pointer-events:none}.lmpeekOverlay.lmpeekOpening .lmpeekActions{visibility:hidden}.lmpeekOverlay.lmpeekOpening .lmpeekFoot{pointer-events:none}';
 st.textContent+=' .lmpeekOverlay.lmpeekSharedOpening{pointer-events:auto}.lmpeekOverlay.lmpeekSharedOpening .lmpeekStack{filter:none;transform:none}.lmpeekOverlay.lmpeekSharedOpening .lmpeekActions{pointer-events:none}.lmpeekOverlay.lmpeekSharedOpening .lmpeekPanel{pointer-events:none}.lmpeekSharedMoving #chat{isolation:isolate;will-change:clip-path}.lmpeekDirect #chat #mw .b,.lmpeekDirect #chat #mw .m,.lmpeekDirect #chat #mw .day{animation:none!important}.lmpeekSharedMoving #chathead,.lmpeekSharedMoving #pinbar{backdrop-filter:none!important;-webkit-backdrop-filter:none!important}.lmpeekSharedMoving #chathead .who,.lmpeekSharedMoving #chathead .ib{transition:none!important}';
 st.textContent+=' .lmpeekOverlay.lmpeekContinuous{pointer-events:auto;background:#0007}.lmpeekOverlay.lmpeekContinuous .lmpeekStack{filter:none!important;transform:none!important;max-height:none;pointer-events:none}.lmpeekOverlay.lmpeekContinuous .lmpeekPanel{position:fixed;flex:none;min-height:0;max-height:none;transition:none!important;transform:none!important;contain:layout paint;will-change:clip-path;pointer-events:none;box-shadow:none}.lmpeekOverlay.lmpeekContinuous .lmpeekMsgs{scroll-behavior:auto!important;overflow:hidden}.lmpeekOverlay.lmpeekContinuous .lmpeekActions{pointer-events:none}.lmpeekOverlay.lmpeekContinuous .lmpeekHead,.lmpeekOverlay.lmpeekContinuous .lmpeekFoot{pointer-events:none}.lmpeekDirect #chat #mw .b,.lmpeekDirect #chat #mw .m,.lmpeekDirect #chat #mw .day{animation:none!important}';
 st.textContent+=' .lmpeekPanel .lmpeekRealWrap{width:100%;margin-top:auto;padding:0 14px;flex:none;pointer-events:none;overflow-anchor:none}.lmpeekRealWrap *{animation:none!important;pointer-events:none!important}.lmpeekRealWrap .day{position:static}.lmpeekRealWrap .m{flex-shrink:0}.lmpeekRealWrap .b{max-width:86%}.lmpeekRealWrap img,.lmpeekRealWrap video{max-width:100%;max-height:300px;object-fit:contain}.lmpeekMsgs:has(.lmpeekRealWrap){gap:0;padding:12px 0 8px;display:flex;background:var(--chatbg)}.lmpeekMsgs:has(.lmpeekRealWrap):before{display:none}.lmpeekHead{background:var(--chatbg);border:0;gap:7px;padding:8px 9px;min-height:62px}.lmpeekWho,.lmpeekHeadControl,.lmpeekInput{display:flex;align-items:center;gap:8px;min-width:0;background:var(--panel);border-radius:28px;box-shadow:0 2px 7px #0001}.lmpeekWho{flex:1;padding:5px 9px 5px 5px;height:50px}.lmpeekHeadControl{flex:none;padding:10px;justify-content:center;height:42px}.lmpeekHeadControl svg{width:19px;height:19px}.lmpeekTitle b{display:flex;align-items:center;gap:4px;font-size:15px}.lmpeekMark{display:inline-flex;align-items:center}.lmpeekFoot{background:var(--chatbg);border:0;min-height:54px;padding:7px 10px;gap:7px}.lmpeekInput{padding:10px 12px;min-height:42px;flex:1}.lmpeekInput>span{flex:1}.lmpeekInput svg{width:19px;height:19px;flex:none}.lmpeekSend{display:grid!important;place-items:center;flex:none!important;width:44px;height:44px;border-radius:50%;background:var(--out);color:var(--out-text,#fff)}.lmpeekOverlay.lmpeekPreparing .lmpeekStack{filter:none!important;transform:none!important}.lmpeekOverlay.lmpeekPreparing .lmpeekPanel{flex:none!important;min-height:0!important;transition:none!important}.lmpeekOverlay.lmpeekPreparing .lmpeekActions{pointer-events:none}.lmpeekOverlay.lmpeekLiveHandoff{background:transparent;pointer-events:auto}.lmpeekOverlay.lmpeekLiveHandoff .lmpeekStack{filter:none;transform:none;pointer-events:none}.lmpeekGeometry #main{background:transparent!important;overflow:visible!important}.lmpeekGeometry #main:before{content:"";position:absolute;inset:0;background:#0007;pointer-events:none}.lmpeekGeometry #side{transform:none!important;filter:none!important}.lmpeekGeometry #chat{z-index:2;isolation:isolate;contain:layout paint}.lmpeekGeometry #chathead,.lmpeekGeometry #pinbar{backdrop-filter:none!important;-webkit-backdrop-filter:none!important}.lmpeekGeometry #msgs{scroll-behavior:auto!important;overflow-anchor:none}.lmpeekGeometry #chat .b,.lmpeekGeometry #chat .m,.lmpeekGeometry #chat .day{animation:none!important}';
 document.head.append(st);
 const make=(tag,cls,txt)=>{const n=document.createElement(tag);if(cls)n.className=cls;if(txt!==undefined)n.textContent=txt;return n};
 const button=(cls,txt,icon,fn)=>{const b=make('button',cls);b.type='button';b.append(make('span','',txt));if(icon){const i=make('i');i.innerHTML=ic(icon);b.append(i)}b.onclick=fn;return b};
 const folderIcon=(plus)=>'<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"><path d="M3 7a2 2 0 0 1 2-2h5l2 2h7a2 2 0 0 1 2 2v10H3z"/><path d="M9 13h6"/>'+(plus?'<path d="M12 10v6"/>':'')+'</svg>';
 const rm=()=>matchMedia('(prefers-reduced-motion: reduce)').matches;
 let pending=null,shown=null,swallow=false,swallowUntil=0,gestureId=null;
 const valid=(p)=>!!p&&S.me?.id===p.uid&&S.tab==='chats'&&S.chatMap.has(p.cid);
 const isOfficial=c=>typeof lmWebSystemOfficial==='function'&&lmWebSystemOfficial(c);
 const rowOf=t=>t?.closest?.('#list [data-chat],#list [data-pin]');
 const idOf=r=>r?.dataset.chat||r?.dataset.pin;
 function cancel(){if(!pending)return;clearTimeout(pending.timer);pending.row.classList.remove('lmpeekPress');pending=null}
 function stop(e){e.preventDefault();e.stopImmediatePropagation()}
 function arm(e){
   if(e.isPrimary===false){cancel();return}
   if(shown){swallow=false;return}
   swallow=false;cancel();if(e.button!==0||S.tab!=='chats'||!S.me?.id)return;
   const row=rowOf(e.target),cid=idOf(row);if(!cid||!S.chatMap.has(cid)||e.target.closest('button,a,input'))return;
   const p={row,cid,uid:S.me.id,folder:S.folder,x:e.clientX,y:e.clientY,id:e.pointerId,rect:row.getBoundingClientRect()};
   pending=p;row.classList.add('lmpeekPress');
   p.timer=setTimeout(()=>{if(pending!==p)return;cancel();if(!valid(p)||S.folder!==p.folder||!p.row.isConnected)return;swallow=true;swallowUntil=Date.now()+1400;gestureId=p.id;open(p)},420)
 }
 function move(e){if(pending&&e.pointerId===pending.id&&Math.hypot(e.clientX-pending.x,e.clientY-pending.y)>11)cancel()}
 function release(e){if(pending&&e.pointerId===pending.id)cancel();if(e.pointerId===gestureId){gestureId=null;swallowUntil=Date.now()+450}}
 window.addEventListener('pointerdown',arm,true);window.addEventListener('pointermove',move,{capture:true,passive:true});window.addEventListener('pointerup',release,true);window.addEventListener('pointercancel',release,true);
 window.addEventListener('scroll',()=>cancel(),{capture:true,passive:true});
 window.addEventListener('click',e=>{if(swallow&&Date.now()<swallowUntil){swallow=false;stop(e)}else swallow=false},true);
 window.addEventListener('contextmenu',e=>{const row=rowOf(e.target);if(!row||S.tab!=='chats'||!S.me?.id)return;const cid=idOf(row);if(!S.chatMap.has(cid))return;stop(e);cancel();if(shown)return;swallow=true;swallowUntil=Date.now()+600;open({row,cid,uid:S.me.id,folder:S.folder,rect:row.getBoundingClientRect()})},true);
 window.addEventListener('keydown',e=>{if(shown&&e.key==='Escape'){stop(e);if(!shown.expanding)close(shown);return}if(!shown&&e.key==='Enter'){const row=rowOf(e.target),cid=idOf(row);if(cid&&S.me?.id&&S.chatMap.has(cid)){stop(e);row.click();return}}if(e.key==='ContextMenu'||(e.shiftKey&&e.key==='F10')){const row=rowOf(e.target),cid=idOf(row);if(cid&&S.me?.id&&S.chatMap.has(cid)){stop(e);open({row,cid,uid:S.me.id,folder:S.folder,rect:row.getBoundingClientRect()})}}},true);
 const originalList=renderList;
 renderList=function(){const r=originalList.apply(this,arguments);if(shown&&!valid(shown))close(shown,true);const list=$('#list');if(list&&S.tab==='chats')for(const row of list.querySelectorAll('[data-chat],[data-pin]')){row.tabIndex=0;row.setAttribute('aria-haspopup','dialog');row.setAttribute('aria-keyshortcuts','Shift+F10')}return r};
 document.addEventListener('visibilitychange',()=>{if(document.hidden){cancel();if(shown)close(shown,true)}});
 window.addEventListener('popstate',()=>{cancel();if(shown)close(shown,true)},true);
 const beforeTab=setTab;setTab=function(){if(shown)close(shown,true);cancel();return beforeTab.apply(this,arguments)};
 function close(p,now=false){if(shown!==p)return;shown=null;p.o.style.pointerEvents='none';p.anim?.cancel();const remove=()=>p.o.remove();if(now||rm()||!p.stack.animate)return remove();const a=p.stack.animate([{opacity:1,transform:'none'},{opacity:0,transform:'scale(.83,.55)'}],{duration:220,easing:'ease-in-out',fill:'forwards'});a.finished.then(remove,remove)}
 /* LUMO_PEEK_CONTINUOUS_LAYOUT_20261215 */
 // Reuse the normal message/member cache prepared while the preview is open.
 // Only the explicit preview-to-chat navigation can skip the second member fetch.
 const loadMembersBeforePeek=loadMembers;
 loadMembers=function(id){
   const p=shown;
   if(p?.expanding&&p.prepared&&p.reuseMembers&&p.cid===id&&p.uid===S.me?.id&&S.members.has(id)&&S.msgs.has(id)){
     p.reuseMembers=false;return Promise.resolve(S.members.get(id))
   }
   return loadMembersBeforePeek.apply(this,arguments)
 };
 /* LUMO_PEEK_LIVE_GEOMETRY_20261215 */
 function expand(p){
   if(shown!==p||!valid(p)||p.expanding)return;
   p.expanding=true;swallow=false;
   const app=$('#app'),chat=$('#chat'),main=$('#main'),msgs=$('#msgs');
   const from=p.panel.getBoundingClientRect(),menuRect=p.actions.getBoundingClientRect();
   p.anim?.cancel();
   const duration=340,easing='cubic-bezier(.22,.74,.24,1)';
   const reduced=rm()||!chat?.animate;
   let staged=false,done=false,frame=0,deadline=0,geometry=null,menuAnim=null,headerAnim=null,footAnim=null,styleBackup=null;
   const keys=['position','left','top','width','height','flex','minHeight','maxHeight','borderRadius','overflow','background','boxShadow'];
   const restore=()=>{
     cancelAnimationFrame(frame);clearTimeout(deadline);
     if(styleBackup)for(const k of keys)chat.style[k]=styleBackup[k];
     for(const a of [geometry,menuAnim,headerAnim,footAnim])try{a?.cancel()}catch{}
     app?.classList.remove('lmpeekGeometry');chat?.classList.remove('cin');app?.classList.remove('lmpeekDirect');
   };
   const finish=()=>{if(done)return;done=true;restore();if(shown===p)close(p,true)};
   // Freeze the menu BEFORE removing the card from flex layout; otherwise
   // Safari moves the menu to the centre for one or two frames.
   Object.assign(p.panel.style,{position:'fixed',left:from.left+'px',top:from.top+'px',width:from.width+'px',height:from.height+'px',margin:'0',minHeight:'0',maxHeight:'none'});
   Object.assign(p.actions.style,{position:'fixed',left:menuRect.left+'px',top:menuRect.top+'px',width:menuRect.width+'px',height:menuRect.height+'px',margin:'0',maxHeight:'none'});
   p.o.classList.add('lmpeekPreparing');
   app?.classList.add('lmpeekDirect');chat?.classList.remove('cin');
   const stage=()=>{
     if(staged||done)return;staged=true;clearTimeout(deadline);
     if(shown!==p||!valid(p)||S.cur!==p.cid||!chat||!main||!msgs){finish();return}
     if(reduced){finish();return}
     const end=chat.getBoundingClientRect(),host=main.getBoundingClientRect();
     if(!end.width||!end.height||!from.width||!from.height){finish();return}
     // The live conversation is the only moving surface. Its own flex
     // layout moves header, bubbles and composer as the bounds grow.
     const gap=Math.max(0,msgs.scrollHeight-msgs.clientHeight-msgs.scrollTop);
     const head=$('#chathead'),foot=[$('#composer'),$('#readonly')].find(n=>n&&n.getBoundingClientRect().height>0);
     const hs=head&&getComputedStyle(head),fs=foot&&getComputedStyle(foot);
     const headerEnd=hs?{paddingTop:hs.paddingTop,minHeight:hs.minHeight}:null,footEnd=fs?{paddingBottom:fs.paddingBottom}:null;
     const background=getComputedStyle(main).background||'var(--chatbg)';
     styleBackup=Object.fromEntries(keys.map(k=>[k,chat.style[k]]));
     app?.classList.add('lmpeekGeometry');
     const a={left:(from.left-host.left)+'px',top:(from.top-host.top)+'px',width:from.width+'px',height:from.height+'px',borderRadius:'27px'};
     const b={left:(end.left-host.left)+'px',top:(end.top-host.top)+'px',width:end.width+'px',height:end.height+'px',borderRadius:'0px'};
     Object.assign(chat.style,{position:'absolute',flex:'none',minHeight:'0',maxHeight:'none',overflow:'hidden',background,boxShadow:'0 12px 30px #0002',...b});
     try{
       geometry=chat.animate([a,b],{duration,easing,fill:'both'});
       if(head&&headerEnd)headerAnim=head.animate([{paddingTop:'8px',minHeight:'58px'},headerEnd],{duration,easing,fill:'both'});
       if(foot&&footEnd)footAnim=foot.animate([{paddingBottom:'7px'},footEnd],{duration,easing,fill:'both'});
       // No overlay crossfade at fullscreen: reveal the real chat at the
       // starting card bounds, then animate that exact DOM to the end.
       p.o.classList.add('lmpeekLiveHandoff');p.panel.style.visibility='hidden';
       menuAnim=p.actions.animate([{opacity:1,transform:'none'},{opacity:0,transform:'translateY(12px)'}],{duration:140,easing:'ease-out',fill:'both'});
       const anchor=()=>{if(done)return;if(shown!==p||S.cur!==p.cid){finish();return}const y=Math.max(0,msgs.scrollHeight-msgs.clientHeight-gap);if(Math.abs(msgs.scrollTop-y)>1)msgs.scrollTop=y;frame=requestAnimationFrame(anchor)};
       anchor();geometry.finished.then(finish,finish);
     }catch(e){finish()}
   };
   p.reuseMembers=!!p.prepared;
   // Prepared previews open in a microtask; do not wait an extra frame
   // before running the live transition. A slow connection keeps the
   // existing preview visible until the real messages are available.
   deadline=setTimeout(()=>{if(!staged&&!done){if(S.cur===p.cid&&$('#mw')?.childElementCount)stage();else{finish();toast('Переписка загружается')}}},1800);
   try{Promise.resolve(openChat(p.cid)).then(stage,()=>{finish();toast('Не удалось открыть чат')})}
   catch(e){finish();toast('Не удалось открыть чат')}
 }
 function bindPreviewTap(p){
   const area=p.messages;let press=null,lastTap=0;
   const interactive=e=>!!e.target.closest?.('button,a,input,textarea,select,[role="button"]');
   area.addEventListener('pointerdown',e=>{
     if(e.isPrimary===false||e.button!==0||interactive(e)||p.expanding){press=null;return}
     press={id:e.pointerId,x:e.clientX,y:e.clientY,at:performance.now()};
   },{passive:true});
   area.addEventListener('pointermove',e=>{if(press&&e.pointerId===press.id&&Math.hypot(e.clientX-press.x,e.clientY-press.y)>10)press=null},{passive:true});
   area.addEventListener('pointercancel',()=>{press=null},{passive:true});
   area.addEventListener('scroll',()=>{press=null},{passive:true});
   area.addEventListener('pointerup',e=>{
     const h=press;press=null;if(!h||h.id!==e.pointerId||interactive(e)||p.expanding)return;
     if(Math.hypot(e.clientX-h.x,e.clientY-h.y)>10||performance.now()-h.at>700)return;
     lastTap=performance.now();e.preventDefault();e.stopPropagation();expand(p)
   });
   area.addEventListener('click',e=>{
     if(interactive(e))return;
     e.preventDefault();e.stopPropagation();
     if(!p.expanding&&performance.now()-lastTap>100)expand(p)
   });
   area.addEventListener('contextmenu',e=>{e.preventDefault();e.stopPropagation()});
 }
 const orgKey=uid=>'lm_web_org_v1:'+uid,excludeKey=uid=>'lm_web_peek_excluded_v1:'+uid;
 function getExcluded(uid){try{const x=JSON.parse(localStorage.getItem(excludeKey(uid))||'{}');return x&&typeof x==='object'&&!Array.isArray(x)?x:{}}catch{return {}}}
 function getOrg(uid){let o={};try{o=JSON.parse(localStorage.getItem(orgKey(uid))||'{}')||{}}catch{}return {...o,folders:Array.isArray(o.folders)?o.folders:[],archived:Array.isArray(o.archived)?o.archived:[],recent:Array.isArray(o.recent)?o.recent:[],visits:o.visits||{},peekExcluded:getExcluded(uid)}}
 function saveOrg(uid,o){if(S.me?.id!==uid)return false;try{const {peekExcluded,...rest}=o;localStorage.setItem(orgKey(uid),JSON.stringify(rest));localStorage.setItem(excludeKey(uid),JSON.stringify(peekExcluded||{}));renderList();return true}catch{toast('Не удалось сохранить папку');return false}}
 function initFilters(){const api=window.lumoWebOrg;if(!api||api.__peekFilters)return;const base=api.filtered;api.filtered=function(chats,f){const list=base.apply(this,arguments);if(f==='all'||f==='archive'||String(f).startsWith('webfolder:'))return list;const ex=new Set(getExcluded(S.me?.id)[f]||[]);return list.filter(c=>!ex.has(c.chat_id))};api.__peekFilters=true}
 initFilters();
 const menuItem=(p,label,icon,fn,red=false,svg=null)=>{const b=button(red?'red':'',label,icon,()=>{if(shown===p&&valid(p)&&!p.expanding)fn()});if(svg){const i=make('i');i.innerHTML=svg;b.append(i)}p.actions.append(b);return b};
 function folders(p){const o=getOrg(p.uid),f=p.folder;
   if(f&&f!=='all'){if(f.startsWith('webfolder:')){const item=o.folders.find(x=>x.id===f);if(item)item.chats=(item.chats||[]).filter(x=>x!==p.cid)}else if(f==='archive'){o.archived=o.archived.filter(x=>x!==p.cid)}else{o.peekExcluded[f]=[...new Set([...(o.peekExcluded[f]||[]),p.cid])]};if(saveOrg(p.uid,o))close(p);return}
   p.actions.replaceChildren();menuItem(p,'Назад','back',()=>actions(p));let count=0;
   for(const f of o.folders){if((f.chats||[]).includes(p.cid))continue;count++;menuItem(p,f.name||'Папка',null,()=>{const v=getOrg(p.uid),item=v.folders.find(x=>x.id===f.id);if(!item)return;if(!Array.isArray(item.chats))item.chats=[];if(!item.chats.includes(p.cid))item.chats.push(p.cid);if(saveOrg(p.uid,v))close(p)},false,folderIcon(true))}
   for(const [key,ids] of Object.entries(o.peekExcluded)){if(!Array.isArray(ids)||!ids.includes(p.cid))continue;const b=[...document.querySelectorAll('#folders [data-f]')].find(x=>x.dataset.f===key);if(!b)continue;count++;menuItem(p,b.textContent.trim(),null,()=>{const v=getOrg(p.uid);v.peekExcluded[key]=(v.peekExcluded[key]||[]).filter(id=>id!==p.cid);if(saveOrg(p.uid,v))close(p)},false,folderIcon(true))}
   if(!count)p.actions.append(make('div','lmpeekNote','Создайте папку в списке чатов'));
   menuItem(p,'Управление папками',null,()=>{close(p,true);window.lumoWebOrg?.manageFolders()},false,folderIcon(true))
 }
 async function setMember(p,key,value){close(p);try{const {error}=await sb.from('lm_members').update({[key]:value}).eq('chat_id',p.cid).eq('user_id',p.uid);if(error)throw error;if(S.me?.id!==p.uid)return;const c=S.chatMap.get(p.cid);if(c)c[key]=value;renderList();updateTitle();if(S.cur===p.cid)renderHead();await loadChats()}catch(e){if(S.me?.id===p.uid)toast(e.message||'Не удалось изменить чат')}}
 async function read(p){close(p);try{
   const {data,error}=await sb.from('lm_messages').select('created_at').eq('chat_id',p.cid).eq('deleted',false).order('id',{ascending:false}).limit(1);if(error)throw error;if(S.me?.id!==p.uid)return;
   const c=S.chatMap.get(p.cid),date=data?.[0]?.created_at||c?.last_at;if(date){const ms=new Date(date).getTime();if(!Number.isFinite(ms))throw Error('Неверная дата');const ts=new Date(Math.max(ms+1,new Date(c?.last_read_at||0).getTime()||0)).toISOString();const {error:e}=await sb.from('lm_members').update({last_read_at:ts}).eq('chat_id',p.cid).eq('user_id',p.uid);if(e)throw e;if(S.me?.id!==p.uid)return;if(c){c.unread=0;c.last_read_at=ts}}
   if(S.ur?.has(p.cid))seenUR(p.cid);renderList();updateTitle();await loadChats()
 }catch(e){if(S.me?.id===p.uid)toast(e.message||'Не удалось отметить прочитанным')}}
 function askDelete(p){const c=S.chatMap.get(p.cid);if(!c||isOfficial(c))return;const dm=c.type==='private',owner=c.role==='owner',channel=c.type==='channel';p.actions.replaceChildren();
   menuItem(p,'Назад','back',()=>actions(p));
   const run=async all=>{if(!valid(p)||isOfficial(S.chatMap.get(p.cid)))return;close(p,true);try{
     if(all){const {error}=await sb.rpc('lm_delete_chat',{p_chat:p.cid,p_all:true});if(error)throw error}
     else{if(dm){const {error}=await sb.rpc('lm_clear_chat',{p_chat:p.cid});if(error)throw error}if(S.me?.id!==p.uid)return;const {error}=await sb.from('lm_members').delete().eq('chat_id',p.cid).eq('user_id',p.uid);if(error)throw error}
     if(S.me?.id!==p.uid)return;if(S.cur===p.cid)closeChat();S.msgs.delete(p.cid);await loadChats()
   }catch(e){if(S.me?.id===p.uid)toast(e.message||'Не удалось удалить чат')}};
   const warn=()=>{p.actions.replaceChildren();p.actions.append(make('div','lmpeekNote',dm?'Вся переписка будет удалена у обоих. Вы уверены?':channel?'Все сообщения и подписчики канала будут потеряны. Вы уверены?':'Все сообщения и участники группы будут потеряны. Вы уверены?'));menuItem(p,'Удалить всё','trash',()=>run(true),true);menuItem(p,'Отмена','x',()=>askDelete(p))};
   if(dm){menuItem(p,'Удалить у меня','trash',()=>run(false),true);if(c.peer_id!==p.uid)menuItem(p,'Удалить у меня и у собеседника','trash',warn,true)}
   else{if(owner)menuItem(p,channel?'Удалить канал у всех':'Удалить группу у всех','trash',warn,true);menuItem(p,channel?'Отписаться':'Покинуть группу','logout',()=>run(false),true)}
 }
 function actions(p){const c=S.chatMap.get(p.cid);if(!c)return close(p,true);p.actions.replaceChildren();menuItem(p,c.pinned?'Открепить':'Закрепить','pin',()=>setMember(p,'pinned',!c.pinned));const add=!p.folder||p.folder==='all';menuItem(p,add?'Добавить в папку':'Убрать из папки',null,()=>folders(p),false,folderIcon(add));menuItem(p,c.muted?'Включить уведомления':'Без звука',c.muted?'bell':'belloff',()=>setMember(p,'muted',!c.muted));menuItem(p,'Отметить прочитанным','checks',()=>read(p));if(!isOfficial(c))menuItem(p,'Удалить чат','trash',()=>askDelete(p),true)}
 function paintSimple(p,arr){if(shown!==p||!valid(p)||p.expanding)return;const c=S.chatMap.get(p.cid);p.messages.replaceChildren();if(!arr.length){p.messages.append(make('div','lmpeekState','Сообщений пока нет'));return}
   let lastDay='';for(const m of arr){const date=fmtDay(m.created_at);if(date!==lastDay){lastDay=date;const day=make('div','lmpeekDate',date);day.dataset.peekDay=date;p.messages.append(day)}
     if(m.kind==='system'){p.messages.append(make('div','lmpeekDate',plain(m.body)));continue}
     const mine=m.sender_id===p.uid,r=make('div','lmpeekMsg'+(mine?' mine':'')),b=make('div','lmpeekBubble');r.dataset.peekMid=String(m.id);
     if(!mine&&c.type==='group')b.append(make('div','lmpeekSender',profName(m.sender_id)));
     const kind=kindLabel(m.kind,m.body);
     if(m.kind==='image'&&/^https:\/\//i.test(m.media_url||'')&&!isOfficial(c)){const img=make('img','lmpeekImage');img.alt='Фото';img.loading='lazy';img.decoding='async';img.src=m.media_url;img.onerror=()=>img.remove();b.append(img)}
     if(kind){const k=make('div','lmpeekMedia');const icon=make('span');icon.innerHTML=ic(kind[0]);k.append(icon,make('span','',kind[1]));b.append(k)}
     const body=plain(m.body);if(body&&(!kind||!['sticker','call','voice','video_note'].includes(m.kind)))b.append(make('span','',body.slice(0,2000)));if(!kind&&!body)b.append(make('span','','Сообщение'));
     b.append(make('time','lmpeekTime',fmtT(m.created_at)));r.append(b);p.messages.append(r)
   }p.messages.scrollTop=p.messages.scrollHeight
 }
 function paint(p,arr){
   if(shown!==p||!valid(p)||p.expanding)return;
   if(!arr.length){paintSimple(p,arr);return}
   const previous=S.cur;let html='';
   // msgHtml is the same synchronous renderer used in the live chat.
   // Scope its current-chat lookup to the preview and restore immediately.
   try{
     S.cur=p.cid;let last=null;
     for(let i=0;i<arr.length;i++){
       const m=arr[i];if(!last||!sameDay(last.created_at,m.created_at))html+='<div class="day"><span>'+esc(fmtDay(m.created_at))+'</span></div>';
       html+=msgHtml(m,arr[i-1],arr[i+1]);last=m
     }
   }catch(e){html=''}finally{S.cur=previous}
   if(!html){paintSimple(p,arr);return}
   const wrap=make('div','lmpeekRealWrap wrap'),t=document.createElement('template');t.innerHTML=html;
   // Render real media, replies, receipts and text, but keep the preview
   // noninteractive: tapping opens the chat; scrolling remains native.
   for(const n of t.content.querySelectorAll('[id]'))n.removeAttribute('id');
   for(const n of t.content.querySelectorAll('a,button,input,textarea,select,[tabindex]'))n.setAttribute('tabindex','-1');
   for(const v of t.content.querySelectorAll('video')){v.removeAttribute('autoplay');v.preload='none';v.muted=true}
   wrap.append(t.content);p.messages.replaceChildren(wrap);
   try{const idx=bubMap()[p.cid],b=S.me?.premium&&idx?BUBS[idx]:null;if(b)p.panel.style.setProperty('--out','linear-gradient(135deg,'+b[0]+','+b[1]+')')}catch{}
   p.messages.scrollTop=p.messages.scrollHeight;
   p.messages.addEventListener('load',()=>{if(shown===p&&!p.expanding&&p.messages.scrollHeight-p.messages.clientHeight-p.messages.scrollTop<180)p.messages.scrollTop=p.messages.scrollHeight},true)
 }
 async function preview(p){
   try{
     // Use the same loader as a normal chat, rather than a separate 35-row
     // request followed by a duplicate full fetch when the user expands.
     await loadMembersBeforePeek(p.cid);
     if(shown!==p||!valid(p)||p.expanding)return;
     const member=(S.members.get(p.cid)||[]).find(m=>m.user_id===p.uid);
     if(!member)throw Error('Чат недоступен');
     await loadMessages(p.cid);
     if(shown!==p||!valid(p)||p.expanding)return;
     if(!S.msgs.has(p.cid))throw Error('Не удалось загрузить переписку');
     p.prepared=true;
     paint(p,S.msgs.get(p.cid)||[]);
   }catch(e){if(shown===p&&valid(p)&&!p.expanding){p.messages.replaceChildren(make('div','lmpeekState','Не удалось загрузить переписку'));const b=button('','Повторить','',()=>preview(p));p.messages.append(b)}}
 }
 function open(p){
   if(!valid(p))return;if(shown)close(shown,true);initFilters();closeDrops();const c=S.chatMap.get(p.cid);
   const o=make('div','lmpeekOverlay'),stack=make('section','lmpeekStack'),panel=make('div','lmpeekPanel'),head=make('button','lmpeekHead');head.type='button';
   const back=make('span','lmpeekHeadControl');back.innerHTML=ic('back');const who=make('span','lmpeekWho');who.innerHTML=chatAv(c,'s');const title=make('div','lmpeekTitle');const name=make('b','',chatName(c));try{const mark=c.type==='private'?pMark(S.profiles.get(c.peer_id)):vMark(c.peer_verified);if(mark){const m=make('span','lmpeekMark');m.innerHTML=mark;name.append(m)}}catch{}title.append(name,make('small','',isOfficial(c)?'Системное уведомление':headStatus(c).t));who.append(title);head.append(back,who);const ico=make('span','lmpeekHeadControl');ico.innerHTML=c.type==='private'&&!isOfficial(c)&&!c.peer_bot&&c.peer_id!==p.uid?ic('phone')+ic('video'):ic('search');head.append(ico);head.onclick=()=>expand(p);head.setAttribute('aria-label','Открыть чат '+chatName(c));
   const messages=make('div','lmpeekMsgs');messages.append(make('div','lmpeekState','Загрузка…'));
   const foot=make('button','lmpeekFoot');foot.type='button';foot.onclick=()=>expand(p);foot.setAttribute('aria-label','Открыть чат');const readOnly=isOfficial(c)||(c.type==='channel'&&!['owner','admin'].includes(c.role));if(readOnly)foot.append(make('span','lmpeekInput',isOfficial(c)?'Системные уведомления':'Открыть канал'));else{const input=make('span','lmpeekInput');input.innerHTML=ic('clip')+'<span>Сообщение</span>'+ic('smile');const send=make('span','lmpeekSend');send.innerHTML=ic('mic');foot.append(input,send)}
   panel.append(head,messages,foot);const a=make('div','lmpeekActions');stack.append(panel,a);o.append(stack);o.setAttribute('role','dialog');o.setAttribute('aria-modal','true');o.setAttribute('aria-label','Предпросмотр: '+chatName(c));
   Object.assign(p,{o,stack,panel,messages,actions:a});shown=p;bindPreviewTap(p);try{window.getSelection()?.removeAllRanges()}catch{}o.onclick=e=>{if(e.target===o&&!p.expanding)close(p)};document.body.append(o);actions(p);
   if(!rm()&&stack.animate){const t=stack.getBoundingClientRect(),r=p.rect||t,dx=r.left+r.width/2-t.left-t.width/2,dy=r.top+r.height/2-t.top-t.height/2;p.anim=stack.animate([{transform:'translate('+dx+'px,'+dy+'px) scale(.65,.12)',opacity:.12},{transform:'translate('+dx*.18+'px,'+dy*.18+'px) scale(.92,.78)',opacity:.95,offset:.46},{transform:'scale(1.015,1.012)',opacity:1,offset:.82},{transform:'none',opacity:1}],{duration:440,easing:'cubic-bezier(.18,.75,.22,1)',fill:'none'})}
   try{navigator.vibrate?.(12)}catch{}preview(p)
 }
 window.lumoChatPeek={open:(id)=>{const row=[...document.querySelectorAll('#list [data-chat],#list [data-pin]')].find(r=>idOf(r)===id);if(row&&S.me)open({row,cid:id,uid:S.me.id,folder:S.folder,rect:row.getBoundingClientRect()})},close:()=>{if(shown)close(shown)}};
})();
