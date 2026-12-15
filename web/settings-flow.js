
/* LUMO_WEB_SETTINGS_FLOW_20261215 */
;(function(){
  const css=document.createElement('style');css.id='lumo-settings-flow-css';
  css.textContent=[
    'body:has(#pane:not(.hidden) .lmsflow .lmsbar) #tophead,body:has(#pane:not(.hidden) .lmsflow .sphead) #tophead,body:has(#pane:not(.hidden) .lmsflow .petop2) #tophead{display:none!important}.spage.lmsflow{max-width:620px!important;margin:0 auto!important;padding:0 14px 100px!important;box-sizing:border-box;color:var(--text);font-family:inherit}',
    '.lmsflow *{box-sizing:border-box}.lmsflow button{font-family:inherit;cursor:pointer;color:inherit}.lmsflow button:focus-visible,.lmsflow [role=button]:focus-visible{outline:2px solid var(--a1);outline-offset:3px}',
    '.lmsbar{position:sticky;top:0;z-index:8;display:flex;align-items:center;justify-content:space-between;gap:12px;padding:8px 0 12px;background:var(--bg);min-height:60px}.lmsbar b{font-size:17px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;max-width:55%}',
    '.lmsglass{border:1px solid rgba(140,140,165,.18);background:var(--panel2,var(--panel));border-radius:999px;min-height:40px;padding:0 15px;display:inline-flex;align-items:center;justify-content:center;gap:7px;font-size:14px;font-weight:650;transition:transform .23s cubic-bezier(.2,.8,.2,1),background .18s}.lmsglass:active,.lmsquick button:active,.lmstile:active{transform:scale(.94)}.lmsglass .i{width:20px;height:20px}.lmscircle{width:42px;padding:0;flex:none}',
    '.lmshero{background:linear-gradient(135deg,rgba(124,92,255,.15),rgba(112,132,180,.05)),var(--panel);border-radius:24px;padding:16px;margin:0 0 10px}.lmsidentity{display:flex;align-items:center;gap:14px;min-width:0}.lmsidentity .av{width:74px!important;height:74px!important;min-width:74px!important;font-size:28px!important}.lmsidentity .lmsavatar{padding:0;border:0;background:none;display:flex;flex:none;border-radius:50%}.lmsidentity strong{font-size:23px;line-height:1.2;display:block;overflow-wrap:anywhere}.lmsidentity small{font-size:14px;color:var(--muted);display:block;margin-top:5px}.lmsquick{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:7px;margin-top:15px}.lmsquick button{min-width:0;display:flex;align-items:center;justify-content:center;flex-direction:column;gap:5px;padding:10px 3px;border:1px solid rgba(145,145,170,.17);background:var(--panel2,var(--panel));border-radius:17px;font-size:11px;font-weight:550;transition:transform .24s cubic-bezier(.2,.8,.2,1)}.lmsquick .i{width:21px;height:21px}',
    '.lmstiles{display:grid;grid-template-columns:1fr 1fr;gap:10px;margin-bottom:12px}.lmstile{border:0;border-radius:20px;min-width:0;text-align:left;padding:14px;background:var(--panel);display:flex;flex-direction:column;gap:5px;min-height:104px;transition:transform .24s cubic-bezier(.2,.8,.2,1)}.lmstile.lmswallet{background:linear-gradient(130deg,var(--a1,#7c5cff),var(--a2,#497fea));color:white!important}.lmstile.lmspremium{background:linear-gradient(135deg,rgba(124,92,255,.14),rgba(124,92,255,.05)),var(--panel)}.lmstile .lmslabel{display:flex;justify-content:space-between;align-items:center;font-size:10px;font-weight:700;letter-spacing:.04em}.lmstile .i{width:18px;height:18px}.lmstile strong{font-size:23px;font-weight:750;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.lmstile small{font-size:12px;opacity:.85}',
    '.lmssearch{display:flex;gap:8px;align-items:center;border:1px solid rgba(140,140,160,.13);background:var(--panel);border-radius:23px;padding:11px 14px;margin:0 0 12px}.lmssearch .i{width:18px;height:18px;color:var(--muted);flex:none}.lmssearch input{width:100%;min-width:0;border:0!important;outline:0;background:transparent!important;color:var(--text);font:inherit;font-size:15px;padding:0}.lmssearch input::placeholder{color:var(--muted)}.lmssearch button{padding:0;border:0;background:none}',
    '.lmsflow .lmstitle{font-size:12px;color:var(--muted);font-weight:600;letter-spacing:.015em;margin:19px 13px 8px}.lmsflow .setgrp,.lmsflow .pecard{margin:0 0 12px!important;background:var(--panel)!important;border:1px solid rgba(140,140,165,.08);border-radius:20px!important;padding:0!important;overflow:hidden;box-shadow:none!important}.lmsflow .setgrp .set,.lmsflow .pecard .perow{min-height:51px;padding:10px 14px!important;display:flex;align-items:center;gap:12px;background:none;border:0;border-radius:0;color:var(--text);cursor:pointer}.lmsflow .setgrp .set+.set{border-top:1px solid rgba(145,145,165,.12)}.lmsflow .set .sic,.lmsflow .perow .sic{width:32px;height:32px;min-width:32px;border-radius:10px;margin:0}.lmsflow .set .sl,.lmsflow .perow .sl{font-size:15px;font-weight:500;min-width:0;flex:1}.lmsflow .setsub{font-size:12px;color:var(--muted)}.lmsflow .chev{color:var(--muted)}.lmsflow .sval,.lmsflow .peval{font-size:13px;color:var(--muted);max-width:43%;white-space:normal;text-align:right}.lmsflow .setgrp .set:active,.lmsflow .pecard .perow:active{background:rgba(127,127,150,.08)}',
    '.lmsflow .lmslinks{display:flex;gap:12px;justify-content:center;align-items:center;flex-wrap:wrap;margin:15px 0;color:var(--muted);font-size:13px}.lmslinks button{border:0;background:none;color:var(--a1);padding:5px;font-weight:600}.lmsflow .sfoot{font-size:12px;color:var(--muted);padding:8px 0;text-align:center}',
    '.lmsflow .lmsintro{border-radius:24px;padding:20px 16px;margin-bottom:12px;background:linear-gradient(140deg,rgba(124,92,255,.14),transparent),var(--panel);text-align:center}.lmsintro .lmsbadge{width:58px;height:58px;border-radius:20px;display:grid;place-items:center;margin:0 auto 10px;background:var(--panel2,var(--panel));color:var(--a1)}.lmsintro .i{width:30px;height:30px}.lmsintro h2{margin:3px 0 7px;font-size:20px}.lmsintro p{font-size:13px;line-height:1.45;color:var(--muted);margin:0}.lmsflow .pein,.lmsflow .inp{border-radius:18px!important}.lmsflow .sphead{position:sticky;top:0;z-index:7;background:var(--bg);padding:8px 0 12px;margin:0 0 6px}.lmsflow .sphead .hbtn{border-radius:50%;background:var(--panel)}',
    '.lmsflow .lmsprofile{text-align:center}.lmsprofile .av{width:100px!important;height:100px!important;font-size:38px!important;margin:4px auto 10px}.lmsprofile h2{margin:5px 0;font-size:25px}.lmsprofile .lmsname{color:var(--muted);font-size:14px}.lmsprofile .lmsbio{white-space:pre-wrap;overflow-wrap:anywhere;margin:12px 0 0}.lmsaccount{display:flex;align-items:center;gap:12px;padding:12px 6px;width:100%;border:0;background:none;text-align:left;color:var(--text);cursor:pointer}.lmsaccount .av{width:44px!important;height:44px!important;min-width:44px}.lmsaccount span{flex:1;min-width:0;overflow-wrap:anywhere}.lmsaccount small{display:block;color:var(--muted);margin-top:3px}.lmsaccount .i{width:20px;height:20px}.lmsaccounts .lmsglass{margin-top:8px;width:100%}.lmsaccounts .lmsexit{color:var(--danger);margin-top:12px}.lmsflow [hidden]{display:none!important}.lmsempty{color:var(--muted);text-align:center;padding:22px;font-size:14px}.lmsform{display:flex;flex-direction:column;gap:10px;padding:12px}.lmsform label{font-size:13px;color:var(--muted)}.lmsform input{width:100%;min-height:44px;border:1px solid rgba(140,140,160,.2);background:var(--panel2,var(--panel));color:var(--text);border-radius:16px;padding:10px 13px;font:inherit}.lmsform button{min-height:44px}',
    '@media(max-width:360px){.spage.lmsflow{padding-left:9px!important;padding-right:9px!important}.lmsidentity strong{font-size:20px}.lmsidentity .av{width:62px!important;height:62px!important;min-width:62px!important}.lmsquick button{font-size:10px}.lmstile strong{font-size:20px}}@media(prefers-reduced-motion:reduce){.lmsflow *, .lmsaccounts *{transition:none!important;animation:none!important}}'
  ].join('\n');document.head.appendChild(css);
  const oldRender=renderSettings,oldPriv=myPriv;
  myPriv=function(k){if(k==='phone')return S.me?.privacy?.phone||'contacts';return oldPriv(k)};
  if(!PRIV_ITEMS.some(x=>x[0]==='phone')) PRIV_ITEMS.unshift(['phone','Номер телефона','Кто видит мой номер телефона?','Если выбрать «Никто», друзья не найдут вас по номеру в записной книжке.',1]);
  if(!PRIV_ITEMS.some(x=>x[0]==='forward')) PRIV_ITEMS.push(['forward','Пересылка сообщений','Кто может добавлять ссылку на мой профиль при пересылке?','Выберите, кому разрешено указывать ваш профиль при пересылке.',1]);
  SPAGES.chats='Данные и память';SPAGES.myprofile='Мой профиль';SPAGES.twofa='Двухэтапная защита';
  const g=id=>document.getElementById(id);
  const node=(tag,cls,html)=>{const e=document.createElement(tag);if(cls)e.className=cls;if(html!==undefined)e.innerHTML=html;return e};
  const btn=(cls,html,fn,label)=>{const b=node('button',cls,html);b.type='button';if(label)b.setAttribute('aria-label',label);b.onclick=fn;return b};
  const act=(id)=>{const e=g(id);if(e)e.click()};
  const row=(id,icon,color,title,sub,fn)=>{const t=document.createElement('template');t.innerHTML=srow(id,icon,color,title,sub||'');const e=t.content.firstElementChild;e.onclick=fn;return e};
  const heading=t=>node('div','lmstitle',esc(t));
  const group=(parent,title,rows)=>{rows=rows.filter(Boolean);if(!rows.length)return;if(title)parent.append(heading(title));const d=node('div','setgrp');rows.forEach(x=>{if(x.classList.contains('perow'))x.classList.add('set','srow');if(x.tagName!=='BUTTON'&&!x.querySelector('input,button,textarea,select')){x.setAttribute('role','button');x.tabIndex=0;x.onkeydown=e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();x.click()}}}d.append(x)});parent.append(d);return d};
  const label=(e,t)=>{if(!e)return;const s=e.querySelector('.sl');if(s){const sub=s.querySelector('.setsub');s.textContent=t;if(sub)s.append(sub)}};
  const sectionHero=(icon,title,detail)=>node('div','lmsintro','<div class="lmsbadge">'+ic(icon)+'</div><h2>'+esc(title)+'</h2><p>'+esc(detail)+'</p>');
  const makeBar=(title,back,right)=>{const b=node('div','lmsbar');b.append(btn('lmsglass lmscircle',ic(back?'back':'qr'),back||showMyQr,back?'Назад':'Мой QR-код'),node('b','',esc(title)),btn('lmsglass',right?'Изм.':ic('qr'),right||showMyQr,right?'Изменить профиль':'QR-код'));return b};
  const accountModal=()=>{
    if(!S.me)return;const owner=S.me.id;const me=S.me;
    const c=modal('Мои аккаунты','<div class="lmsaccounts" id="lmsAccountSheet"></div>',[]);
    const box=g('lmsAccountSheet');if(!box)return;
    const accounts=[{id:me.id,name:me.name,username:me.username,avatar:me.avatar_url,color:me.color},...accList().filter(a=>a.id!==owner)];
    accounts.forEach(a=>{const current=a.id===owner;const b=btn('lmsaccount',avatar({name:a.name,avatar:a.avatar,color:a.color||0},'s')+'<span><b>'+esc(a.name||'Аккаунт')+'</b><small>@'+esc(a.username||'')+'</small></span>'+(current?ic('check'):ic('down','mini rot')),()=>{if(!current){c();accSwitch(a.id)}});if(current)b.setAttribute('aria-current','true');box.append(b)});
    box.append(btn('lmsglass',ic('userplus')+' Добавить аккаунт',()=>{c();accAdd()}),btn('lmsglass lmsexit',ic('logout')+' Выйти из аккаунта',()=>{c();confirmBox('Выйти из аккаунта?','Выйти',()=>{try{accSave(accList().filter(a=>a.id!==owner))}catch{}logout()})}));
  };
  let walletCache=null,walletRequest=null;
  function balanceInto(e,uid){
    if(walletCache&&walletCache.uid===uid&&Date.now()-walletCache.time<10000){e.textContent=walletCache.value;return}
    if(!walletRequest||walletRequest.uid!==uid){const promise=sb.rpc('lm_wallet_me').then(({data,error})=>{if(error)throw error;const w=Array.isArray(data)?data[0]:data;if(!w||!Number.isFinite(Number(w.balance)))throw Error('balance');const value=Number(w.balance).toLocaleString('ru-RU');walletCache={uid,value,time:Date.now()};return value});walletRequest={uid,promise};promise.finally(()=>{if(walletRequest?.promise===promise)walletRequest=null}).catch(()=>{})}
    walletRequest.promise.then(v=>{if(e.isConnected&&S.me?.id===uid)e.textContent=v}).catch(()=>{if(e.isConnected)e.textContent='—'});
  }
  function main(box){
    const me=S.me;const ids=['sProf','sSaved','sCalls','sDev','sNotifP','sPriv','sLook','sChats','sInvite','sScanQr','sAbout','sAdmin','sPrem','lxWal','lxGif','lfSDnd','lfSCap','lfSSt'];
    const original=Object.fromEntries(ids.map(id=>[id,g(id)]));const footer=box.querySelector('.sfoot');
    const bar=makeBar('Настройки',null,()=>setSPage('profile'));const hero=node('div','lmshero');const identity=node('div','lmsidentity');
    identity.append(btn('lmsavatar',avatar({name:me.name,avatar:me.avatar_url,color:me.color},'l'),()=>setSPage('myprofile'),'Мой профиль'),node('div','','<strong>'+esc(me.name||'')+pMark(me)+'</strong><small>@'+esc(me.username||'')+'</small>'));
    const quick=node('div','lmsquick');[['user','Мой профиль',()=>setSPage('myprofile')],['qr','QR-код',showMyQr],['users','Аккаунты',accountModal]].forEach(x=>quick.append(btn('',ic(x[0])+'<span>'+x[1]+'</span>',x[2])));
    hero.append(identity,quick);
    const tiles=node('div','lmstiles');const wallet=btn('lmstile lmswallet','<span class="lmslabel">КОШЕЛЁК '+ic('star')+'</span><strong id="lmsBalance">…</strong><small>люмены</small>',()=>{});wallet.id='lxWal';if(!original.lxWal){wallet.disabled=true;wallet.querySelector('small').textContent='Недоступен';}
    tiles.append(wallet,btn('lmstile lmspremium','<span class="lmslabel">ПОДПИСКА '+ic('star')+'</span><strong>Premium</strong><small>'+(me.premium?'Активна':'Подробнее')+'</small>',openPremium));
    const search=node('div','lmssearch',ic('search')+'<input type="search" aria-label="Поиск по настройкам" placeholder="Поиск по настройкам" autocomplete="off"><button type="button" aria-label="Очистить поиск">'+ic('x')+'</button>');
    const body=node('div','lmsmainbody'),results=node('div','lmsresults');results.hidden=true;
    box.replaceChildren(bar,hero,tiles,search,body,results);
    const dnd=original.lfSDnd||row('lfSDnd','moon','#9276e5','Не беспокоить','',()=>{});
    label(original.sChats,'Данные и память');label(original.lxGif,'Мои подарки');
    if(original.sAdmin)group(body,'',[original.sAdmin]);
    group(body,'Основное',[original.sLook,original.sNotifP,original.sPriv,original.sChats,original.sDev]);
    group(body,'Возможности Lumo',[original.sSaved,original.lxGif,original.lfSSt,original.lfSCap]);
    group(body,'Дополнительно',[original.sCalls,dnd,original.sScanQr]);
    const links=node('div','lmslinks');links.append(btn('','Пригласить друзей',()=>{const el=original.sInvite;if(el)el.click()}),node('span','','·'),btn('','О Lumo',()=>setSPage('about')));body.append(links);if(footer)body.append(footer);
    const entries=[
      ['Мой профиль','user',()=>setSPage('myprofile')],['Редактировать профиль','edit',()=>setSPage('profile')],['QR-код','qr',showMyQr],['Аккаунты','users',accountModal],['Кошелёк и люмены','star',()=>wallet.click()],['Lumo Premium','star',openPremium],
      ['Оформление, темы, обои и цвета','palette',()=>setSPage('look')],['Уведомления и звуки','bell',()=>setSPage('notif')],['Конфиденциальность','lock',()=>setSPage('privacy')],['Данные и память','db',()=>setSPage('chats')],['Устройства и активные сеансы','laptop',()=>setSPage('devices')],['Номер телефона','phone',()=>setSPage('phone')],['Двухэтапная защита','shield',()=>setSPage('twofa')],['Заблокированные','ban',blockedDlg],['Избранное','bookmark',()=>{setTab('chats');openDM(S.me.id)}],['Контакты','contact',()=>setTab('contacts')],['Не беспокоить','moon',()=>dnd.click()],['О Lumo','info',()=>setSPage('about')]
    ];
    [['Мои подарки','gift','lxGif'],['Огоньки','flame','lfSSt'],['Капсулы времени','clock','lfSCap'],['Сканировать QR-код','qr','sScanQr'],['Админ-панель','shield','sAdmin']].forEach(x=>{if(original[x[2]])entries.push([x[0],x[1],()=>original[x[2]].click()])});
    const pane=g('pane');if(pane&&!pane.dataset.lmsScroll){pane.dataset.lmsScroll='1';pane.addEventListener('scroll',()=>{const current=pane.querySelector('.lmsflow .lmsbar b'),hero=pane.querySelector('.lmsflow .lmsidentity');if(current&&hero&&S.tab==='settings'&&SP.page==='main'){current.textContent=pane.scrollTop>110?S.me?.name||'Настройки':'Настройки'}},{passive:true})} const input=search.querySelector('input');const filter=()=>{const q=input.value.trim().toLocaleLowerCase('ru');body.hidden=!!q;results.hidden=!q;hero.hidden=!!q;tiles.hidden=!!q;results.replaceChildren();if(!q)return;const matching=entries.filter(x=>x[0].toLocaleLowerCase('ru').includes(q));if(matching.length)group(results,'Результаты поиска',matching.map(x=>row('',x[1],'#9276e5',x[0],'',x[2])));else results.append(node('div','lmsempty','Ничего не найдено'))};
    input.addEventListener('input',filter);search.querySelector('button').onclick=()=>{input.value='';filter();input.focus()};
    if(original.lxWal)balanceInto(wallet.querySelector('strong'),me.id);else wallet.querySelector('strong').textContent='—';
  }
  function profile(box){
    const me=S.me;box.replaceChildren(makeBar('Мой профиль',()=>setSPage('main'),()=>setSPage('profile')));
    const hero=node('div','lmshero lmsprofile');hero.innerHTML=avatar({name:me.name,avatar:me.avatar_url,color:me.color},'l')+'<h2>'+esc(me.name||'')+pMark(me)+'</h2><div class="lmsname">@'+esc(me.username||'')+'</div>';
    if(me.bio)hero.append(node('div','lmsbio',esc(me.bio)));
    const quick=node('div','lmsquick');quick.append(btn('',ic('edit')+'<span>Изменить</span>',()=>setSPage('profile')),btn('',ic('qr')+'<span>QR-код</span>',showMyQr),btn('',ic('link')+'<span>Поделиться</span>',async()=>{const url=location.origin+location.pathname+'#@'+me.username;try{if(navigator.share){await navigator.share({title:'Lumo',url});return}await navigator.clipboard.writeText(url);toast('Ссылка скопирована')}catch{}}));hero.append(quick);box.append(hero);
    group(box,'Информация',[row('','at','#9276e5','Имя пользователя','@'+esc(me.username||''),()=>setSPage('uname')),row('','phone','#61bea2','Номер телефона',S.myPhone?esc(fmtPh(S.myPhone)):'Посмотреть',()=>setSPage('phone')),row('','palette','#9276e5','Персональные цвета','',()=>{SP.color=undefined;setSPage('colors')})]);
    group(box,'Профиль',[row('tgSStyle','palette','#b185ea','Оформление профиля','',()=>{}),row('tgSMus','music','#e48b95','Музыка профиля','',()=>{}),row('tgSPosts','tgrid','#649de6','Опубликованные истории','',()=>{}),row('tgSArc','tarch','#86b8c2','Архив историй','',()=>{})]);
  }
  function privacy(box){
    const back=box.querySelector('.sphead'),items=[...box.querySelectorAll('[data-pk]')];
    const byKey=new Map(items.map(e=>[e.dataset.pk,e]));const blocked=g('sBlocked'),lock=g('sLock'),e2e=g('sE2E'),out=g('sOutAll');
    const sec=row('lmsTwofa','shield','#e9ad68','Двухэтапная защита','Загрузка…',()=>setSPage('twofa'));
    box.replaceChildren(...(back?[back]:[]),sectionHero('shield','Ваше пространство','Контролируйте видимость данных и безопасность аккаунта.'));
    const order=['phone','seen','photo','bio','birthday','forward','calls','voice','messages','invites'];
    const icons={phone:'phone',seen:'clock',photo:'image',bio:'user',birthday:'cake',forward:'send',calls:'phone',voice:'mic',messages:'chat',invites:'users'};
    order.forEach(k=>{const e=byKey.get(k);if(e&&!e.querySelector('.sic')){const t=document.createElement('template');t.innerHTML=sic(icons[k],'#649de6');e.prepend(t.content.firstElementChild);e.classList.add('set','srow')}});
    group(box,'Конфиденциальность',[...order.map(k=>byKey.get(k)),...items.filter(e=>!order.includes(e.dataset.pk)),blocked]);
    group(box,'Безопасность',[lock,sec,e2e,row('','laptop','#649de6','Активные сеансы','',()=>setSPage('devices'))]);
    box.append(node('div','pehint','Настройки видимости применяются к вашему аккаунту.'));
    group(box,'',[row('','info','#61bea2','Политика конфиденциальности','',()=>window.lmPolicy()),out]);
    sb.rpc('lm_my_phone').then(({data,error})=>{const sub=sec.querySelector('.setsub');if(sub&&sec.isConnected)sub.textContent=error?'Не удалось проверить':data?.tfa?'Включена':'Выключена'}).catch(()=>{});
  }
  async function twofa(box){
    const owner=S.me.id;box.replaceChildren(makeBar('Двухэтапная защита',()=>setSPage('privacy'),()=>setSPage('profile')),sectionHero('shield','Двухэтапная защита','Дополнительный пароль при входе на новом устройстве.'));
    const state=node('div','setgrp'),form=node('form','lmsform');form.append(node('div','','Загрузка…'));state.append(form);box.append(state);
    try{const {data,error}=await sb.rpc('lm_my_phone');if(error)throw error;if(!box.isConnected||S.me?.id!==owner||SP.page!=='twofa')return;
      const enabled=!!data?.tfa;form.replaceChildren(node('strong','',enabled?'Защита включена':'Защита выключена'));
      const field=(title,type,auto)=>{const l=node('label','',esc(title));const f=document.createElement('input');f.type=type;f.autocomplete=auto;f.maxLength=128;l.append(f);form.append(l);return f};
      const old=enabled?field('Текущий пароль','password','current-password'):null,newpw=field(enabled?'Новый пароль':'Пароль (не менее 4 символов)','password','new-password'),repeat=field('Повторите пароль','password','new-password'),hint=field('Подсказка (необязательно)','text','off');hint.maxLength=100;
      const save=btn('btn primary w',enabled?'Сменить пароль':'Включить защиту',async()=>{if(save.disabled||S.me?.id!==owner)return;if(newpw.value.length<4||newpw.value!==repeat.value)return toast('Пароли не совпадают или слишком короткие');save.disabled=true;try{const {error}=await sb.rpc('lm_tfa_set',{p_old:old?.value||'',p_new:newpw.value,p_hint:hint.value});if(error)throw error;toast('Защита сохранена');if(box.isConnected&&SP.page==='twofa')renderSettings()}catch(e){toast(e.message||'Не удалось сохранить')}finally{save.disabled=false}});form.append(save);form.onsubmit=e=>{e.preventDefault();save.click()};
      if(enabled)form.append(btn('btn ghost w','Отключить защиту',()=>{if(!old.value)return toast('Введите текущий пароль');confirmBox('Отключить двухэтапную защиту?','Отключить',async()=>{if(S.me?.id!==owner)return;const {error}=await sb.rpc('lm_tfa_remove',{p_pwd:old.value});if(error)return toast(error.message);toast('Защита отключена');if(box.isConnected&&SP.page==='twofa')renderSettings()})}));
    }catch{if(box.isConnected)form.replaceChildren(node('div','','Не удалось загрузить состояние защиты'),btn('lmsglass','Повторить',()=>renderSettings()))}
  }
  function notifications(box){
    const back=box.querySelector('.sphead'),groups=[...box.querySelectorAll('.setgrp')],notes=[...box.querySelectorAll('.fhint')];
    box.replaceChildren(...(back?[back]:[]),sectionHero('bell','Всегда на связи','Управляйте уведомлениями, звуком и режимом тишины.'));
    box.append(heading('Уведомления'));groups.forEach(e=>box.append(e));notes.forEach(e=>box.append(e));
    group(box,'Режим тишины',[row('lfSDnd','moon','#9276e5','Не беспокоить','',()=>{})]);
    const tg=S.tg&&S.tg.enabled;
    group(box,'Telegram',[row('','send','#649de6',tg?'Уведомления в Telegram подключены':'Подключить Telegram','',()=>{if(tg)confirmBox('Отключить уведомления в Telegram?','Отключить',async()=>{const {error}=await sb.from('lm_tg_links').update({enabled:false}).eq('user_id',S.me.id);if(error)return toast(error.message);await loadTg();toast('Отключено');renderSettings()});else tgWaitLink()})]);
  }
  renderSettings=function(){
    if(S.tab!=='settings'||!S.me)return oldRender.apply(this,arguments);
    const page=SP.page||'main';
    if(page==='myprofile'||page==='twofa'){
      const pane=g('pane');if(!pane)return;const box=node('div','spage sinner lmsflow');pane.replaceChildren(box);
      if(page==='myprofile')profile(box);else twofa(box);return;
    }
    const result=oldRender.apply(this,arguments);
    const box=g('pane')?.querySelector('.spage');if(!box)return result;
    try{
      box.classList.add('lmsflow');
      if(page==='main')main(box);
      else if(page==='privacy')privacy(box);
      else if(page==='notif')notifications(box);
      else if(page==='look'){box.querySelector('.sphead')?.after(sectionHero('palette','Ваш стиль','Настройте тему, цвета, обои и размер текста.'))}
      else if(page==='chats'){box.querySelector('.sphead')?.after(sectionHero('db','Данные и память','Управляйте локальными данными браузера.'))}
      else if(page==='devices'){box.querySelector('.sphead')?.after(sectionHero('laptop','Ваши устройства','Проверяйте активные сеансы и завершайте ненужные.'))}
      else if(page==='phone')group(box,'Конфиденциальность',[row('','lock','#649de6','Кто видит мой номер',privLabel(myPriv('phone')),()=>{SP.key='phone';SP.back='phone';setSPage('pk')})]);
    }catch(err){console.warn('Lumo settings flow:',err);oldRender.apply(this,arguments)}
    return result;
  };
})();

/* LUMO_WEB_NATIVE_PARITY_20261215 */
;(function(){
  const style=document.createElement('style');style.id='lumo-native-parity';
  style.textContent=String.raw`
#pane:has(>.lmsflow){padding-inline:0!important;background:var(--bg)!important;overflow-x:hidden}
.spage.lmsflow{--lms-gutter:14px;width:100%;padding-inline:var(--lms-gutter)!important;min-height:100%;background:var(--bg)}
.lmsflow .lmsbar,.lmsflow .sphead,.lmsflow .pmtop,.lmsflow .petop2{margin-inline:calc(-1 * var(--lms-gutter))!important;padding:8px var(--lms-gutter) 12px!important;background:var(--bg)!important;position:sticky;top:0;z-index:9;min-height:60px;animation:none!important;transform:none!important;opacity:1!important;box-shadow:none}
.lmsflow .lmsbar{display:grid;grid-template-columns:minmax(44px,1fr) minmax(0,auto) minmax(44px,1fr);gap:8px}
.lmsflow .lmsbar b{max-width:none;text-align:center;min-width:0}
.lmsflow .lmsbar>:first-child{justify-self:start}.lmsflow .lmsbar>:last-child{justify-self:end}
.lmsflow .lmsglass,.lmsflow .sphead .hbtn,.lmsflow .pmtop .hbtn,.lmsflow .petop2 .pebtn{min-height:44px;border-radius:999px;background:var(--panel2,var(--panel));border:1px solid var(--line);box-shadow:none}
.lmsflow .lmscircle,.lmsflow .sphead .hbtn,.lmsflow .pmtop .hbtn{width:44px;height:44px;flex:none}
.lmsflow .lmsquick button{min-height:60px}.lmsflow .setgrp,.lmsflow .pecard{border-radius:22px!important}
.lmsflow input:not([type=checkbox]):not([type=radio]):not([type=range]):not([type=color]),.lmsflow textarea,.lmsflow select{max-width:100%;min-width:0;border-radius:16px}
.lmsflow .setgrp .set .sic{border-radius:10px}.lmsflow .setgrp .set .sl{overflow-wrap:anywhere}
body:has(#pane:not(.hidden) .lmsflow .pmtop) #tophead{display:none!important}
.lmsflow .pmpage{padding-bottom:30px}
.lmsflow .pmtop{display:grid;grid-template-columns:44px 1fr 44px;align-items:center;text-align:center;font-size:17px;font-weight:700}
.lmsflow .pmhero{margin:8px 0 16px;padding:20px 96px 20px 18px;min-height:153px;display:flex;flex-direction:column;justify-content:center;text-align:left;background:linear-gradient(135deg,#30234c,#6949a3);border-radius:26px;color:white}
:root[data-theme=light] .lmsflow .pmhero{background:linear-gradient(135deg,#ebe1ff,#cdbbff,#a99af8);color:#302254}
.lmsflow .pmhero svg.pmstar{position:absolute;right:10px;top:50%;width:82px;height:82px;transform:translateY(-50%) rotate(-9deg);animation:none;filter:none}
.lmsflow .pmhero .pmsp{display:none}.lmsflow .pmhero h1{font-size:21px;line-height:1.15;letter-spacing:0;margin:0 0 8px}.lmsflow .pmhero p{font-size:13px;color:inherit;opacity:.8;margin:0}
.lmsflow .lmp-status{align-self:flex-start;border-radius:99px;background:rgba(255,255,255,.25);padding:6px 10px;margin-bottom:8px;font-size:12px;font-weight:650;line-height:1.3}
.lmsflow .pmsec{font-size:20px;text-transform:none;color:var(--text);font-weight:750;letter-spacing:0;margin:20px 0 10px}
.lmsflow .pmplans{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:7px;background:none;margin:0;overflow:visible}
.lmsflow .pmplan{display:flex;flex-direction:column;align-items:flex-start;gap:7px;padding:11px 9px;border-radius:18px;border:1px solid var(--line);background:var(--panel);min-width:0}
.lmsflow .pmplan.on{border:2px solid var(--a1);padding:10px 8px;background:var(--active)}.lmsflow .pmplan+.pmplan::before{display:none}
.lmsflow .pmplan .pt{width:100%;flex:1}.lmsflow .pmplan .pt b{font-size:14px;overflow-wrap:anywhere}.lmsflow .pmplan .pt small{font-size:11px;line-height:1.35}.lmsflow .pmplan .pp{white-space:normal;font-size:12px;line-height:1.25}
.lmsflow .pmbadge{margin:4px 0 0;display:table;font-size:10px}.lmsflow .pmrad{width:18px;height:18px}.lmsflow .pmplan.on .pmrad::after{width:7px;height:7px}
.lmsflow .pmfeats{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px;background:none;margin:0;overflow:visible}
.lmsflow .pmf{display:flex;flex-direction:column;gap:8px;padding:12px;border-radius:18px;background:var(--panel);border:1px solid var(--line);min-height:114px;min-width:0}.lmsflow .pmf+.pmf::before{display:none}.lmsflow .pmf b{font-size:14px;overflow-wrap:anywhere}.lmsflow .pmf span.d{font-size:12px;line-height:1.35}.lmsflow .pmf .pi{width:35px;height:35px}
.lmsflow .pmabout{margin:0;background:var(--panel);border-radius:22px;font-size:14px}
.lmsflow .pmbtn{position:static;margin:12px 0;z-index:auto}.lmsflow .pmbtn button{min-height:50px;height:auto;padding:12px;font-size:16px;box-shadow:none}
.lmsflow .lmp-gift{width:100%;text-align:left;display:flex;align-items:center;gap:12px;background:var(--panel2);border:1px solid var(--line);border-radius:22px;padding:14px;min-height:64px}.lmp-gift span{flex:1}.lmp-gift small{display:block;color:var(--muted);margin-top:4px}
.ov .modal.lxw2m{background:var(--bg);border-radius:26px;max-width:calc(100vw - 20px);width:520px}
.lxw2m .mh{position:sticky;top:0;z-index:4;background:var(--bg);padding-block:8px}.lxw2m .mh h3{font-size:17px}.lxw2m .mh .ib{border-radius:50%;background:var(--panel2);min-width:44px;min-height:44px}
.lxw2.lmw-native{padding:0 0 12px;text-align:left;color:var(--text)}.lmw-native *{box-sizing:border-box}
.lmw-native .bc{padding:0;background:none;margin:4px 0 0;border-radius:28px;overflow:visible}
.lmw-card{width:100%;min-height:180px;display:flex;flex-direction:column;align-items:flex-start;text-align:left;gap:8px;position:relative;overflow:hidden;padding:18px;border-radius:28px;color:#fff;background:linear-gradient(135deg,#514de3,#7759e9,#9388ff);border:1px solid rgba(255,255,255,.22)}
:root:not([data-theme=light]) .lmw-card{background:linear-gradient(135deg,#141526,#332454,#5351bd)}
.lmw-card{touch-action:pan-y}.lmw-card.is-reverse,.lmw-card:not(.is-reverse):focus-visible{animation:lmw-flip .28s ease-out}@keyframes lmw-flip{0%{transform:perspective(650px) rotateY(-80deg);opacity:.55}100%{transform:perspective(650px) rotateY(0);opacity:1}}
.lmw-card:after{content:'';position:absolute;right:-58px;bottom:2px;width:205px;height:84px;border:1px solid rgba(255,255,255,.32);border-radius:50%;transform:rotate(-30deg);pointer-events:none}
.lmw-card .lmw-cardbrand{font-size:16px;font-weight:700}.lmw-card .lmw-cardhint{margin-top:auto;font-size:12px;opacity:.78}.lmw-card .bn{justify-content:flex-start;font-size:clamp(25px,8vw,39px);max-width:100%;gap:5px}.lmw-card .bn span{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.lmw-card .bl{color:#fff;font-size:12px;opacity:.78}.lmw-card .lmw-reverse{display:none;font-size:14px;line-height:1.4;margin:auto 0}.lmw-card.is-reverse .lmw-reverse{display:block}.lmw-card.is-reverse .bn,.lmw-card.is-reverse .lmw-cardhint,.lmw-card.is-reverse .bl{display:none}.lmw-card .lmw-flip{position:absolute;top:16px;right:16px;font-size:11px;opacity:.8}
.lmw-native .lmw-actions{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:7px;margin:12px 0 20px}
.lmw-native .lmw-actions button{background:var(--panel2);color:var(--text);border:1px solid var(--line);border-radius:17px;min-width:0;min-height:65px;font-size:11px;font-weight:650;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:5px;padding:7px 2px;white-space:normal}
.lmw-native .lmw-actions svg{width:23px;height:23px}.lmw-native .lmw-actions button:active,.lmp-gift:active{transform:scale(.97)}
.lmw-native .bb{display:block;margin:10px 0}.lmw-native .bb #w2Cl{width:100%;height:48px;border-radius:999px}.lmw-native .cp,.lmw-native .lmw-history-title{color:var(--text);font-size:19px;font-weight:750;letter-spacing:0;text-transform:none;margin:18px 0 10px}.lmw-native .cd,.lmw-native .pr{border-radius:22px;background:var(--panel);border:1px solid var(--line)}
.lmw-native .op{min-width:0}.lmw-native .op .t{min-width:0;overflow-wrap:anywhere}.lmw-native .sg{margin:8px 0}.lmw-native .sg button{font-size:11px;min-width:0}
.lmw-native:not(.lmw-all) #w2Ops .op:nth-child(n+4),.lmw-native:not(.lmw-all) .sg{display:none}
.lmw-native .lmw-more{width:100%;border-radius:999px;background:var(--panel2);border:1px solid var(--line);color:var(--a1);min-height:44px;font-weight:650;margin:10px 0}
@media(max-width:360px){.spage.lmsflow{--lms-gutter:9px}.lmsflow .pmplan .pt b{font-size:12px}.lmsflow .pmhero{padding-right:75px}.lmsflow .pmhero svg.pmstar{width:62px;height:62px}.lmw-native .lmw-actions button{font-size:10px}}
@media(prefers-reduced-motion:reduce){.lmw-native *, .lmsflow *{animation:none!important;transition:none!important}}
`;document.head.appendChild(style);
  const el=(tag,cls,label)=>{const n=document.createElement(tag);if(cls)n.className=cls;if(label!==undefined)n.textContent=label;return n};
  const action=(icon,label,fn)=>{const b=el('button','');b.type='button';b.innerHTML=ic(icon);b.append(el('span','',label));b.onclick=fn;return b};
  function giftPremium(){
    const plan=PM_PLANS[pmPlan];if(!plan||![1,6,12].includes(plan.m))return toast('Выберите тариф');
    const me=S.me?.id;if(!me)return;
    const close=modal('Подарить Premium','<input id="lmpGiftSearch" type="search" placeholder="Поиск по чатам" autocomplete="off" style="width:100%"><div id="lmpGiftList" style="max-height:50vh;overflow:auto"></div>',[]);
    const q=document.getElementById('lmpGiftSearch'),list=document.getElementById('lmpGiftList');
    if(!q||!list)return;
    const draw=()=>{list.replaceChildren();const term=q.value.trim().toLocaleLowerCase('ru');const chats=(S.chats||[]).filter(c=>c.type==='private'&&c.peer_id&&c.peer_id!==me&&!c.peer_bot&&chatName(c).toLocaleLowerCase('ru').includes(term));
      for(const c of chats){const name=chatName(c),b=el('button','lmp-gift');b.type='button';b.append(el('span','',name),el('small','',plan.price));b.onclick=()=>{if(S.me?.id!==me)return close();close();confirmBox('Подарить Premium пользователю '+esc(name)+' за '+esc(plan.price)+'?','Продолжить',()=>{if(S.me?.id===me)payCreate('prem',plan.m,c.peer_id)})};list.append(b)}
      if(!chats.length)list.append(el('p','', 'Нет подходящих личных чатов'));
    };q.addEventListener('input',draw);draw();
  }
  function premium(box){
    const p=box.querySelector('.pmpage');if(!p||p.dataset.lmpNative)return;p.dataset.lmpNative='1';
    const top=p.querySelector('.pmtop'),hero=p.querySelector('.pmhero'),plans=p.querySelector('.pmplans'),features=p.querySelector('.pmfeats'),buy=p.querySelector('.pmbtn');
    if(top){top.append(el('b','','Premium'),el('span',''));top.querySelector('button')?.setAttribute('aria-label','Назад')}
    if(hero){const status=p.querySelector('#pmSt')||el('div','','Не активен');status.classList.add('lmp-status');hero.querySelector('h1')?.after(status);status.style.margin='0 0 8px';status.style.textAlign='left';const desc=hero.querySelector('p');if(desc)desc.textContent='Больше свободы в общении'}
    if(plans&&features){const title=features.previousElementSibling;if(title)title.textContent='Преимущества Premium';const all=[...features.children];const rest=el('div','pmfeats');for(const item of all.slice(4))rest.append(item);if(title)plans.before(title,features);else plans.before(features);plans.before(el('div','pmsec','Тарифы'));if(buy){plans.after(buy);const gift=action('gift','Подарить Premium',giftPremium);gift.className='lmp-gift';gift.querySelector('span').append(el('small','','Подарите подписку другу'));buy.after(gift);gift.after(el('div','pmsec','Все возможности'),rest)}else plans.after(el('div','pmsec','Все возможности'),rest);
      const buttons=[...plans.querySelectorAll('[data-pp]')];for(const b of buttons){b.setAttribute('role','button');b.tabIndex=0;b.setAttribute('aria-pressed',String(b.classList.contains('on')));b.addEventListener('keydown',e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();b.click()}})}
    }
    const purchase=p.querySelector('#pmBuy');if(purchase){const selected=PM_PLANS[pmPlan];if(selected&&[1,6,12].includes(selected.m)){purchase.onclick=async()=>{if(purchase.disabled)return;purchase.disabled=true;try{await payCreate('prem',selected.m)}finally{purchase.disabled=false}}}}
  }
  const original=renderSettings;
  renderSettings=function(){const r=original.apply(this,arguments);if(S.tab==='settings'&&SP.page==='premium'){try{const box=document.querySelector('#pane .lmsflow');if(box)premium(box)}catch(e){console.warn('Lumo Premium layout',e)}}return r};
  function wallet(){
    const w=document.getElementById('lxw2'),bc=w?.querySelector('.bc');if(!w||!bc||bc.querySelector('.lmw-card'))return;
    const bn=bc.querySelector('.bn'),bl=bc.querySelector('.bl'),bb=bc.querySelector('.bb'),buy=w.querySelector('#w2Buy'),claim=w.querySelector('#w2Cl'),send=w.querySelector('#w2Fr'),gifts=w.querySelector('#w2G'),sg=w.querySelector('.sg'),ops=w.querySelector('#w2Ops');
    if(!bn||!bl||!bb||!buy||!send||!sg||!ops)return;
    w.classList.add('lmw-native');w.classList.remove('lmw-all');const mh=w.closest('.modal')?.querySelector('.mh h3');if(mh)mh.textContent='Кошелёк';
    const h=w.querySelector('h2'),ds=w.querySelector('.ds');if(h)h.hidden=true;if(ds)ds.hidden=true;
    const card=el('button','lmw-card');card.type='button';card.setAttribute('aria-label','Перевернуть виртуальную карту Lumo');card.setAttribute('aria-pressed','false');
    card.append(el('span','lmw-cardbrand','Lumo Wallet'),el('span','lmw-flip','Перевернуть'),el('span','lmw-cardhint','Доступно сейчас'),bn,bl,el('span','lmw-reverse','Виртуальный кошелёк Lumo. Люмены — внутренний баланс для подарков и общения.'));
    bl.textContent='Внутренний баланс Lumo';const turn=()=>{const flipped=card.classList.toggle('is-reverse');card.setAttribute('aria-pressed',String(flipped))};let draggedAt=0,sx=0,sy=0;card.onclick=()=>{if(Date.now()-draggedAt>500)turn()};bc.prepend(card);
    card.addEventListener('pointerdown',e=>{sx=e.clientX;sy=e.clientY});card.addEventListener('pointerup',e=>{if(Math.abs(e.clientX-sx)>55&&Math.abs(e.clientY-sy)<40){draggedAt=Date.now();turn()}});
    const buttons=el('div','lmw-actions');buy.replaceChildren();buy.innerHTML=ic('plus');buy.append(el('span','','Пополнить'));buttons.append(buy);
    buttons.append(action('send','Отправить',()=>send.click()));if(gifts)buttons.append(action('gift','Подарки',()=>gifts.click()));
    const more=el('button','lmw-more','Показать все операции');more.type='button';
    const heading=el('div','lmw-history-title','Последние операции');
    const toggle=()=>{const all=w.classList.toggle('lmw-all');heading.textContent=all?'История операций':'Последние операции';more.textContent=all?'Свернуть историю':'Показать все операции';if(!all)sg.querySelector('[data-tb="0"]')?.click();else heading.scrollIntoView({block:'nearest',behavior:'auto'})};
    more.onclick=toggle;buttons.append(action('clock','История',()=>{if(!w.classList.contains('lmw-all'))toggle();else heading.scrollIntoView({block:'nearest'})}));
    send.hidden=true;send.style.display='none';bc.after(buttons,heading,sg,ops,more);if(claim)more.after(bb);
    if(!bb.childElementCount)bb.remove();
  }
  let scheduled=false;const observer=new MutationObserver(records=>{if(scheduled||!document.getElementById('lxw2'))return;if(!records.some(r=>r.type==='childList'&&(r.target.id==='lxw2'||[...r.addedNodes].some(n=>n.nodeType===1&&(n.id==='lxw2'||n.querySelector?.('#lxw2'))))))return;scheduled=true;queueMicrotask(()=>{scheduled=false;try{wallet()}catch(e){console.warn('Lumo Wallet layout',e)}})});
  observer.observe(document.body,{childList:true,subtree:true});
})();
