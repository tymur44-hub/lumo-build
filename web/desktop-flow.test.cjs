const {chromium}=require('playwright');
const fs=require('node:fs');const assert=require('node:assert/strict');
const path=require('node:path');
const production=fs.readFileSync(process.argv[2]||'live.js','utf8');
const start=production.indexOf('(function(){if(window.__lumo)return;');
const end=production.indexOf('if(!window.__lumoRun)',start);
assert(start>=0&&end>start,'Expected Lumo UI bootstrap');
const base=production.slice(start,end),mod=fs.readFileSync(path.join(__dirname,'desktop-flow.js'),'utf8');
const clip=fs.readFileSync(process.argv[3]||'note.webm').toString('base64');
(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROMIUM_EXECUTABLE||undefined,headless:true,args:['--no-sandbox','--autoplay-policy=no-user-gesture-required']});
 const page=await browser.newPage({viewport:{width:1440,height:900}});
 const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.route('https://fixture.lumo.test/',route=>route.fulfill({contentType:'text/html',body:'<!doctype html><html><head></head><body></body></html>'}));
 await page.goto('https://fixture.lumo.test/');
 await page.addScriptTag({content:base});
 await page.evaluate((clip)=>{
  window.$=q=>document.querySelector(q);window.S={cur:'chat-a',sel:false};window.playing=null;
  window.moveFolderInd=()=>{};window.restoreMedia=()=>{};window.updVnUI=()=>{};window.openChat=id=>{S.cur=id};
  window.findMsg=id=>({id,meta:{dur:3}});window.lsMark=()=>{};window.playNextVoice=()=>{window.nextPlayed=(window.nextPlayed||0)+1};
  window.durOf=v=>v.duration||3;window.toast=s=>{window.lastToast=s};
  window.stopPlaying=()=>{if(!playing)return;const p=playing;try{p.el.pause();p.el.currentTime=0;p.el.muted=true}catch{}playing=null;updVnUI(p.id)};
  $('#splash')?.classList.add('hidden');$('#auth')?.classList.add('hidden');$('#app').classList.remove('hidden');$('#app').classList.add('inchat');$('#chat').classList.remove('hidden');$('#empty').classList.add('hidden');
  $('#list').innerHTML=Array.from({length:25},(_,i)=>'<div class="row '+(i===1?'on':'')+'"><div class="av" style="background:#7564bd;color:#fff">'+['АМ','Л','К','В'][i%4]+'</div><div class="mid"><div class="t1"><b class="nm">'+['Александр','Люмо','Команда','Виктория'][i%4]+'</b><time>19:02</time></div><div class="t2"><span class="pv">Последнее сообщение в чате</span></div></div></div>').join('');
  $('#who').innerHTML='<div class="av" style="background:#7564bd">А</div><div><div class="nm">Александр</div><div class="st">в сети</div></div>';
  for(const [b,t] of [...$('#tabs').querySelectorAll('button')].map((x,i)=>[x,['☎','▤','⚙'][i]]))b.querySelector('.ti').textContent=t;
  $('#mw').innerHTML='<div class="day"><span>Сегодня</span></div><div class="m"><div class="b"><div class="txt">Привет! Посмотри кружок</div><span class="meta">19:02</span></div></div>'+[1,2].map((id)=>'<div class="m '+(id===2?'me':'')+'" data-id="'+id+'"><div class="b vnb"><div class="vn" data-vn="'+id+'"><video src="data:video/webm;base64,'+clip+'" preload="metadata" playsinline muted loop></video><svg class="ring" viewBox="0 0 252 252"><circle cx="126" cy="126" r="123" fill="none" stroke="#fff" stroke-width="3" stroke-dasharray="773" stroke-dashoffset="773"/></svg><span class="muteic">▶</span><span class="vnd">0:03</span></div><span class="meta">19:03</span></div></div>').join('');
  $('#mw').addEventListener('click',e=>{const box=e.target.closest('[data-vn]');if(box)playVn(box.dataset.vn)});
 },clip);
 await page.addScriptTag({content:mod});
 await page.waitForTimeout(700);
 const measure=()=>page.evaluate(()=>{const q=s=>document.querySelector(s),r=s=>q(s).getBoundingClientRect();return {vw:innerWidth,side:r('#side').width,main:r('#main').width,rail:getComputedStyle(q('#tabs')).flexDirection,navX:r('#tabs').left,navLabel:getComputedStyle(q('#tabs .tl')).display,grip:getComputedStyle(q('#lm-desktop-resizer')).display,note:r('[data-vn="1"]').width,noteHeight:r('[data-vn="1"]').height,ring:r('[data-vn="1"] .ring').width,bodyWidth:document.documentElement.scrollWidth}});
 let initial=await measure();console.log('desktop initial',initial);
 assert.equal(initial.rail,'column');assert.equal(initial.navLabel,'block');assert.equal(initial.grip,'block');assert.equal(initial.bodyWidth,1440);
 await page.locator('[data-vn="1"]').click();await page.waitForTimeout(600);
 let expanded=await measure();console.log('desktop playing',expanded);assert(expanded.note>initial.note+100);assert(Math.abs(expanded.note-expanded.noteHeight)<2);assert(Math.abs(expanded.ring-expanded.note-12)<2);
 if(process.env.LUMO_TEST_SCREENSHOTS)await page.screenshot({path:'desktop-test.png'});
 await page.locator('[data-vn="1"]').click();await page.waitForTimeout(450);assert(Math.abs((await measure()).note-initial.note)<2);
 await page.locator('[data-vn="1"]').focus();await page.keyboard.press('Enter');await page.waitForTimeout(400);assert((await measure()).note>initial.note+100);
 await page.locator('[data-vn="2"]').click();await page.waitForTimeout(450);assert(Math.abs((await measure()).note-initial.note)<2);assert(await page.locator('[data-vn="2"]').evaluate(n=>n.classList.contains('lm-vn-playing')));
 await page.waitForTimeout(3200);assert(!(await page.locator('[data-vn="2"]').evaluate(n=>n.classList.contains('lm-vn-playing'))));assert.equal(await page.evaluate(()=>window.nextPlayed),1);
 const g=await page.locator('#lm-desktop-resizer').boundingBox();await page.mouse.move(g.x+g.width/2,300);await page.mouse.down();await page.mouse.move(g.x+g.width/2+85,300,{steps:10});await page.mouse.up();await page.waitForTimeout(200);
 const dragged=await measure();console.log('desktop resized',dragged);assert(dragged.side>initial.side+60);assert.equal(Number(await page.evaluate(()=>localStorage.getItem('lm_desktop_sidebar_width_v1'))),Math.round(dragged.side));
 await page.locator('#lm-desktop-resizer').focus();await page.keyboard.press('ArrowLeft');assert((await measure()).side<dragged.side);
 for(const width of [1920,1280,1024,800,390,320]){
  await page.setViewportSize({width,height:width<801?844:900});await page.waitForTimeout(400);const m=await measure();console.log('responsive',m);assert.equal(m.bodyWidth,width);
  if(width<1100){assert.equal(m.rail,'row');assert.equal(m.grip,'none')}
  if(width<801){assert.equal(m.side,width);assert.equal(m.main,width);assert(m.note<width);await page.locator('[data-vn="1"]').click();await page.waitForTimeout(450);const big=await measure();assert(big.note>m.note+25);assert(big.note<width);assert(Math.abs(big.note-big.noteHeight)<2);if(process.env.LUMO_TEST_SCREENSHOTS)await page.screenshot({path:'mobile-'+width+'.png'});await page.locator('[data-vn="1"]').click();await page.waitForTimeout(450)}
 }
 assert.deepEqual(errors,[]);console.log('PASS: real video playback, pause/resume, video switching, end, keyboard, resize, 6 viewport widths');
 await browser.close();
})().catch(e=>{console.error(e);process.exit(1)});
