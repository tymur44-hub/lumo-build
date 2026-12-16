const {chromium}=require('playwright'),fs=require('node:fs'),assert=require('node:assert/strict');
const prod=fs.readFileSync(process.argv[2]||'live-post-patched.js','utf8');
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
  window.c={type:'channel',title:'Lumo',color:1,chat_id:'channel'};window.S={me:{id:'me'},cur:'channel',profiles:new Map(),reacts:new Map(),members:new Map()};window.COLORS=[1,2,3];
  window.cur=()=>c;window.lmWebSystemOfficial=c=>c?.official===true;
  window.esc=v=>String(v??'').replace(/[<>&"]/g,x=>({'<':'&lt;','>':'&gt;','&':'&amp;','"':'&quot;'})[x]);window.richText=v=>esc(v).replace(/\n/g,'<br>');window.fmtT=()=> '23:25';window.sameDay=()=>true;window.isOnlyEmoji=()=>false;window.kbHtml=()=>'';window.lsDot=()=>'';window.fmtDur=()=> '0:12';window.fmtSize=()=> '12 КБ';
  window.ic=n=>'<svg class="i" data-icon="'+n+'" viewBox="0 0 24 24"><circle cx="12" cy="12" r="8" fill="none" stroke="currentColor"/><circle cx="12" cy="12" r="2" fill="currentColor"/></svg>';
  window.gem=()=>'<svg viewBox="0 0 15 15" width="15" height="15"><path fill="#eab76d" d="M7.5 0 15 4 15 11 7.5 15 0 11 0 4Z"/></svg>';window.vShort=n=>String(n);
  window.m={id:1,sender_id:'sender',chat_id:'channel',kind:'text',body:'Lumo Premium\nПодписку теперь можно оформить в один шаг.\nОбновите приложение, чтобы увидеть новый раздел.',created_at:'2026-12-16T20:25:00Z',meta:{}};
  window.findMsg=id=>({...m,id});window.avatar=()=>'<span class="av">Л</span>';
 });
 await page.addScriptTag({content:read('function readBy(m){','function renderMsgs(')});
 await page.addScriptTag({content:read('/* LUMO_WEB_CHANNEL_POST_FOOTER_20261216 */',"boot().catch(e=>console.error('Lumo boot',e));")});
 const draw=async(num=2,tips=0,views=12,edited=false,kind='text')=>page.evaluate(({num,tips,views,edited,kind})=>{
  S.reacts.set(1,Array.from({length:num},(_,i)=>({user_id:'u'+i,emoji:num>2?['❤️','🔥','👏','😂','👍','🙏','😮','🎉'][i%8]:'❤️'})));
  m.edited_at=edited?'2026-12-16T20:26:00Z':null;m.kind=kind;if(kind==='image')m.media_url='data:image/svg+xml,%3Csvg xmlns="http://www.w3.org/2000/svg" width="300" height="160"%3E%3Crect width="300" height="160" fill="%237c5cff"/%3E%3C/svg%3E';
  document.querySelector('#mw').innerHTML=msgHtml(m,null,null);
  const b=document.querySelector('#mw .b');lmChannelDecorateFooter(b,1,tips,views,gem,vShort);
  b.insertAdjacentHTML('beforeend','<div class="lxcm" data-lxc="1"><span class="ci">◯</span><span class="t">Оставить комментарий</span><span class="ar">›</span></div>');
 },{num,tips,views,edited,kind});
 const bounds=()=>page.evaluate(()=>{
  const rect=s=>{const e=document.querySelector(s);if(!e)return null;const r=e.getBoundingClientRect();return {x:r.x,y:r.y,w:r.width,h:r.height,right:r.right,bottom:r.bottom,center:r.y+r.height/2}};
  return {bubble:rect('#mw .b'),row:rect('.lm-channel-footer'),act:rect('.lm-channel-actions'),reaction:rect('.lm-channel-actions .rc'),tip:rect('.lxreact'),stats:rect('.lm-channel-stats'),view:rect('.lxviews'),time:rect('.lm-channel-time'),comment:rect('.lxcm'),metaCount:document.querySelectorAll('#mw .meta').length};
 });
 for(const width of [320,390,768,1024,1440,1920]){
  await page.setViewportSize({width,height:844});await draw();await page.waitForTimeout(220);
  const b=await bounds();console.log(width,JSON.stringify(b));
  assert(b.metaCount===1);assert(b.tip.right<=b.reaction.x+1,'lumens must be first');assert(Math.abs(b.time.center-b.view.center)<0.5,'views/time mismatch');assert(Math.abs(b.tip.center-b.reaction.center)<2,'reaction/lumens mismatch');assert(Math.abs(b.stats.center-b.tip.center)<2,'footer split');
  assert(b.row.right<=b.bubble.right+1&&b.stats.right<=b.row.right+1&&b.comment.y>=b.row.bottom-1);
 }
 await page.setViewportSize({width:320,height:844});await draw(8,150,1234567,true);await page.waitForTimeout(220);let b=await bounds();assert(Math.abs(b.time.center-b.view.center)<0.5);assert(b.stats.right<=b.row.right+1&&b.comment.y>=b.row.bottom-1);
 await draw(0,0,undefined);await page.evaluate(()=>{window.savedTip=document.querySelector('.lxreact');window.savedMeta=document.querySelector('.lm-channel-time');lmChannelDecorateFooter(document.querySelector('#mw .b'),1,0,0,gem,vShort)});
 assert.equal(await page.locator('.lxviews').innerText(),'0');assert(await page.evaluate(()=>savedTip===document.querySelector('.lxreact')&&savedMeta===document.querySelector('.lm-channel-time')));
 await draw(2,12,88,false,'image');await page.waitForTimeout(220);b=await bounds();assert(b.metaCount===1);assert(Math.abs(b.time.center-b.view.center)<0.5);assert(b.comment.y>=b.row.bottom-1);
 await page.evaluate(()=>{c.type='private';m.kind='text';document.querySelector('#mw').innerHTML=msgHtml(m,null,null)});assert.equal(await page.locator('.lm-channel-footer').count(),0);assert.equal(await page.locator('#mw .meta').count(),1);
 await page.evaluate(()=>{c.type='channel';c.official=true;document.querySelector('#mw').innerHTML=msgHtml(m,null,null)});assert.equal(await page.locator('.lm-channel-footer').count(),0);assert.equal(await page.locator('#mw .meta').count(),1);
 assert.deepEqual(errors,[]);await browser.close();console.log('PASS: channel footer, wrapping, views/time, pending/zero views, media, private and official system chats')
})().catch(e=>{console.error(e);process.exit(1)});
