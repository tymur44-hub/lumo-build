const {chromium}=require('playwright'),fs=require('node:fs'),assert=require('node:assert/strict');
const prod=fs.readFileSync(process.argv[2]||'live-reaction-patched.js','utf8');
const read=(a,b)=>{let i=prod.indexOf(a),j=prod.indexOf(b,i);assert(i>=0&&j>i,a);return prod.slice(i,j)};
(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROMIUM_EXECUTABLE||undefined,headless:true,args:['--no-sandbox']});
 const page=await browser.newPage({viewport:{width:390,height:844}});
 const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.route('https://fixture.lumo.test/',r=>r.fulfill({contentType:'text/html',body:'<!doctype html><html><head></head><body></body></html>'}));
 await page.goto('https://fixture.lumo.test/');
 await page.addScriptTag({content:read('(function(){if(window.__lumo)return;','if(!window.__lumoRun)')});
 await page.evaluate(()=>{
  document.querySelector('#splash')?.classList.add('hidden');document.querySelector('#auth')?.classList.add('hidden');document.querySelector('#app')?.classList.remove('hidden');document.querySelector('#app')?.classList.add('inchat');document.querySelector('#chat')?.classList.remove('hidden');document.querySelector('#empty')?.classList.add('hidden');
  window.c={type:'channel',title:'Lumo',color:1,chat_id:'channel'};window.S={me:{id:'me'},cur:'channel',profiles:new Map(),reacts:new Map(),members:new Map(),msgs:new Map()};window.COLORS=[1,2,3];
  window.cur=()=>c;window.lmWebSystemOfficial=c=>c?.official===true;
  window.esc=v=>String(v??'').replace(/[<>&"]/g,x=>({'<':'&lt;','>':'&gt;','&':'&amp;','"':'&quot;'})[x]);window.richText=v=>esc(v).replace(/\n/g,'<br>');window.fmtT=()=> '23:25';window.sameDay=()=>true;window.isOnlyEmoji=()=>false;window.kbHtml=()=>'';window.lsDot=()=>'';window.fmtDur=()=> '0:12';window.fmtSize=()=> '12 КБ';
  window.ic=n=>'<svg class="i" data-icon="'+n+'" viewBox="0 0 24 24"><circle cx="12" cy="12" r="8" fill="none" stroke="currentColor"/><circle cx="12" cy="12" r="2" fill="currentColor"/></svg>';
  window.gem=()=>'<svg viewBox="0 0 15 15" width="15" height="15"><path fill="#eab76d" d="M7.5 0 15 4 15 11 7.5 15 0 11 0 4Z"/></svg>';window.vShort=n=>String(n);
  window.metrics={tips:0,views:12};window.lumoChannelPostMetrics=id=>({...metrics,gem,vShort});
  window.messages=Array.from({length:8},(_,i)=>({id:i+1,sender_id:'sender',chat_id:'channel',kind:'text',body:('Публикация '+(i+1)+' · Lumo Premium\nПодписку теперь можно оформить в один шаг.\nОбновите приложение, чтобы увидеть новый раздел.\n').repeat(3),created_at:'2026-12-16T20:25:00Z',meta:{}}));
  S.msgs.set('channel',messages);window.findMsg=id=>messages.find(x=>x.id===id);window.avatar=()=>'<span class="av">Л</span>';window.$=q=>document.querySelector(q);
  window.restoreCalls=0;window.restoreMedia=()=>{restoreCalls++};window.renderCalls=0;
  window.reconcile=()=>lumoStableMessages.reconcile($('#mw'),messages.map((x,i)=>msgHtml(x,messages[i-1],messages[i+1])).join(''),S.cur,messages);
  window.renderMsgs=()=>{renderCalls++;reconcile()};
 });
 // Keep the real renderer and single-message update path.
 await page.addScriptTag({content:read('function readBy(m){','function renderMsgs(')+read('function rerenderOne(id){',"$('#msgs').addEventListener('scroll',async()=>{")});
 await page.addScriptTag({content:read('/* LUMO_WEB_STABLE_MESSAGES_20261215 */','/* LUMO_WEB_FEATURE_PARITY_20261215 */')});
 await page.addScriptTag({content:read('/* LUMO_WEB_CHANNEL_POST_FOOTER_20261216 */',"boot().catch(e=>console.error('Lumo boot',e));")});
 const setup=async(type='channel',kind='text')=>page.evaluate(({type,kind})=>{
  c.type=type;S.cur=type;S.msgs.set(type,messages);messages[3].kind=kind;
  if(kind==='image'){messages[3].media_url='data:image/svg+xml,%3Csvg xmlns="http://www.w3.org/2000/svg" width="300" height="160"%3E%3Crect width="300" height="160" fill="%237c5cff"/%3E%3C/svg%3E';messages[3].meta={w:300,h:160}}
  S.reacts.set(4,[{user_id:'u1',emoji:'❤️'},{user_id:'u2',emoji:'❤️'}]);
  reconcile();const t=document.querySelector('#mw>.m[data-id="4"]');t.scrollIntoView({block:'end'});
  const bubble=t.querySelector('.b');if(type==='channel')bubble.insertAdjacentHTML('beforeend','<div class="lxcm" data-lxc="4"><span class="t">Оставить комментарий</span></div>');
  window.saved={t,bubble,content:bubble.querySelector('.txt'),reaction:bubble.querySelector('[data-react]'),meta:bubble.querySelector('.meta'),comment:bubble.querySelector('.lxcm'),tip:bubble.querySelector('.lxreact'),media:bubble.querySelector('img,video'),scroll:$('#msgs').scrollTop,renderCalls,restoreCalls};
 },{type,kind});
 const stable=async()=>page.evaluate(()=>{
  const t=document.querySelector('#mw>.m[data-id="4"]'),b=t.querySelector('.b');return {row:t===saved.t,bubble:b===saved.bubble,content:b.querySelector('.txt')===saved.content,reaction:b.querySelector('[data-react]')===saved.reaction,meta:b.querySelector('.meta')===saved.meta,comment:b.querySelector('.lxcm')===saved.comment,tip:b.querySelector('.lxreact')===saved.tip,media:b.querySelector('img,video')===saved.media,renderCalls:renderCalls-saved.renderCalls,restoreCalls:restoreCalls-saved.restoreCalls,scroll:Math.abs($('#msgs').scrollTop-saved.scroll),bounds:b.getBoundingClientRect().toJSON()};
 });
 for(const width of [320,390,1440]){
  await page.setViewportSize({width,height:844});await setup();await page.waitForTimeout(500);
  await page.evaluate(()=>{saved.t.scrollIntoView({block:"end",behavior:"instant"});saved.scroll=$("#msgs").scrollTop});
  await page.waitForTimeout(50);await page.evaluate(()=>{saved.scroll=$("#msgs").scrollTop});
  const initial=await stable();
  for(let i=0;i<8;i++){
   await page.evaluate(i=>{S.reacts.set(4,[{user_id:'u1',emoji:'❤️'},{user_id:'u2',emoji:'❤️'},...(i%2===0?[{user_id:'me',emoji:'❤️'}]:[])]);rerenderOne(4);rerenderOne(4)},i);
   const v=await stable();
   assert(v.row&&v.bubble&&v.content&&v.reaction&&v.meta&&v.comment&&v.tip&&v.media,JSON.stringify(v));
   assert(v.renderCalls===0&&v.restoreCalls===0&&v.scroll<1,JSON.stringify(v));
   assert(Math.abs(v.bounds.y-initial.bounds.y)<1&&Math.abs(v.bounds.x-initial.bounds.x)<1,JSON.stringify(v));
  }
  await page.evaluate(()=>{metrics.views=13;lmChannelDecorateFooter(saved.bubble,4,0,13,gem,vShort);S.reacts.set(4,[{user_id:'u2',emoji:'❤️'},{user_id:'me',emoji:'🔥'}]);reconcile()});
  let v=await stable();assert(v.row&&v.bubble&&v.content&&v.meta&&v.comment&&v.tip);assert.equal(await page.locator('#mw>.m[data-id="4"] .lxviews').innerText(),'13');
  await page.evaluate(()=>{S.reacts.set(4,[]);rerenderOne(4)});v=await stable();assert(v.row&&v.bubble&&v.comment&&v.tip&&v.meta);assert.equal(await page.locator('#mw>.m[data-id="4"] .reacts').count(),0);
  await page.evaluate(()=>{S.reacts.set(4,[{user_id:'me',emoji:'🔥'}]);rerenderOne(4)});v=await stable();assert(v.row&&v.bubble&&v.comment&&v.tip);assert.equal(await page.locator('#mw>.m[data-id="4"] [data-react]').count(),1);
  assert(await page.locator('#mw>.m[data-id="4"] .lm-channel-actions').evaluate(n=>n.firstElementChild.classList.contains('lm-channel-tip-slot')));
  console.log('PASS width',width);
  // ensure fresh DOM for the next fixture even if type is unchanged
  await page.evaluate(()=>{$('#mw').replaceChildren()});
 }
 await setup('private','image');await page.waitForTimeout(300);await page.evaluate(()=>{S.reacts.set(4,[{user_id:'u1',emoji:'❤️'},{user_id:'me',emoji:'❤️'}]);rerenderOne(4)});const v=await stable();assert(v.row&&v.bubble&&v.media&&v.reaction&&v.meta&&v.renderCalls===0&&v.restoreCalls===0,JSON.stringify(v));
 await page.evaluate(()=>{messages[3].body='Отредактированная публикация';rerenderOne(4)});assert(await page.locator('#mw>.m[data-id="4"] .txt').innerText());assert(await page.locator('#mw>.m[data-id="4"] .b').evaluate(n=>n.style.animation==='none'));
 assert.deepEqual(errors,[]);await browser.close();console.log('PASS: reaction-only update preserves row, media, metadata, comments, scroll and controls; actual edits still update')
})().catch(e=>{console.error(e);process.exit(1)});
