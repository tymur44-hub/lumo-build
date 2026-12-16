const {chromium}=require('playwright'),fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const prod=fs.readFileSync(process.argv[2]||'live-emoji-patched.js','utf8');
const read=(a,b)=>{const i=prod.indexOf(a),j=prod.indexOf(b,i);assert(i>=0&&j>i,a);return prod.slice(i,j)};
const base=read('(function(){if(window.__lumo)return;','if(!window.__lumoRun)');
const assets=read('window.LSTAT=','/* ===== Анимированные эмодзи: сообщение');
const emo=read('const emoHtml=v=>','async function setEmo');
const mark=read('const pMark=p=>','function kbHtml');
const row=read('function rowHtml(c){','let searchT;');
const head=read('function renderHead(){','function renderPin(){');
const tg=read('/* ===== TG2:','/* ===== TG3:');
const desktop=fs.readFileSync(process.env.LUMO_DESKTOP_MODULE||path.join(__dirname,'desktop-flow.js'),'utf8');
const patch=fs.readFileSync(path.join(__dirname,'emoji-status-flow.js'),'utf8');
(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROMIUM_EXECUTABLE||undefined,headless:true,args:['--no-sandbox']});
 const page=await browser.newPage({viewport:{width:1100,height:800}});
 const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.route('https://fixture.lumo.test/',route=>route.fulfill({contentType:'text/html',body:'<!doctype html><html><head></head><body></body></html>'}));
 await page.goto('https://fixture.lumo.test/');
 await page.addScriptTag({content:base});
 await page.evaluate(()=>{
  window.$=q=>document.querySelector(q);window.playing=null;window.moveFolderInd=()=>{};window.restoreMedia=()=>{};window.updVnUI=()=>{};window.playVn=()=>{};window.openChat=()=>{};
  window.S={me:{id:'me',premium:true,emoji_status:'a:heart',name:'Мой профиль'},tab:'chats',q:'',cur:'chat-a',sel:false,typing:new Map(),profiles:new Map(),chats:[],chatMap:new Map()};
  window.esc=v=>String(v??'').replace(/[<>&"]/g,x=>({'<':'&lt;','>':'&gt;','&':'&amp;','"':'&quot;'})[x]);window.AEMO={};
  window.ic=n=>'<svg class="i" viewBox="0 0 24 24"><circle cx="12" cy="12" r="8" fill="currentColor"/></svg>';
  window.vMark=v=>v?'<span class="verified" aria-label="Проверенный">✓</span>':'';
  window.chatName=c=>c.peer_name;window.chatAv=()=>'<div class="av" style="background:#7564bd;color:#fff">АМ</div>';
  window.avatar=()=>'<span class="av" style="background:#7564bd;color:#fff">А</span>';
  window.lmWebSystemOfficial=()=>false;window.drafts=new Map();window.previewOf=()=> 'Тестовое сообщение';window.fmtListTime=()=> '19:42';
  window.cur=()=>S.chatMap.get(S.cur);window.headStatus=()=>({t:'в сети',live:true});window.E2E={active:()=>false};window.emojiStatusDlg=()=>{window.emojiClicked=true};
  window.storyOrder=()=>[1,2,3].map(i=>({uid:'story-'+i,name:'История',unseen:true}));
  $('#splash')?.classList.add('hidden');$('#auth')?.classList.add('hidden');$('#app').classList.remove('hidden');$('#app').classList.add('inchat');$('#chat').classList.remove('hidden');$('#empty').classList.add('hidden');
  document.body.classList.add('tgchats');$('#tabTitle').textContent='Чаты';$('#tophead').classList.add('hidden');
 });
 await page.addScriptTag({content:assets+';\n'+emo+'\n'+mark+'\n'+row+'\n'+head+'\n'+tg});
 await page.addScriptTag({content:desktop});
 await page.addScriptTag({content:patch});
 await page.evaluate(()=>{
   const long='Очень длинное имя пользователя, которое не входит в колонку переписки';
   const statuses=Object.keys(window.LSTAT);
   S.chats=statuses.map((id,i)=>({chat_id:i===0?'chat-a':'chat-'+i,type:'private',peer_id:'user-'+i,peer_name:i===0?long:'Пользователь '+i,peer_premium:true,peer_emoji:'a:'+id,peer_bot:false,peer_verified:i===0,last_at:'2026-12-16',last_kind:'text',last_body:'Тест',last_id:i+1,last_sender:'other'}));
   S.chatMap=new Map(S.chats.map(c=>[c.chat_id,c]));
   $('#tabTitle').insertAdjacentHTML('beforeend',emoHtml('a:heart')); // older hidden title with same gradient names
   $('#list').innerHTML=S.chats.map(rowHtml).join('');
   renderHead();
 });
 await page.waitForTimeout(1000);
 const inspect=()=>page.evaluate(()=>{
   const rect=e=>{const r=e.getBoundingClientRect();return {left:r.left,right:r.right,top:r.top,bottom:r.bottom,width:r.width,height:r.height}};
   const nodes=[...document.querySelectorAll('.aemo.lst svg')];const ids=nodes.flatMap(v=>[...v.querySelectorAll('[id]')].map(e=>e.id));let refs=0,broken=0;
   for(const v of nodes){const own=new Set([...v.querySelectorAll('[id]')].map(e=>e.id));for(const e of [v,...v.querySelectorAll('*')])for(const a of e.attributes)for(const m of a.value.matchAll(/url\(#([^)]*)\)/g)){refs++;if(!own.has(m[1]))broken++}}
   const own=$('#tghead [data-h="emo"]'),li=$('#list [data-chat="chat-a"] .nm'),hi=$('#chathead .nm'),badge=li.querySelector('.prembadge'),headBadge=hi.querySelector('.prembadge');
   return {svgCount:nodes.length,ids:ids.length,unique:new Set(ids).size,refs,broken,own:rect(own),next:rect($('#tghead .pair')),list:rect(li),listBadge:rect(badge),listSvg:rect(badge.querySelector('svg')),header:rect(hi),headBadge:rect(headBadge),headSvg:rect(headBadge.querySelector('svg')),name:rect(li.querySelector('.lm-status-name')),theme:document.documentElement.dataset.theme};
 });
 for(const width of [1100,1280,1440,1920,1024,390]){
   await page.setViewportSize({width,height:820});await page.waitForTimeout(260);
   const v=await inspect();console.log(width,JSON.stringify(v));
   assert(v.svgCount>=21&&v.ids===v.unique&&v.refs>0&&v.broken===0);
   assert(v.own.width>=23&&v.own.right<=v.next.left+1,'Own status must fit before action controls');
   assert(v.listBadge.width>14&&v.listBadge.right<=v.list.right+1&&v.listSvg.width>=14,'List badge must fit');
   assert(v.headBadge.width>14&&v.headBadge.right<=v.header.right+1&&v.headSvg.width>=14,'Chat header badge must fit');
   if(width===1100&&process.env.LUMO_TEST_SCREENSHOTS)await page.screenshot({path:'emoji-status-desktop.png'});
 }
 await page.setViewportSize({width:1440,height:900});await page.evaluate(()=>document.documentElement.dataset.theme='light');await page.waitForTimeout(250);
 if(process.env.LUMO_TEST_SCREENSHOTS)await page.screenshot({path:'emoji-status-light.png'});
 await page.locator('#tghead [data-h="emo"]').click();assert.equal(await page.evaluate(()=>window.emojiClicked),true);
 await page.evaluate(()=>{const c=S.chats[0];S.profiles.set(c.peer_id,{...lmStatusFields(c),emoji_status:''});$('#list').innerHTML=S.chats.map(rowHtml).join('');renderHead()});
 assert.equal(await page.locator('#list [data-chat="chat-a"] .prembadge svg').count(),0);assert.equal(await page.locator('#list [data-chat="chat-a"] .prembadge').textContent(),'★');
 await page.evaluate(()=>{const c=S.chats[0];c.peer_premium=false;c.peer_emoji=null;S.profiles.set(c.peer_id,{...S.profiles.get(c.peer_id),...lmStatusFields(c)});$('#list').innerHTML=S.chats.map(rowHtml).join('');renderHead();S.me.premium=false});
 await page.waitForTimeout(850);assert.equal(await page.locator('#list [data-chat="chat-a"] .prembadge').count(),0);assert.equal(await page.locator('#chathead .prembadge').count(),0);assert.equal(await page.locator('#tghead [data-h="emo"]').isVisible(),false);
 assert.deepEqual(errors,[]);console.log('PASS: all status SVGs isolated, long-name truncation, PC/mobile widths, change/removal, non-Premium gating and picker');await browser.close();
})().catch(err=>{console.error(err);process.exit(1)});
