const {chromium}=require('playwright'),fs=require('fs'),assert=require('node:assert/strict');
(async()=>{
let browser=await chromium.launch({args:['--no-sandbox']});
try {
let p=await browser.newPage();p.on('pageerror',e=>console.log(e.message.slice(0,200)))
await p.route('**/*',r=>r.request().url()==='https://fixture.lumo.test/'?r.fulfill({contentType:'text/html',body:'<!doctype html><html><head></head><body></body></html>'}):r.abort())
await p.goto('https://fixture.lumo.test/')
await p.addScriptTag({content:fs.readFileSync('web/app13.js','utf8').replace("boot();\n})();","window.fixture={S,msgHtml,selStart,selEnd,selToggle,chatAv,headStatus,callPeer,startCall};\n})();")})
for(let width of [320,390,1440]){
await p.setViewportSize({width,height:840})
let a=await p.evaluate(async()=>{
let {S,msgHtml,selStart,selEnd,selToggle,chatAv,headStatus}=fixture,$=q=>document.querySelector(q);
$('#splash')?.classList.add('hidden');$('#auth')?.classList.add('hidden');$('#app').classList.remove('hidden');$('#app').classList.add('inchat');$('#chat').classList.remove('hidden');$('#empty').classList.add('hidden');
S.me={id:'a',name:'A'};S.cur='c';let c={chat_id:'c',type:'private',peer_id:'b',peer_name:'B',peer_avatar:'fake.png'};
S.chats=[c];S.chatMap.set('c',c);S.profiles.set('b',{id:'b',name:'B'});S.blocks.me.add('b');S.online.add('b')
let blocked=!chatAv(c).includes('fake.png')&&headStatus(c).t==='был очень давно';S.blocks.me.clear()
c.peer_bot=true
if(fixture.callPeer({chat_id:'c'})!==null)throw Error('bot in calls')
await fixture.startCall(false);c.peer_bot=false
let msgs=['text','text','lumen_transfer','premium_gift','gift'].map((kind,i)=>({kind,id:i+1,sender_id:i===1?'b':'a',chat_id:'c',created_at:new Date().toISOString(),body:'Привет',meta:{amount:100,months:1,gift_id:1}}))
S.msgs.set('c',msgs);for(let m of msgs)S.reacts.set(m.id,[{emoji:'❤️',user_id:'a'}])
$('#mw').innerHTML=msgs.map(m=>msgHtml(m)).join('')
const crystal=$('#mw .lm-wallet-receipt lumo-crystal[spin]'), canvas=crystal.querySelector('canvas'), sample=()=>canvas.toDataURL()
const first=sample()
crystal.dispatchEvent(new KeyboardEvent('keydown',{key:'ArrowRight'}))
if(first===sample())throw Error('no rotation')
crystal.dispatchEvent(new KeyboardEvent('keydown',{key:'Home'}))
if(first!==sample())throw Error('reset failed')
let dims=()=>Array.from(document.querySelectorAll('#mw>.m')).map(e=>[e.offsetWidth,e.offsetHeight,e.querySelector('.b')?.offsetWidth,e.querySelectorAll('[data-react]').length]);
let before=dims();selStart(1);selToggle(2);await new Promise(r=>requestAnimationFrame(r));let after=dims(),picked=document.querySelectorAll('.lm-picked').length;selEnd();return {before,after,picked,blocked}
})
console.log(width,JSON.stringify(a));assert(a.blocked&&a.picked===2&&a.after.length===5&&a.after.every((x,i)=>x[0]>180&&x[3]===1&&x[1]===a.before[i][1]&&x[2]===a.before[i][2]))
}
await p.evaluate(()=>{const e=document.createElement('div');e.style.cssText='position:fixed;top:80px;left:100px;z-index:2147483647';e.innerHTML='<lumo-crystal size="62" spin id="wallet-test"></lumo-crystal>';document.body.append(e)})
const gem=p.locator('#wallet-test canvas'), pixels=()=>gem.evaluate(c=>c.getContext('2d').getImageData(0,0,c.width,c.height).data.reduce((a,b)=>Math.imul(a^b,16777619),2166136261))
await p.locator('#wallet-test').press('Home')
const origin=await pixels()
await gem.click()
assert.equal(await p.locator('dialog[open]').count(),0)
const rect=await gem.boundingBox()
await p.mouse.move(rect.x+30,rect.y+31);await p.mouse.down()
await p.mouse.move(rect.x+95,rect.y+61,{steps:10});await p.mouse.up()
const released=await pixels()
assert.notEqual(origin,released)
await p.waitForTimeout(300)
assert.notEqual(released,await pixels(),'spin continues after pointer release')
await p.waitForTimeout(1400)
assert.equal(origin,await pixels(),'front at rest')
await p.waitForTimeout(600)
assert.equal(origin,await pixels(),'holds front')
await p.waitForTimeout(1550)
assert.notEqual(origin,await pixels(),'slow idle rotation resumes')
await gem.dblclick()
assert.equal(origin,await pixels())
assert.equal(await p.locator('dialog[open]').count(),0)
}finally{await browser.close()}
})().catch(e=>{console.error(e.message.slice(-820));process.exit(1)})
