"""Install web UI into an exported app13 bundle. All edits refer to original offsets."""
import sys,hashlib
from pathlib import Path
src=Path(sys.argv[1]).read_text()
if 'const lmGlass =' in src:
 Path(sys.argv[2]).write_text(src)
 sys.exit()
changes=[]
def edit(old,new,after='',end=None):
 a=src.index(old,src.index(after));b=a+len(old) if not end else src.index(end,a+len(old))
 changes.append((a,b,new))
def block(a,b,s):edit(a,s,end=b)
edit("boot().catch(e=>console.error('Lumo boot',e));",Path(__file__).with_name('glass.js').read_text()+"\nboot().catch(e=>console.error('Lumo boot',e));")
block('function forwardMsg(m){','/* lightbox */',"""function forwardMsg(m){return forwardMany(Array.isArray(m)?m:[m])}
function forwardMany(list){return lmGlass.picker(list)}
""")
block('function lightbox(url,isVid){',"document.addEventListener('keydown',e=>{ if(e.key==='Escape'){ $('#lightbox')",'''function lightbox(url,isVid,source,chat=cur()){
 if(isVid)return videoPlayer(url);
 stopPlaying();
 const m=source||(S.msgs.get(chat?.chat_id)||[]).find(x=>x.kind==='image'&&x.media_url===url);
 lmGlass.view(url,m,false,chat)
}
''')
edit("lightbox(u,m.kind==='video')","lightbox(u,m.kind==='video',m,c)")
edit("window.open(u,'_blank','noopener')","lmGlass.browser(u)","const kbu=t.closest('[data-kburl]')")
edit("const phoneMenu=(n,e)=>{state.menuAnchor=e?.currentTarget;profileMenu('Номер телефона',[","""const phoneMenu=(n,e)=>{state.menuAnchor=e?.currentTarget;profileMenu('Номер телефона',[
 ...(!bot&&!blocked?[['phone','Позвонить в Люмо',()=>openChatFor(false)]]:[]),
 ['dl','Сохранить контакт и ссылку',()=>lmGlass.contact(name,n,p.username)],""")
edit("presence:{key:S.me.id}","presence:{key:S.me.id,enabled:true}")
edit("if(st==='SUBSCRIBED') await presChan.track","if(st==='SUBSCRIBED'&&!document.hidden) await presChan.track")
edit('},450);','},185);',"lpT=setTimeout(")
edit("let lpT=null, lpXY=null;", """let lpT=null, lpXY=null;
$('#mw').addEventListener('touchcancel',()=>{clearTimeout(lpT);lpT=null});
$('#mw').addEventListener('touchstart',e=>{clearTimeout(lpT);lpT=null},{passive:true});""")
edit("if(!m) return; const t=e.touches[0]; lpXY", "if(!m||e.touches.length!==1) return; const t=e.touches[0]; lpXY")
edit("document.body.appendChild(d);","""document.body.appendChild(d);
if(c.type!=='private'){
 const gated=acts.map((a,i)=>['copy','fwd','dl'].includes(a[0])?d.querySelector('[data-a="'+i+'"]'):null).filter(Boolean);
 gated.forEach(b=>b.disabled=true);
 lmGlass.allowed(c).then(ok=>gated.forEach(b=>{if(ok)b.disabled=false;else b.remove()}))
}""","function msgMenu(")
edit("if(shown){swallow=false;return}", "if(document.querySelector('#side.gl-edit')||shown){swallow=false;return}")
edit("open(p)},420)","open(p)},285)")
edit("if(k==='new'||k==='ed')","if(k==='ed')return lmGlass.edit();if(k==='new')")
edit('data-h="ed">Изм.</button>','data-h="ed">Изменить</button>')
edit("gClose.id='lmsrch-close';","gClose.id='lmsrch-close';gClose.addEventListener('pointerdown',e=>{e.preventDefault();e.stopPropagation()});")
block("async function lxChanTip(id){","document.addEventListener('click',e=>{ const t=e.target.closest&&e.target.closest('[data-lxr]')","""function lxChanTip(id){
 const c=cur(),m=findMsg(id);if(!c||lmWebSystemOfficial(c)||!m||m.deleted||!m.sender_id)return;
 lxSend(m.sender_id,id)
}
""")
edit("if(!me||!uid||uid===me)return;","if(!me||!uid||(!msgId&&uid===me))return;","function transfer({uid,msgId")
edit("const screen=open('Перевод люменов',","const message=msgId?findMsg(msgId):null;const screen=open(msgId?'Реакция люменами':'Перевод люменов',")
edit("const name=nm(uid)||'Получатель';","const name=msgId&&cur()?.type==='channel'?chatName(cur()):nm(uid)||'Получатель';","function transfer({uid,msgId")
edit("done?'Готово':'Перевод люменов'","done?'Готово':msgId?'Реакция люменами':'Перевод люменов'")
edit("let err=el('p','lm-error',error),go=button('lm-primary',step===1?'Подтвердить перевод'", """if(msgId){const preview=el('p','lm-subtitle',(message?.body||'Реакция на сообщение').slice(0,120));stage.append(preview)}
      let err=el('p','lm-error',error),go=button('lm-primary',step===1?(msgId?'Отправить реакцию · '+amount+' лм':'Подтвердить перевод')""")
edit("for(const n of [10,50,100,250,500])","for(const n of (msgId?[1,5,10,50,100]:[10,50,100,250,500]))","function transfer({uid,msgId")
for s,t in [('СУММА ПЕРЕВОДА','РЕАКЦИЯ В ЛЮМЕНАХ'),('Лимит за перевод','Лимит реакции'),('Сумма перевода','Размер реакции'),('Проверьте данные перед отправкой','Подтвердите реакцию на сообщение')]:
 edit(repr(s),"msgId?"+repr(t)+":"+repr(s),"function transfer({uid,msgId")
edit("row('Сумма перевода',","row(msgId?'Реакция':'Сумма перевода',","function transfer({uid,msgId")
block("    const flip=card.onclick;card.onclick=e=>{flip(e);jewel.hidden=","    const buttons=el('div','lmw-actions');","    lmGlass.rotate(card,jewel);\n")
block("const turn=()=>{const flipped=card.classList.toggle('is-reverse')","bc.prepend(card);","")
edit("async function myQr(){\n    const me=S.me;","async function myQr(peer){\n    const other=!!peer?.username&&peer.id!==S.me?.id;const me=other?peer:S.me;")
edit("let prefs={bg:0,emoji:'😘'};try{","let prefs=other?{bg:BG[me.profile_bg]?me.profile_bg:0,emoji:'✨'}:{bg:0,emoji:'😘'};if(!other)try{")
edit("o.setAttribute('aria-label','Мой QR-код')","o.setAttribute('aria-label',other?'QR-код @'+me.username:'Мой QR-код')")
edit("o.style.background=gradient(state.bg);","o.style.background=gradient(state.bg);code.style.setProperty('--gl-logo',gradient(state.bg));")
edit("),group,glass('Скопировать ссылку'", "),...(other?[]:[group]),glass('Скопировать ссылку'")
edit("</svg>'}catch{if(o.isConnected)code.textContent","</svg><span class=\"gl-logo\" aria-hidden=\"true\"></span>'}catch{if(o.isConnected)code.textContent")
edit("g.textAlign='center';g.fillStyle='#14163a';","""g.save();g.translate(x+side/2,y+side/2);const size=side*.16;g.fillStyle='white';g.fillRect(-size*.56,-size*.56,size*1.12,size*1.12);g.fillStyle=gr;g.fillRect(-size/2,-size/2,size,size);g.strokeStyle='white';g.lineWidth=size*.12;g.beginPath();g.moveTo(-size*.2,-size*.29);g.lineTo(-size*.2,size*.2);g.lineTo(size*.25,size*.2);g.stroke();g.restore();
        g.textAlign='center';g.fillStyle='#14163a';""","async function myQr(")
edit("showMyQr=myQr;","showMyQr=()=>myQr();showUserQr=p=>p?.username?myQr(p):toast('Нет имени пользователя');")
edit('return o; })();',"""for(let r=240;r<Math.min(1320,Math.max(screen.width,screen.height)*.58+65);r+=52){
 const count=Math.floor(r/10);for(let i=0;i<count;i++){const a=i/count*Math.PI*2+r*.04;
 const y=Math.sin(a)*r*.82;if(Math.abs(y)<240+r*.15)o.push([Math.cos(a)*r,y,16,.22])}}
 return o; })();""","const DOTS=(()=>{ const o=[];")
edit("$('#recHint').style.transform=`translateX","""if(R.kind==='voice'){btn.style.setProperty('--gl-drag',Math.max(-67,Math.min(0,dy*.78))+'px');btn.style.setProperty('--gl-zoom',String(1+Math.min(1,Math.abs(dy)/80)*.2))}
$('#recHint').style.transform=`translateX""")
edit("R.locked=true; $('#lockic')","R.locked=true; lmGlass.resetDrag(); $('#lockic')")
edit("btn.classList.remove('rec'); updateComposer();","btn.classList.remove('rec');lmGlass.resetDrag();updateComposer();")
block("if(e.type==='touchcancel'&&pressed&&R.on&&!R.locked)",'recUp(); };',"if(e.type==='touchcancel')return lmGlass.cancel(); ")
edit("if(e.pointerType==='touch') return; if(pressed&&R.on&&!R.locked){ pressed=false; downXY=null; lockRec(); } else recUp();","if(e.pointerType!=='touch')lmGlass.cancel();")
edit("${R.locked?`<button id=\"vnX\">${ic('trash')}</button>`:''}","<button id=\"vnX\" aria-label=\"Удалить\">${ic('trash')}</button>")
edit("if(R.locked){ $('#vnX').onclick=()=>stopRec(false);","$('#vnX').onclick=()=>{pressed=false;stopRec(false)};if(R.locked){")
edit("function callUI(){","function callUI(){queueMicrotask(()=>lmGlass.meter());")
edit("if(document.hidden||!document.hasFocus()){","""if(innerWidth>800&&!document.hidden&&m.chat_id!==S.cur){
 lmGlass.notify(title,text,()=>{setTab('chats');openChat(m.chat_id)});return
}
if(document.hidden||!document.hasFocus()){""","function notify(m){")
s=src;last=len(src)
for a,b,new in sorted(changes,reverse=True):
 assert b<=last,(a,b,last,src[a:a+60])
 s=s[:a]+new+s[b:];last=a
Path(sys.argv[2]).write_text(s)
