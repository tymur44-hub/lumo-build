"""Install web UI into an exported app13 bundle. All edits refer to original offsets."""
import sys,hashlib
from pathlib import Path
src=Path(sys.argv[1]).read_text()
preview_guards=[
 ("window.addEventListener('contextmenu',e=>{const row=rowOf(e.target);","window.addEventListener('contextmenu',e=>{if(document.querySelector('#side.gl-edit'))return;const row=rowOf(e.target);"),
 ("window.addEventListener('keydown',e=>{if(shown&&e.key==='Escape')","window.addEventListener('keydown',e=>{if(document.querySelector('#side.gl-edit'))return;if(shown&&e.key==='Escape')")
]
story_edits=[('ta.value=postLink;', 'ta.value="";if(postLink)lmGlass.mountPost(ed,postLink);'), ('const m=Object.assign({},meta,payload._lmStoryMeta', 'const m=Object.assign({},meta,postLink?{repost:postLink.src}:{},payload._lmStoryMeta'), ('ctx.drawImage(im,(w-iw)/2,(h-ih)/2,iw,ih);ctx.filter=', "ctx.drawImage(pv.querySelector('.gl-card')||im,(w-iw)/2,(h-ih)/2,iw,ih);ctx.filter="), ('if(!im.naturalWidth)return blob;const w=1080,', 'if(!im.naturalWidth)await im.decode();const w=1080,'), ('if(!moved){ setPause(false); if(e.clientX<innerWidth/3)', 'if(!moved){if(lmGlass.hitPost(d,I(),e,setPause,close))return; setPause(false); if(e.clientX<innerWidth/3)'), ("vid=d.querySelector('.stmedia video');", "d.querySelectorAll('.sthead .av,.sthn').forEach(el=>{el.onclick=()=>{close();lmGlass.profile(g.uid)}});vid=d.querySelector('.stmedia video');"), ('const mo=new MutationObserver(()=>{ if(!document.body.contains(ov)){ mo.disconnect(); setPause(false);', "ov?.querySelectorAll('.bllist .row').forEach((el,i)=>el.onclick=()=>{cl();close();lmGlass.profile(L[i].user_id)});const mo=new MutationObserver(()=>{ if(!document.body.contains(ov)){ mo.disconnect(); setPause(false);")]
peer_edits=[('function openStories(uid){ const order', 'function openStories(uid,focusId){ const order'), ('ii=startIdx(G());\n  const close=', 'ii=startIdx(G());if(focusId){const index=G().items.findIndex(x=>x.id===focusId);if(index>=0)ii=index}\n  const close='), ('${replyHtml(m)}<span class="txt">${richText(m.body,!!(cur()&&cur().peer_bot))}', '${replyHtml(m)}${lmGlass.storyLabel(meta)}<span class="txt">${richText(lmGlass.storyText(m),!!(cur()&&cur().peer_bot))}'), ("      const {error:e2}=await sendRow(cid,{kind:'text',body:'\\u21a9\\ufe0f Ответ на историю'+(s.caption?' \\u00ab'+s.caption.slice(0,60)+'\\u00bb':'')+':\\n'+t,meta:{story:{id:s.id,kind:s.kind,url:s.media_url}}}); if(e2) throw e2;", "      const {error:e2}=await sendRow(cid,{kind:'text',body:t,meta:{story:{id:s.id,kind:s.kind,owner:s.user_id,mode:'reply'}}}); if(e2) throw e2;"), ("root.classList.add('lmpf-root','lmpf-profile-view');const state={uid,owner,tab:oldTab||'posts'", "root.classList.add('lmpf-root','lmpf-profile-view');root.classList.toggle('gl-peer',!mine);const state={uid,owner,tab:oldTab||(!mine&&c?'media':'posts')"), (" hero.append(portrait);const title=E('h2','',name);title.insertAdjacentHTML('beforeend',pMark(p));hero.append(title);", " if(!mine&&av&&!p.profile_bg){const cover=E('div','gl-landscape');cover.style.backgroundImage='url('+JSON.stringify(av)+')';hero.append(cover)}\n hero.append(portrait);const title=E('h2','',name);title.insertAdjacentHTML('beforeend',pMark(p));hero.append(title);"), (" else if(!bot)right.append(glyph('edit',guard(()=>renameDlg(uid)),'Изменить контакт'));", " else {if(p.username)right.append(glyph('qr',guard(()=>showUserQr(p)),'QR-код'));right.append(glyph('more',guard(openMore),'Ещё'))}"), (" if(!mine){const actions=E('div','lmpf-actions');actions.append(action('chat','чат',()=>openChatFor()));if(!bot&&!blocked){actions.append(action('phone','звонок',()=>openChatFor(false)),action('video','видео',()=>openChatFor(true)),action('gift','подарок',guard(()=>gift(uid))))}actions.append(action('more','ещё',guard(openMore)));hero.append(actions);if(blocked)hero.append(E('p','lmpf-note',c?peerState(c)?.t||'Действия ограничены':p.banned?'Аккаунт заблокирован':'Действия ограничены'))}", " if(!mine){const actions=E('div','lmpf-actions');actions.append(action('chat','Написать',()=>openChatFor()));if(!bot&&!blocked){actions.append(action('phone','Звонок',()=>openChatFor(false)),action('video','Видео',()=>openChatFor(true)),action('gift','Подарок',guard(()=>gift(uid))))}hero.append(actions);if(blocked)hero.append(E('p','lmpf-note',c?peerState(c)?.t||'Действия ограничены':p.banned?'Аккаунт заблокирован':'Действия ограничены'))}"), (" if(p.username){const qr=glyph('qr',guard(()=>mine?showMyQr():showUserQr(p)),'QR-код');card.append(row('имя пользователя','@'+p.username,guard(()=>copy('@'+p.username)),qr,true))}", " if(p.username){const qr=glyph('qr',guard(()=>mine?showMyQr():showUserQr(p)),'QR-код');card.append(row('Имя пользователя','@'+p.username,guard(()=>copy('@'+p.username)),mine?qr:glyph('copy',guard(()=>copy('@'+p.username)),'Копировать'),true))}"), ('phone.hidden=true;card.prepend(phone)', 'phone.hidden=true;card.append(phone)'), ("if(p.bio)card.append(row('о себе',p.bio));", "if(p.bio)card.prepend(row('О себе',p.bio));"), ("phone.replaceWith(row('мобильный',n,guard(e=>phoneMenu(n,e)),null,true))", "phone.replaceWith(row('Телефон',n,guard(e=>phoneMenu(n,e)),glyph('phone',guard(e=>phoneMenu(n,e)),'Позвонить'),false))"), (" if(p.channel_id){const ch=E('div','lmpf-row');ch.innerHTML=chanCard(p);card.append(ch)}inner.append(card);", " if(p.channel_id){const ch=E('div','lmpf-row');ch.innerHTML=chanCard(p);card.append(ch)}inner.append(card);\n if(!mine&&c){\n  const mute=B('',async()=>{\n   if(!active()||mute.disabled)return;\n   mute.disabled=true;\n   try{const v=!c.muted;const {error}=await sb.from('lm_members').update({muted:v}).eq('chat_id',c.chat_id).eq('user_id',owner);\n    if(error)throw error;\n    if(owner!==S.me?.id)return;c.muted=v;mute.setAttribute('aria-checked',String(!v));renderList()\n   }catch{toast('Не удалось изменить уведомления')}finally{mute.disabled=false}\n  },'gl-mute');mute.setAttribute('role','switch');mute.setAttribute('aria-checked',String(!c.muted));mute.innerHTML=ic('bell');mute.append('Уведомления',E('i'));inner.append(mute)\n }"), (" const names=[['posts','Публикации'],['gifts','Подарки'],...(c?[['media','Медиа'],['files','Файлы'],['voice','Голосовые'],['links','Ссылки']]:[])].filter(([k])=>!bot||!['posts','gifts'].includes(k));", " const names=[['posts','Публикации'],['gifts','Подарки'],...(c?[['media','Медиа'],['files','Файлы'],['voice','Голосовые'],['links','Ссылки']]:[])].filter(([k])=>!bot||!['posts','gifts'].includes(k));if(!mine&&c)names.sort((a,b)=>['media','files','links','voice','posts','gifts'].indexOf(a[0])-['media','files','links','voice','posts','gifts'].indexOf(b[0]));")]
peer_edits.append(('if(window.tgDecor)try{window.tgDecor(hero,p,mine)}catch{}','if(window.tgDecor)try{window.tgDecor(hero,p,mine)}catch{}lmGlass.profileInk(hero,nav);'))
def upgrade(s):
 a=s.index('/* ===== TG2:')
 b=s.index('/* ===== TG3:',a)
 s=s[:a]+Path(__file__).with_name('chat-header.js').read_text().rstrip()+"\n\n"+s[b:]
 s=s.replace("function storiesBar(){ if(S.q||S.folder!=='all'||!S.me)", "function storiesBar(header=false){ if(!header||S.q||!S.me)",1)
 s=s.replace('<span class="stnm">Моя история</span>', '<span class="stnm">Мои истории</span>',1)
 for a,b in story_edits+peer_edits:
  if b in s: continue
  assert s.count(a)==1,(a,s.count(a))
  s=s.replace(a,b,1)
 return s
if 'const lmGlass =' in src:
 a=src.index('// Lumo Web • glass and shared mobile actions')
 b=src.index("boot().catch(e=>console.error('Lumo boot',e));",a)
 s=src[:a]+Path(__file__).with_name('glass.js').read_text()+"\n"+src[b:]
 if 'lmGlass.profileLink();' not in s:
  s=s.replace("const h=location.hash.match(/^#@", "lmGlass.profileLink();const h=location.hash.match(/^#@",1)
 for a,b in preview_guards:s=s.replace(a,b,1)
 s=upgrade(s);Path(sys.argv[2]).write_text(s)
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
edit("g.textAlign='center';g.fillStyle='#14163a';","""g.save();g.translate(x+side/2,y+side/2);const size=side*.16;g.fillStyle='white';g.fillRect(-size*.56,-size*.56,size*1.12,size*1.12);g.fillStyle=gr;g.fillRect(-size/2,-size/2,size,size);g.fillStyle='white';g.beginPath();g.ellipse(0,0,size*.35,size*.31,0,0,Math.PI*2);g.fill();g.beginPath();g.moveTo(-size*.22,0);g.lineTo(-size*.34,size*.34);g.lineTo(0,size*.23);g.fill();g.fillStyle=gr;for(let i=-1;i<=1;i++){g.beginPath();g.arc(i*size*.16,0,size*.046,0,Math.PI*2);g.fill()}g.restore();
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
edit('${channelPost?lmChannelFooterHtml(m):reactsHtml(m)}</div></div>', '''${channelPost?lmChannelFooterHtml(m):reactsHtml(m)}</div>${channelPost&&!m.deleted&&m.id>0&&!c.protected?'<button class="gl-post" aria-label="Поделиться постом">'+ic('fwd')+'</button>':''}</div>''')
edit("function tgAddStory(selectedFile){","function tgAddStory(selectedFile,postLink=''){")
edit("const ta=ed.querySelector('textarea'); ta.oninput","const ta=ed.querySelector('textarea');ta.value=postLink; ta.oninput","function tgAddStory")
edit("const originalAdd=addStory;addStory=function(){","const originalAdd=addStory;addStory=function(file,link){if(file instanceof File)return originalAdd(file,link);")
edit("if(h) openByUsername(h[1]);","if(h) openByUsername(h[1],lmGlass.postId());")
edit("if(h&&S.me) openByUsername(h[1]);","if(h&&S.me) openByUsername(h[1],lmGlass.postId());else if(S.me&&location.hash.startsWith('#c='))lmGlass.openPost(location.hash.slice(3).split('/')[0],lmGlass.postId());")
edit("if(hc){ try{","if(hc){ const post=lmGlass.postId();try{")
edit("openChat(hc[1]);","lmGlass.openPost(hc[1],post);")
edit("async function openByUsername(u){","async function openByUsername(u,post){")
edit("if(c) return openChat(r.id); joinPrompt(r.id,r.kind,r.name);","if(c) return lmGlass.openPost(r.id,post); joinPrompt(r.id,r.kind,r.name,post);")
edit("function joinPrompt(id,kind,name){","function joinPrompt(id,kind,name,post){")
edit("await loadChats(); openChat(id);","await loadChats();lmGlass.openPost(id,post);","function joinPrompt")
edit('const h=location.hash.match(/^#@','lmGlass.profileLink();const h=location.hash.match(/^#@')
for a,b in preview_guards:edit(a,b)
s=src;last=len(src)
for a,b,new in sorted(changes,reverse=True):
 assert b<=last,(a,b,last,src[a:a+60])
 s=s[:a]+new+s[b:];last=a
s=upgrade(s);Path(sys.argv[2]).write_text(s)
