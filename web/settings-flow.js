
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

/* LUMO_WEB_WALLET_SCREEN_20261215 */
;(function(){
  const css=document.createElement('style');css.id='lm-wallet-screen-css';
  css.textContent=String.raw`
#lmw-stack{position:fixed;inset:0;z-index:99520;background:var(--bg);color:var(--text);isolation:isolate;overflow:hidden;font-family:inherit}
#lmw-stack ~ .ov{z-index:99600}#lmw-stack ~ .lpov{z-index:99610}
#lmw-stack .lm-screen{position:absolute;inset:0;background:var(--bg);display:flex;flex-direction:column;overflow:hidden;animation:lm-screen-in .36s cubic-bezier(.16,1,.3,1) both}
#lmw-stack .lm-screen[hidden]{display:none!important}
#lmw-stack .lm-screen.lm-closing{pointer-events:none;animation:lm-screen-out .24s cubic-bezier(.4,0,.2,1) both}
#lmw-stack .lm-screen.lm-returning{animation:lm-return .3s cubic-bezier(.16,1,.3,1) both}
#lmw-stack .lm-header{flex:none;padding:max(8px,env(safe-area-inset-top)) 16px 9px;background:var(--bg);border-bottom:1px solid var(--line);z-index:3}
#lmw-stack .lm-header-inner{max-width:620px;margin:auto;display:grid;grid-template-columns:44px minmax(0,1fr) 44px;align-items:center;gap:12px}
#lmw-stack .lm-header-text{text-align:center;min-width:0}#lmw-stack .lm-header-text b{display:block;font-size:17px;font-weight:700;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}#lmw-stack .lm-header-text small{display:block;font-size:12px;color:var(--muted);margin-top:3px}#lmw-stack .lm-header-text small:empty{display:none}
#lmw-stack .lm-glass,#lmw-stack .lmw-actions button,#lmw-stack .lmw-more,#lmw-stack .lm-amount-chips button{border:1px solid var(--line);background:var(--panel2,var(--panel));color:var(--text);transition:transform .32s cubic-bezier(.2,1.5,.4,1),background .18s;transform-origin:center}
#lmw-stack .lm-glass{width:44px;height:44px;border-radius:50%;display:grid;place-items:center;flex:none}#lmw-stack .lm-glass .i{width:21px;height:21px}
#lmw-stack button:not(:disabled):active{transform:scale(.94,.91)}#lmw-stack button:focus-visible,#lmw-stack input:focus-visible{outline:2px solid var(--a1);outline-offset:3px}
#lmw-stack button:disabled{opacity:.48;cursor:default}
#lmw-stack .lm-scroll{flex:1;min-height:0;overflow-y:auto;overflow-x:hidden;overscroll-behavior:contain;-webkit-overflow-scrolling:touch}
#lmw-stack .lm-content{width:100%;max-width:620px;margin:0 auto;padding:16px 16px calc(28px + env(safe-area-inset-bottom));box-sizing:border-box}
#lmw-stack .lm-stage{display:flex;flex-direction:column;gap:17px;animation:lm-drop-in .36s cubic-bezier(.2,.85,.25,1.08) both;transform-origin:50% 12px}
#lmw-stack .lm-recipient{display:flex;align-items:center;gap:12px;background:var(--panel);border-radius:20px;padding:15px;min-width:0}
#lmw-stack .lm-recipient .av{width:52px!important;height:52px!important;min-width:52px!important;font-size:20px!important}
#lmw-stack .lm-recipient span{min-width:0;flex:1;overflow-wrap:anywhere}#lmw-stack .lm-recipient small{display:block;color:var(--muted);font-size:12px;margin-bottom:4px}#lmw-stack .lm-recipient b{display:block;font-size:17px}
#lmw-stack .lm-balance{min-height:136px;padding:20px;background:linear-gradient(135deg,#514de3,#8b6eeb);border-radius:25px;display:flex;flex-direction:column;justify-content:center;gap:8px;color:#fff}
#lmw-stack .lm-balance .lm-brand{font-size:14px;font-weight:650}#lmw-stack .lm-balance small{font-size:12px;opacity:.8}#lmw-stack .lm-balance strong{font-size:32px;font-weight:750;font-variant-numeric:tabular-nums;display:flex;gap:7px;align-items:center;overflow-wrap:anywhere}
#lmw-stack .lm-label{text-align:center;font-size:12px;font-weight:650;color:var(--muted);letter-spacing:.035em}
#lmw-stack .lm-amount{display:flex;align-items:center;gap:8px;padding:12px 16px;background:var(--panel);border-radius:20px}
#lmw-stack .lm-amount input{flex:1;min-width:0;width:100%;text-align:center;font-size:44px;font-weight:750;letter-spacing:-.03em;font-variant-numeric:tabular-nums;background:none!important;border:0!important;color:var(--text);padding:0;line-height:1.35;outline-offset:0}
#lmw-stack .lm-amount svg{flex:none}#lmw-stack .lm-amount-chips{display:grid;grid-template-columns:repeat(5,minmax(0,1fr));gap:7px}
#lmw-stack .lm-amount-chips button{min-height:42px;border-radius:999px;font-size:13px;font-weight:650;padding:0 3px}#lmw-stack .lm-amount-chips button[aria-pressed=true]{background:var(--active);border-color:var(--a1);color:var(--a1)}
#lmw-stack .lm-row{display:flex;justify-content:space-between;align-items:center;gap:12px;background:var(--panel);border-radius:17px;padding:15px;font-size:14px;min-width:0}#lmw-stack .lm-row span{color:var(--muted);flex:1}#lmw-stack .lm-row b{text-align:right;overflow-wrap:anywhere;min-width:0}
#lmw-stack .lm-primary{min-height:52px;width:100%;border-radius:999px;background:linear-gradient(135deg,var(--a1),var(--a2));color:#fff;font-size:16px;font-weight:700;transition:transform .32s cubic-bezier(.2,1.5,.4,1),opacity .2s}
#lmw-stack .lm-error{color:var(--danger);font-size:13px;text-align:center;margin:0}#lmw-stack .lm-error:empty{display:none}
#lmw-stack .lm-review-icons{display:flex;justify-content:center;align-items:center;gap:18px;padding:8px}#lmw-stack .lm-review-icons .av{width:56px!important;height:56px!important;min-width:56px!important;font-size:22px!important}#lmw-stack .lm-review-icons .i{color:var(--a1)}
#lmw-stack .lm-summary{text-align:center;font-size:32px;font-weight:750;margin:0;letter-spacing:-.025em;overflow-wrap:anywhere}#lmw-stack .lm-subtitle{text-align:center;font-size:14px;color:var(--muted);margin:0;line-height:1.4}
#lmw-stack .lm-success{margin:12px auto;width:142px;height:142px;display:grid;place-items:center;border-radius:50%;background:var(--active);animation:lm-success-in .48s cubic-bezier(.2,1.45,.4,1) both}
#lmw-stack .lm-success>span{display:grid;place-items:center;width:110px;height:110px;border-radius:50%;background:var(--active);color:var(--a1)}#lmw-stack .lm-success svg{width:72px;height:72px}
#lmw-stack .lm-search{display:flex;align-items:center;gap:10px;border-radius:23px;background:var(--panel);border:1px solid var(--line);padding:11px 14px}#lmw-stack .lm-search .i{color:var(--muted);width:18px;height:18px}#lmw-stack .lm-search input{min-width:0;flex:1;background:none;border:0;font:inherit;color:var(--text);outline:0;font-size:16px}
#lmw-stack .lm-people{background:var(--panel);border-radius:22px;overflow:hidden}#lmw-stack .lm-person{width:100%;min-height:66px;display:flex;align-items:center;gap:12px;text-align:left;padding:11px 14px;color:var(--text)}#lmw-stack .lm-person+.lm-person{border-top:1px solid var(--line)}#lmw-stack .lm-person .av{width:44px!important;height:44px!important;min-width:44px!important}#lmw-stack .lm-person span{flex:1;min-width:0;overflow-wrap:anywhere}#lmw-stack .lm-person small{display:block;color:var(--muted);margin-top:4px;font-size:12px}
#lmw-stack #lxw2>svg:first-child,#lmw-stack #lxw2>.lxlive:first-child{display:none}#lmw-stack .lmw-card{min-height:195px}#lmw-stack .lmw-card .bn{max-width:calc(100% - 35px)}
#lmw-stack .lmw-native .lmw-actions button{min-height:72px;border-radius:19px}#lmw-stack .lmw-native .lmw-more{color:var(--a1);min-height:48px}
@keyframes lm-screen-in{from{transform:translateX(26px) scale(.985);opacity:.5}to{transform:none;opacity:1}}@keyframes lm-screen-out{to{transform:translateX(32px) scale(.985);opacity:0}}@keyframes lm-return{from{transform:translateX(-12px);opacity:.8}to{transform:none;opacity:1}}
@keyframes lm-drop-in{from{transform:translateY(12px) scale(.975,.945);opacity:0}65%{transform:translateY(-2px) scale(1.005,1.012);opacity:1}to{transform:none;opacity:1}}
@keyframes lm-success-in{from{transform:scale(.6);opacity:0}to{transform:scale(1);opacity:1}}
@media(max-width:360px){#lmw-stack .lm-content{padding-inline:12px}#lmw-stack .lm-amount input{font-size:36px}#lmw-stack .lm-amount-chips{gap:4px}}
@media(prefers-reduced-motion:reduce){#lmw-stack *,#lmw-stack .lm-screen{animation:none!important;transition:none!important}}
`;document.head.appendChild(css);
  const el=(tag,cls,label)=>{const n=document.createElement(tag);if(cls)n.className=cls;if(label!==undefined)n.textContent=label;return n};
  const button=(cls,label,fn)=>{const b=el('button',cls,label);b.type='button';b.onclick=fn;return b};
  const iconButton=(name,label,fn)=>{const b=button('lm-glass','',fn);b.innerHTML=ic(name);b.setAttribute('aria-label',label);return b};
  const reduced=()=>window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
  const stack=[];let root=null;
  function open(title,subtitle='',kind='page'){
    const uid=S.me?.id;if(!uid)throw Error('Необходим вход');
    if(root&&stack[0]?.uid!==uid){for(const x of stack)x.onClose?.();root.remove();root=null;stack.length=0}
    if(!root){root=el('div','');root.id='lmw-stack';document.body.append(root)}
    const prior=stack[stack.length-1];if(prior){prior.page.hidden=true;prior.page.inert=true}
    const page=el('section','lm-screen');page.dataset.kind=kind;page.setAttribute('aria-label',title);
    const header=el('header','lm-header'),inner=el('div','lm-header-inner'),center=el('div','lm-header-text'),t=el('b','',title),sub=el('small','',subtitle);
    const scroll=el('div','lm-scroll'),content=el('div','lm-content');scroll.append(content);center.append(t,sub);
    const screen={page,content,scroll,uid,busy:false,onClose:null,back:null,close:null};
    const back=iconButton('back','Назад',()=>{if(!screen.busy)(screen.back||screen.close)()});
    const right=el('div','');inner.append(back,center,right);header.append(inner);page.append(header,scroll);root.append(page);stack.push(screen);
    screen.setHeader=(a,b='',symbol='back')=>{t.textContent=a;sub.textContent=b;page.setAttribute('aria-label',a);back.innerHTML=ic(symbol);back.setAttribute('aria-label',symbol==='x'?'Закрыть':'Назад')};
    screen.setRight=(symbol,label,fn)=>right.replaceChildren(iconButton(symbol,label,fn));
    screen.setBusy=v=>{screen.busy=v;back.disabled=v};
    screen.close=()=>{
      if(screen.busy||screen.closing||stack[stack.length-1]!==screen)return;screen.closing=true;page.classList.add('lm-closing');
      const p=stack[stack.length-2];if(p){p.page.hidden=false;p.page.inert=false;p.page.classList.remove('lm-returning');void p.page.offsetWidth;p.page.classList.add('lm-returning')}
      const finish=()=>{if(stack[stack.length-1]!==screen)return;stack.pop();page.remove();try{screen.onClose?.()}catch(e){console.warn(e)}if(!stack.length){root?.remove();root=null}};
      if(reduced())finish();else setTimeout(finish,230);
    };
    return screen;
  }
  function wallet(){
    if(stack.some(s=>s.page.dataset.kind==='wallet'))return null;
    const screen=open('Кошелёк','','wallet');const w=el('div','lxw2');w.id='lxw2';w.append(el('div','sub','Загрузка…'));screen.content.append(w);
    screen.setRight('info','О люменах',()=>modal('О люменах','<p>Люмены — внутренний баланс Lumo. Их можно отправлять друзьям, использовать для подарков и поддержки авторов.</p>',[['Закрыть','ghost']]));
    return {screen,el:w,close:screen.close};
  }
  function recipient(uid,name,size=52){
    const p=S.profiles.get(uid)||{};const temp=el('div','');temp.innerHTML=avatar({name,avatar:p.avatar_url,color:p.color||0},'s');return temp.firstElementChild||el('span','',name.slice(0,1));
  }
  function pick(onPick){
    const uid=S.me?.id;if(!uid)return;
    const screen=open('Отправить люмены','Выберите получателя','recipient');
    const stage=el('div','lm-stage'),search=el('label','lm-search');search.innerHTML=ic('search');const q=el('input','');q.type='search';q.placeholder='Поиск';q.autocomplete='off';q.setAttribute('aria-label','Поиск получателя');search.append(q);const list=el('div','lm-people');stage.append(search,list);screen.content.append(stage);
    const draw=()=>{list.replaceChildren();const term=q.value.trim().toLocaleLowerCase('ru');const seen=new Set();for(const c of S.chats||[]){if(c.type!=='private'||!c.peer_id||c.peer_id===uid||c.peer_bot||seen.has(c.peer_id))continue;const name=chatName(c),user=c.peer_username||'';if(!name.toLocaleLowerCase('ru').includes(term)&&!user.toLocaleLowerCase('ru').includes(term.replace(/^@/,'')))continue;seen.add(c.peer_id);const row=button('lm-person','',()=>{if(S.me?.id!==uid||screen.closing)return;onPick(c.peer_id,screen)});const a=el('span','');a.append(el('b','',name));if(user)a.append(el('small','','@'+user));const v=el('div','');v.innerHTML=avatar({name,avatar:c.peer_avatar,color:c.peer_color},'s');row.append(v.firstElementChild||recipient(c.peer_id,name),a);list.append(row)}if(!list.childElementCount)list.append(el('p','lm-subtitle','Никого не найдено'))};q.addEventListener('input',draw);draw();
  }
  function transfer({uid,msgId,rp,owner,lw,gem,nm,onTip,picker}){
    const me=S.me?.id;if(!me||!uid||uid===me)return;
    const screen=open('Перевод люменов','Сумма · 1 из 2','transfer');
    let amount='5',balance=null,step=0,busy=false,error='',done=false;const own=owner(),name=nm(uid)||'Получатель';
    const fmt=n=>Number(n).toLocaleString('ru-RU');const remaining=()=>own?'Без списания':balance===null||Number(amount)>balance?'—':fmt(balance-Number(amount))+' лм';
    const valid=()=>Number.isSafeInteger(Number(amount))&&Number(amount)>0&&(own||(balance!==null&&Number(amount)<=balance));
    const active=()=>screen.page.isConnected&&S.me?.id===me;
    const art=n=>{const x=el('span','');x.innerHTML=gem(n);return x};
    const row=(label,value)=>{const x=el('div','lm-row'),b=el('b','',value);x.append(el('span','',label),b);return {x,b}};
    const load=async()=>{try{const w=await rp('lm_wallet_me');if(!active())return;const v=Number(w?.balance);if(!Number.isFinite(v)||v<0)throw Error('Баланс недоступен');balance=v;error='';if(!busy&&!done&&step===0){sync?.()}}catch(e){if(active()&&!done){error='Не удалось загрузить баланс. Повторите попытку.';sync?.()}}};
    let sync=null;
    const finish=()=>{if(!busy)screen.close()};
    screen.onClose=()=>{if(done&&picker?.page.isConnected&&stack[stack.length-1]===picker)picker.close()};
    screen.back=()=>{if(busy)return;if(step===1&&!done){step=0;error='';draw()}else finish()};
    function draw(){
      if(!active())return;sync=null;const stage=el('div','lm-stage');screen.content.replaceChildren(stage);screen.scroll.scrollTop=0;
      screen.setHeader(done?'Готово':'Перевод люменов',done?'Завершено':step===1?'Подтверждение · 2 из 2':'Сумма · 1 из 2',step===1&&!done?'back':'x');
      if(done){const mark=el('div','lm-success'),circle=el('span','');circle.innerHTML=ic('check');mark.append(circle);stage.append(mark,el('h2','lm-summary','Люмены отправлены!'),el('p','lm-subtitle',fmt(amount)+' '+lw(Number(amount))+' · '+name),row('Статус','Успешно').x,row('Получатель',name).x,button('lm-primary','Готово',finish));return}
      const card=el('div','lm-recipient'),label=el('span','');label.append(el('small','','Получатель'),el('b','',name));card.append(recipient(uid,name),label);stage.append(card);
      let err=el('p','lm-error',error),go=button('lm-primary',step===1?'Подтвердить перевод':'Продолжить',()=>{});
      if(step===0){
        const bal=el('div','lm-balance'),num=el('strong','');bal.append(el('div','lm-brand','Lumo Wallet'),el('small','','Доступный баланс'),num);
        const box=el('div','lm-amount'),input=el('input','');input.type='text';input.inputMode='numeric';input.pattern='[0-9]*';input.maxLength=own?7:4;input.value=amount;input.setAttribute('aria-label','Сумма перевода');box.append(input,art(30));
        const chips=el('div','lm-amount-chips');for(const n of [10,50,100,250,500]){const b=button('',String(n),()=>{amount=String(n);input.value=amount;input.blur();sync()});b.dataset.amount=String(n);chips.append(b)}
        const rem=row('Останется в кошельке',remaining());stage.append(bal,el('div','lm-label','СУММА ПЕРЕВОДА'),box,chips,rem.x);
        const reload=button('lm-primary','Повторить загрузку баланса',()=>{error='';sync();load()});reload.style.background='var(--panel2)';reload.style.color='var(--a1)';
        sync=()=>{num.replaceChildren(document.createTextNode(balance===null?'—':fmt(balance)),art(26));rem.b.textContent=remaining();for(const b of chips.children)b.setAttribute('aria-pressed',String(Number(amount)===Number(b.dataset.amount)));err.textContent=error||(!own&&balance!==null&&Number(amount)>balance?'Недостаточно люменов':'');go.disabled=!valid()||busy;reload.hidden=balance!==null||!error};
        input.oninput=()=>{amount=input.value.replace(/\D/g,'').slice(0,own?7:4);input.value=amount;sync()};input.onkeydown=e=>{if(e.key==='Enter'&&valid()){e.preventDefault();go.click()}};
        go.onclick=()=>{if(!active()||!valid()||busy)return;input.blur();step=1;error='';draw()};stage.append(err,reload,go);sync();
      }else{
        const icons=el('div','lm-review-icons'),arrow=el('span','');arrow.innerHTML=ic('send');icons.append(art(48),arrow,recipient(uid,name,56));
        stage.append(icons,el('h2','lm-summary',fmt(amount)+' '+lw(Number(amount))),el('p','lm-subtitle','Проверьте данные перед отправкой'),row('Сумма перевода',fmt(amount)+' лм').x,row('Остаток',remaining()).x,err,go);
        go.disabled=!valid()||busy;
        go.onclick=async()=>{if(!active()||!valid()||busy||done)return;busy=true;screen.setBusy(true);go.disabled=true;go.textContent='Отправляем…';err.textContent='';const n=Number(amount);try{if(msgId)await rp('lm_wallet_tip',{p_message:msgId,p_amount:n});else await rp('lm_wallet_send',{p_user:uid,p_amount:n})}catch(e){busy=false;screen.setBusy(false);if(active()){err.textContent=e.message||'Не удалось выполнить перевод';go.textContent='Подтвердить перевод';go.disabled=false}return}busy=false;screen.setBusy(false);done=true;if(msgId)try{onTip?.(n)}catch(e){console.warn(e)}window.dispatchEvent(new Event('lumo-wallet-changed'));if(active())draw()};
      }
    }
    draw();load();
  }
  window.lumoWalletFlow={wallet,pick,transfer};
  // Clear a stale screen when the active account changes; never let a previous account submit.
  setInterval(()=>{if(root&&stack[0]?.uid!==S.me?.id){for(const s of stack)try{s.onClose?.()}catch{}root?.remove();root=null;stack.length=0}},1000);
})();

/* LUMO_WEB_STABLE_MESSAGES_20261215 */
;(function(){
  const states=new WeakMap(),aliases=new Map();
  let context='';
  const st=document.createElement('style');st.textContent='#mw>.m.lm-new-message{animation:lm-message-arrive .25s cubic-bezier(.2,.8,.25,1) both}@keyframes lm-message-arrive{from{opacity:0;transform:translateY(7px) scale(.985)}to{opacity:1;transform:none}}@media(prefers-reduced-motion:reduce){#mw>.m.lm-new-message{animation:none!important}}';document.head.append(st);
  const parse=h=>{const t=document.createElement('template');t.innerHTML=h;return t.content};
  const keyOf=(e,i)=>e.hasAttribute('data-id')?'m:'+e.getAttribute('data-id'):e.id?'i:'+e.id:e.classList.contains('day')?'day:'+e.textContent:'misc:'+i;
  const snapshot=e=>e.cloneNode(true);
  function aliasesFor(chat,from,to){if(!chat||from>=0||to<=0)return;const ctx=(S.me?.id||'')+':'+chat; if(ctx===context)aliases.set('m:'+to,'m:'+from)}
  function classDiff(node,prev,next){
    for(const c of prev.classList)if(!next.classList.contains(c))node.classList.remove(c);
    for(const c of next.classList)if(!prev.classList.contains(c))node.classList.add(c);
  }
  function onlyStatus(node,prev,next){
    if(node.tagName!==next.tagName||!node.classList.contains('m')||prev.tagName!==next.tagName)return false;
    const a=prev.cloneNode(true),b=next.cloneNode(true);
    a.removeAttribute('class');b.removeAttribute('class');a.removeAttribute('data-id');b.removeAttribute('data-id');
    const am=a.querySelector('.meta'),bm=b.querySelector('.meta');
    if(am&&bm){am.remove();bm.remove()}
    const av1=a.querySelector('.avs'),av2=b.querySelector('.avs');
    if(av1&&av2){av1.remove();av2.remove()}
    if(a.outerHTML!==b.outerHTML)return false;
    classDiff(node,prev,next);
    const oldId=prev.getAttribute('data-id'),newId=next.getAttribute('data-id');
    if(oldId!==newId)node.setAttribute('data-id',newId);
    const pm=prev.querySelector('.meta'),nm=next.querySelector('.meta'),live=node.querySelector('.meta');
    if(pm&&nm&&live&&pm.outerHTML!==nm.outerHTML)live.replaceWith(nm.cloneNode(true));
    const pa=prev.querySelector('.avs'),na=next.querySelector('.avs'),la=node.querySelector('.avs');
    if(pa&&na&&la&&pa.outerHTML!==na.outerHTML)la.replaceWith(na.cloneNode(true));
    return true;
  }
  function reconcile(mw,html,chat,list){
    const ctx=(S.me?.id||'')+':'+chat;
    const desired=[...parse(html).children],prev=states.get(mw);
    if(!prev||prev.ctx!==ctx||(!mw.childElementCount&&prev.items.size)){
      mw.replaceChildren(...desired);
      states.set(mw,{ctx,items:new Map(desired.map((n,i)=>[keyOf(n,i),{node:n,raw:snapshot(n)}])),albums:new Map()});
      context=ctx;aliases.clear();
      // Initialize album fingerprints so the first ordinary send does not rebuild existing albums.
      const state=states.get(mw);for(const m of list||[]){const a=m.meta?.album;if(a&&!m.deleted){const k=String(a);state.albums.set(k,(state.albums.get(k)||'')+'|'+m.id)}}
      return;
    }
    const albums=new Map(),albumById=new Map();for(const m of list||[]){const a=m.meta?.album;if(a&&!m.deleted){const k=String(a);albumById.set('m:'+m.id,k);albums.set(k,(albums.get(k)||'')+'|'+m.id)}}
    const changedAlbums=new Set([...albums].filter(([k,v])=>prev.albums.get(k)!==v).map(([k])=>k));
    // Include old album membership when a photo is removed or an album becomes empty.
    for(const [k,v] of prev.albums)if(albums.get(k)!==v){changedAlbums.add(k);for(const id of v.split('|').filter(Boolean))if(!albumById.has('m:'+id))albumById.set('m:'+id,k)}
    const nextItems=new Map(),ordered=[],used=new Set();
    for(let i=0;i<desired.length;i++){
      const n=desired[i],raw=snapshot(n),key=keyOf(n,i),alt=aliases.get(key),entry=prev.items.get(key)||prev.items.get(alt);
      let node=n;
      const rebuild=changedAlbums.has(albumById.get(key));
      if(entry&&entry.node.parentNode===mw&&!used.has(entry.node)&&!rebuild){
        const p=entry.raw;
        if(p.outerHTML===n.outerHTML||onlyStatus(entry.node,p,n))node=entry.node;
        else{
          // Changed content (edit, reaction, or attachment) is replaced only for this message.
          // Keep the actual media node if its source and attributes did not change.
          for(const media of n.querySelectorAll('video,audio,img')){
            const src=media.getAttribute('src')||media.getAttribute('data-lsrc');
            if(!src)continue;
            const candidate=[...entry.node.querySelectorAll(media.tagName)].find(x=>(x.getAttribute('data-lsrc')||x.getAttribute('src'))===src&&x.className===media.className);
            if(candidate)media.replaceWith(candidate);
          }
          // No entrance animation for an already existing row.
          node.style.animation='none';
        }
      }else if(!entry&&!rebuild&&n.classList.contains('m')&&i===desired.length-1){
        n.classList.add('lm-new-message');n.addEventListener('animationend',()=>n.classList.remove('lm-new-message'),{once:true});
      }
      ordered.push(node);used.add(node);nextItems.set(key,{node,raw});
    }
    for(const child of [...mw.children])if(!used.has(child))child.remove();
    let cursor=mw.firstElementChild;
    for(const node of ordered){if(node===cursor)cursor=cursor.nextElementSibling;else mw.insertBefore(node,cursor)}
    states.set(mw,{ctx,items:nextItems,albums});aliases.clear();context=ctx;
  }
  function one(mw,id,html){
    const state=states.get(mw),key='m:'+id,entry=state?.items.get(key),n=parse(html).firstElementChild;
    if(!n)return false;
    if(!entry||entry.node.parentNode!==mw)return false;
    if(entry.raw.outerHTML===n.outerHTML)return true;
    if(onlyStatus(entry.node,entry.raw,n)){entry.raw=snapshot(n);return true}
    return false;
  }
  window.lumoStableMessages={reconcile,alias:aliasesFor,one};
})();

/* LUMO_WEB_FEATURE_PARITY_20261215 */
;(function(){
const el=(tag,cls,txt)=>{const n=document.createElement(tag);if(cls)n.className=cls;if(txt!==undefined)n.textContent=txt;return n};
const btn=(txt,fn,cls='lmfp-button')=>{const b=el('button',cls,txt);b.type='button';b.onclick=fn;return b};
const rpc=async(n,a={})=>{const {data,error}=await sb.rpc(n,a);if(error)throw Error(error.message);return data};
const css=el('style');css.id='lmfp-css';css.textContent=String.raw`
.lmfp-button{min-height:44px;padding:10px 15px;border-radius:22px;border:1px solid var(--line);background:var(--panel2);color:var(--text);font-weight:650;transition:transform .28s cubic-bezier(.2,1.35,.4,1),background .18s}
.lmfp-button:active,#folders button:active,.lmsglass:active{transform:scale(.94,.91)}
.lmfp-button:disabled{opacity:.5}.lmfp-primary{background:var(--accent);color:white}
.lmfp-stack{display:flex;flex-direction:column;gap:12px}.lmfp-muted{font-size:13px;color:var(--muted);line-height:1.45}
.lmfp-row{display:flex;align-items:center;gap:10px;padding:10px;border-radius:16px;background:var(--panel);min-width:0}.lmfp-row>span{flex:1;overflow-wrap:anywhere;min-width:0}.lmfp-row input{width:20px;height:20px;flex:none}
.lmfp-searchhome{padding:10px 8px;animation:lmfp-drop .28s ease both}.lmfp-frequent{display:flex;gap:12px;overflow-x:auto;padding:12px 0}.lmfp-person{display:flex;flex-direction:column;align-items:center;gap:6px;min-width:68px;max-width:76px;font-size:12px;color:var(--text)}.lmfp-person .av{width:56px!important;height:56px!important}.lmfp-person span{width:100%;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
body:has(.lmfp-page)> .ov{z-index:99720} .lmfp-page{position:fixed;inset:0;z-index:99700;background:var(--bg);color:var(--text);display:flex;flex-direction:column;animation:lmfp-drop .3s cubic-bezier(.2,.8,.25,1) both}.lmfp-head{padding:max(9px,env(safe-area-inset-top)) 14px 10px;display:grid;grid-template-columns:44px minmax(0,1fr) 44px;gap:10px;align-items:center;border-bottom:1px solid var(--line)}.lmfp-head b{text-align:center;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.lmfp-head button{width:44px;height:44px;padding:0;border-radius:50%}.lmfp-body{flex:1;min-height:0;overflow:auto;overscroll-behavior:contain;padding:16px 16px calc(24px + env(safe-area-inset-bottom))}.lmfp-inner{max-width:780px;margin:auto;display:flex;flex-direction:column;gap:12px}
.lmfp-map{width:100%;height:min(55vh,480px);border:0;border-radius:22px;background:var(--panel)}.lmfp-docframe{width:100%;height:72vh;border:0;border-radius:14px;background:white}.lmfp-docpage{background:var(--panel);padding:20px;border-radius:16px;white-space:pre-wrap;overflow-wrap:anywhere;line-height:1.55}.lmfp-sheet{overflow:auto;background:var(--panel);border-radius:14px}.lmfp-sheet table{border-collapse:collapse;width:max-content;min-width:100%;font-size:13px}.lmfp-sheet td,.lmfp-sheet th{padding:8px 12px;border:1px solid var(--line);white-space:pre-wrap;max-width:300px;overflow-wrap:anywhere}
.lmfp-live{display:flex;flex-direction:column;gap:7px;min-width:200px;max-width:260px;cursor:pointer;text-align:left}.lmfp-live b{font-size:14px}.lmfp-live small{font-size:12px;opacity:.8}.lmfp-livestatus{padding:9px 12px;display:flex;align-items:center;justify-content:space-between;gap:8px;background:var(--panel);font-size:13px;border-bottom:1px solid var(--line)}.lmfp-livestatus button{color:var(--danger);font-weight:700}
.lmfp-mini{display:flex;align-items:center;gap:9px;margin:6px 10px;padding:7px 10px;border-radius:20px;border:1px solid var(--line);background:var(--panel);flex:none}.lmfp-mini .lmfp-song{flex:1;min-width:0;text-align:left;overflow:hidden;white-space:nowrap;text-overflow:ellipsis;font-size:13px}.lmfp-mini button{flex:none}.lmfp-mini .lmfp-button{min-height:38px;min-width:38px;padding:6px}.lmfp-mini svg{width:18px;height:18px}.lmfp-audioart{width:150px;height:150px;background:var(--accent);border-radius:35px;display:grid;place-items:center;margin:20px auto;color:#fff}.lmfp-audioart svg{width:70px;height:70px}.lmfp-audiocontrols{display:flex;justify-content:center;gap:12px}.lmfp-audiocontrols button{min-width:60px}
.av .lmfp-vavatar{position:absolute;inset:0;width:100%;height:100%;object-fit:cover;border-radius:inherit;pointer-events:none}.av:has(.lmfp-vavatar){position:relative}.av .on{z-index:2}
#tgst .lmfp-storytools{display:flex;flex-wrap:wrap;gap:8px;position:relative;padding:8px 12px;background:#161622;color:white;z-index:2;max-height:28vh;overflow:auto}#tgst .lmfp-storytools input{max-width:110px;min-width:0}#tgst .lmfp-storytools label{font-size:11px;display:flex;flex-direction:column;gap:3px}#tgst .lmfp-storytools .lmfp-button{min-height:36px;font-size:12px;padding:6px 10px;color:white;background:#32323e}#tgst .lmfp-storytext{position:absolute;left:50%;top:50%;transform:translate(-50%,-50%);white-space:pre-wrap;text-align:center;color:#fff;font-size:25px;font-weight:750;text-shadow:0 2px 6px #000;touch-action:none;max-width:90%;cursor:move;pointer-events:auto}
@keyframes lmfp-drop{from{opacity:0;transform:translateY(12px) scale(.98,.96)}to{opacity:1;transform:none}}@media(prefers-reduced-motion:reduce){.lmfp-page,.lmfp-searchhome,.lmfp-button{animation:none!important;transition:none!important}}
`;document.head.append(css);
const pages=new Set();
function page(title){
 const uid=S.me?.id;const root=el('section','lmfp-page'),head=el('header','lmfp-head'),body=el('div','lmfp-body'),inner=el('div','lmfp-inner');body.append(inner);
 const back=btn('',()=>close());back.innerHTML=ic('back');back.setAttribute('aria-label','Назад');head.append(back,el('b','',title),el('span',''));root.append(head,body);document.body.append(root);
 let edge=null;root.addEventListener('touchstart',e=>{const t=e.touches[0];edge=e.touches.length===1&&t.clientX<22?{x:t.clientX,y:t.clientY}:null},{passive:true});root.addEventListener('touchend',e=>{const t=e.changedTouches[0];if(edge&&t.clientX-edge.x>95&&Math.abs(t.clientY-edge.y)<55)close();edge=null},{passive:true});
 let cleanup=()=>{};const entry={uid,close};pages.add(entry);function close(){pages.delete(entry);if(!root.isConnected)return;try{cleanup()}finally{root.remove()}}return {root,inner,close,onClose:fn=>{cleanup=fn}};
}
const localKey=()=> 'lm_web_org_v1:'+(S.me?.id||'');
function org(){try{const x=JSON.parse(localStorage.getItem(localKey())||'{}');return {folders:Array.isArray(x.folders)?x.folders:[],archived:Array.isArray(x.archived)?x.archived:[],recent:Array.isArray(x.recent)?x.recent:[],visits:x.visits&&typeof x.visits==='object'?x.visits:{}}}catch{return {folders:[],archived:[],recent:[],visits:{}}}}
function saveOrg(x){if(!S.me?.id)return;try{localStorage.setItem(localKey(),JSON.stringify(x))}catch{toast('Не удалось сохранить настройки папок')}}
function filtered(chats,f){const o=org(),a=new Set(o.archived);if(f==='archive')return chats.filter(c=>a.has(c.chat_id));if(f?.startsWith('webfolder:')){const k=o.folders.find(x=>x.id===f);return chats.filter(c=>k?.chats?.includes(c.chat_id)&&!a.has(c.chat_id))}const l=chats.filter(c=>!a.has(c.chat_id));return f==='all'?l:f==='unread'?l.filter(c=>c.unread>0):l.filter(c=>c.type===f)}
function folderBar(){if(!S.me||S.tab!=='chats')return;const bar=$('#folders');if(!bar)return;const o=org();const specs=[...o.folders.map(f=>[f.id,f.name]),['archive','Архив']];const ids=new Set(specs.map(x=>x[0]));for(const b of bar.querySelectorAll('[data-lmfp-folder]'))if(!ids.has(b.dataset.f))b.remove();const find=bar.querySelector('.find');for(const [id,name] of specs){let b=[...bar.querySelectorAll('[data-lmfp-folder]')].find(x=>x.dataset.f===id);if(!b){b=btn('',null,'');b.dataset.f=id;b.dataset.lmfpFolder='1'}b.textContent=name;b.classList.toggle('on',S.folder===id);if(!b.isConnected)bar.insertBefore(b,find||null)}const ordered=specs.map(([id])=>[...bar.querySelectorAll('[data-lmfp-folder]')].find(x=>x.dataset.f===id));const actual=[...bar.querySelectorAll('[data-lmfp-folder]')];if(ordered.some((b,i)=>b!==actual[i]))for(const b of ordered)if(b)bar.insertBefore(b,find||null);for(const b of bar.querySelectorAll('[data-f]'))b.classList.toggle('on',b.dataset.f===S.folder);let manage=bar.querySelector('[data-lmfp-manage]');if(!manage){manage=btn('+',null,'');manage.dataset.lmfpManage='1';manage.setAttribute('aria-label','Управление папками');manage.addEventListener('click',e=>{e.stopPropagation();manageFolders()});bar.insertBefore(manage,find||null)}}
function manageFolders(){const screen=page('Папки и архив'),uid=S.me.id;const draw=()=>{if(S.me?.id!==uid)return screen.close();const o=org();screen.inner.replaceChildren(el('p','lmfp-muted','Папки и архив хранятся в этом браузере отдельно для каждого аккаунта.'));screen.inner.append(btn('Создать папку',()=>editFolder(null),'lmfp-button lmfp-primary'));for(let i=0;i<o.folders.length;i++){const f=o.folders[i],r=el('div','lmfp-row');r.append(el('span','',f.name),btn('↑',()=>move(i,-1)),btn('↓',()=>move(i,1)),btn('Изм.',()=>editFolder(f)),btn('×',()=>confirmBox('Удалить папку? Чаты сохранятся.','Удалить',()=>{if(S.me?.id!==uid)return;const v=org();v.folders=v.folders.filter(x=>x.id!==f.id);if(S.folder===f.id)S.folder='all';saveOrg(v);renderList();draw()})));screen.inner.append(r)}screen.inner.append(el('h3','','Архив чатов'));for(const c of S.chats){const r=el('label','lmfp-row'),ch=el('input');ch.type='checkbox';ch.checked=o.archived.includes(c.chat_id);ch.onchange=()=>{if(S.me?.id!==uid)return;const v=org();v.archived=v.archived.filter(x=>x!==c.chat_id);if(ch.checked)v.archived.push(c.chat_id);saveOrg(v);renderList()};r.append(ch,el('span','',chatName(c)));screen.inner.append(r)}};
 function move(i,d){if(S.me?.id!==uid)return;const o=org(),j=i+d;if(j<0||j>=o.folders.length)return;[o.folders[i],o.folders[j]]=[o.folders[j],o.folders[i]];saveOrg(o);renderList();draw()}
 function editFolder(f){const p=page(f?'Редактировать папку':'Новая папка'),name=el('input','inp');name.placeholder='Название';name.maxLength=28;name.value=f?.name||'';const chosen=new Set(f?.chats||[]);p.inner.append(name);for(const c of S.chats){const r=el('label','lmfp-row'),ch=el('input');ch.type='checkbox';ch.checked=chosen.has(c.chat_id);ch.onchange=()=>ch.checked?chosen.add(c.chat_id):chosen.delete(c.chat_id);r.append(ch,el('span','',chatName(c)));p.inner.append(r)}p.inner.append(btn('Сохранить',()=>{if(S.me?.id!==uid)return p.close();const n=name.value.trim();if(!n)return toast('Введите название');const o=org(),v={id:f?.id||'webfolder:'+crypto.randomUUID(),name:n,chats:[...chosen]};o.folders=f?o.folders.map(x=>x.id===f.id?v:x):[...o.folders,v];saveOrg(o);p.close();renderList();draw()},'lmfp-button lmfp-primary'))}
 draw()}
function record(id,search){if(!S.me||!id)return;const o=org();o.visits[id]=(Number(o.visits[id])||0)+1;if(search)o.recent=[id,...o.recent.filter(x=>x!==id)].slice(0,20);saveOrg(o)}
function searchHome(){if(S.tab!=='chats'||S.q||document.activeElement!==$('#q'))return;const o=org(),list=$('#list'),box=el('div','lmfp-searchhome');const freq=S.chats.filter(c=>c.type==='private'&&!c.peer_bot&&c.peer_id!==S.me.id).sort((a,b)=>(o.visits[b.chat_id]||0)-(o.visits[a.chat_id]||0)).slice(0,10);box.append(el('div','sec','Частые контакты'));const people=el('div','lmfp-frequent');for(const c of freq){const b=btn('',()=>{record(c.chat_id,true);$('#q').blur();openChat(c.chat_id)},'lmfp-person');b.innerHTML=chatAv(c,'s');b.append(el('span','',chatName(c)));people.append(b)}box.append(people,el('div','sec','Недавние поиски'));const recent=o.recent.map(x=>S.chatMap.get(x)).filter(Boolean);for(const c of recent){const t=el('template');t.innerHTML=rowHtml(c);const r=t.content.firstElementChild;r.onclick=e=>{e.stopPropagation();record(c.chat_id,true);$('#q').blur();openChat(c.chat_id)};box.append(r)}if(!recent.length)box.append(el('p','lmfp-muted','Здесь появятся чаты, открытые через поиск.'));else box.append(btn('Очистить историю',()=>{const x=org();x.recent=[];saveOrg(x);searchHome()}));list.replaceChildren(box)}
$('#q')?.addEventListener('focus',searchHome);$('#q')?.addEventListener('blur',()=>setTimeout(()=>{if(!S.q&&S.tab==='chats'&&document.activeElement!==$('#q'))renderList()},180));
const originalList=renderList;renderList=function(){folderBar();const r=originalList.apply(this,arguments);folderBar();searchHome();mini();banner();return r};
const oldBadges=updateTabBadges;updateTabBadges=function(){const r=oldBadges.apply(this,arguments);folderBar();return r};
const oldOpen=openChat;openChat=function(id){record(id,!!S.q||document.activeElement===$('#q'));return oldOpen.apply(this,arguments)};
window.lumoWebOrg={filtered,manageFolders};
const sessions=new Map(),liveRows=new Map();let ownerId=null,watch=null,busy=false,lastSend=0,liveTimer=0;
function banner(){for(const host of [$('#list'),$('#msgs')?.parentNode]){if(!host)continue;let b=host.querySelector(':scope > .lmfp-livestatus');if(!sessions.size){b?.remove();continue}if(!b){b=el('div','lmfp-livestatus');const x=el('span','','Геопозиция транслируется');const stop=btn('Остановить',()=>stopAll(),'');b.append(x,stop);if(host.id==='list')host.prepend(b);else host.insertBefore(b,$('#msgs'))}}}
async function stop(id){const s=sessions.get(id);sessions.delete(id);if(!sessions.size&&watch!==null){navigator.geolocation?.clearWatch(watch);watch=null}banner();if(!s||S.me?.id!==s.owner)return;try{const ok=await rpc('lm_live_location_stop',{p_id:id});if(!ok)toast('Сервер не подтвердил остановку')}catch{toast('Передача остановлена на устройстве; сервер не подтвердил остановку')}}
async function stopAll(){for(const id of [...sessions.keys()])await stop(id)}
async function updateLocation(p){if(!sessions.size||busy||ownerId!==S.me?.id||Date.now()-p.timestamp>60000||Date.now()-lastSend<4000)return;busy=true;lastSend=Date.now();try{for(const [id,s] of [...sessions]){if(ownerId!==S.me?.id)break;if(s.until<Date.now()){sessions.delete(id);continue}try{const ok=await rpc('lm_live_location_update',{p_id:id,p_lat:p.coords.latitude,p_lng:p.coords.longitude,p_accuracy:p.coords.accuracy});if(!ok)sessions.delete(id)}catch{}}}finally{busy=false;if(!sessions.size&&watch!==null){navigator.geolocation.clearWatch(watch);watch=null}banner()}}
function geoStart(chat){const uid=S.me?.id;if(!uid||!chat||!navigator.geolocation)return toast('Геолокация недоступна');const c=S.chatMap.get(chat);if(!c||!['private','group'].includes(c.type))return toast('Доступно в личных чатах и группах');
 const p=page('Трансляция геопозиции');p.inner.append(el('p','lmfp-muted','Участники выбранного чата смогут видеть координаты в реальном времени. Браузер может приостановить передачу в фоне или при закрытии страницы. Вы можете остановить её в любой момент.'));
 for(const [minutes,label] of [[15,'15 минут'],[60,'1 час'],[480,'8 часов']]){const b=btn(label,async()=>{if(S.me?.id!==uid||busy)return;busy=true;for(const x of p.inner.querySelectorAll('button'))x.disabled=true;let id=null;try{const pos=await new Promise((res,rej)=>navigator.geolocation.getCurrentPosition(res,rej,{enableHighAccuracy:true,timeout:15000,maximumAge:0}));if(S.me?.id!==uid||!p.root.isConnected)return;id=await rpc('lm_live_location_start',{p_chat:chat,p_minutes:minutes});if(S.me?.id!==uid)throw Error('Аккаунт изменился');const sent=await insertMsg({kind:'text',body:'Геопозиция в реальном времени\nlumo://live-location/'+id,media_url:null,meta:{},reply_to:null},chat);if(!sent)throw Error('Не удалось отправить сообщение');ownerId=uid;sessions.set(id,{owner:uid,chat,until:Date.now()+minutes*60000});if(watch===null)watch=navigator.geolocation.watchPosition(updateLocation,e=>{if(e.code===1)stopAll()},{enableHighAccuracy:true,maximumAge:3000,timeout:20000});p.close();banner();toast('Трансляция началась');busy=false;lastSend=0;updateLocation(pos)}catch(e){if(id&&S.me?.id===uid)try{await rpc('lm_live_location_stop',{p_id:id})}catch{}toast(e.message||'Не удалось начать трансляцию')}finally{busy=false;for(const x of p.inner.querySelectorAll('button'))x.disabled=false}},'lmfp-button lmfp-primary');p.inner.append(b)}
}
const liveId=m=>{if(m?.kind!=='text'||m.deleted)return null;return String(m.body||'').match(/(?:^|\n)lumo:\/\/live-location\/([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})$/i)?.[1]||null};
function validPoint(a,b){return Number.isFinite(a)&&Number.isFinite(b)&&Math.abs(a)<=90&&Math.abs(b)<=180}
function mapView(title,read,session){const p=page(title),uid=S.me?.id;const status=el('p','lmfp-muted','Загрузка…'),map=el('div',''),coord=el('p','lmfp-muted'),actions=el('div','lmfp-stack');p.inner.append(status,map,coord,actions);let point=null,frame=null,show=false,lastMap='',timer=0,inflight=false;
 function drawMap(){if(!point||!show)return;const [a,b]=point;const key=a.toFixed(4)+','+b.toFixed(4);if(key===lastMap)return;lastMap=key;const bbox=[b-.008,a-.006,b+.008,a+.006].join(',');if(!frame){frame=el('iframe','lmfp-map');frame.title='Карта OpenStreetMap';frame.referrerPolicy='no-referrer';map.append(frame)}frame.src='https://www.openstreetmap.org/export/embed.html?bbox='+encodeURIComponent(bbox)+'&layer=mapnik&marker='+encodeURIComponent(a+','+b)}
 const showMap=btn('Показать карту OpenStreetMap',()=>{if(!point)return;show=true;drawMap();showMap.hidden=true});const route=btn('Маршрут до точки (Apple Maps)',()=>{if(point)window.open('https://maps.apple.com/?daddr='+encodeURIComponent(point.join(','))+'&dirflg=w','_blank','noopener')});const drive=btn('Маршрут на машине (Apple Maps)',()=>{if(point)window.open('https://maps.apple.com/?daddr='+encodeURIComponent(point.join(','))+'&dirflg=d','_blank','noopener')});actions.append(el('p','lmfp-muted','Карта и маршруты используют внешние сервисы; координаты передаются им только после нажатия.'),showMap,route,drive);if(session)actions.append(btn('Остановить мою трансляцию',async()=>{try{if(sessions.has(session))await stop(session);else await rpc('lm_live_location_stop',{p_id:session});await refresh()}catch(e){toast(e.message)}}));
 async function refresh(){if(inflight||!p.root.isConnected||S.me?.id!==uid)return;inflight=true;try{const r=await read();if(!p.root.isConnected||S.me?.id!==uid)return;if(!r)throw Error('Нет доступа');const a=Number(r?.lat),b=Number(r?.lng);point=r&&r.lat!=null&&r.lng!=null&&validPoint(a,b)?[a,b]:null;status.textContent=r?.active===false?'Трансляция завершена':r?.updated_at?(Date.now()-new Date(r.updated_at).getTime()<90000?'Обновляется · LIVE':'Последняя известная геопозиция'):'Геопозиция';coord.textContent=point?point.map(x=>x.toFixed(5)).join(', '):'Координаты пока недоступны';if(!point){frame?.remove();frame=null;lastMap=''}else drawMap()}catch{status.textContent='Нет доступа или связи';point=null;frame?.remove();frame=null;lastMap='';coord.textContent=''}finally{inflight=false;for(const b of [showMap,route,drive])b.disabled=!point}}
 refresh();if(session!==undefined)timer=setInterval(refresh,8000);p.onClose(()=>{clearInterval(timer);frame?.remove()})}
function decorateLive(){if(!S.cur)return;for(const m of S.msgs.get(S.cur)||[]){const id=liveId(m);if(!id)continue;const row=$('#mw')?.querySelector('[data-id="'+m.id+'"]');if(!row||row.querySelector('.lmfp-live'))continue;const text=row.querySelector('.txt');if(!text)continue;const b=btn('',()=>mapView('Геопозиция в реальном времени',()=>rpc('lm_live_location_read',{p_id:id,p_chat:m.chat_id}),m.sender_id===S.me.id?id:null),'lmfp-live');b.append(el('b','','◉ Геопозиция в реальном времени'),el('small','','Открыть карту и статус трансляции'));text.replaceWith(b)}}
const msgObserver=new MutationObserver(()=>{decorateLive()});msgObserver.observe($('#mw'),{childList:true});
document.addEventListener('click',e=>{const b=e.target.closest('.wza [data-soon="Трансляция геопозиции"]');if(b){e.preventDefault();e.stopImmediatePropagation();const chat=S.cur;b.closest('.wza')?.querySelector('[data-x]')?.click();geoStart(chat);return}const g=e.target.closest('.spc[data-geo]');if(g){const [a,b]=g.dataset.geo.split(',').map(Number);if(validPoint(a,b)){e.preventDefault();e.stopImmediatePropagation();mapView('Геопозиция',async()=>({lat:a,lng:b}))}}},true);
setInterval(()=>{if(ownerId&&ownerId!==S.me?.id){sessions.clear();if(watch!==null)navigator.geolocation?.clearWatch(watch);watch=null;ownerId=null}for(const [id,s] of sessions)if(s.until<Date.now())sessions.delete(id);if(!sessions.size&&watch!==null){navigator.geolocation?.clearWatch(watch);watch=null}if(sessions.size&&!busy&&ownerId===S.me?.id&&Date.now()-lastSend>25000&&navigator.geolocation){navigator.geolocation.getCurrentPosition(updateLocation,e=>{if(e.code===1)stopAll()},{enableHighAccuracy:true,maximumAge:5000,timeout:12000})}banner();for(const p of [...pages])if(p.uid!==S.me?.id)p.close()},5000);
window.lumoWebLive={geoStart};
const audioExt=/\.(mp3|m4a|wav|flac|ogg|aac|opus)$/i,docExt=/\.(pdf|docx|xlsx|pptx|txt|csv|md|json|xml|log)$/i;
let music=null,track=null,mediaOwner=null,voiceOwner=null;
function currentAudio(){if(music&&track)return {a:music,name:track.meta?.name||'Аудиофайл',close:()=>{music.pause();music=null;track=null;mini()}};if(typeof playing!=='undefined'&&playing?.type==='voice'&&voiceOwner===S.me?.id)return {a:playing.el,name:'Голосовое сообщение',close:()=>{stopPlaying();mini()}};return null}
function musicPlay(m){if(!m||m.deleted||!m.media_url)return;stopPlaying();if(music)music.pause();track=m;mediaOwner=S.me.id;music=new Audio(pxu(m.media_url));music.onended=()=>{music=null;track=null;mini()};music.onerror=()=>{toast('Не удалось воспроизвести файл');music=null;track=null;mini()};music.play().catch(()=>toast('Нажмите воспроизведение ещё раз'));mini();player()}
function mini(){const a=currentAudio();for(const host of [$('#list'),$('#msgs')?.parentNode]){if(!host)continue;let b=host.querySelector(':scope > .lmfp-mini');if(!a){b?.remove();continue}if(!b){b=el('div','lmfp-mini');const play=btn('',()=>{const c=currentAudio();if(c)c.a.paused?c.a.play().catch(()=>{}):c.a.pause()}),name=btn('',player,'lmfp-song'),x=btn('',()=>currentAudio()?.close());x.innerHTML=ic('x');x.setAttribute('aria-label','Закрыть плеер');b.append(play,name,x);if(host.id==='list')host.prepend(b);else host.insertBefore(b,$('#msgs'))}const [play,name]=b.children;const icon=a.a.paused?'play':'pause';if(play.dataset.icon!==icon){play.dataset.icon=icon;play.innerHTML=ic(icon);play.setAttribute('aria-label',a.a.paused?'Воспроизвести':'Пауза')}name.textContent=a.name}}
function player(){const c=currentAudio();if(!c)return;const p=page(c.name),a=c.a,art=el('div','lmfp-audioart');art.innerHTML=ic('music');const range=el('input');range.type='range';range.min='0';range.max='1000';const time=el('p','lmfp-muted'),controls=el('div','lmfp-audiocontrols'),play=btn('Пауза',()=>a.paused?a.play().catch(()=>{}):a.pause()),speed=btn('1×',()=>{const v=[1,1.25,1.5,2,.75];a.playbackRate=v[(v.indexOf(a.playbackRate)+1)%v.length];tick()});controls.append(btn('−15 с',()=>{a.currentTime=Math.max(0,a.currentTime-15)}),play,btn('+15 с',()=>{if(Number.isFinite(a.duration))a.currentTime=Math.min(a.duration,a.currentTime+15)}),speed);p.inner.append(art,el('h2','',c.name),range,time,controls);range.oninput=()=>{if(Number.isFinite(a.duration))a.currentTime=a.duration*Number(range.value)/1000};const tick=()=>{range.value=Number.isFinite(a.duration)&&a.duration>0?String(a.currentTime/a.duration*1000):'0';time.textContent=fmtDur(a.currentTime)+' / '+fmtDur(a.duration);play.textContent=a.paused?'Играть':'Пауза';speed.textContent=a.playbackRate+'×'};tick();const t=setInterval(tick,250);p.onClose(()=>clearInterval(t))}
setInterval(()=>{if(music&&mediaOwner!==S.me?.id){music.pause();music=null;track=null}if(playing?.type==='voice'&&voiceOwner&&voiceOwner!==S.me?.id)stopPlaying();mini()},500);
const origVoice=playVoice;playVoice=function(){voiceOwner=S.me?.id;if(music){music.pause();music=null;track=null}const r=origVoice.apply(this,arguments);mini();return r};
async function zipFiles(blob){if(blob.size>30*1024*1024)throw Error('Для просмотра Office поддерживаются файлы до 30 МБ');const bytes=new Uint8Array(await blob.arrayBuffer()),dv=new DataView(bytes.buffer);let end=-1;for(let i=bytes.length-22;i>=Math.max(0,bytes.length-65557);i--)if(dv.getUint32(i,true)===0x06054b50){end=i;break}if(end<0)throw Error('Не удалось прочитать файл Office');const count=dv.getUint16(end+10,true);let off=dv.getUint32(end+16,true);if(count>10000)throw Error('Слишком много элементов в файле');const entries=new Map();for(let i=0;i<count;i++){if(off+46>bytes.length||dv.getUint32(off,true)!==0x02014b50)throw Error('Некорректный архив');const flags=dv.getUint16(off+8,true),method=dv.getUint16(off+10,true),size=dv.getUint32(off+20,true),plain=dv.getUint32(off+24,true),nl=dv.getUint16(off+28,true),ex=dv.getUint16(off+30,true),co=dv.getUint16(off+32,true),pos=dv.getUint32(off+42,true),name=new TextDecoder().decode(bytes.slice(off+46,off+46+nl));entries.set(name,{flags,method,size,plain,pos});off+=46+nl+ex+co}
 let total=0;return {names:[...entries.keys()],async read(name){const x=entries.get(name);if(!x)return '';if(x.flags&1||x.plain>8*1024*1024||total+x.plain>25*1024*1024)throw Error('Файл защищён или слишком велик');total+=x.plain;if(x.pos+30>bytes.length||dv.getUint32(x.pos,true)!==0x04034b50)throw Error('Некорректный элемент');const start=x.pos+30+dv.getUint16(x.pos+26,true)+dv.getUint16(x.pos+28,true);if(start+x.size>bytes.length)throw Error('Некорректный размер');const src=bytes.slice(start,start+x.size);if(x.method===0)return new TextDecoder().decode(src);if(x.method!==8||typeof DecompressionStream==='undefined')throw Error('Этот браузер не поддерживает распаковку Office');const reader=new Blob([src]).stream().pipeThrough(new DecompressionStream('deflate-raw')).getReader();let size=0,parts=[];try{while(true){const {done,value}=await reader.read();if(done)break;size+=value.length;if(size>x.plain||size>8*1024*1024){await reader.cancel();throw Error('Превышен размер файла')}parts.push(value)}}finally{reader.releaseLock()}return new TextDecoder().decode(await new Blob(parts).arrayBuffer())}}}
const xml=s=>new DOMParser().parseFromString(s,'application/xml');
const nodes=(x,n)=>[...x.getElementsByTagNameNS('*',n)];
async function previewDoc(m){const name=m.meta?.name||'Документ',uid=S.me?.id,p=page(name),note=el('p','lmfp-muted','Загрузка файла…');p.inner.append(note);let url=null;const abort=new AbortController();p.onClose(()=>{abort.abort();if(url)URL.revokeObjectURL(url)});try{const r=await fetch(pxu(m.media_url),{signal:abort.signal,credentials:'omit'});if(!r.ok)throw Error('Не удалось загрузить файл');const len=Number(r.headers.get('content-length'));if(len>60*1024*1024)throw Error('Файл слишком большой для просмотра');const blob=await r.blob();if(!p.root.isConnected||S.me?.id!==uid)return p.close();if(blob.size>60*1024*1024)throw Error('Файл слишком большой для просмотра');url=URL.createObjectURL(blob);const save=el('a','lmfp-button','Скачать оригинал');save.href=url;save.download=name;p.inner.prepend(save);const ext=name.split('.').pop().toLowerCase();note.remove();if(ext==='pdf'){const fr=el('iframe','lmfp-docframe');fr.title=name;fr.src=URL.createObjectURL(new Blob([blob],{type:'application/pdf'}));p.inner.append(fr);const previous=url;const pdfurl=fr.src;p.onClose(()=>{abort.abort();URL.revokeObjectURL(previous);URL.revokeObjectURL(pdfurl)});p.inner.append(el('p','lmfp-muted','Если браузер не показывает PDF, скачайте оригинал.'));return}if(['txt','csv','md','json','xml','log'].includes(ext)){p.inner.append(el('pre','lmfp-docpage',(await blob.slice(0,2*1024*1024).text())));if(blob.size>2*1024*1024)p.inner.append(el('p','lmfp-muted','Показаны первые 2 МБ.'));return}const z=await zipFiles(blob);p.inner.append(el('p','lmfp-muted','Предпросмотр содержимого: сложное форматирование, изображения и формулы могут отображаться не полностью.'));if(ext==='docx'){const d=xml(await z.read('word/document.xml'));for(const para of nodes(d,'p').slice(0,3000)){const t=nodes(para,'t').map(n=>n.textContent).join('');if(t)p.inner.append(el('div','lmfp-docpage',t))}}else if(ext==='pptx'){const files=z.names.filter(n=>/^ppt\/slides\/slide\d+\.xml$/.test(n)).sort((a,b)=>a.localeCompare(b,undefined,{numeric:true})).slice(0,100);for(let i=0;i<files.length;i++){const d=xml(await z.read(files[i]));p.inner.append(el('h3','','Слайд '+(i+1)),el('div','lmfp-docpage',nodes(d,'t').map(n=>n.textContent).join('\n')))}}else{const ss=xml(await z.read('xl/sharedStrings.xml')),str=nodes(ss,'si').map(n=>nodes(n,'t').map(t=>t.textContent).join(''));const files=z.names.filter(n=>/^xl\/worksheets\/sheet\d+\.xml$/.test(n)).sort((a,b)=>a.localeCompare(b,undefined,{numeric:true})).slice(0,20);for(let i=0;i<files.length;i++){const d=xml(await z.read(files[i])),box=el('div','lmfp-sheet'),table=el('table');for(const rr of nodes(d,'row').slice(0,250)){const tr=el('tr');for(const c of nodes(rr,'c').slice(0,40)){const ref=c.getAttribute('r')||'',letters=ref.match(/^[A-Z]+/)?.[0]||'',col=letters?Array.from(letters).reduce((n,ch)=>n*26+ch.charCodeAt(0)-64,0):tr.children.length+1;if(col>40)continue;while(tr.children.length<col-1)tr.append(el('td','',''));const v=nodes(c,'v')[0]?.textContent||'',t=c.getAttribute('t');tr.append(el('td','',t==='s'?str[Number(v)]||'':t==='inlineStr'?nodes(c,'t').map(n=>n.textContent).join(''):v))}table.append(tr)}box.append(table);p.inner.append(el('h3','','Лист '+(i+1)),box)}p.inner.append(el('p','lmfp-muted','До 20 листов, 250 строк и 40 заполненных ячеек на строку.'))}}catch(e){if(p.root.isConnected){note.textContent=e.message||'Предпросмотр недоступен';if(!note.isConnected)p.inner.append(note)}}}
document.addEventListener('click',e=>{if(S.sel||e.metaKey||e.ctrlKey||e.shiftKey)return;const a=e.target.closest('#mw a.file:not([data-big])');if(!a)return;const row=a.closest('[data-id]'),m=row&&findMsg(+row.dataset.id);if(!m||m.deleted||!m.media_url)return;const name=m.meta?.name||'';if(audioExt.test(name)||docExt.test(name)){e.preventDefault();e.stopImmediatePropagation();if(audioExt.test(name))musicPlay(m);else previewDoc(m)}},true);
window.lumoWebMedia={mini,player};
const avMap=new Map(),asked=new Set();let avOwner='',avBusy=false;
async function loadAvatars(){const uid=S.me?.id;if(!uid)return;if(avOwner!==uid){avOwner=uid;asked.clear();avMap.clear()}if(avBusy)return;const ids=[uid,...S.chats.filter(c=>c.type==='private').map(c=>c.peer_id),...S.profiles.keys()].filter(Boolean);const need=[...new Set(ids)].filter(x=>!asked.has(x)).slice(0,100);if(!need.length)return;avBusy=true;try{const rows=await rpc('lm_avatar_videos',{p_ids:need});if(S.me?.id!==uid)return;need.forEach(x=>asked.add(x));for(const r of rows||[])if(r.avatar_url&&/^https:\/\//.test(r.video))avMap.set(r.avatar_url,r.video);decorateAvatars()}catch{}finally{avBusy=false}}
function decorateAvatars(){if(document.hidden||matchMedia('(prefers-reduced-motion: reduce)').matches)return;for(const a of document.querySelectorAll('.av[style*="background-image"]')){const existing=a.querySelector('.lmfp-vavatar');if(existing){const r=a.getBoundingClientRect();if(r.bottom<0||r.top>innerHeight||r.width<24)existing.pause();else if(existing.paused)existing.play().catch(()=>{});continue;}const url=a.style.backgroundImage.match(/^url\(["']?(.*?)["']?\)$/)?.[1];const video=avMap.get(url);if(!video)continue;const r=a.getBoundingClientRect();if(r.bottom<0||r.top>innerHeight||r.width<24)continue;const v=el('video','lmfp-vavatar');v.muted=true;v.loop=true;v.playsInline=true;v.autoplay=true;v.preload='metadata';v.src=pxu(video);v.onerror=()=>v.remove();a.prepend(v);v.play().catch(()=>{})}}
document.addEventListener('visibilitychange',()=>{if(document.hidden)document.querySelectorAll('.lmfp-vavatar').forEach(v=>v.pause());else decorateAvatars()});
let avTick=0;setInterval(()=>{if(!S.me||document.hidden)return;decorateAvatars();if(++avTick%5===1)loadAvatars()},1600);
async function videoAvatar(){if(!premOk())return;const uid=S.me.id,p=page('Видеоаватарка'),input=el('input');input.type='file';input.accept='video/mp4,video/webm';p.inner.append(el('p','lmfp-muted','Выберите видео до 10 секунд и 15 МБ. Оно будет воспроизводиться без звука. Для более длинных видео пока используйте редактор на устройстве.'),input);let src=null;const v=el('video');v.muted=true;v.loop=true;v.playsInline=true;v.style.cssText='width:220px;height:220px;object-fit:cover;border-radius:50%;margin:12px auto';const save=btn('Установить',async()=>{const f=input.files?.[0];if(!f||S.me?.id!==uid||!Number.isFinite(v.duration)||v.duration>10.1||v.duration<=0||f.size>15*1024*1024)return toast('Выберите подходящее видео');save.disabled=true;try{v.pause();const canvas=el('canvas');canvas.width=canvas.height=480;const size=Math.min(v.videoWidth,v.videoHeight);if(!size)throw Error('Видео не готово');canvas.getContext('2d').drawImage(v,(v.videoWidth-size)/2,(v.videoHeight-size)/2,size,size,0,0,480,480);const cover=await new Promise(r=>canvas.toBlob(r,'image/jpeg',.9));if(!cover)throw Error('Не удалось создать обложку');if(S.me?.id!==uid)throw Error('Аккаунт изменился');const cv=await upload(cover,'jpg');const vid=await upload(f,extOf(f,'mp4'));if(S.me?.id!==uid)throw Error('Аккаунт изменился');await rpc('lm_set_avatar_video',{p_video:vid,p_cover:cv});avMap.set(cv,vid);asked.delete(uid);await refreshMe();renderSettings();renderList();p.close();toast('Видеоаватарка установлена')}catch(e){toast(e.message);save.disabled=false}},'lmfp-button lmfp-primary');save.disabled=true;input.onchange=()=>{save.disabled=true;if(src)URL.revokeObjectURL(src);const f=input.files?.[0];if(!f)return;if(f.size>15*1024*1024)return toast('Файл больше 15 МБ');src=URL.createObjectURL(f);v.src=src;v.onloadeddata=()=>{save.disabled=!(v.duration>0&&v.duration<=10.1);if(save.disabled)toast('Видео должно быть до 10 секунд');else v.play().catch(()=>{})}};p.inner.append(v,save);p.onClose(()=>{v.pause();if(src)URL.revokeObjectURL(src)})}
const settingsBefore=renderSettings;renderSettings=function(){const r=settingsBefore.apply(this,arguments);if(S.tab==='settings'&&SP.page==='profile'){const box=$('#pane .spage');if(box&&!box.querySelector('[data-lmfp-avatar]')){const b=btn('Видеоаватарка · Premium',videoAvatar);b.dataset.lmfpAvatar='1';box.append(b)}}return r};

function videoStoryTools(ed,blob){
 const pv=ed.querySelector('.pv'),video=pv?.querySelector('video');if(!video)return null;
 const tools=el('div','lmfp-storytools');
 const supported=typeof MediaRecorder!=='undefined'&&typeof HTMLCanvasElement.prototype.captureStream==='function'&&MediaRecorder.isTypeSupported('video/mp4');
 if(!supported){tools.append(el('span','','В этом браузере доступна публикация исходного видео без монтажа. Для экспорта MP4 нужен поддерживаемый браузер.'));ed.insertBefore(tools,ed.querySelector('.cap'));return null}
 const state={start:0,end:0,brightness:100,contrast:100,saturation:100,text:'',x:.5,y:.5,sound:true,fill:false,volume:1,musicVolume:.5,speed:1,cover:0};Object.assign(state,ed._lsnVideoDraft?.videoState||{});ed._lsnVideoState=state;let musicFile=ed._lsnVideoDraft?.music||null;ed._lsnMusic=musicFile;const clips=Array.isArray(ed._lsnVideoDraft?.clips)?ed._lsnVideoDraft.clips.slice(0,5):[];ed._lsnClips=clips;
 const overlay=el('span','lmfp-storytext','');pv.append(overlay);overlay.hidden=true;
 const status=el('span','',''),from=el('input'),to=el('input');from.type=to.type='range';from.min=to.min='0';from.step=to.step='.1';
 const slider=(title,k,min,max,step)=>{const label=el('label','',title),i=el('input');i.type='range';i.min=min;i.max=max;i.step=step;i.value=state[k];i.oninput=()=>{state[k]=Number(i.value);video.volume=state.volume;video.playbackRate=state.speed;refresh()};label.append(i);tools.append(label)};
 function refresh(){video.style.filter='brightness('+state.brightness+'%) contrast('+state.contrast+'%) saturate('+state.saturation+'%)';overlay.textContent=state.text;overlay.hidden=!state.text;overlay.style.left=state.x*100+'%';overlay.style.top=state.y*100+'%';status.textContent=state.start.toFixed(1)+' — '+state.end.toFixed(1)+' с';cover.max=String(Math.max(0,(state.end-state.start)/state.speed));state.cover=Math.min(Number(cover.max),state.cover);cover.value=String(state.cover);}
 function init(){if(!Number.isFinite(video.duration)||video.duration<=0)return;state.end=Math.min(state.end||video.duration,video.duration,60);state.start=Math.min(state.start,Math.max(0,state.end-.2));from.max=to.max=String(video.duration);from.value=String(state.start);to.value=String(state.end);cover.max=String(Math.max(0,(state.end-state.start)/state.speed));cover.value=String(Math.min(Number(cover.max),state.cover));refresh()}
 const l1=el('label','','Начало'),l2=el('label','','Конец');l1.append(from);l2.append(to);tools.append(l1,l2,status);const cover=el('input');cover.type='range';cover.min='0';cover.max='60';cover.step='.1';cover.value=state.cover;cover.oninput=()=>{state.cover=Number(cover.value);video.currentTime=Math.max(state.start,Math.min(state.end,state.start+state.cover*state.speed))};const cl=el('label','','Кадр обложки');cl.append(cover);tools.append(cl);
 from.oninput=()=>{state.start=Math.min(Number(from.value),Math.max(0,state.end-.2));from.value=String(state.start);video.currentTime=state.start;refresh()};
 to.oninput=()=>{state.end=Math.max(Number(to.value),Math.min(video.duration,state.start+.2));to.value=String(state.end);refresh()};
 const text=el('input');text.placeholder='Текст / эмодзи';text.maxLength=160;text.value=state.text;text.oninput=()=>{state.text=text.value;refresh()};tools.append(text);
 slider('Яркость','brightness',60,140,1);slider('Контраст','contrast',60,160,1);slider('Цвет','saturation',0,180,1);
 const sl=el('label','','Звук оригинала'),sound=el('input');sound.type='checkbox';sound.checked=state.sound;sound.onchange=()=>{state.sound=sound.checked;video.muted=!sound.checked};sl.append(sound);tools.append(sl);
 slider('Громкость','volume',0,1,.05);slider('Музыка','musicVolume',0,1,.05);slider('Скорость','speed',.5,2,.25);const mi=el('input');mi.type='file';mi.accept='audio/*';mi.style.display='none';mi.onchange=()=>{const f=mi.files?.[0];if(f&&f.size<=25*1024*1024){musicFile=f;ed._lsnMusic=f;mb.textContent='Музыка: '+f.name}else if(f)toast('Аудиофайл больше 25 МБ')};const mb=btn(musicFile?'Музыка: '+musicFile.name:'Добавить музыку',()=>mi.click());const rm=btn('Удалить музыку',()=>{musicFile=null;ed._lsnMusic=null;mb.textContent='Добавить музыку';mi.value=''});tools.append(mi,mb,rm);video.muted=!state.sound;video.volume=state.volume;video.playbackRate=state.speed;
 
 const clipList=el('div','lsn-cliplist'),clipInput=el('input');clipInput.type='file';clipInput.accept='image/*,video/*';clipInput.multiple=true;clipInput.style.display='none';
 function clipDuration(file){return new Promise((resolve,reject)=>{if(file.type.startsWith('image/'))return resolve(3);if(!file.type.startsWith('video/'))return reject(Error('Выберите фото или видео'));const v=el('video'),url=URL.createObjectURL(file);let ended=false;const finish=(error,d)=>{if(ended)return;ended=true;clearTimeout(t);URL.revokeObjectURL(url);v.removeAttribute('src');error?reject(error):resolve(d)};const t=setTimeout(()=>finish(Error('Не удалось прочитать фрагмент')),8000);v.preload='metadata';v.onloadedmetadata=()=>Number.isFinite(v.duration)&&v.duration>0?finish(null,v.duration):finish(Error('Некорректная длительность'));v.onerror=()=>finish(Error('Не удалось открыть фрагмент'));v.src=url})}
 function drawClips(){clipList.replaceChildren();for(let i=0;i<clips.length;i++){const clip=clips[i],row=el('div','lsn-cliprow');row.append(el('span','',String(i+2)+'. '+(clip.file.name||'Фрагмент')+' · '+clip.duration.toFixed(1)+' с'));row.append(btn('↑',()=>{if(i>0){[clips[i-1],clips[i]]=[clips[i],clips[i-1]];drawClips()}}),btn('↓',()=>{if(i+1<clips.length){[clips[i+1],clips[i]]=[clips[i],clips[i+1]];drawClips()}}),btn('×',()=>{clips.splice(i,1);drawClips()}));clipList.append(row)}addClip.disabled=clips.length>=5}
 const addClip=btn('＋ Добавить фрагмент',()=>clipInput.click());clipInput.onchange=async()=>{const files=[...clipInput.files];clipInput.value='';addClip.disabled=true;try{for(const file of files){if(clips.length>=5)break;if(file.size>60*1024*1024){toast('Фрагмент больше 60 МБ');continue}const duration=await clipDuration(file);if(!ed.isConnected||S.me?.id!==ed._lsnOwner)return;if(duration>60){toast('Фрагмент длиннее 60 секунд');continue}clips.push({file,duration,photo:file.type.startsWith('image/')})}}catch(e){toast(e.message)}finally{drawClips()}};
 tools.append(clipInput,addClip,clipList);drawClips();

 let drag=false;overlay.onpointerdown=e=>{drag=true;overlay.setPointerCapture(e.pointerId)};overlay.onpointermove=e=>{if(!drag)return;const r=pv.getBoundingClientRect();state.x=Math.max(.08,Math.min(.92,(e.clientX-r.left)/r.width));state.y=Math.max(.08,Math.min(.92,(e.clientY-r.top)/r.height));refresh()};overlay.onpointerup=overlay.onpointercancel=()=>{drag=false};
 ed.insertBefore(tools,ed.querySelector('.cap'));video.addEventListener('loadedmetadata',init,{once:true});if(video.readyState>=1)init();
 return async()=>{
  if(!state.end||!Number.isFinite(video.duration))throw Error('Видео ещё не загружено');
  if(state.start<.05&&Math.abs(state.end-video.duration)<.05&&state.brightness===100&&state.contrast===100&&state.saturation===100&&!state.text&&state.sound&&state.volume===1&&state.speed===1&&!musicFile&&!state.fill&&!clips.length)return blob;

  const mainDuration=(state.end-state.start)/state.speed;
  const duration=mainDuration+clips.reduce((n,x)=>n+x.duration,0);
  if(mainDuration<=0||duration>60.1)throw Error('Итоговая история должна быть до 60 секунд. Сократите основной клип или удалите фрагменты.');
  const c=el('canvas');c.width=720;c.height=1280;const ctx=c.getContext('2d');const stream=c.captureStream(25);
  let ac=null,dest=null,musicAudio=null,musicURL=null,rec=null,parts=[],failure=null,media=[],nodes=[],urls=[];
  const active=()=>ed.isConnected&&S.me?.id===ed._lsnOwner&&!document.hidden;
  function wait(target,event,ready,timeout=10000){return new Promise((res,rej)=>{if(ready())return res();let t;const cleanup=()=>{clearTimeout(t);target.removeEventListener(event,ok);target.removeEventListener('error',bad)},ok=()=>{cleanup();res()},bad=()=>{cleanup();rej(Error('Не удалось открыть медиа'))};target.addEventListener(event,ok,{once:true});target.addEventListener('error',bad,{once:true});t=setTimeout(()=>{cleanup();rej(Error('Медиа не загрузилось'))},timeout)})}
  function makeURL(file){const u=URL.createObjectURL(file);urls.push(u);return u}
  async function prepare(file,photo,start,end,speed,existingURL){
   const source=el(photo?'img':'video');media.push(source);source.style.cssText='position:fixed;left:0;top:0;width:1px;height:1px;opacity:.001;pointer-events:none';document.body.append(source);
   if(photo){source.src=makeURL(file);await wait(source,'load',()=>source.complete&&source.naturalWidth>0);return {source,photo:true,duration:end}}
   source.playsInline=true;source.preload='auto';source.src=existingURL||makeURL(file);await wait(source,'loadeddata',()=>source.readyState>=2);
   if(!Number.isFinite(source.duration)||source.duration<=0)throw Error('Не удалось прочитать видео');
   end=Math.min(end,source.duration);start=Math.min(start,Math.max(0,end-.05));source.currentTime=start;await wait(source,'seeked',()=>!source.seeking);source.playbackRate=speed;
   if(state.sound&&ac){const node=ac.createMediaElementSource(source),gain=ac.createGain();gain.gain.value=state.volume;node.connect(gain);gain.connect(dest);nodes.push(node,gain)}else source.muted=true;
   return {source,photo:false,start,end,speed,duration:(end-start)/speed}
  }
  function draw(seg){const source=seg.source,w=c.width,h=c.height,sw=seg.photo?source.naturalWidth:source.videoWidth,sh=seg.photo?source.naturalHeight:source.videoHeight;if(!sw||!sh)throw Error('Кадр недоступен');const k=(state.fill?Math.max:Math.min)(w/sw,h/sh),iw=sw*k,ih=sh*k;ctx.fillStyle='#111';ctx.fillRect(0,0,w,h);ctx.filter='brightness('+state.brightness+'%) contrast('+state.contrast+'%) saturate('+state.saturation+'%)';ctx.drawImage(source,(w-iw)/2,(h-ih)/2,iw,ih);ctx.filter='none';if(state.text){ctx.save();ctx.translate(w*state.x,h*state.y);ctx.font='bold 40px system-ui';ctx.textAlign='center';ctx.textBaseline='middle';ctx.fillStyle='white';ctx.shadowColor='black';ctx.shadowBlur=8;state.text.split('\n').forEach((line,i,lines)=>ctx.fillText(line,0,(i-(lines.length-1)/2)*48,w*.85));ctx.restore()}}
  try{
   if(!active())throw Error('Оставьте Lumo открытым во время обработки');
   if((state.brightness!==100||state.contrast!==100||state.saturation!==100)&&!('filter' in ctx))throw Error('Браузер не поддерживает экспорт цветовых фильтров');
   if(state.sound||musicFile){const AC=window.AudioContext||window.webkitAudioContext;if(!AC)throw Error('Не удалось подготовить звук');ac=new AC();dest=ac.createMediaStreamDestination();for(const t of dest.stream.getAudioTracks())stream.addTrack(t);if(musicFile){musicURL=makeURL(musicFile);musicAudio=new Audio(musicURL);musicAudio.loop=true;const node=ac.createMediaElementSource(musicAudio),gain=ac.createGain();gain.gain.value=state.musicVolume;node.connect(gain);gain.connect(dest);nodes.push(node,gain)}await ac.resume()}
   const segments=[await prepare(blob,false,state.start,state.end,state.speed,video.src)];for(const clip of clips){if(!active())throw Error('Обработка отменена');segments.push(await prepare(clip.file,clip.photo,0,clip.duration,1))}
   const total=segments.reduce((n,s)=>n+s.duration,0);if(total>60.1)throw Error('Итоговая история должна быть до 60 секунд');
   rec=new MediaRecorder(stream,{mimeType:'video/mp4',videoBitsPerSecond:1800000,audioBitsPerSecond:96000});const done=new Promise((res,rej)=>{rec.ondataavailable=e=>{if(e.data.size)parts.push(e.data)};rec.onstop=res;rec.onerror=()=>{failure=Error('Ошибка экспорта видео');rej(failure)}});done.catch(()=>{});
   video.pause();let elapsed=0;
   for(const [index,seg] of segments.entries()){
    if(!active())throw Error('Обработка отменена');draw(seg);
    if(!seg.photo)await seg.source.play();if(musicAudio)await musicAudio.play();
    if(index===0)rec.start(250);else rec.resume();
    const begin=performance.now();
    await new Promise((res,rej)=>{let raf=0,timer=0,finished=false;const finish=err=>{if(finished)return;finished=true;cancelAnimationFrame(raf);clearInterval(timer);err?rej(err):res()};const tick=()=>{try{if(!active()||failure)throw failure||Error('Обработка отменена');const n=seg.photo?(performance.now()-begin)/1000:Math.max(0,(seg.source.currentTime-seg.start)/seg.speed);if(n>=seg.duration-.025||(!seg.photo&&seg.source.ended)){finish();return}if(performance.now()-begin>(seg.duration+15)*1000)throw Error('Обработка прервана');draw(seg);status.textContent='Обработка '+Math.min(99,Math.round((elapsed+n)/total*100))+'%';raf=requestAnimationFrame(tick)}catch(e){finish(e)}};timer=setInterval(()=>{if(!active()||failure||performance.now()-begin>(seg.duration+15)*1000)finish(failure||Error('Обработка прервана'))},250);tick()});
    if(!seg.photo)seg.source.pause();if(musicAudio)musicAudio.pause();elapsed+=seg.duration;
    if(index===segments.length-1){if(rec.state!=='inactive')rec.stop()}else{if(rec.state!=='recording')throw Error('Экспорт прерван');rec.pause();await wait(rec,'pause',()=>rec.state==='paused',2000)}
   }
   await done;if(failure)throw failure;if(!active())throw Error('Обработка отменена');const out=new Blob(parts,{type:'video/mp4'});if(!out.size||out.size>25*1024*1024)throw Error('Размер обработанного видео превышает лимит');out._lmStoryMeta={w:720,h:1280,dur:total};status.textContent='Видео готово';return out;
  }finally{try{if(rec&&rec.state!=='inactive')rec.stop()}catch{}for(const m of media){if(typeof m.pause==='function')m.pause();m.removeAttribute('src');m.remove()}if(musicAudio){musicAudio.pause();musicAudio.removeAttribute('src')}urls.forEach(u=>URL.revokeObjectURL(u));for(const n of nodes)try{n.disconnect()}catch{}stream.getTracks().forEach(t=>t.stop());try{await ac?.close()}catch{}}

 };
}

function storyTools(ed,isV,blob){if(isV)return videoStoryTools(ed,blob);const pv=ed.querySelector('.pv'),im=pv?.querySelector('img');if(!im)return null;const tools=el('div','lmfp-storytools'),overlay=el('span','lmfp-storytext','');pv.append(overlay);const state={brightness:100,contrast:100,saturation:100,text:'',x:.5,y:.5,scale:1,rotation:0};const slider=(title,k,min,max,step)=>{const l=el('label','',title),i=el('input');i.type='range';i.min=min;i.max=max;i.step=step;i.value=state[k];i.oninput=()=>{state[k]=Number(i.value);refresh()};l.append(i);tools.append(l)};const text=el('input');text.placeholder='Текст / эмодзи';text.maxLength=160;text.oninput=()=>{state.text=text.value;refresh()};const refresh=()=>{im.style.filter='brightness('+state.brightness+'%) contrast('+state.contrast+'%) saturate('+state.saturation+'%)';overlay.textContent=state.text;overlay.style.left=state.x*100+'%';overlay.style.top=state.y*100+'%';overlay.style.transform='translate(-50%,-50%) rotate('+state.rotation+'deg) scale('+state.scale+')';overlay.hidden=!state.text};tools.append(text);slider('Яркость','brightness',60,140,1);slider('Контраст','contrast',60,160,1);slider('Цвет','saturation',0,180,1);slider('Размер текста','scale',.6,2,.1);slider('Поворот','rotation',-180,180,5);let drag=false;overlay.onpointerdown=e=>{drag=true;overlay.setPointerCapture(e.pointerId)};overlay.onpointermove=e=>{if(!drag)return;const r=pv.getBoundingClientRect();state.x=Math.max(.08,Math.min(.92,(e.clientX-r.left)/r.width));state.y=Math.max(.08,Math.min(.92,(e.clientY-r.top)/r.height));refresh()};overlay.onpointerup=overlay.onpointercancel=()=>{drag=false};ed.insertBefore(tools,ed.querySelector('.cap'));refresh();
 return async()=>{if(!im.naturalWidth)return blob;const w=1080,h=1920,c=el('canvas');c.width=w;c.height=h;const ctx=c.getContext('2d');ctx.fillStyle='#111';ctx.fillRect(0,0,w,h);const k=Math.min(w/im.naturalWidth,h/im.naturalHeight),iw=im.naturalWidth*k,ih=im.naturalHeight*k;ctx.filter=im.style.filter;ctx.drawImage(im,(w-iw)/2,(h-ih)/2,iw,ih);ctx.filter='none';if(state.text){ctx.save();ctx.translate(w*state.x,h*state.y);ctx.rotate(state.rotation*Math.PI/180);ctx.scale(state.scale,state.scale);ctx.font='bold 60px system-ui';ctx.textAlign='center';ctx.textBaseline='middle';ctx.fillStyle='white';ctx.shadowColor='black';ctx.shadowBlur=10;const lines=state.text.split('\n');lines.forEach((s,i)=>ctx.fillText(s,0,(i-(lines.length-1)/2)*70,w*.85));ctx.restore()}return await new Promise((res,rej)=>c.toBlob(b=>b?res(b):rej(Error('Не удалось обработать фото')),'image/jpeg',.9))}
}
window.lumoWebStory={tools:storyTools};
})();

/* LUMO_WEB_STORY_NATIVE_EDITOR_20261215 */
;(function(){
const E=(t,c,v)=>{const n=document.createElement(t);if(c)n.className=c;if(v!==undefined)n.textContent=v;return n};
const B=(s,fn,c='lsn-btn')=>{const b=E('button',c,s);b.type='button';b.onclick=fn;return b};
const style=E('style');style.textContent=String.raw`
#tgst.lsn-editor{gap:6px;padding:max(8px,env(safe-area-inset-top)) 8px max(8px,env(safe-area-inset-bottom));align-items:center}
#tgst.lsn-editor .lsn-stage{flex:1;min-height:0;width:100%;display:flex;align-items:center;justify-content:center;overflow:hidden}
#tgst.lsn-editor .pv{flex:none!important;aspect-ratio:9/16;max-width:100%;max-height:100%;width:auto;height:100%;border-radius:22px;display:block;touch-action:none;position:relative;background:#141414}
#tgst.lsn-editor .pv>.lsn-canvas{position:absolute;width:100%;height:100%;inset:0;object-fit:contain}
#tgst.lsn-editor .pv>img,#tgst.lsn-editor .pv>video{position:absolute;inset:0;width:100%;height:100%;max-width:none;max-height:none;object-fit:contain}
#tgst.lsn-editor .pv .rb{z-index:5;right:9px;top:9px}#tgst.lsn-editor .pv .lsn-eye{right:57px;z-index:5;top:9px;position:absolute}
#tgst.lsn-editor .cap,#tgst.lsn-editor .bt,#tgst.lsn-editor .lsn-bar,#tgst.lsn-editor .lmfp-storytools{width:100%;max-width:560px;margin:0;flex:none}
#tgst.lsn-editor .cap{padding:9px 14px}#tgst.lsn-editor .bt{margin-top:0}#tgst.lsn-editor .nx{background:var(--accent);min-height:44px;font-weight:650}#tgst.lsn-editor .lmfp-storytools{background:#17171d;border-radius:16px;max-height:20dvh;overflow:auto}
.lsn-bar{display:flex;gap:8px;align-items:center;justify-content:space-between;color:#fff;overflow:auto;scrollbar-width:none}.lsn-btn{min-height:40px;padding:8px 12px;color:#fff;background:#292930;border-radius:18px;font-size:13px;font-weight:600;white-space:nowrap;transition:transform .28s cubic-bezier(.2,1.35,.4,1)}.lsn-btn:active,.lsn-tool:active{transform:scale(.92,.9)}.lsn-btn[aria-pressed=true]{background:#6650d9}.lsn-tool{display:flex;align-items:center;flex-direction:column;gap:4px;min-width:52px;color:#fff;font-size:10px;transition:transform .28s cubic-bezier(.2,1.35,.4,1)}.lsn-tool>span:first-child{width:40px;height:40px;display:grid;place-items:center;background:rgba(255,255,255,.13);border-radius:15px;font-size:20px}
.lsn-sheet{position:fixed;inset:0;z-index:99610;display:flex;align-items:flex-end;justify-content:center;background:rgba(0,0,0,.4)}.lsn-sheet-body{width:min(100%,560px);max-height:70dvh;overflow:auto;background:#202027;color:#fff;border-radius:25px 25px 0 0;padding:12px 18px calc(22px + env(safe-area-inset-bottom));animation:lsn-rise .26s cubic-bezier(.2,.8,.25,1) both}.lsn-sheet-body h3{margin:8px 0 18px;font-size:19px}.lsn-sheet-body input:not([type=range]):not([type=color]),.lsn-sheet-body textarea{width:100%;background:#303037;color:white;border:1px solid #444;border-radius:16px;padding:12px;font-size:16px}.lsn-sheet-body label{display:flex;flex-direction:column;gap:5px;margin:10px 0;font-size:13px;color:#ccc}.lsn-grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:10px}.lsn-grid .lsn-btn{white-space:normal;min-height:60px}.lsn-sheet-actions{display:flex;gap:8px;margin-top:12px}.lsn-sheet-actions button{flex:1}.lsn-cliplist{display:flex;flex-direction:column;gap:4px;width:100%}.lsn-cliprow{display:flex;align-items:center;gap:5px}.lsn-cliprow span{flex:1;min-width:0;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;font-size:12px}.lsn-cliprow button{flex:none}.lsn-grab{width:35px;height:4px;border-radius:4px;background:#777;margin:0 auto}
#lsn-start{position:fixed;inset:0;z-index:99600;background:#121217;color:white;display:flex;flex-direction:column;gap:16px;padding:max(12px,env(safe-area-inset-top)) 16px calc(16px + env(safe-area-inset-bottom));animation:lsn-rise .28s ease both}#lsn-start .lsn-start-head{display:grid;grid-template-columns:44px 1fr 44px;align-items:center;text-align:center}#lsn-start .lsn-start-head button{border-radius:50%;width:44px;height:44px;padding:0}#lsn-start .lsn-start-grid{display:grid;grid-template-columns:1fr 1fr;gap:10px}#lsn-start .lsn-start-grid button{height:110px;border-radius:23px;white-space:normal}#lsn-start .lsn-start-note{color:#aaa;font-size:13px;line-height:1.45}#lsn-start .lsn-start-text{margin-top:auto;background:var(--accent);border-radius:24px;padding:15px}
#tgst.lsn-clean .lsn-bar,#tgst.lsn-clean .cap,#tgst.lsn-clean .bt,#tgst.lsn-clean .lmfp-storytools,#tgst.lsn-clean .pv>[data-k=x]{display:none!important}
#tgst.lsn-editor .lsn-selected{outline:1px dashed #fff}
@keyframes lsn-rise{from{transform:translateY(25px);opacity:0}to{transform:none;opacity:1}}
@media(prefers-reduced-motion:reduce){.lsn-btn,.lsn-tool,.lsn-sheet-body,#lsn-start{animation:none!important;transition:none!important}}
`;document.head.append(style);
const previous=window.lumoWebStory.tools;
let pendingDraft=null;
const db=()=>new Promise((res,rej)=>{const r=indexedDB.open('lumo-story-drafts-v1',1);r.onupgradeneeded=()=>r.result.createObjectStore('drafts');r.onsuccess=()=>res(r.result);r.onerror=()=>rej(r.error)});
async function draft(op,value,uid=S.me?.id){if(!uid)throw Error('Нужен вход');const d=await db();try{return await new Promise((res,rej)=>{const tx=d.transaction('drafts',op==='get'?'readonly':'readwrite'),s=tx.objectStore('drafts');const q=op==='get'?s.get(uid):op==='put'?s.put(value,uid):s.delete(uid);let result;q.onsuccess=()=>{result=q.result};tx.oncomplete=()=>res(result);tx.onerror=()=>rej(tx.error);tx.onabort=()=>rej(tx.error)})}finally{d.close()}}
function sheet(title,build){const root=E('div','lsn-sheet'),body=E('div','lsn-sheet-body');body.append(E('div','lsn-grab'),E('h3','',title));root.append(body);const close=()=>root.remove();root.onclick=e=>{if(e.target===root)close()};document.body.append(root);build(body,close);return close}
function layout(ed){ed.classList.add('lsn-editor');const pv=ed.querySelector('.pv'),stage=E('div','lsn-stage');pv.before(stage);stage.append(pv);const eye=B('◉',()=>{ed.classList.toggle('lsn-clean');eye.setAttribute('aria-label',ed.classList.contains('lsn-clean')?'Вернуть инструменты':'Чистый предпросмотр')},'rb lsn-eye');eye.setAttribute('aria-label','Чистый предпросмотр');pv.append(eye);const size=()=>{const r=stage.getBoundingClientRect();const w=Math.min(r.width,r.height*9/16);if(w>0){pv.style.width=w+'px';pv.style.height=w*16/9+'px'}};const ro=new ResizeObserver(size);ro.observe(stage);size();const mo=new MutationObserver(()=>{if(!ed.isConnected){ro.disconnect();mo.disconnect();document.querySelectorAll('.lsn-sheet').forEach(x=>x.remove())}});mo.observe(document.body,{childList:true});return pv}
function tool(icon,title,fn){const b=B('',fn,'lsn-tool');b.append(E('span','',icon),E('span','',title));return b}
function start(open){if(document.getElementById('lsn-start')||document.getElementById('tgst'))return;pendingDraft=null;const uid=S.me?.id;if(!uid)return;const root=E('section');root.id='lsn-start';const close=()=>root.remove();const head=E('div','lsn-start-head');head.append(B('◉',()=>pick(true)),E('b','','Новая история'),B('×',close));const grid=E('div','lsn-start-grid');grid.append(B('Фото или видео',()=>pick(false)),B('Камера',()=>pick(true)));root.append(head,E('h3','','Недавние'),grid,E('p','lsn-start-note','Выберите фото или видео из галереи устройства. Браузер не предоставляет доступ ко всей галерее без выбора файла.'));
 function launch(file,state){if(!file||S.me?.id!==uid)return;close();pendingDraft=state||null;open(file)}
 function pick(camera){const input=E('input');input.type='file';input.accept='image/*,video/*';if(camera)input.setAttribute('capture','environment');input.onchange=()=>launch(input.files?.[0]);input.click()}
 draft('get',null,uid).then(d=>{if(!d?.file||!root.isConnected||S.me?.id!==uid)return;const row=E('div','lsn-sheet-actions');row.append(B('Продолжить черновик',()=>launch(d.file,d)),B('Удалить',async()=>{await draft('delete',null,uid);row.remove()}));root.insertBefore(row,root.lastElementChild)}).catch(()=>{});
 root.append(B('Создать текстовую историю',async()=>{const c=E('canvas');c.width=1080;c.height=1920;const g=c.getContext('2d'),grad=g.createLinearGradient(0,0,1080,1920);grad.addColorStop(0,'#302163');grad.addColorStop(1,'#315d91');g.fillStyle=grad;g.fillRect(0,0,1080,1920);const b=await new Promise(r=>c.toBlob(r,'image/jpeg',.9));if(b)launch(new File([b],'text-story.jpg',{type:'image/jpeg'}),{textOnly:true})},'lsn-btn lsn-start-text'));document.body.append(root)
}
function photo(ed,blob,d){const pv=layout(ed),image=pv.querySelector('img');if(!image)return null;image.style.visibility='hidden';const cv=E('canvas','lsn-canvas');cv.width=720;cv.height=1280;pv.prepend(cv);const state=Object.assign({fill:false,zoom:1,angle:0,x:0,y:0,brightness:100,contrast:100,saturation:100,layers:[],strokes:[]},d?.state||{});if(d?.textOnly)state.layers=[{id:'text',text:'Мой момент',x:.5,y:.5,size:.077,angle:0,color:'#ffffff'}];let selected=null,drawMode=false,drag=null,raf=0;const ctx=cv.getContext('2d'),cap=ed.querySelector('textarea');if(d?.caption)cap.value=d.caption;
 function paint(g,w,h,selection=false){g.fillStyle='#141414';g.fillRect(0,0,w,h);if(image.naturalWidth){const fit=Math.min(w/image.naturalWidth,h/image.naturalHeight),cover=Math.max(w/image.naturalWidth,h/image.naturalHeight);g.save();g.filter='blur(28px) brightness(65%)';const bw=image.naturalWidth*cover*1.1,bh=image.naturalHeight*cover*1.1;g.drawImage(image,(w-bw)/2,(h-bh)/2,bw,bh);g.restore();g.save();g.translate(w*(.5+state.x),h*(.5+state.y));g.rotate(state.angle*Math.PI/180);const k=(state.fill?cover:fit)*state.zoom;g.filter='brightness('+state.brightness+'%) contrast('+state.contrast+'%) saturate('+state.saturation+'%)';g.drawImage(image,-image.naturalWidth*k/2,-image.naturalHeight*k/2,image.naturalWidth*k,image.naturalHeight*k);g.restore()}
 for(const stroke of state.strokes){if(stroke.length<2)continue;g.beginPath();stroke.forEach((p,i)=>i?g.lineTo(p[0]*w,p[1]*h):g.moveTo(p[0]*w,p[1]*h));g.strokeStyle='white';g.lineWidth=w*.009;g.lineJoin=g.lineCap='round';g.stroke()}
 for(const l of state.layers){g.save();g.translate(w*l.x,h*l.y);g.rotate(l.angle*Math.PI/180);g.font='bold '+Math.round(w*l.size)+'px system-ui';g.textAlign='center';g.textBaseline='middle';g.fillStyle=l.color;g.shadowColor='#0009';g.shadowBlur=5;const lines=l.text.split('\n'),lh=w*l.size*1.15;lines.forEach((s,i)=>g.fillText(s,0,(i-(lines.length-1)/2)*lh,w*.88));g.shadowBlur=0;if(selection&&l.id===selected&&!ed.classList.contains('lsn-clean')){const tw=Math.min(w*.9,Math.max(...lines.map(s=>g.measureText(s).width))+20);g.strokeStyle='#fff9';g.setLineDash([6,6]);g.strokeRect(-tw/2,-lh*lines.length/2-5,tw,lh*lines.length+10)}g.restore()}}
 const redraw=()=>{if(raf)return;raf=requestAnimationFrame(()=>{raf=0;paint(ctx,cv.width,cv.height,true)})};image.addEventListener('load',redraw);redraw();
 const bar=E('div','lsn-bar');const size=tool('⤢','Размер',()=>{state.fill=!state.fill;state.zoom=1;state.x=state.y=0;redraw()});const filters=tool('◐','Фильтры',()=>sheet('Фильтры',(b,close)=>{const opts=[['Оригинал',100,100,100],['Яркий',113,108,135],['Тёплый',105,105,117],['Моно',100,112,0],['Мягкий',107,85,83]];const grid=E('div','lsn-grid');for(const [n,a,c,s] of opts)grid.append(B(n,()=>{Object.assign(state,{brightness:a,contrast:c,saturation:s});redraw();close()}));b.append(grid);for(const [n,k,min,max] of [['Яркость','brightness',60,140],['Контраст','contrast',60,160],['Насыщенность','saturation',0,180]])range(b,n,state[k],min,max,1,v=>{state[k]=v;redraw()})}));
 const draw=tool('✎','Рисовать',()=>{drawMode=!drawMode;selected=null;draw.setAttribute('aria-pressed',String(drawMode));draw.lastChild.textContent=drawMode?'Готово':'Рисовать';redraw()});const undo=tool('↶','Отменить',()=>{state.strokes.pop();redraw()});
 function range(b,n,v,min,max,step,fn){const label=E('label','',n),i=E('input');i.type='range';i.min=min;i.max=max;i.step=step;i.value=v;i.oninput=()=>fn(Number(i.value));label.append(i);b.append(label)}
 function editLayer(l){sheet('Элемент',(b,close)=>{const t=E('textarea');t.value=l.text;t.maxLength=160;t.rows=3;t.oninput=()=>{l.text=t.value;redraw()};b.append(t);const col=E('input');col.type='color';col.value=l.color;col.oninput=()=>{l.color=col.value;redraw()};const lab=E('label','','Цвет');lab.append(col);b.append(lab);range(b,'Размер',l.size,.03,.20,.005,v=>{l.size=v;redraw()});range(b,'Поворот',l.angle,-180,180,1,v=>{l.angle=v;redraw()});const a=E('div','lsn-sheet-actions');a.append(B('Удалить',()=>{state.layers=state.layers.filter(x=>x.id!==l.id);selected=null;redraw();close()}),B('Готово',()=>{selected=null;redraw();close()}));b.append(a)})}
 function add(t,edit=true){if(state.layers.length>=20)return toast('До 20 элементов');const l={id:crypto.randomUUID(),text:t,x:.5,y:.5,size:.077,angle:0,color:'#ffffff'};state.layers.push(l);selected=l.id;redraw();if(edit)editLayer(l)}
 const elements=tool('＋','Элементы',()=>sheet('Добавить на историю',(b,close)=>{const grid=E('div','lsn-grid');grid.append(B('Aa Текст',()=>{close();add('Текст')}),B('☺ Стикеры',()=>{close();sheet('Стикеры и эмоции',(x,shut)=>{const g=E('div','lsn-grid');for(const emoji of ['❤️','✨','🔥','😍','🎉','❄️','⭐','💜','😂','🎄','☀️','🫶'])g.append(B(emoji,()=>{add(emoji,false);shut()}));x.append(g)})}),B('Настроить фото',()=>{close();sheet('Размер и положение',(x)=>{range(x,'Масштаб',state.zoom,.35,5,.05,v=>{state.zoom=v;redraw()});range(x,'Поворот',state.angle,-180,180,1,v=>{state.angle=v;redraw()});x.append(B('Сбросить',()=>{Object.assign(state,{zoom:1,angle:0,x:0,y:0});redraw()}))})}));b.append(grid)}));
 const save=tool('↓','Черновик',async()=>{try{await draft('put',{file:blob,state,caption:cap.value},ed._lsnOwner);toast('Черновик сохранён')}catch{toast('Не удалось сохранить черновик')}});bar.append(size,filters,draw,undo,elements,save);ed.insertBefore(bar,ed.querySelector('.cap'));
 function pos(e){const r=cv.getBoundingClientRect();return [Math.max(0,Math.min(1,(e.clientX-r.left)/r.width)),Math.max(0,Math.min(1,(e.clientY-r.top)/r.height))]}
 const pts=new Map();let pinch=null;
 cv.onpointerdown=e=>{if(ed.classList.contains('lsn-clean'))return;cv.setPointerCapture(e.pointerId);const p=pos(e);pts.set(e.pointerId,p);if(pts.size===2&&!drawMode){const [a,b]=[...pts.values()];pinch={d:Math.max(.001,Math.hypot((a[0]-b[0])*9/16,a[1]-b[1])),a:Math.atan2(a[1]-b[1],(a[0]-b[0])*9/16),zoom:state.zoom,angle:state.angle};drag=null;return}if(drawMode){if(state.strokes.length>=50)return;const stroke=[p];state.strokes.push(stroke);drag={stroke};return}const l=[...state.layers].reverse().find(x=>Math.abs(p[0]-x.x)<.22&&Math.abs(p[1]-x.y)<Math.max(.05,x.size*.6));selected=l?.id||null;drag={p,x:l?l.x:state.x,y:l?l.y:state.y,l,moved:false};redraw()};
 cv.onpointermove=e=>{if(!pts.has(e.pointerId))return;const p=pos(e);pts.set(e.pointerId,p);if(pinch&&pts.size===2){const [a,b]=[...pts.values()],dist=Math.hypot((a[0]-b[0])*9/16,a[1]-b[1]);state.zoom=Math.max(.35,Math.min(5,pinch.zoom*dist/pinch.d));state.angle=pinch.angle+(Math.atan2(a[1]-b[1],(a[0]-b[0])*9/16)-pinch.a)*180/Math.PI;redraw();return}if(!drag)return;if(drag.stroke){if(drag.stroke.length<600)drag.stroke.push(p)}else{const dx=p[0]-drag.p[0],dy=p[1]-drag.p[1];drag.moved=drag.moved||Math.hypot(dx,dy)>.015;if(drag.l){drag.l.x=Math.max(.04,Math.min(.96,drag.x+dx));drag.l.y=Math.max(.04,Math.min(.96,drag.y+dy))}else{state.x=Math.max(-1,Math.min(1,drag.x+dx));state.y=Math.max(-1,Math.min(1,drag.y+dy))}}redraw()};
 cv.onpointerup=e=>{pts.delete(e.pointerId);if(pinch){if(!pts.size)pinch=null;drag=null;return}if(drag?.l&&!drag.moved)editLayer(drag.l);drag=null};cv.onpointercancel=e=>{pts.delete(e.pointerId);drag=null;pinch=null};cv.ondblclick=()=>{if(!selected&&!drawMode){state.fill=!state.fill;redraw()}};ed.querySelector('.lsn-eye').addEventListener('click',redraw);
 return async()=>{if(!image.naturalWidth)throw Error('Фото ещё не готово');const c=E('canvas');c.width=1080;c.height=1920;paint(c.getContext('2d'),1080,1920);return await new Promise((r,j)=>c.toBlob(b=>b?r(b):j(Error('Не удалось подготовить фото')),'image/jpeg',.91))};
}
window.lumoWebStory.tools=function(ed,isV,blob){ed._lsnOwner=S.me?.id;const d=pendingDraft;pendingDraft=null;if(!isV)return photo(ed,blob,d);layout(ed);ed._lsnVideoDraft=d;const render=previous(ed,isV,blob);const bar=E('div','lsn-bar'),v=ed.querySelector('video');let fill=!!ed._lsnVideoState?.fill;v.style.objectFit=fill?'cover':'contain';bar.append(tool('⤢','Размер',()=>{if(!ed._lsnVideoState)return toast('Монтаж не поддерживается браузером');fill=!fill;ed._lsnVideoState.fill=fill;v.style.objectFit=fill?'cover':'contain'}),tool('↓','Черновик',async()=>{try{await draft('put',{file:blob,caption:ed.querySelector('textarea').value,videoState:ed._lsnVideoState,music:ed._lsnMusic,clips:ed._lsnClips},ed._lsnOwner);toast('Черновик сохранён')}catch{toast('Не удалось сохранить черновик')}}));ed.insertBefore(bar,ed.querySelector('.cap'));if(d?.caption)ed.querySelector('textarea').value=d.caption;return render};
window.lumoWebStory.start=start;window.lumoWebStory.clearDraft=uid=>draft('delete',null,uid).catch(()=>{});
const originalAdd=addStory;addStory=function(){return start(file=>originalAdd(file))};
})();
