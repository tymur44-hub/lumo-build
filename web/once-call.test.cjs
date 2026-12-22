const {chromium}=require('playwright'),assert=require('node:assert/strict');
(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROME||'/usr/bin/chromium',args:['--no-sandbox']});
 try{
 for (const [width,height] of [[375,667],[760,344],[1280,790]]){
 const p=await browser.newPage({viewport:{width,height}});p.setDefaultTimeout(4500);
 const errors=[];p.on('pageerror',e=>errors.push(String(e)));
 await p.setContent('<div id="call"></div>');
 for(const f of ['gcall.js','once-call.js'])await p.addScriptTag({path:__dirname+'/'+f});
 await p.evaluate(()=>{
   const person={identity:'self',name:'Юра',getTrackPublication(){},async setMicrophoneEnabled(){window.mic=true}};
   window.LivekitClient={VideoPresets:{h540:{}},RoomEvent:{},Track:{Source:{}},Room:class{
    localParticipant=person;remoteParticipants=new Map();on(){return this} async connect(){} async startAudio(){} async disconnect(){}
   }};
   let c={};window.events=[];
   window.test=installOnceCall({show(){},hide(){},busy:()=>false,load:async()=>true,call:()=>c,tone(){},notice:alert,
    finish(){c={};test.update()},api:async(id,a,b)=>{
     events.push(a);
     if(a==='preview')return{chat_id:id,names:['Анна','Борис'],from:'Анна'};
     if(a==='directory')return{members:[{id:'p',name:'Борис'},{id:'u',name:'Андрей'}]};
     if(a==='convert'||a==='join')return{chat_id:'tmp:one',token:'fake',url:'fake'};
     if(a==='feedback')return{members:[{id:'u',state:'declined',name:'Андрей'}]};
     return{ok:true,sent:1}
    }});
   window.begin=()=>{c={callId:'s',peer:'p',st:'active',everUp:true,muted:true};test.update()};
 });
 await p.evaluate(()=>test.receive({chat_id:'tmp:test'}));
 assert(await p.getByText('В звонке · Анна, Борис').isVisible());
 await p.getByText('Отклонить').click();await p.evaluate(()=>begin());
 await p.locator('#onceAdd').click();await p.getByText('Андрей').click();await p.getByText('Пригласить (1)').click();
 await p.getByText('Пригласить ещё раз').click();
 assert.deepEqual(await p.evaluate(()=>events),['preview','decline','directory','convert','ready','feedback','invite']);
 assert.equal(await p.evaluate(()=>!!window.mic),false);
 await p.evaluate(()=>GCall.leave());await p.waitForTimeout(330);
 await p.evaluate(()=>test.receive({chat_id:'tmp:second'}));await p.getByText('Принять').click();await p.waitForFunction(()=>window.mic);
 assert.deepEqual(errors,[]);await p.close();console.log(width,height,'PASS');
 }
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
