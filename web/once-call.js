// Lightweight adapters use the existing call engine for 1:1 media and the shared
// LiveKit view for conferences. The server verifies both parties before handoff.
window.installOnceCall=function({call,api,finish,load,tone,notice,show,hide,busy}){
  let changing=false, incoming=null, linkTimer=null, pingTimer=null, picker=null;
  const root=document;
  function element(tag,parent,label,css){
    const e=root.createElement(tag); if(label)e.textContent=label;
    e.style.cssText=css||'';parent.append(e);return e;
  }
  const button='cursor:pointer;color:white;background:#6555df;border:0;border-radius:20px;font:600 15px system-ui;padding:13px 18px';
  const panel='position:fixed;inset:0;z-index:2147483599;background:#080b1abb;display:grid;place-items:center;color:white;font:16px system-ui';
  const inner='background:#181b30;border:1px solid #ffffff24;border-radius:26px;padding:22px;width:min(420px,92vw);box-sizing:border-box;max-height:92dvh;overflow:auto;text-align:center';
  const later=(ms,fn)=>setTimeout(fn,ms);
  function link(on){
    if(!on){clearInterval(linkTimer);linkTimer=null;return}
    if(linkTimer)return;
    const play=()=>{tone(330,.125,.095);later(160,()=>{if(linkTimer)tone(440,.15,.085)})};
    linkTimer=setInterval(play,2000);play();
  }
  function update(){
    const c=call();
    link(c.st==='answering'||c.st==='connecting'||(c.st==='active'&&!c.everUp&&!c.reconn));
    const host=root.getElementById('call');
    const old=root.getElementById('onceAdd');
    if(!host||c.st!=='active'||!c.everUp||c.reconn){
      old?.remove();picker?.remove();picker=null;return;
    }
    if(old)return;
    const btn=element('button',host,'＋ Добавить',button+';position:absolute;z-index:18;right:16px;top:calc(58px + env(safe-area-inset-top));background:#313956e6;box-shadow:0 1px 5px #0003');
    btn.id='onceAdd';btn.onclick=e=>{e.stopPropagation();choose()};
  }
  async function choose(){
    if(changing||picker)return;
    const c=call(),id=c.callId,wrap=picker=element('div',root.body,'',panel);
    const pane=element('div',wrap,'',inner);
    element('b',pane,'Добавить в звонок');
    element('p',pane,'Разовый звонок без создания чата','font-size:14px;opacity:.76');
    const field=element('input',pane,'','width:100%;padding:12px;border:0;border-radius:15px;box-sizing:border-box;background:#ffffff16;color:white;font:16px system-ui');field.placeholder='Поиск контактов';
    const list=element('div',pane,'Загрузка…','max-height:44dvh;overflow:auto;text-align:left;margin:12px 0');
    const close=()=>{wrap.remove();picker=null};
    element('button',pane,'Отмена',button+';background:#ffffff19;margin-right:8px').onclick=close;
    const add=element('button',pane,'Пригласить',button);
    const selected=new Set();add.disabled=true;
    const data=await api('','directory',{}).catch(()=>null);
    if(!wrap.isConnected||id!==call().callId)return close();
    const members=(data?.members||[]).filter(p=>p.id!==c.peer);
    function draw(){
      list.replaceChildren();
      for(const m of members.filter(x=>(x.name||'').toLowerCase().includes(field.value.trim().toLowerCase()))){
        const row=element('label',list,'','display:flex;gap:12px;align-items:center;padding:12px;cursor:pointer');
        const box=element('input',row,'','width:19px;height:19px;accent-color:#9271ff');box.type='checkbox';box.checked=selected.has(m.id);
        element('span',row,m.name||'Участник');
        box.onchange=()=>{
          if(box.checked&&selected.size>=20){box.checked=false;return}
          box.checked?selected.add(m.id):selected.delete(m.id);add.disabled=!selected.size;
          add.textContent=selected.size?'Пригласить ('+selected.size+')':'Пригласить';
        };
      }
      if(!list.children.length)list.textContent=data?'Нет доступных контактов':'Ошибка загрузки';
    }
    draw();field.oninput=draw;
    add.onclick=()=>{if(selected.size&&id===call().callId){close();convert(null,[...selected])}};
  }
  async function open(r,video=false,startMuted=false){
    show(false);link(true);
    try{
      await GCall.open({url:r.url,token:r.token,title:'Групповой звонок',video,startMuted,chat_id:r.chat_id,
        api:(a,extra)=>api(r.chat_id,a,extra),onLeave:()=>{link(false);hide()}});
    }finally{link(false)}
  }
  async function convert(p,ids=[]){
    const c=call(),session=c.callId,peer=c.peer;
    if(changing||!session||c.st!=='active'||c.reconn||busy()||GCall.active||p&&p.from_id!==peer)return;
    changing=true;
    try{
      if(!await load())throw Error('Не удалось загрузить звонок');
      if(c.callId!==session)return;
      const r=await api(p?.chat_id||'',p?'bridge':'convert',{peer,session,user_ids:ids});
      if(!r?.token){if(!p)notice(r?.error||'Не удалось перейти в групповой звонок');return}
      if(c.callId!==session||c.st!=='active')return;
      const video=!!c.video&&!c.camOff,muted=!!c.muted;
      await finish();await open(r,video,muted);
    }catch{notice('Не удалось перейти в групповой звонок')}finally{changing=false}
  }
  async function receive(p){
    const id=p?.chat_id;if(!id?.startsWith('tmp:')||incoming===id)return;
    const reject=()=>api(id,'decline',{}).catch(()=>{});
    if(incoming||call().st||GCall.active||busy()||changing){reject();return}
    incoming=id;
    const r=await api(id,'preview',{}).catch(()=>null);
    if(!r?.chat_id||call().st||busy()||GCall.active){incoming=null;return}
    show(true,r.from);
    const wrap=element('div',root.body,'',panel+';background:linear-gradient(150deg,#273858,#121427)');
    const pane=element('div',wrap,'',inner);
    element('h2',pane,'Групповой звонок');element('p',pane,r.from+' приглашает вас');
    element('p',pane,'В звонке · '+r.names.join(', '),'font-size:15px;line-height:1.55;opacity:.8;margin:24px 0;overflow-wrap:anywhere');
    const ring=()=>{tone(440,.22,.11);later(255,()=>{if(incoming===id)tone(554,.26,.09)})};
    ring();pingTimer=setInterval(ring,2600);
    const stop=()=>{clearInterval(pingTimer);incoming=null;wrap.remove()};
    later(45000,()=>{if(incoming===id){stop();hide()}});
    element('button',pane,'Отклонить',button+';background:#d53951;margin-right:10px').onclick=()=>{stop();hide();reject()};
    element('button',pane,'Принять',button+';background:#168758').onclick=async()=>{
      stop();changing=true;
      try{
        if(!await load())throw Error();
        const reply=await api(id,'join',{});
        if(!reply?.token||call().st)throw Error();
        await open(reply);
      }catch{hide();notice('Не удалось присоединиться к звонку')}finally{changing=false}
    };
  }
  return {update,receive,bridge:p=>convert(p),occupied:()=>!!incoming||changing||!!window.GCall?.active};
};
