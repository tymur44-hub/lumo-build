"""Install the conference hooks in an unpacked, ordered copy of app13."""
from pathlib import Path
import sys
base=Path(__file__).parent
folder=Path(sys.argv[1])
d={i:(folder/f'w{i}').read_text() for i in [8,9,19]}
def edit(i,a,b):
 assert d[i].count(a)==1,(i,a,d[i].count(a))
 d[i]=d[i].replace(a,b)
edit(8,'const C={st:null,', (base/'once-call.js').read_text()+'''
const liveOnce=window.installOnceCall({
  call:()=>C, finish:()=>endCall('ended'),load:()=>window.onceLoadLK(),
  api:(id,a,b)=>window.tgLkApi(id,a,b),tone:beep,notice:toast,
  show:()=>{},hide:()=>{},busy:()=>!!document.getElementById('gcinv')
});
window.liveOnce=liveOnce;
let lastSoft=0;
function softMessage(m){
 if(document.hidden||m.deleted||m.meta?.silent||m.kind==='call'||C.st||liveOnce.occupied()||
   localStorage.getItem('lm_sound')==='0'||(window.lfQuiet?.()&&!m.meta?.urgent)||Date.now()-lastSoft<800)return;
 lastSoft=Date.now();beep(349.23,.16,.17);
}
const C={st:null,''')
edit(8,'beep(1046,.08,.04);','softMessage(m);')
edit(8,"if(localStorage.getItem('lm_sound')!=='0'){ beep(880,.09); setTimeout(()=>beep(1320,.12),90); }","softMessage(m);")
edit(8,"if(C.st) return toast('Вы уже в звонке');","if(C.st||liveOnce.occupied()) return toast('Вы уже в звонке');")
edit(8,"if(C.st){ if(p.callId!==C.callId)","if(!C.st&&liveOnce.occupied()){sig(p.from,{t:'busy',callId:p.callId});return} if(C.st){ if(p.callId!==C.callId)")
edit(9,'function callUI(){queueMicrotask','function callUI(){queueMicrotask(()=>liveOnce.update());queueMicrotask')
edit(9,'async function endCall(status,remote=false){','async function endCall(status,remote=false){queueMicrotask(()=>liveOnce.update());')
a=d[19].index('/* Lumo: групповой звонок')
b=d[19].index('/* ===== TG6:',a)
d[19]=d[19][:a]+(base/'gcall.js').read_text()+'\n'+d[19][b:]
edit(19,'async function lkApi(chat,action){','window.onceLoadLK=loadLK;\nasync function lkApi(chat,action){')
edit(19,".on('broadcast',{event:'invite'},m=>showInvite(m&&m.payload))",""".on('broadcast',{event:'bridge'},m=>{if(m?.payload?.chat_id?.startsWith('tmp:'))window.liveOnce.bridge(m.payload)})
.on('broadcast',{event:'invite'},m=>m?.payload?.chat_id?.startsWith('tmp:')?window.liveOnce.receive(m.payload):showInvite(m?.payload))""")
for i,s in d.items():(folder/f'new{i}').write_text(s)
