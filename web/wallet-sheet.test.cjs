const fs=require('fs'), assert=require('node:assert/strict'), {chromium}=require('playwright');
(async()=>{
 const browser=await chromium.launch();
 try{
 const page=await browser.newPage();
 page.setDefaultTimeout(4000);
 const src=fs.readFileSync(__dirname+'/app13.js','utf8');
 const code=src.slice(src.indexOf('function installWalletDetails'),src.indexOf('function msgHtml(m,prev,next){'));
 assert(code.includes('function walletReceiptHtml'));
 await page.setContent('<meta name="viewport" content="width=device-width"><main></main>');
 await page.addScriptTag({content:"const S={me:{id:'me'}},cur=()=>({peer_id:'peer',peer_name:'Саня школа'}),chatName=c=>c.peer_name,profName=()=> 'Саня школа',fmtT=()=> '09:35',esc=x=>x,avatar=()=>'<div class=av>СШ</div>',findMsg=()=>window.msg;"+code});
 for(const width of [320,390,1440])for(const mine of [true,false])for(const premium of [true,false]){
 await page.setViewportSize({width,height:720});
 await page.evaluate(({mine,premium})=>{window.msg={id:1,sender_id:mine?'me':'peer',created_at:'2026-12-17T09:35:00Z',kind:premium?'premium_gift':'lumen_transfer',meta:{amount:1000,months:6}};document.querySelector('main').innerHTML=walletReceiptHtml(msg)},{mine,premium});
 const open=page.getByText('Подробнее'),before=await open.boundingBox();
 await open.click();const dlg=page.locator('dialog[open]');await dlg.waitFor();await page.waitForTimeout(330);
 const body=await dlg.innerText();assert(body.includes(mine?'Получатель':'Отправитель'));assert(body.includes(premium?'6 месяцев':'Перевод выполнен'));assert(body.includes('17 декабря 2026'));
 assert(await dlg.evaluate(el=>el.scrollWidth<=el.clientWidth+1));
 await dlg.getByText('Готово').click();await page.locator('dialog').waitFor({state:'detached'});assert.deepEqual(await open.boundingBox(),before);
 await open.click();await page.locator('.wr-x').click();await page.locator('dialog').waitFor({state:'detached'});
 await open.click();await page.keyboard.press('Escape');await page.locator('dialog').waitFor({state:'detached'});
 console.log('PASS',width,mine,premium);
 }
 }finally{await browser.close()}
})().catch(err=>{console.error(err);process.exit(1)});
