/* LUMO_WEB_SYSTEM_CHAT_20261215 */
;(function(){
'use strict';
if(window.lumoSystemChat)return;
if(!(typeof chatAv==='function'&&typeof headStatus==='function'&&typeof rowHtml==='function'&&typeof canPost==='function'&&typeof canPin==='function'&&typeof chatActs==='function'&&typeof msgMenu==='function'&&typeof selStart==='function'&&typeof forwardMsg==='function'&&typeof forwardMany==='function'&&typeof leaveChat==='function'&&typeof delChat==='function'&&typeof clearChat==='function'&&typeof renderHead==='function'&&typeof updateComposer==='function'&&typeof openChat==='function'&&typeof closeChat==='function'&&typeof renderInfo==='function'&&typeof toggleInfo==='function'))return;
const savedHooks={chatAv,headStatus,rowHtml,canPost,canPin,chatActs,msgMenu,selStart,forwardMsg,forwardMany,leaveChat,delChat,clearChat,renderHead,updateComposer,openChat,closeChat,renderInfo,toggleInfo};let installReady=false;
try{
const official=c=>!!c&&c.type==='channel'&&c.title==='Lumo'&&c.description==='Системное уведомление Lumo'&&c.peer_verified===true&&c.is_public===false;
const el=(tag,cls,txt)=>{const n=document.createElement(tag);if(cls)n.className=cls;if(txt!==undefined)n.textContent=txt;return n};
const button=(txt,fn,icon)=>{const b=el('button','lmsys-button');b.type='button';b.onclick=fn;if(icon)b.innerHTML=ic(icon);if(txt)b.append(el('span','',txt));return b};
const style=el('style');style.setAttribute('data-lmsys','');style.textContent=String.raw`
.lmsys-avatar{background-size:cover!important;background-position:center!important;border-radius:50%!important;flex:none!important}
#chat.lmsys-chat #who .nm{align-items:center;gap:4px}#chat.lmsys-chat #who .vbadge,.lmsys-title .vbadge{flex:none!important;aspect-ratio:1;margin:0 0 0 4px}
#chat.lmsys-chat #who .st{font-size:12px!important}#chat.lmsys-chat #mw{user-select:none;-webkit-user-select:none;-webkit-touch-callout:none}
#readonly.lmsys-readonly{padding:0!important;background:var(--panel);border-top:1px solid var(--line);flex:none}
.lmsys-codepanel{display:flex;flex-direction:column;align-items:center;gap:8px;padding:14px 16px calc(14px + env(safe-area-inset-bottom,0px));text-align:center;min-height:84px;color:var(--text)}
.lmsys-button{display:inline-flex;align-items:center;justify-content:center;gap:8px;min-height:42px;padding:10px 18px;border-radius:22px;background:var(--panel2);color:var(--a1);font-size:15px;font-weight:650;transition:transform .28s cubic-bezier(.2,1.3,.4,1),opacity .2s}
.lmsys-button:active{transform:scale(.94,.9)}.lmsys-button:disabled{opacity:.55}.lmsys-button svg{width:20px;height:20px;flex:none}
.lmsys-codepanel .lmsys-note,.lmsys-codepanel .lmsys-official{color:var(--muted);font-size:12px;line-height:1.45;margin:0}
.lmsys-official{display:flex;gap:6px;align-items:center;justify-content:center}.lmsys-official svg{width:14px;height:14px;flex:none}
.lmsys-code{font-family:ui-monospace,SFMono-Regular,monospace;font-weight:650;font-size:30px;letter-spacing:3px;line-height:1.25;color:var(--text);user-select:none;-webkit-user-select:none;-webkit-touch-callout:none;animation:lmsys-reveal .25s cubic-bezier(.2,.8,.25,1) both}
.lmsys-codepanel .lmsys-hide{background:transparent;padding:4px 12px;min-height:32px;font-size:14px}
#info.lmsys-profile{position:fixed!important;inset:0!important;width:100%!important;height:100%!important;max-width:none!important;z-index:99010!important;border:0!important;background:var(--bg)!important;color:var(--text);overflow:auto!important;display:block;animation:none!important;transition:none!important;transform:none!important;overscroll-behavior:contain}
#info.lmsys-profile.hidden{display:none!important}.lmsys-nav{position:sticky;top:0;display:flex;align-items:center;gap:12px;padding:calc(6px + env(safe-area-inset-top,0px)) 14px 6px;min-height:54px;background:var(--bg);z-index:2}
.lmsys-nav .lmsys-button{width:46px;height:46px;min-width:46px;padding:0;border-radius:50%;color:var(--text);border:1px solid var(--line)}
.lmsys-profile-content{max-width:620px;margin:auto;padding:18px 16px 30px;display:flex;flex-direction:column;align-items:center;gap:16px}
.lmsys-profile-logo{width:104px;height:104px;border-radius:50%;object-fit:cover}.lmsys-title{display:flex;align-items:center;gap:5px;font-weight:800;font-size:27px;margin:0}
.lmsys-profile-status{font-size:16px;color:var(--muted);margin:0}.lmsys-hint{width:100%;padding:16px;border-radius:20px;background:var(--panel);color:var(--muted);font-size:14px;line-height:1.5;text-align:center;display:flex;flex-direction:column;align-items:center;gap:8px}.lmsys-hint svg{width:24px;height:24px;color:var(--a1)}
@keyframes lmsys-reveal{from{opacity:0;transform:scale(.92,.86)}to{opacity:1;transform:none}}
@media(prefers-reduced-motion:reduce){.lmsys-button,.lmsys-code{animation:none!important;transition:none!important}}
`;document.head.append(style);
const logo='https://lumomess.ru/icon-192.png';
const beforeAvatar=chatAv;chatAv=function(c,size){if(!official(c))return beforeAvatar.apply(this,arguments);return avatar({name:'Lumo',avatar:logo,color:2},size).replace('class="av','class="av lmsys-avatar')};
const beforeStatus=headStatus;headStatus=function(c){return official(c)?{t:'Системное уведомление'}:beforeStatus.apply(this,arguments)};
const beforeRow=rowHtml;rowHtml=function(c){const html=beforeRow.apply(this,arguments);return official(c)?html.replace(ic('mega','mini'),''):html};
const beforePost=canPost;canPost=function(){return !official(cur())&&beforePost.apply(this,arguments)};
const beforePin=canPin;canPin=function(){return !official(cur())&&beforePin.apply(this,arguments)};
const beforeActs=chatActs;chatActs=function(c){return official(c)?[]:beforeActs.apply(this,arguments)};
const beforeMenu=msgMenu;msgMenu=function(){if(official(cur()))return;return beforeMenu.apply(this,arguments)};
const beforeSel=selStart;selStart=function(){if(official(cur()))return;return beforeSel.apply(this,arguments)};
const beforeForward=forwardMsg;forwardMsg=function(){if(official(cur()))return;return beforeForward.apply(this,arguments)};
const beforeMany=forwardMany;forwardMany=function(){if(official(cur()))return;return beforeMany.apply(this,arguments)};
const beforeLeave=leaveChat;leaveChat=function(){if(official(cur()))return;return beforeLeave.apply(this,arguments)};
const beforeDelete=delChat;delChat=function(c){if(official(c))return;return beforeDelete.apply(this,arguments)};
const beforeClear=clearChat;clearChat=function(c){if(official(c))return;return beforeClear.apply(this,arguments)};
const beforeHead=renderHead;renderHead=function(){const r=beforeHead.apply(this,arguments);try{const c=cur(),yes=official(c);$('#chat')?.classList.toggle('lmsys-chat',yes);if(yes){$('#hCall')?.classList.add('hidden');$('#hVideo')?.classList.add('hidden');$('#who')?.setAttribute('aria-label','Lumo. Системное уведомление. Открыть профиль. Удержание: поиск по чату')}}catch{}return r};
let panel=null,serial=0,expiryTimer=null,request=null;
function alive(p){return panel===p&&p.root.isConnected&&S.me?.id===p.uid&&S.cur===p.cid&&official(cur())&&!document.hidden&&!$('#chat')?.classList.contains('lmsrch-inline')&&$('#info')?.classList.contains('hidden')}
function reset(p=panel){serial++;clearTimeout(expiryTimer);expiryTimer=null;request?.abort();request=null;if(!p)return;p.code?.remove();p.code=null;p.busy=false;p.note.textContent='';p.controls.replaceChildren(p.reveal);p.reveal.disabled=false;p.reveal.replaceChildren();p.reveal.innerHTML=ic('lock');p.reveal.append(el('span','','Показать код входа'))}
function destroy(){reset();panel?.root.remove();panel=null;$('#readonly')?.classList.remove('lmsys-readonly')}
async function reveal(p){
 if(!alive(p)||p.busy||!document.hasFocus())return;reset(p);const n=++serial;p.busy=true;p.reveal.disabled=true;p.reveal.textContent='Загрузка…';
 const controller=new AbortController();request=controller;
 try{
  const {data:{session}}=await sb.auth.getSession();if(!alive(p)||n!==serial)return;if(!session?.access_token||session.user?.id!==p.uid)throw Error('auth');
  const response=await fetch(SUPABASE_URL+'/functions/v1/lumo-phone/reveal',{method:'POST',headers:{'Content-Type':'application/json',Authorization:'Bearer '+session.access_token,apikey:SUPABASE_KEY},body:'{}',cache:'no-store',signal:controller.signal});
  if(!alive(p)||n!==serial)return;const data=await response.json();if(!alive(p)||n!==serial)return;
  const expires=Date.parse(data.expires_at),code=typeof data.code==='string'&&/^[0-9]{4,10}$/.test(data.code)?data.code:null;
  if(!response.ok&&response.status!==401)throw Error('request');
  if(!code||!Number.isFinite(expires)||expires<=Date.now()){reset(p);p.note.textContent='Нет активного кода на этом устройстве.';return}
  p.busy=false;p.code=el('div','lmsys-code',code);p.code.setAttribute('aria-label','Код входа');const warning=el('p','lmsys-note','Никому не сообщайте код');const hide=button('Скрыть код',()=>reset(p));hide.classList.add('lmsys-hide');
  p.controls.replaceChildren(p.code,warning,hide);expiryTimer=setTimeout(()=>reset(p),Math.min(15000,Math.max(0,expires-Date.now())));
 }catch(e){if(n===serial&&alive(p)){reset(p);p.note.textContent='Не удалось получить код. Попробуйте ещё раз.'}}
 finally{if(request===controller)request=null;if(n===serial&&panel===p&&p.busy){p.busy=false;p.reveal.disabled=false;p.reveal.textContent='Показать код входа'}}
}
function ensurePanel(c){const ro=$('#readonly');if(!ro)return;$('#composer')?.classList.add('hidden');ro.classList.remove('hidden');ro.classList.add('lmsys-readonly');if(panel?.cid===c.chat_id&&panel.uid===S.me?.id&&panel.root.isConnected)return;destroy();ro.classList.add('lmsys-readonly');const root=el('div','lmsys-codepanel'),controls=el('div','lmsys-controls'),note=el('p','lmsys-note'),hint=el('div','lmsys-official');const p={root,controls,note,cid:c.chat_id,uid:S.me.id,busy:false,code:null};p.reveal=button('Показать код входа',()=>reveal(p),'lock');controls.append(p.reveal);hint.innerHTML=ic('shield');hint.append(el('span','','Официальный системный чат Lumo'));root.append(controls,note,hint);ro.replaceChildren(root);panel=p}
const beforeComposer=updateComposer;updateComposer=function(){const c=cur();if(official(c)&&S.me?.id){try{ensurePanel(c);return}catch{try{destroy()}catch{}}}if(panel)destroy();return beforeComposer.apply(this,arguments)};
const beforeOpen=openChat;openChat=function(cid){if(panel&&panel.cid!==cid)destroy();if(profileCid&&profileCid!==cid)hideProfile();return beforeOpen.apply(this,arguments)};
const beforeClose=closeChat;closeChat=function(){destroy();if(profileCid)hideProfile();$('#chat')?.classList.remove('lmsys-chat');return beforeClose.apply(this,arguments)};
document.addEventListener('visibilitychange',()=>{if(installReady&&document.hidden)reset()});window.addEventListener('blur',()=>{if(installReady)reset()});window.addEventListener('pagehide',()=>{if(installReady)reset()});
document.addEventListener('contextmenu',e=>{if(installReady&&official(cur())&&e.target.closest?.('#mw,#readonly')){e.preventDefault();e.stopImmediatePropagation()}},true);
document.addEventListener('copy',e=>{if(official(cur())&&e.target.closest?.('#mw,#readonly'))e.preventDefault()},true);
let profileMotion=null,profileCid=null;
function stopMotion(){const a=profileMotion;profileMotion=null;try{a?.cancel()}catch{}}
function hideProfile(){const r=$('#info');profileCid=null;if(!r?.classList.contains('lmsys-profile')){stopMotion();return}r.classList.add('hidden');stopMotion();r.classList.remove('lmsys-profile');r.replaceChildren();r.ontouchstart=r.ontouchend=null}
function animateProfile(r,closing,source){stopMotion();if(typeof r.animate!=='function'||matchMedia('(prefers-reduced-motion: reduce)').matches){if(closing)hideProfile();return}const from=source||$('#who')?.getBoundingClientRect(),to=r.getBoundingClientRect();if(!from||from.width<2||to.width<2){if(closing)hideProfile();return}const l=Math.max(0,from.left-to.left),t=Math.max(0,from.top-to.top),ri=Math.max(0,to.right-from.right),b=Math.max(0,to.bottom-from.bottom),capsule={clipPath:'inset('+t+'px '+ri+'px '+b+'px '+l+'px round '+Math.min(28,from.height/2)+'px)',opacity:.08},full={clipPath:'inset(0px 0px 0px 0px round 0px)',opacity:1};const a=r.animate(closing?[full,capsule]:[capsule,full],{duration:closing?285:340,easing:'cubic-bezier(.2,.8,.25,1)',fill:'both'});profileMotion=a;const done=()=>{if(profileMotion!==a)return;if(closing)hideProfile();else stopMotion()};a.finished.then(done,done)}
function systemProfile(){const c=cur(),r=$('#info');if(!official(c)||!r)return;reset();profileCid=c.chat_id;r.classList.remove('lmpf-root','lmpf-profile-view');r.classList.add('lmsys-profile');const nav=el('div','lmsys-nav'),back=button('',()=>animateProfile(r,true),'back');back.setAttribute('aria-label','Назад');nav.append(back);const body=el('div','lmsys-profile-content'),img=el('img','lmsys-profile-logo');img.src=logo;img.alt='Lumo';const title=el('h2','lmsys-title','Lumo');title.insertAdjacentHTML('beforeend',vMark(true));const hint=el('div','lmsys-hint');hint.innerHTML=ic('shield');hint.append(el('span','','Официальный системный чат. Только Lumo может отправлять уведомления.'));body.append(img,title,el('p','lmsys-profile-status','Системное уведомление'),hint);r.replaceChildren(nav,body);let touch=null;r.ontouchstart=e=>{if(e.touches.length===1){const p=e.touches[0];touch={x:p.clientX,y:p.clientY}}};r.ontouchend=e=>{if(!touch)return;const p=e.changedTouches[0];if(touch.x<22&&p.clientX-touch.x>90&&Math.abs(p.clientY-touch.y)<50)animateProfile(r,true);touch=null}}
const beforeInfo=renderInfo;renderInfo=function(){if(official(cur()))return systemProfile();const r=$('#info');if(r?.classList.contains('lmsys-profile')){stopMotion();r.classList.remove('lmsys-profile');r.ontouchstart=r.ontouchend=null;profileCid=null}return beforeInfo.apply(this,arguments)};
const beforeToggle=toggleInfo;toggleInfo=function(force){if(!official(cur()))return beforeToggle.apply(this,arguments);const r=$('#info');if(!r)return;const show=force??r.classList.contains('hidden');if(!show){if(force===false)hideProfile();else animateProfile(r,true);return}const source=$('#who')?.getBoundingClientRect(),already=r.classList.contains('lmsys-profile')&&!r.classList.contains('hidden');r.classList.remove('hidden');systemProfile();if(!already)animateProfile(r,false,source)};
document.addEventListener('click',e=>{if(!installReady)return;const c=cur();if(!official(c))return;const b=e.target.closest?.('#hMore');if(!b)return;e.preventDefault();e.stopImmediatePropagation();dropMenu(b,[['search','Поиск по чату',()=>$('#hSearch')?.click()],[c.muted?'bell':'belloff',c.muted?'Включить уведомления':'Без звука',()=>toggleMute()],['pin',c.pinned?'Открепить чат':'Закрепить чат',()=>togglePinChat()],['flag','Пожаловаться',()=>reportDlg({chat:c.chat_id,user:null})]])},true);
setInterval(()=>{if(!installReady)return;if(panel&&(!official(cur())||panel.uid!==S.me?.id||panel.cid!==S.cur||!panel.root.isConnected))destroy();else if(panel&&(panel.code||panel.busy)&&!alive(panel))reset();if(profileCid&&(!official(cur())||profileCid!==S.cur||$('#info')?.classList.contains('hidden')))hideProfile()},250);
window.lumoSystemChat={isOfficial:official,clear:reset};installReady=true;
}catch(e){installReady=false;chatAv=savedHooks.chatAv;headStatus=savedHooks.headStatus;rowHtml=savedHooks.rowHtml;canPost=savedHooks.canPost;canPin=savedHooks.canPin;chatActs=savedHooks.chatActs;msgMenu=savedHooks.msgMenu;selStart=savedHooks.selStart;forwardMsg=savedHooks.forwardMsg;forwardMany=savedHooks.forwardMany;leaveChat=savedHooks.leaveChat;delChat=savedHooks.delChat;clearChat=savedHooks.clearChat;renderHead=savedHooks.renderHead;updateComposer=savedHooks.updateComposer;openChat=savedHooks.openChat;closeChat=savedHooks.closeChat;renderInfo=savedHooks.renderInfo;toggleInfo=savedHooks.toggleInfo;document.querySelector('style[data-lmsys]')?.remove();console.warn('Lumo system chat disabled:',e?.name||'Error')}
})();
