const {chromium}=require('playwright'),fs=require('node:fs'),assert=require('node:assert/strict');
const prod=fs.readFileSync(process.argv[2]||'live-comments-patched.js','utf8');
const read=(a,b)=>{let i=prod.indexOf(a),j=prod.indexOf(b,i);assert(i>=0&&j>i,a);return prod.slice(i,j)};
(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROMIUM_EXECUTABLE||undefined,headless:true,args:['--no-sandbox']});
 const page=await browser.newPage({viewport:{width:1440,height:900}});
 await page.route('https://fixture.lumo.test/',r=>r.fulfill({contentType:'text/html',body:'<!doctype html><html><head></head><body></body></html>'}));
 await page.goto('https://fixture.lumo.test/');
 await page.addScriptTag({content:read('(function(){if(window.__lumo)return;','if(!window.__lumoRun)')});
 await page.evaluate(()=>{
  document.querySelector('#splash')?.classList.add('hidden');document.querySelector('#auth')?.classList.add('hidden');document.querySelector('#app')?.classList.remove('hidden');
  window.S={me:{id:'me'},cur:'channel',profiles:new Map([['u',{name:'Анна',color:1}],['me',{name:'Я',color:2}]]),alias:new Map()};
  window.LX={cmn:new Map()};window.rows=Array.from({length:28},(_,i)=>({id:i+1,sender_id:i%4?'u':'me',body:'Сообщение '+(i+1)+' · '.repeat(i%3),created_at:'2026-12-16T18:00:00Z'}));
  window.cur=()=>({chat_id:'channel',type:'channel',title:'Новости Люмо'});window.lmWebSystemOfficial=()=>false;
  window.esc=v=>String(v??'').replace(/[<>&"]/g,x=>({'<':'&lt;','>':'&gt;','&':'&amp;','"':'&quot;'})[x]);
  window.nm=id=>S.profiles.get(id)?.name||'Пользователь';window.verb='';
  window.ic=()=>'<svg class="i" viewBox="0 0 24 24"><path d="M5 10 12 3 19 10" stroke="currentColor" fill="none"/></svg>';
  window.avatar=p=>'<div class="av c1">'+esc(p.name.slice(0,1))+'</div>';window.chatAv=()=>avatar({name:'Люмо'});window.chatName=c=>c.title;
  window.findMsg=()=>({id:42,body:'Обновление приложения: обсуждение новой функции'});window.previewOf=m=>esc(m.body);window.fmtT=()=> '21:00';
  window.profGet=async()=>{};window.decorate=()=>{};window.toast=x=>{window.lastToast=x};
  window.rp=async(name,args)=>{if(name==='lm_comments'){if(window.failLoad)throw Error('offline');return rows.slice()}if(name==='lm_comment_add'){if(window.failSend)throw Error('offline');rows.push({id:rows.length+1,body:args.p_body,sender_id:'me',created_at:'2026-12-16T18:03:00Z'});window.sent=(window.sent||0)+1;return true}throw Error(name)};
 });
 await page.addScriptTag({content:read('/* LUMO_CHANNEL_COMMENTS_20261216 */','const ALLRX=')});
 await page.evaluate(()=>lxComments(42));await page.locator('.lmc-row').last().waitFor();assert.equal(await page.locator('.lmc-row').count(),28);
 for(const width of [1440,1024,390,320]){await page.setViewportSize({width,height:800});await page.waitForTimeout(100);const b=await page.locator('.lm-comments').boundingBox(),f=await page.locator('.lmc-compose').boundingBox();assert(b.x>=-1&&b.x+b.width<=width+1);assert(f.y+f.height<=801);assert(f.width>=300);console.log(width,b,f)}
 await page.locator('.lmc-feed').evaluate(e=>e.scrollTop=0);assert.equal(await page.locator('.lmc-feed').evaluate(e=>e.scrollTop),0);
 await page.evaluate(()=>rows.push({id:29,body:'Новое сообщение',sender_id:'u'}));await page.waitForTimeout(5100);assert.equal(await page.locator('.lmc-row').count(),29);assert.equal(await page.locator('.lmc-feed').evaluate(e=>e.scrollTop),0);
 await page.locator('.lmc-compose textarea').fill('Проверка отправки');await page.locator('.lmc-send').click();await page.waitForFunction(()=>window.sent===1);await page.locator('.lmc-row').last().filter({hasText:'Проверка отправки'}).waitFor();assert.equal(await page.locator('.lmc-compose textarea').inputValue(),'');
 await page.evaluate(()=>window.failSend=true);await page.locator('.lmc-compose textarea').fill('Сохранить черновик');await page.locator('.lmc-send').click();await page.waitForFunction(()=>window.lastToast==='offline');assert.equal(await page.locator('.lmc-compose textarea').inputValue(),'Сохранить черновик');
 await page.locator('[data-lmc-close]').click();assert.equal(await page.locator('.lm-comments-overlay').count(),0);
 await page.evaluate(()=>{window.rows=[];window.failSend=false;return lxComments(42)});await page.getByText('Пока нет комментариев').waitFor();
 await page.locator('[data-lmc-close]').click();
 await page.evaluate(()=>{window.failLoad=true;return lxComments(42)});await page.getByText('Повторить',{exact:true}).waitFor();await page.evaluate(()=>window.failLoad=false);await page.getByText('Повторить',{exact:true}).click();await page.getByText('Пока нет комментариев').waitFor();
 await page.keyboard.press('Escape');assert.equal(await page.locator('.lm-comments-overlay').count(),0);
 await browser.close();console.log('PASS: responsive channel comments, scroll retention, send, retry, draft retention and close')
})().catch(e=>{console.error(e);process.exit(1)});
