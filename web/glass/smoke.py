from playwright.sync_api import sync_playwright
from pathlib import Path
import json
from io import BytesIO
s=Path("new.js").read_text().replace("boot().catch(e=>console.error('Lumo boot',e));","""window.test={ST,openStories,S,lmGlass,msgHtml,forwardMsg,showMyQr,showUserQr,lightbox,msgMenu,renderList,headStatus,callUI};window.readWrites=0;window.sent=[];window.tgUpP=async blob=>window.pictureURL=URL.createObjectURL(blob);const oldJump=jumpTo;jumpTo=async id=>{window.jumpResult=id;await oldJump(id)};insertMsg=async(...args)=>{sent.push(args);return true}; sb={channel(){return {on(){return this},subscribe(){return this},track(){},send(){}}},removeChannel(){},rpc:async(n,p)=>{if(n==="lm_story_add3")window.postData=p;return {data:[]}},from:()=>({update(){window.readWrites++;return this},select(){return this},eq(){return this},order(){return this},single:async()=>({data:{protected:false}}),limit:async()=>({data:[]})})};""")
with sync_playwright() as pw:
 b=pw.chromium.launch(channel='chrome',args=['--no-sandbox'])
 for w,h in [(375,740),(820,1024),(1366,800)]:
  p=b.new_page(viewport=dict(width=w,height=h),has_touch=w<900)
  errors=[]
  p.on('pageerror',lambda e: (print('PageError',str(e)[:170]),errors.append(str(e)[:170])))
  p.route('**/*',lambda r:r.fulfill(body='<html><head><meta charset="utf-8"></head><body></body></html>',content_type='text/html'))
  p.goto('https://lumomess.ru')
  p.add_script_tag(content=s)
  assert p.evaluate("typeof window.liveOnce?.bridge==='function' && typeof window.onceLoadLK==='function' && typeof window.tgLkApi==='function'")
  print(w,errors,p.evaluate("typeof test"))
  p.evaluate("""()=>{const {S}=test;S.me={id:'me',name:'Александр',username:'alex'};S.tab='chats';S.cur='a';S.chats=['a','b','c'].map((id,i)=>({chat_id:id,type:'private',peer_id:'user'+id,peer_name:['Аника','Инна','Дмитрий'][i],peer_color:1,unread:0}));S.chatMap=new Map(S.chats.map(c=>[c.chat_id,c]));S.chats.forEach(c=>S.profiles.set(c.peer_id,{id:c.peer_id,name:c.peer_name}));S.msgs.set('a',[{id:13,chat_id:'a',kind:'image',sender_id:'usera',body:'Привет!',media_url:'https://example.org/a.jpg'}]); for(const i of ['splash','auth'])document.getElementById(i).remove();document.getElementById('app').classList.remove('hidden');test.renderList();test.forwardMsg(S.msgs.get('a')[0])}""")
  p.set_default_timeout(3500)
  p.screenshot(path=f'start{w}.png')
  p.locator('.gl-pick').first.click();p.locator('.gl-find input').fill('инн');p.locator('.gl-pick').first.click()
  assert p.locator('.gl-chip').count()==2
  p.screenshot(path=f'pick{w}.png')
  p.locator('.gl-chip').first.click();p.locator('.gl-send').click()
  assert p.evaluate("sent.length===1 && sent[0][1]==='b'")
  p.evaluate("test.lightbox('https://example.org/a.jpg',false)")
  p.locator('.gl-view [aria-label="Переслать в Люмо"]').click()
  p.keyboard.press('Escape');p.keyboard.press('Escape')
  p.evaluate("test.lmGlass.browser('https://example.org')")
  p.locator('.gl-view [aria-label="Отправить ссылку в Люмо"]').click()
  p.locator('.gl-pick').first.click();p.locator('.gl-send').click()
  assert p.evaluate("sent[1][0].body==='https://example.org/'")
  p.keyboard.press('Escape')
  p.evaluate("test.msgMenu(13,300,700)")
  print(p.locator('#cmenu').bounding_box(),errors)
  p.keyboard.press('Escape')
  p.evaluate("""()=>{const {S}=test;S.chats[2].pinned=true;S.chats[1].unread=2;S.chats[1].last_at='2026-12-10T12:00:00Z';test.renderList()}""")
  toggle=p.locator('#tghead [data-h="ed"]')
  def press(x):
   if w<900:x.tap()
   else:x.click()
  row=p.locator('#list [data-chat="b"]')
  pinned=p.locator('#list [data-pin="c"]')
  dock=p.locator('.gl-batch')
  def chat_y():
   return p.wait_for_function("""()=>{const r=document.querySelector('#list [data-chat="b"]')?.getBoundingClientRect();return r?.height?{y:r.y}:null}""").json_value()['y']
  before=chat_y()
  press(toggle)
  assert toggle.inner_text()=='Готово'
  assert dock.locator('[data-action=read]').inner_text()=='Прочитать все'
  assert dock.locator('[data-action=delete]').is_disabled()
  press(row);press(pinned)
  assert p.locator('#list [aria-checked=true]').count()==2
  assert p.evaluate("test.S.cur==='a'")
  assert abs(before-chat_y())<2
  p.wait_for_timeout(330)
  p.screenshot(path=f'edit{w}.png')
  assert p.evaluate('''()=>{const title=document.querySelector('#list .ncard:not(.tgl) .tx b');return !title||title.scrollWidth<=title.clientWidth}''')
  assert p.evaluate('''()=>{const b=document.querySelector('.gl-batch');return b.scrollWidth<=b.clientWidth}''')
  assert dock.bounding_box()['y']>h*.7
  assert p.evaluate("document.querySelector('.gl-batch').getBoundingClientRect().right<=document.querySelector('#side').getBoundingClientRect().right-7")
  assert p.evaluate("getComputedStyle(document.querySelector('#list [data-chat] .av')).translate.startsWith('34px')")
  assert p.evaluate("getComputedStyle(document.querySelector('#list [data-chat] .nm')).translate.startsWith('34px')")
  p.locator('#list [data-chat="a"]').click(button='right')
  assert not p.locator('.lmpeekPress,.lmpeek').count()
  assert p.locator('#side.gl-edit').count()==1
  press(dock.locator('[data-action=delete]'))
  press(p.locator('.ov [data-b="0"]'))
  assert p.locator('#list [aria-checked=true]').count()==2
  press(pinned);press(dock.locator('[data-action=archive]'))
  assert p.evaluate("JSON.parse(localStorage.getItem('lm_web_org_v1:me')).archived.join()==='b'")
  press(p.locator('#folders [data-f=archive]'))
  press(toggle);press(row)
  assert dock.locator('[data-action=archive]').inner_text()=='Вернуть'
  press(dock.locator('[data-action=archive]'))
  press(p.locator('#folders [data-f=all]'))
  press(toggle);press(dock.locator('[data-action=read]'))
  assert p.evaluate("test.S.chats[1].unread===0 && window.readWrites===1")
  press(toggle);press(toggle)
  assert toggle.inner_text()=='Изменить'
  assert not p.locator('#side.gl-edit').count()
  assert not p.locator('#list [aria-checked]').count()
  p.emulate_media(reduced_motion='reduce')
  press(toggle)
  assert p.evaluate("getComputedStyle(document.querySelector('.gl-batch')).transitionDuration==='0s'")
  row.focus();p.keyboard.press('Space')
  assert row.get_attribute('aria-checked')=='true'
  p.evaluate('test.renderList()')
  assert row.get_attribute('aria-checked')=='true'
  row.focus();p.keyboard.press('Enter')
  assert row.get_attribute('aria-checked')=='false'
  p.keyboard.press('Escape')
  assert not p.locator('#side.gl-edit').count()
  p.emulate_media(reduced_motion='no-preference')
  p.evaluate('''()=>{const {S,ST}=test;window.oldStories=new Map(ST.by);for(const uid of ['b','c'])ST.by.set(uid,{uid,name:uid,unseen:true,items:[]});const pad=document.createElement('div');pad.id='extraRows';pad.style.height='1800px';document.querySelector('#list').append(pad)}''')
  p.wait_for_function("document.querySelectorAll('#tghead .stk>i').length===3")
  story=p.locator('#tghead .toggle')
  press(story)
  p.wait_for_timeout(410)
  assert story.get_attribute('aria-expanded')=='true'
  assert p.locator('#lmStories .stit .stnm').first.inner_text()=='Мои истории'
  assert p.locator('#list .stbar').count()==0
  assert p.evaluate('''()=>{const box=s=>document.querySelector(s).getBoundingClientRect();return box('#tghead').bottom<=box('#lmStories').top+1&&box('#lmStories').bottom<=box('#qbox').top+1&&box('#tghead').right<=box('#side').right+1}''')
  p.screenshot(path=f'stories{w}.png')
  p.evaluate("document.querySelector('#list').scrollTop=31")
  p.wait_for_function("Math.abs(document.querySelector('#qbox').getBoundingClientRect().height-31)<2")
  p.evaluate("document.querySelector('#list').scrollTop=166")
  p.wait_for_function("document.querySelector('#qbox').getBoundingClientRect().height===0")
  assert story.get_attribute('aria-expanded')=='false'
  p.evaluate("document.querySelector('#list').scrollTop=0")
  p.wait_for_function("document.querySelector('#qbox').getBoundingClientRect().height>58")
  p.evaluate('''()=>{const l=document.querySelector('#list');for(const [type,y] of [['touchstart',70],['touchmove',116],['touchend',0]]){const e=new Event(type);Object.defineProperty(e,'touches',{value:y?[{clientX:80,clientY:y}]:[]});l.dispatchEvent(e)}}''')
  assert story.get_attribute('aria-expanded')=='true'
  press(story)
  p.evaluate('''()=>{test.ST.by.clear();for(const [k,v] of oldStories)test.ST.by.set(k,v);document.querySelector('#extraRows')?.remove()}''')
  print('Stories and search passed',w)
  p.evaluate("document.querySelector('#list').dispatchEvent(new WheelEvent('wheel',{deltaY:-85}))")
  assert story.get_attribute('aria-expanded')=='true'
  p.locator('#q').focus()
  p.locator('#lmsrch-close').wait_for(state='visible')
  assert not p.locator('#lmStories').is_visible()
  assert p.locator('#q').is_visible()
  p.locator('#lmsrch-close').click()
  assert story.get_attribute('aria-expanded')=='false'
  assert not p.locator('#lmsrch-close').is_visible()
  p.evaluate("""()=>{const {S}=test;S.cur='news';S.chatMap.set('news',{chat_id:'news',type:'channel',title:'Казань',username:'city',is_public:true});const m={id:88,chat_id:'news',kind:'text',sender_id:'u',body:'Зима',meta:{},created_at:new Date().toISOString()};m.meta.album='trip';m.kind='image';m.media_url='https://example.org/a.jpg';S.msgs.set('news',[{...m,id:87,body:null},m]);document.querySelector('#mw').innerHTML=test.msgHtml(m);document.querySelector('.gl-post').click()}""")
  p.locator('.gl-grid').wait_for()
  assert p.locator('.gl-bar [aria-label="Поделиться ссылкой"] svg path').count()==1
  assert p.locator('.gl-send').inner_text()=='Скопировать ссылку'
  assert p.locator('.gl-grid').get_by_text('Репост в истории').count()==1 and p.locator('.gl-grid').get_by_text('Избранное').count()==1
  p.locator('.gl-grid .gl-pick[aria-pressed]').nth(0).click()
  p.locator('.gl-grid .gl-pick[aria-pressed]').nth(1).click()
  p.locator('.gl-grid .gl-pick[aria-pressed]').nth(0).click()
  p.locator('.gl-grid .gl-pick[aria-pressed]').nth(1).click()
  assert p.locator('.gl-send').inner_text()=='Скопировать ссылку'
  assert not p.locator('.gl-caption').is_visible()
  p.locator('.gl-grid .gl-pick[aria-pressed]').nth(0).click()
  p.locator('.gl-grid .gl-pick[aria-pressed]').nth(1).click()
  p.locator('.gl-caption').fill('Посмотри')
  p.screenshot(path=f'post{w}.png')
  p.locator('.gl-send').click()
  p.wait_for_function('sent.length===8')
  assert p.evaluate("sent[2][0].forwarded_from==='Казань'&&sent[2][0].meta.album===sent[3][0].meta.album&&sent[2][0].meta.album!=='trip'&&sent[4][0].body==='Посмотри'&&sent[4][1]!==sent[7][1]")
  p.evaluate("""()=>{const {S}=test,c=S.chatMap.get('news'),m=S.msgs.get('news')[1];c.protected=true;
    if(test.msgHtml(m).includes('gl-post')) throw Error('protected');
    c.protected=false;
    if(test.msgHtml({...m,deleted:true}).includes('gl-post')) throw Error('deleted');
    Object.defineProperty(navigator,'clipboard',{value:{writeText:async value=>{window.copied=value}},configurable:true});
    localStorage.setItem('lm_web_org_v1:me',JSON.stringify({visits:{c:12,b:1}}));
    document.querySelector('.gl-post').click()}""")
  p.locator('.gl-grid').wait_for()
  assert 'Дмитрий' in p.locator('.gl-grid .gl-pick[aria-pressed]').first.inner_text()
  target=p.locator('.gl-grid .gl-pick[aria-pressed]').first
  target.locator('span').last.click()
  assert target.get_attribute('aria-pressed')=='true' and not p.locator('#lmpf-profile').count()
  target.locator('.av').click()
  assert target.get_attribute('aria-pressed')=='false'
  p.locator('.gl-send').click()
  assert p.evaluate("window.copied==='https://lumomess.ru/#@city/88'&&sent.length===8")
  p.evaluate("""()=>{const {S}=test;const image=document.createElement('canvas');image.width=image.height=200;
   const g=image.getContext('2d');g.fillStyle='#be5035';g.fillRect(0,0,200,200);
   for(const m of S.msgs.get('news'))m.media_url=image.toDataURL();document.querySelector('.gl-post').click()}""")
  p.locator('.gl-grid').get_by_text('Репост в истории').click()
  p.locator('#tgst .gl-card').wait_for(timeout=4000)
  assert p.locator('#tgst textarea').input_value()==''
  p.wait_for_timeout(450)
  box=p.locator('#tgst .gl-card').bounding_box()
  x,y=box['x']+box['width']/2,box['y']+box['height']/2
  p.mouse.move(x,y);p.mouse.down();p.mouse.move(x+18,y+28,steps=6);p.mouse.up()
  p.mouse.wheel(0,-50);p.wait_for_timeout(200)
  p.screenshot(path=f'repost{w}.png')
  p.locator('#tgst [data-k=n]').click()
  p.locator('#tgsh [data-k=p]').click()
  p.wait_for_function('!!window.postData',timeout=4000)
  assert p.evaluate("!postData.p_caption&&postData.p_meta.repost.message===88&&postData.p_meta.repost.chat==='news'&&postData.p_meta.repost.y>.5&&postData.p_meta.repost.w>.77")
  p.wait_for_timeout(600)
  p.evaluate("""()=>{test.ST.by.set('me',{uid:'me',name:'Александр',items:[{...postData,meta:postData.p_meta,media_url:window.pictureURL,id:4,kind:'image',created_at:new Date().toISOString()}]});test.openStories('me')}""")
  p.wait_for_timeout(350)
  rect=p.locator('#stv .stmedia img').bounding_box()
  p.mouse.click(rect['x']+rect['width']/2,rect['y']+rect['height']/2)
  p.locator('#stv .gl-source').click(timeout=2200)
  p.wait_for_function('window.jumpResult===88',timeout=3000)
  p.wait_for_timeout(350)
  p.evaluate("""()=>{const {S}=test;S.cur='a';document.querySelector('#chat').classList.remove('hidden');
   document.querySelector('#app').classList.add('inchat');
   const m={kind:'text',body:'↩️ Ответ на историю: Привет',meta:{story:{id:4}},id:44,sender_id:'usera',chat_id:'a',created_at:new Date().toISOString()};
   document.querySelector('#mw').innerHTML=[m,{...m,meta:{name:'Документ'.repeat(20)},id:45,kind:'file',body:null},{...m,id:46,meta:{},kind:'voice',body:null},{...m,id:47,kind:'video',body:null,meta:{},forwarded_from:'Александр'.repeat(8)}].map(x=>test.msgHtml(x)).join('');
  }""")
  p.wait_for_timeout(250)
  assert p.locator('#mw .gl-quote').count()==1
  assert 'Ответ на историю' not in p.locator('#mw').inner_text()
  assert p.evaluate("""()=>[...document.querySelectorAll('#mw .b :is(.ph,.voice,.file,.gl-quote,.meta)')].every(x=>{const a=x.getBoundingClientRect(),b=x.closest('.b').getBoundingClientRect();return a.right<=b.right+1&&a.left>=b.left-1})""")
  p.evaluate("""()=>{const {S}=test;Object.assign(S.profiles.get('usera'),{username:'anika',profile_bg:3,profile_music:{url:'https://example.org/song',title:'Трек',artist:'Автор'},verified:true,bio:'Люблю горы и плёночные фото'});window.lumoNativeProfile.open('usera',S.chats[0])}""")
  p.wait_for_timeout(440)
  assert p.locator('.gl-peer .lmpf-actions button').all_inner_texts()==['Написать','Звонок','Видео','Подарок']
  assert p.locator('.gl-peer .gl-mute').get_attribute('aria-checked')=='true'
  assert p.locator('.gl-peer [aria-label="QR-код"]').count()==1
  for bg,ink in [(3,'rgb(0, 0, 0)'),(11,'rgb(255, 255, 255)')]:
   if bg==11:
    p.evaluate("""()=>{test.S.profiles.get('usera').profile_bg=11;window.lumoNativeProfile.open('usera',test.S.chats[0])}""")
    p.wait_for_timeout(480)
   colors=p.locator('.gl-peer').last.evaluate("""e=>['.lmpf-nav .lmpf-btn svg','.lmpf-hero h2','.lmpf-status','.tgmus .tx span','.tgmus .wv','.lmpf-action:nth-child(2) svg','.lmpf-action:nth-child(3) span:last-child','.lmpf-action:nth-child(4)'].map(sel=>getComputedStyle(e.querySelector(sel)).color)""")
   print('Profile ink',w,bg,colors)
   assert all(c==ink for c in colors),colors
   assert p.locator('.gl-peer .lmpf-action').first.evaluate('e=>getComputedStyle(e).color')=='rgb(255, 255, 255)'
   p.screenshot(path=f'contrast-{w}-{bg}.png')
  p.screenshot(path=f'peer{w}.png')
  p.locator('.gl-peer [aria-label="Назад"]').first.click()
  p.wait_for_timeout(380)
  from reportlab.graphics.barcode import qrencoder as q
  qr=q.QRCode(4,q.QRErrorCorrectLevel.H);qr.addData('https://lumomess.ru/#@ann');qr.make()
  p.evaluate("""matrix=>{window.qrcode=()=>({addData(){},make(){},getModuleCount:()=>matrix.length,isDark:(r,c)=>matrix[r][c]});test.showUserQr({id:'ann',name:'Анна',username:'ann'})}""",qr.modules)
  p.wait_for_timeout(650)
  print('QR',p.locator('.gl-logo').count(),errors)
  assert p.locator('.gl-logo').count() and not p.locator('.lmqrGlassGroup').count()
  p.screenshot(path=f'qr{w}.png')
  assert p.locator('[aria-label="Поделиться QR-кодом"] svg path').count()==1
  assert not errors,errors
  p.close()
