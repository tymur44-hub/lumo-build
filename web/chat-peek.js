/* LUMO_WEB_CHAT_PEEK_20261215 */
;(function(){
 if(window.lumoChatPeek)return;
 const st=document.createElement('style');st.id='lumo-chat-peek-css';
 st.textContent='#list [data-chat],#list [data-pin]{-webkit-touch-callout:none;touch-action:pan-y;user-select:none;-webkit-user-select:none}#list .pinrow [data-pin]{touch-action:pan-x pan-y}#list .lmpeekPress{transform:scale(.97,.94);transition:transform .13s ease;filter:brightness(.96)}.lmpeekOverlay{position:fixed;inset:0;z-index:100025;display:flex;align-items:center;justify-content:center;padding:max(8px,env(safe-area-inset-top)) 13px max(8px,env(safe-area-inset-bottom));background:#0007;overscroll-behavior:contain}.lmpeekOverlay *{box-sizing:border-box}.lmpeekStack{width:min(100%,520px);max-height:100%;display:flex;flex-direction:column;gap:8px;min-height:0;filter:drop-shadow(0 10px 22px #0003);transform-origin:center}.lmpeekPanel{height:min(59dvh,calc(100dvh - 260px));min-height:120px;display:flex;flex-direction:column;overflow:hidden;border:1px solid #ffffff24;border-radius:27px;background:var(--bg);color:var(--text);flex-shrink:1}.lmpeekHead{display:flex;align-items:center;gap:10px;padding:9px 13px;min-height:58px;background:var(--panel);flex:none;border:0;border-bottom:1px solid var(--line);color:var(--text);text-align:left;width:100%;cursor:pointer;font:inherit}.lmpeekHead .av{width:38px!important;height:38px!important;flex:none}.lmpeekTitle{min-width:0;flex:1}.lmpeekTitle b,.lmpeekTitle small{display:block;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.lmpeekTitle b{font-size:16px}.lmpeekTitle small{color:var(--muted);font-size:12px;margin-top:3px}.lmpeekHead svg{width:20px;height:20px}.lmpeekMsgs{flex:1;min-height:0;overflow:auto;overscroll-behavior:contain;padding:10px 11px;background:var(--chatbg,var(--bg));display:flex;flex-direction:column;gap:5px;scrollbar-width:thin;touch-action:pan-y}.lmpeekMsgs:before{content:"";flex:1 0 0}.lmpeekMsg{display:flex;justify-content:flex-start;flex:none}.lmpeekMsg.mine{justify-content:flex-end}.lmpeekBubble{max-width:84%;padding:8px 10px;border-radius:17px 17px 17px 5px;background:var(--panel2,var(--panel));color:var(--text);font-size:14px;line-height:1.35;overflow-wrap:anywhere;white-space:pre-wrap;min-width:0}.lmpeekMsg.mine .lmpeekBubble{border-radius:17px 17px 5px 17px;background:var(--a1);color:white}.lmpeekSender{font-size:12px;font-weight:650;color:var(--a2);margin-bottom:3px}.lmpeekTime{float:right;font-size:10px;opacity:.7;margin:5px 0 0 8px;white-space:nowrap}.lmpeekDate,.lmpeekState{align-self:center;color:var(--muted);font-size:12px;text-align:center;padding:5px 10px;border-radius:14px;background:var(--panel);flex:none}.lmpeekState{margin:auto;line-height:1.4}.lmpeekMedia{display:flex;align-items:center;gap:7px;min-width:0;white-space:normal}.lmpeekMedia svg{width:18px;height:18px;flex:none}.lmpeekImage{display:block;width:min(210px,100%);max-height:155px;object-fit:cover;border-radius:11px;margin-bottom:5px;background:var(--panel)}.lmpeekFoot{flex:none;padding:7px 12px;min-height:44px;background:var(--panel);display:flex;gap:10px;align-items:center;color:var(--muted);font-size:14px;border:0;border-top:1px solid var(--line);cursor:pointer;text-align:left;width:100%;font-family:inherit}.lmpeekFoot span{flex:1}.lmpeekFoot svg{width:20px;height:20px}.lmpeekActions{flex:none;background:var(--panel);border-radius:24px;padding:4px 0;border:1px solid #ffffff24;overflow:auto;max-height:42dvh;scrollbar-width:thin;touch-action:pan-y}.lmpeekActions button{height:43px;min-height:43px;width:100%;display:flex;justify-content:space-between;align-items:center;gap:14px;padding:0 16px;border:0;background:transparent;color:var(--text);font-family:inherit;font-size:15px;font-weight:500;text-align:left;cursor:pointer;touch-action:manipulation}.lmpeekActions button+button{border-top:1px solid var(--line)}.lmpeekActions button svg{width:19px;height:19px;flex:none}.lmpeekActions button.red{color:#ff536b}.lmpeekActions button:active,.lmpeekHead:active,.lmpeekFoot:active{background:rgba(127,127,127,.16)}.lmpeekActions button:focus-visible,.lmpeekHead:focus-visible,.lmpeekFoot:focus-visible{outline:2px solid var(--a1);outline-offset:-3px}.lmpeekActions .lmpeekNote{font-size:13px;color:var(--muted);padding:10px 16px}.lmpeekOverlay .lmpeekPanel.expanding{height:100%;border-radius:0}.lmpeekOverlay.expanding{padding:0;background:var(--bg)}.lmpeekOverlay.expanding .lmpeekStack{width:100%;height:100%}.lmpeekOverlay.expanding .lmpeekActions{display:none}.lmpeekOverlay.expanding .lmpeekPanel{flex:1;max-height:none;transition:height .24s ease,border-radius .24s ease}@media(max-height:460px){.lmpeekPanel{height:calc(100dvh - 155px)}.lmpeekActions{max-height:135px}.lmpeekHead{min-height:46px}.lmpeekFoot{min-height:35px}}@media(prefers-reduced-motion:reduce){#list .lmpeekPress,.lmpeekOverlay.expanding .lmpeekPanel{transition:none!important}}';
 st.textContent+=' #app.lmpeekDirect #side,#app.lmpeekDirect #main,#app.lmpeekDirect #chat,#app.lmpeekDirect #chat.cin{transition:none!important;animation:none!important} .lmpeekOverlay.expanding .lmpeekPanel{transition:none!important;transform-origin:center}';
 st.textContent+=' .lmpeekOverlay,.lmpeekOverlay *{-webkit-user-select:none!important;user-select:none!important;-webkit-touch-callout:none}.lmpeekMsgs{cursor:pointer;touch-action:pan-y}.lmpeekMsgs img{-webkit-user-drag:none}.lmpeekOverlay.lmpeekOpening{background:transparent;pointer-events:auto}.lmpeekOverlay.lmpeekOpening .lmpeekStack{filter:none!important;transform:none!important;max-height:none}.lmpeekOverlay.lmpeekOpening .lmpeekPanel{position:fixed;flex:none;min-height:0;max-height:none;transition:none!important;transform-origin:top left;will-change:transform;pointer-events:none}.lmpeekOverlay.lmpeekOpening .lmpeekActions{visibility:hidden}.lmpeekOverlay.lmpeekOpening .lmpeekFoot{pointer-events:none}';
 st.textContent+=' .lmpeekOverlay.lmpeekSharedOpening{pointer-events:auto}.lmpeekOverlay.lmpeekSharedOpening .lmpeekStack{filter:none;transform:none}.lmpeekOverlay.lmpeekSharedOpening .lmpeekActions{pointer-events:none}.lmpeekOverlay.lmpeekSharedOpening .lmpeekPanel{pointer-events:none}.lmpeekSharedMoving #chat{isolation:isolate;will-change:clip-path}.lmpeekDirect #chat #mw .b,.lmpeekDirect #chat #mw .m,.lmpeekDirect #chat #mw .day{animation:none!important}.lmpeekSharedMoving #chathead,.lmpeekSharedMoving #pinbar{backdrop-filter:none!important;-webkit-backdrop-filter:none!important}.lmpeekSharedMoving #chathead .who,.lmpeekSharedMoving #chathead .ib{transition:none!important}';
 st.textContent+=' .lmpeekOverlay.lmpeekContinuous{pointer-events:auto;background:#0007}.lmpeekOverlay.lmpeekContinuous .lmpeekStack{filter:none!important;transform:none!important;max-height:none;pointer-events:none}.lmpeekOverlay.lmpeekContinuous .lmpeekPanel{position:fixed;flex:none;min-height:0;max-height:none;transition:none!important;transform:none!important;contain:layout paint;will-change:clip-path;pointer-events:none;box-shadow:none}.lmpeekOverlay.lmpeekContinuous .lmpeekMsgs{scroll-behavior:auto!important;overflow:hidden}.lmpeekOverlay.lmpeekContinuous .lmpeekActions{pointer-events:none}.lmpeekOverlay.lmpeekContinuous .lmpeekHead,.lmpeekOverlay.lmpeekContinuous .lmpeekFoot{pointer-events:none}.lmpeekDirect #chat #mw .b,.lmpeekDirect #chat #mw .m,.lmpeekDirect #chat #mw .day{animation:none!important}';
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
 function expand(p){
   if(shown!==p||!valid(p)||p.expanding)return;
   p.expanding=true;swallow=false;
   const app=$('#app'),chat=$('#chat');
   const rect=n=>{if(!n)return null;const r=n.getBoundingClientRect();return r.width>0&&r.height>0?{left:r.left,top:r.top,right:r.right,bottom:r.bottom,width:r.width,height:r.height}:null};
   const snapshot=()=>{
     const nodes=new Map(),area=rect(p.messages);
     for(const n of p.panel.querySelectorAll('.lmpeekHead .av,.lmpeekTitle b,.lmpeekTitle small,.lmpeekHead>i,.lmpeekFoot>span,.lmpeekFoot>i,.lmpeekMsgs [data-peek-mid] .lmpeekBubble,.lmpeekMsgs .lmpeekDate,.lmpeekMsgs .lmpeekState')){
       const r=rect(n);if(!r)continue;if(n.closest('.lmpeekMsgs')&&area&&(r.bottom<=area.top||r.top>=area.bottom))continue;nodes.set(n,r)
     }
     return {panel:rect(p.panel),head:rect(p.panel.querySelector('.lmpeekHead')),foot:rect(p.panel.querySelector('.lmpeekFoot')),nodes}
   };
   // Read the displayed geometry before cancelling the entrance spring.
   const before=snapshot();if(!before.panel){close(p,true);return}
   p.anim?.cancel();
   const main=rect($('#main')),mobile=innerWidth<=800;
   const dest=mobile?{left:0,top:0,width:document.documentElement.clientWidth,height:innerHeight}:
     (main||{left:0,top:0,width:innerWidth,height:innerHeight});
   const from=before.panel,duration=320,easing='cubic-bezier(.22,.72,.24,1)',animations=[];
   const reduced=rm()||!p.panel.animate;
   const run=(n,frames,opts={})=>{if(!n||reduced||!n.animate)return null;try{const a=n.animate(frames,{duration,easing,fill:'both',...opts});animations.push(a);return a}catch{return null}};
   const scrollGap=Math.max(0,p.messages.scrollHeight-p.messages.clientHeight-p.messages.scrollTop);
   // Place the actual preview at its final layout exactly once. Only its
   // clipping boundary and individual child translations animate; no scale.
   p.o.classList.add('lmpeekContinuous');
   Object.assign(p.panel.style,{left:dest.left+'px',top:dest.top+'px',width:dest.width+'px',height:dest.height+'px',margin:'0',borderRadius:'0'});
   p.messages.scrollTop=Math.max(0,p.messages.scrollHeight-p.messages.clientHeight-scrollGap);
   const after=snapshot();
   const inset=(v,max)=>Math.max(0,Math.min(max,v));
   const t=inset(from.top-dest.top,dest.height),l=inset(from.left-dest.left,dest.width),b=inset(dest.top+dest.height-from.bottom,dest.height-t),r=inset(dest.left+dest.width-from.right,dest.width-l);
   const clip='inset('+t+'px '+r+'px '+b+'px '+l+'px round 27px)';
   const edge=run(p.panel,[{clipPath:clip},{clipPath:'inset(0px 0px 0px 0px round 0px)'}]);
   // Read all geometry before writing animations to avoid layout thrashing.
   const moves=[];
   for(const [n,to] of after.nodes){
     const old=before.nodes.get(n);
     if(!old){moves.push([n,[{opacity:0,transform:'translateY(7px)'},{opacity:1,transform:'none'}],{duration:225,delay:35}]);continue}
     const bubble=n.closest('.lmpeekMsg'),left=bubble&&!bubble.classList.contains('mine')||n.matches('.lmpeekTitle b,.lmpeekTitle small,.lmpeekHead .av'),right=bubble?.classList.contains('mine');
     const x=left?old.left-to.left:right?old.right-to.right:(old.left+old.right-to.left-to.right)/2;
     const y=(old.top+old.bottom-to.top-to.bottom)/2;
     moves.push([n,[{transform:'translate('+x+'px,'+y+'px)'},{transform:'none'}],{}])
   }
   for(const [n,frames,opts] of moves)run(n,frames,opts);
   run(p.actions,[{opacity:1,transform:'none'},{opacity:0,transform:'translateY(9px)'}],{duration:125});
   // Keep the frame visible all the way through loading the actual chat.
   // The real chat opens underneath, without its usual horizontal transition.
   app?.classList.add('lmpeekDirect');chat?.classList.remove('cin');
   let motionDone=reduced||!edge,realReady=false,finished=false,deadline=0;
   const cleanup=()=>{for(const a of animations)try{a.cancel()}catch{}chat?.classList.remove('cin');app?.classList.remove('lmpeekDirect')};
   const finish=()=>{
     if(finished||!motionDone||!realReady)return;finished=true;clearTimeout(deadline);
     if(shown!==p||!valid(p)||S.cur!==p.cid){if(shown===p)close(p,true);cleanup();return}
     const remove=()=>{if(shown===p)close(p,true);cleanup()};
     if(reduced||!p.o.animate)return remove();
     // Both surfaces now occupy the same geometry. Briefly crossfade
     // only at the end, never while the panel is still opening.
     const a=p.o.animate([{opacity:1},{opacity:0}],{duration:100,easing:'ease-out',fill:'forwards'});a.finished.then(remove,remove)
   };
   if(edge)edge.finished.then(()=>{motionDone=true;finish()},()=>{motionDone=true;finish()});
   const openReal=()=>{
     if(shown!==p||!valid(p)){realReady=true;motionDone=true;finish();return}
     p.reuseMembers=!!p.prepared;
     deadline=setTimeout(()=>{realReady=true;finish()},1200);
     try{Promise.resolve(openChat(p.cid)).then(()=>{realReady=true;finish()},()=>{realReady=true;finish();toast('Не удалось открыть чат')})}
     catch(e){realReady=true;finish();toast('Не удалось открыть чат')}
   };
   // Let the browser paint the first frame of the motion before heavier
   // real-chat rendering begins. This keeps the initial tap responsive.
   if(reduced)openReal();else requestAnimationFrame(()=>requestAnimationFrame(openReal));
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
 function paint(p,arr){if(shown!==p||!valid(p)||p.expanding)return;const c=S.chatMap.get(p.cid);p.messages.replaceChildren();if(!arr.length){p.messages.append(make('div','lmpeekState','Сообщений пока нет'));return}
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
     paint(p,(S.msgs.get(p.cid)||[]).slice(-35));
   }catch(e){if(shown===p&&valid(p)&&!p.expanding){p.messages.replaceChildren(make('div','lmpeekState','Не удалось загрузить переписку'));const b=button('','Повторить','',()=>preview(p));p.messages.append(b)}}
 }
 function open(p){
   if(!valid(p))return;if(shown)close(shown,true);initFilters();closeDrops();const c=S.chatMap.get(p.cid);
   const o=make('div','lmpeekOverlay'),stack=make('section','lmpeekStack'),panel=make('div','lmpeekPanel'),head=make('button','lmpeekHead');head.type='button';
   head.innerHTML=chatAv(c,'s');const title=make('div','lmpeekTitle');title.append(make('b','',chatName(c)),make('small','',isOfficial(c)?'Системное уведомление':headStatus(c).t));head.append(title);const ico=make('i');ico.innerHTML=ic('right');head.append(ico);head.onclick=()=>expand(p);head.setAttribute('aria-label','Открыть чат '+chatName(c));
   const messages=make('div','lmpeekMsgs');messages.append(make('div','lmpeekState','Загрузка…'));
   const foot=button('lmpeekFoot','Открыть чат','right',()=>expand(p));if(isOfficial(c))foot.firstChild.textContent='Открыть системные уведомления';
   panel.append(head,messages,foot);const a=make('div','lmpeekActions');stack.append(panel,a);o.append(stack);o.setAttribute('role','dialog');o.setAttribute('aria-modal','true');o.setAttribute('aria-label','Предпросмотр: '+chatName(c));
   Object.assign(p,{o,stack,panel,messages,actions:a});shown=p;bindPreviewTap(p);try{window.getSelection()?.removeAllRanges()}catch{}o.onclick=e=>{if(e.target===o&&!p.expanding)close(p)};document.body.append(o);actions(p);
   if(!rm()&&stack.animate){const t=stack.getBoundingClientRect(),r=p.rect||t,dx=r.left+r.width/2-t.left-t.width/2,dy=r.top+r.height/2-t.top-t.height/2;p.anim=stack.animate([{transform:'translate('+dx+'px,'+dy+'px) scale(.65,.12)',opacity:.12},{transform:'translate('+dx*.18+'px,'+dy*.18+'px) scale(.92,.78)',opacity:.95,offset:.46},{transform:'scale(1.015,1.012)',opacity:1,offset:.82},{transform:'none',opacity:1}],{duration:440,easing:'cubic-bezier(.18,.75,.22,1)',fill:'none'})}
   try{navigator.vibrate?.(12)}catch{}preview(p)
 }
 window.lumoChatPeek={open:(id)=>{const row=[...document.querySelectorAll('#list [data-chat],#list [data-pin]')].find(r=>idOf(r)===id);if(row&&S.me)open({row,cid:id,uid:S.me.id,folder:S.folder,rect:row.getBoundingClientRect()})},close:()=>{if(shown)close(shown)}};
})();
