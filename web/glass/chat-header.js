/* ===== TG2: шапка списка чатов как в приложении — «Изм.», стопка историй + «Чаты» + эмодзи-статус, кнопки справа; лента историй раскрывается, если потянуть список вниз ===== */
(function(){
const st2=document.createElement('style'); st2.setAttribute('data-lumo-own','1'); st2.textContent=`
#tghead{display:none;align-items:center;gap:8px;padding:calc(10px + env(safe-area-inset-top)) 14px 4px}
body.tgchats #tghead{display:flex}
body.tgchats #qbox{padding-top:6px!important}
body.tgchats #newBtn{display:none!important}
#tghead .gb{height:42px;border-radius:21px;background:var(--panel2);border:1px solid var(--line);display:flex;align-items:center;justify-content:center;color:var(--text);flex:none}
#tghead .ed{padding:0 16px;font-weight:700;font-size:16px}
#tghead .mid{flex:1;min-width:0;display:flex;align-items:center;justify-content:center;gap:6px}
#tghead .mid b{font-size:19px;font-weight:800;white-space:nowrap}
#tghead .pair{padding:0 4px}#tghead .pair button{width:40px;height:42px;display:grid;place-items:center;color:var(--text)}
#tghead .pair svg,#tghead .cmp svg{width:21px;height:21px}
#tghead .cmp{width:44px;height:44px;border-radius:50%;background:var(--a1);color:#fff;display:grid;place-items:center;flex:none;border:0}
#tghead .mid{gap:4px}
#tghead .toggle{display:flex;align-items:center;justify-content:center;gap:4px;min-height:44px;background:none;border:0;color:inherit;padding:0;cursor:pointer}
#tghead .toggle:after{content:'';width:6px;height:6px;border:solid currentColor;border-width:0 1.6px 1.6px 0;transform:translateY(-2px) rotate(45deg);transition:transform .28s}
#tghead .toggle[aria-expanded=true]:after{transform:translateY(2px) rotate(225deg)}
#tghead .stk{display:flex;align-items:center;transition:opacity .2s,transform .32s cubic-bezier(.2,.8,.2,1.2)}
#tghead .stk>i{position:relative;display:grid;padding:2px;background:var(--bg);border-radius:50%;box-shadow:inset 0 0 0 1.5px var(--a1);font-style:normal}
#tghead .stk>i+i{margin-left:-10px}
#tghead .stk>i:first-child{z-index:2}
#tghead .stk>i:nth-child(2){z-index:1}
#tghead .stk>i.seen{box-shadow:inset 0 0 0 1px var(--muted)}
#tghead .stk>i:first-child:after{content:'+';position:absolute;bottom:-1px;right:-1px;display:grid;place-items:center;background:var(--a1);color:white;border-radius:50%;width:13px;height:13px;font:700 12px/1 system-ui}
#tghead .stk .av{margin:0!important;width:24px!important;height:24px!important;min-width:24px;font-size:11px}
#tghead .toggle[aria-expanded=true] .stk{width:0;opacity:0;transform:scale(.35)}
#tghead .emo:empty{display:none}
#side{container-name:lmChatSide;container-type:inline-size}
@container lmChatSide (max-width:405px){
 #app #side #tghead{gap:5px;padding-inline:9px}
 #app #side #tghead .ed{min-width:0;padding-inline:9px;font-size:14px}
 #app #side #tghead .pair button{width:31px}
 #app #side #tghead .cmp{width:38px;height:38px}
 #app #side #tghead .mid b{font-size:17px}
}
@container lmChatSide (max-width:359px){#tghead .stk>i:nth-child(3){display:none}}
@container lmChatSide (max-width:328px){#tghead .stk>i:nth-child(2){display:none}}
#lmStories{flex:none;min-height:0;overflow:hidden;height:calc(108px * var(--spread,0));opacity:var(--spread,0);transition:height .33s cubic-bezier(.2,.83,.26,1),opacity .24s}
#lmStories .stbar{overflow-x:auto;overflow-y:hidden;transform-origin:top center;transform:scale(calc(.88 + .12 * var(--spread,0)),calc(.66 + .34 * var(--spread,0)));transition:transform .33s cubic-bezier(.2,.93,.25,1.08)}
#lmStories .stit:first-child{width:84px}
#lmStories .stnm{max-width:100%}
#lmStories.dragging,#lmStories.dragging .stbar{transition:none}
#side:is(.lmsrch-active,.gl-edit) #lmStories,body:not(.tgchats) #lmStories{display:none}
body.tgchats #side:not(.lmsrch-active) #qbox:not(:focus-within){
 box-sizing:border-box;flex:none;min-height:0;overflow:hidden;height:calc(62px * var(--reveal,1))!important;
 padding-block:0!important;align-items:flex-end;opacity:var(--reveal,1)}
body.tgchats #side:not(.lmsrch-active) #qbox .search{margin-bottom:8px;min-height:42px}
body.tgchats #list{overscroll-behavior-y:contain}
@media(prefers-reduced-motion:reduce){#lmStories,#lmStories .stbar,#tghead .stk,#tghead .toggle:after{transition:none}}
#tghead .tgemo{margin-left:0}
`; document.head.appendChild(st2);

const qb=document.getElementById('qbox'); if(!qb) return;
const hd=document.createElement('div'); hd.id='tghead';
hd.innerHTML=`<button class="gb ed" data-h="ed">Изменить</button><div class="mid"><button type="button" class="toggle" data-h="stk" aria-controls="lmStories" aria-expanded="false" aria-label="Раскрыть истории"><span class="stk" aria-hidden="true"></span><b>Чаты</b></button><button type="button" class="emo" data-h="emo" aria-label="Изменить эмодзи-статус"></button></div><div class="gb pair"><button data-h="add" title="Новая история">${ic('plus')}</button></div><button class="cmp" data-h="new" title="Новый чат">${ic('edit')}</button>`;
qb.parentNode.insertBefore(hd,qb);
hd.addEventListener('click',e=>{ const b=e.target.closest('[data-h]'); if(!b) return; e.stopPropagation(); const k=b.dataset.h;
  if(k==='ed')return lmGlass.edit();if(k==='new'){ dropMenu(b,[['user','Новый личный чат',()=>{ $('#q').focus(); toast('Введите имя или @юзернейм в поиске'); }],['users','Новая группа',()=>newChatFlow('group')],['mega','Новый канал',()=>newChatFlow('channel')],['clock','Архив историй',()=>{ const r=document.createElement('div'); r.id='tgSArc'; r.style.display='none'; document.body.appendChild(r); r.click(); r.remove(); }]],'down'); }
  else if(k==='add') addStory();
  else if(k==='emo'){ if(S.me&&S.me.premium) emojiStatusDlg(); }
  else if(k==='stk')setOpen(!open); });
const side=qb.parentElement,list=document.getElementById('list'),toggle=hd.querySelector('.toggle');
const rail=document.createElement('div');rail.id='lmStories';rail.inert=true;hd.after(rail);
let open=false,drag=null,acc=0,lastWheel=0,lastTop=-1,lastBar='',lastStack='',lastEmoji='';
const available=()=>S.me&&S.tab==='chats'&&!S.q&&!side.matches('.lmsrch-active,.gl-edit');
function reveal(){
 const y=available()&&!open?Math.max(0,Math.min(62,list.scrollTop)):0;
 if(y===lastTop)return;lastTop=y;
 qb.style.setProperty('--reveal',String(1-y/62));
}
function setOpen(value){
 drag=null;acc=0;rail.classList.remove('dragging');
 open=!!value&&!!available();
 if(open){list.scrollTop=0;draw()}
 rail.inert=!open;rail.style.setProperty('--spread',open?'1':'0');
 toggle.setAttribute('aria-expanded',String(open));
 toggle.setAttribute('aria-label',open?'Свернуть истории':'Раскрыть истории');
 document.body.classList.toggle('tgstopen',open);reveal();
}
function draw(){
 const others=storyOrder().filter(g=>g.uid!==S.me.id).slice(0,2);
 const stack=[S.me,...others].map((p,i)=>'<i class="'+(i&&!p.unseen?'seen':'')+'">'+avatar({name:p.name,avatar:p.avatar_url,color:p.color},'xs')+'</i>').join('');
 if(stack!==lastStack){toggle.querySelector('.stk').innerHTML=stack;lastStack=stack}
 if(open){
  const html=storiesBar(true);
  if(lastBar!==html){const x=rail.firstElementChild?.scrollLeft||0;rail.innerHTML=html;lastBar=html;if(rail.firstElementChild)rail.firstElementChild.scrollLeft=x}
 }
 const eh=S.me.premium?(S.me.emoji_status?emoHtml(S.me.emoji_status):'<span style="color:var(--a1);display:grid">'+ic('star','f')+'</span>'):'';
 if(eh!==lastEmoji){hd.querySelector('.emo').innerHTML=eh;lastEmoji=eh}
}
function sync(){
 const chats=!!S.me&&S.tab==='chats';
 document.body.classList.toggle('tgchats',chats);
 if(!available()&&(open||drag))setOpen(false);
 if(chats)draw();reveal();
}
setInterval(sync,700);queueMicrotask(sync);
new MutationObserver(sync).observe(side,{attributes:true,attributeFilter:['class','data-lmwinter-tab']});
list.addEventListener('scroll',()=>{
 if(open&&list.scrollTop>1)setOpen(false);
 reveal();
},{passive:true});
list.addEventListener('wheel',e=>{
 if(!available()||Math.abs(e.deltaX)>Math.abs(e.deltaY))return;
 if(e.deltaY>0){acc=0;if(open)setOpen(false);return}
 if(open||list.scrollTop>1)return;
 if(e.timeStamp-lastWheel>240)acc=0;
 lastWheel=e.timeStamp;acc-=e.deltaY*(e.deltaMode===1?16:e.deltaMode===2?list.clientHeight:1);
 if(acc>=60)setOpen(true);
},{passive:true});
list.addEventListener('touchstart',e=>{
 if(drag)setOpen(false);
 if(!available()||open||list.scrollTop>1||e.touches.length!==1)return;
 const t=e.touches[0];drag={x:t.clientX,y:t.clientY,progress:0};
},{passive:true});
list.addEventListener('touchmove',e=>{
 if(!drag)return;
 const t=e.touches[0],x=Math.abs(t.clientX-drag.x),y=t.clientY-drag.y;
 if(e.touches.length!==1||y< -6||(x>10&&x>Math.abs(y))||list.scrollTop>2){setOpen(false);return}
 if(y<3&&!drag.progress)return;
 drag.progress=Math.max(0,Math.min(1,y/58));
 if(!rail.classList.contains('dragging')){
  const html=storiesBar(true);if(lastBar!==html){rail.innerHTML=html;lastBar=html}
  rail.classList.add('dragging');
 }
 rail.style.setProperty('--spread',String(drag.progress));
},{passive:true});
list.addEventListener('touchend',()=>{if(drag)setOpen(drag.progress>=.62)},{passive:true});
list.addEventListener('touchcancel',()=>{if(drag)setOpen(false)},{passive:true});
})();
