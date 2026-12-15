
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
