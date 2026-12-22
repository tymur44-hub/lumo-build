// Сгенерировано web/build_gcall.py — страница группового звонка (LiveKit)
let gcallHTML = #"""
<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,viewport-fit=cover">
<style>html,body{margin:0;background:#0b0b10;height:100%;overflow:hidden}</style>
<script src="https://cdn.jsdelivr.net/npm/livekit-client@2.18.10/dist/livekit-client.umd.js"></script>
<script>/* Lumo: групповой звонок (LiveKit). Общий код для сайта и приложений.
   GCall.open({url, token, title, video, onLeave}) — рисует полноэкранное окно звонка. */
(function(){
if (window.GCall) return;
const IC = {
  mic: '<path d="M12 3a3 3 0 0 0-3 3v6a3 3 0 0 0 6 0V6a3 3 0 0 0-3-3z"/><path d="M5 11a7 7 0 0 0 14 0M12 18v3"/>',
  micOff: '<path d="M3 3l18 18"/><path d="M9 9v3a3 3 0 0 0 5.1 2.1M15 9.3V6a3 3 0 0 0-5.8-1.1"/><path d="M5 11a7 7 0 0 0 11.6 5.3M19 11a7 7 0 0 1-.4 2.3M12 18v3"/>',
  cam: '<rect x="2.5" y="6" width="13" height="12" rx="3"/><path d="M15.5 10.5l6-3.5v10l-6-3.5z"/>',
  camOff: '<path d="M3 3l18 18"/><path d="M15.5 10.5l6-3.5v10l-3.2-1.9M13 18H5.5a3 3 0 0 1-3-3V9a3 3 0 0 1 2-2.8M9 6h3.5a3 3 0 0 1 3 3v3"/>',
  flip: '<path d="M4 7h11a4 4 0 0 1 4 4v1"/><path d="M7 4L4 7l3 3"/><path d="M20 17H9a4 4 0 0 1-4-4v-1"/><path d="M17 20l3-3-3-3"/>',
  end: '<path d="M3.5 14.5c4.7-4 12.3-4 17 0l-2 2.6-3.6-1.4v-2.3a10 10 0 0 0-5.8 0v2.3l-3.6 1.4z" fill="currentColor"/>',
  spk: '<path d="M4 9h4l5-4v14l-5-4H4z"/><path d="M17 8.5a5 5 0 0 1 0 7M19.5 6a8.5 8.5 0 0 1 0 12"/>',
  min: '<path d="M6 15l6-6 6 6"/>',
  add: '<circle cx="9" cy="8" r="4"/><path d="M2 21a7 7 0 0 1 14 0M19 8v6M16 11h6"/>',
  ok: '<path d="M5 12.5l4.5 4.5L19 7.5"/>'
};
const svg = (n, s = 24) => `<svg viewBox="0 0 24 24" width="${s}" height="${s}" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${IC[n]}</svg>`;
const COLORS = [['#ff8a65','#f4511e'],['#9575cd','#5e35b1'],['#4fc3f7','#0288d1'],['#81c784','#388e3c'],['#f06292','#c2185b'],['#ffb74d','#f57c00'],['#4db6ac','#00796b'],['#7986cb','#3949ab']];
const esc = s => String(s == null ? '' : s).replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const css = `
#gcw{position:fixed;inset:0;z-index:2147483000;background:#0b0b10;color:#fff;display:flex;flex-direction:column;font-family:-apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,sans-serif;animation:gcin .32s cubic-bezier(.2,.9,.3,1)}
@keyframes gcin{from{opacity:0;transform:scale(.97)}}
#gcw.out{animation:gcout .26s ease forwards}@keyframes gcout{to{opacity:0;transform:scale(.97)}}
#gcw .hd{display:flex;align-items:center;gap:10px;padding:calc(10px + env(safe-area-inset-top)) 130px 8px 16px}
#gcw .hd b{font-size:17px;display:block;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
#gcw .hd small{font-size:13px;opacity:.65}
#gcw .grid{flex:1;min-height:0;display:grid;gap:8px;padding:8px 10px;grid-auto-rows:1fr}
#gcw .t{position:relative;border-radius:22px;overflow:hidden;background:#1c1c24;display:grid;place-items:center;transition:box-shadow .2s;animation:gcin .3s ease}
#gcw .t::after{content:'';position:absolute;inset:0;border-radius:22px;box-shadow:inset 0 0 0 3px #34c759;opacity:0;transition:opacity .2s;pointer-events:none;z-index:2}#gcw .t.sp::after{opacity:1}#gcw .t .nm{z-index:3}
#gcw .t video{position:absolute;inset:0;width:100%;height:100%;object-fit:cover}
#gcw .t.me video{transform:scaleX(-1)}
#gcw .t.me.back video{transform:none}
#gcw .t .av{width:92px;height:92px;border-radius:50%;display:grid;place-items:center;font-size:34px;font-weight:800;background-size:cover;background-position:center;box-shadow:0 6px 24px rgba(0,0,0,.35)}
#gcw .t .nm{position:absolute;left:10px;bottom:10px;display:flex;align-items:center;gap:6px;font-size:13.5px;font-weight:600;padding:5px 10px;border-radius:12px;background:rgba(0,0,0,.42);-webkit-backdrop-filter:blur(8px);backdrop-filter:blur(8px);max-width:calc(100% - 20px)}
#gcw .t .nm span{white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
#gcw .t .nm i{display:grid;color:#ff5a5a}
#gcw .t .nm i svg{width:15px;height:15px}
#gcw .bar{display:flex;justify-content:center;gap:14px;padding:12px 16px calc(18px + env(safe-area-inset-bottom))}
#gcw .bar button{width:60px;height:60px;border-radius:50%;border:0;display:grid;place-items:center;color:#fff;background:rgba(255,255,255,.14);cursor:pointer;transition:transform .15s,background .2s}
#gcw .bar button:active{transform:scale(.92)}
#gcw .bar button.off{background:#fff;color:#111}
#gcw .bar button.end{background:#ff3b30}
#gcw .bar label{display:flex;flex-direction:column;align-items:center;gap:6px;font-size:12px;opacity:.85}
#gcw .st{position:absolute;left:0;right:0;top:45%;text-align:center;font-size:15px;opacity:.8}
#gcw .addb{position:absolute;right:14px;top:calc(8px + env(safe-area-inset-top));height:38px;border-radius:19px;border:0;padding:0 14px 0 10px;display:flex;align-items:center;gap:6px;background:rgba(255,255,255,.14);color:#fff;font-weight:700;font-size:14px;cursor:pointer}
#gcw .addb svg{width:20px;height:20px}
#gcw .sheet{position:absolute;inset:0;background:rgba(0,0,0,.45);display:flex;align-items:flex-end;animation:gcfade .2s ease;z-index:5}
@keyframes gcfade{from{opacity:0}}
#gcw .sheet .pn{width:100%;max-height:75%;background:#1a1a22;border-radius:22px 22px 0 0;display:flex;flex-direction:column;animation:gcup .32s cubic-bezier(.2,.9,.3,1);padding-bottom:env(safe-area-inset-bottom)}
@keyframes gcup{from{transform:translateY(100%)}}
#gcw .sheet .ph{display:flex;align-items:center;justify-content:space-between;padding:14px 16px;font-weight:800;font-size:17px}
#gcw .sheet .ph button{border:0;background:none;color:#7fb2ff;font-size:16px;font-weight:700;cursor:pointer}
#gcw .sheet .ls{overflow:auto;padding:0 8px 8px}
#gcw .sheet .r{display:flex;align-items:center;gap:12px;padding:8px 10px;border-radius:14px;cursor:pointer}
#gcw .sheet .r:active{background:rgba(255,255,255,.06)}
#gcw .sheet .r .av{width:42px;height:42px;font-size:16px;box-shadow:none;border-radius:50%;display:grid;place-items:center;font-weight:800;background-size:cover;background-position:center;flex:none}
#gcw .sheet .r b{flex:1;font-weight:600;font-size:15.5px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
#gcw .sheet .r small{color:#34c759;font-size:12.5px;font-weight:700}
#gcw .sheet .r .ck{width:24px;height:24px;border-radius:50%;border:2px solid rgba(255,255,255,.35);display:grid;place-items:center;flex:none}
#gcw .sheet .r.on .ck{background:#2f8cff;border-color:#2f8cff}
#gcw .sheet .r .ck svg{width:15px;height:15px;opacity:0}#gcw .sheet .r.on .ck svg{opacity:1}
#gcw .sheet .go{margin:8px 16px 12px;height:50px;border-radius:25px;border:0;background:#2f8cff;color:#fff;font-weight:700;font-size:16px;cursor:pointer}
#gcw .sheet .go:disabled{opacity:.45}
#gcw .toast{position:absolute;left:50%;top:calc(60px + env(safe-area-inset-top));transform:translateX(-50%);background:rgba(255,255,255,.95);color:#111;padding:9px 16px;border-radius:16px;font-weight:600;font-size:14px;z-index:6;animation:gcfade .2s ease}
`;
function avatarHtml(name, meta) {
  let m = {}; try { m = JSON.parse(meta || '{}') || {}; } catch (e) {}
  const c = COLORS[Math.abs(m.color || 0) % COLORS.length];
  const ini = String(name || '?').trim().split(/\s+/).slice(0, 2).map(w => w[0] || '').join('').toUpperCase();
  return m.avatar ? `<div class="av" style="background-image:url('${esc(m.avatar)}')"></div>` : `<div class="av" style="background:linear-gradient(160deg,${c[0]},${c[1]})">${esc(ini)}</div>`;
}
window.GCall = {
  active: false,
  async open(o) {
    if (this.active) return;
    const LK = window.LivekitClient;
    if (!LK) { alert('Не удалось загрузить звонок. Проверьте интернет.'); o.onLeave && o.onLeave(); return; }
    this.active = true;
    const { Room, RoomEvent, Track, VideoPresets } = LK;
    if (!document.getElementById('gcss')) { const s = document.createElement('style'); s.id = 'gcss'; s.textContent = css; document.head.appendChild(s); }
    const w = document.createElement('div'); w.id = 'gcw';
    w.innerHTML = `<div class="hd"><div style="flex:1;min-width:0"><b>${esc(o.title || 'Групповой звонок')}</b><small id="gcs">Подключение…</small></div></div>
<button class="addb" id="gcadd">${svg('add')}Добавить</button>
<div class="grid" id="gcg"></div><div id="gca" style="display:none"></div>
<div class="bar">
<label><button id="gcm">${svg('mic')}</button>Микрофон</label>
<label><button id="gcv">${svg('cam')}</button>Камера</label>
<label><button id="gcf">${svg('flip')}</button>Повернуть</label>
<label><button id="gce" class="end">${svg('end', 28)}</button>Выйти</label></div>`;
    document.body.appendChild(w);
    const $ = id => w.querySelector('#' + id);
    const room = new Room({ adaptiveStream: true, dynacast: true, videoCaptureDefaults: { resolution: VideoPresets.h540.resolution, facingMode: 'user' }, audioCaptureDefaults: { echoCancellation: true, noiseSuppression: true, autoGainControl: true } });
    let t0 = 0, timer = 0, front = true, closed = false;
    const fmt = s => (s >= 3600 ? Math.floor(s / 3600) + ':' : '') + String(Math.floor(s / 60) % 60).padStart(2, '0') + ':' + String(s % 60).padStart(2, '0');
    const status = () => {
      const n = 1 + room.remoteParticipants.size;
      $('gcs').textContent = (t0 ? fmt(Math.floor((Date.now() - t0) / 1000)) + ' · ' : '') + n + ' ' + (n % 10 === 1 && n % 100 !== 11 ? 'участник' : (n % 10 >= 2 && n % 10 <= 4 && (n % 100 < 10 || n % 100 >= 20)) ? 'участника' : 'участников');
    };
    const tiles = new Map();
    function tileFor(p, me) {
      let t = tiles.get(p.identity);
      if (!t) { t = document.createElement('div'); t.className = 't' + (me ? ' me' : ''); tiles.set(p.identity, t); $('gcg').appendChild(t); }
      const camPub = p.getTrackPublication(Track.Source.Camera);
      const micPub = p.getTrackPublication(Track.Source.Microphone);
      const vt = camPub && !camPub.isMuted && camPub.track ? camPub.track : null;
      const muted = !micPub || micPub.isMuted;
      const key = (vt ? vt.sid || 'v' : 'a') + (muted ? 'm' : '') + (p.name || '');
      if (t.__k !== key) {
        t.__k = key;
        t.innerHTML = '';
        if (vt) { const v = vt.attach(); v.muted = true; v.playsInline = true; t.appendChild(v); }
        else t.insertAdjacentHTML('beforeend', avatarHtml(p.name || p.identity, p.metadata));
        t.insertAdjacentHTML('beforeend', `<div class="nm">${muted ? `<i>${svg('micOff')}</i>` : ''}<span>${esc(me ? 'Вы' : (p.name || 'Участник'))}</span></div>`);
      }
      return t;
    }
    function layout() {
      const all = [room.localParticipant, ...room.remoteParticipants.values()];
      const ids = new Set(all.map(p => p.identity));
      for (const [id, t] of tiles) if (!ids.has(id)) { t.remove(); tiles.delete(id); }
      all.forEach((p, i) => tileFor(p, i === 0));
      const n = all.length, wide = w.clientWidth > w.clientHeight;
      const cols = n <= 1 ? 1 : n === 2 ? (wide ? 2 : 1) : n <= 4 ? 2 : n <= 9 ? 3 : 4;
      all.forEach((p, i) => { const t = tiles.get(p.identity); if (t) t.style.gridColumn = (cols === 2 && n % 2 === 1 && i === n - 1) ? 'span 2' : ''; });
      $('gcg').style.gridTemplateColumns = `repeat(${cols},1fr)`;
      status();
    }
    const syncBtns = () => {
      const lp = room.localParticipant;
      $('gcm').classList.toggle('off', !lp.isMicrophoneEnabled); $('gcm').innerHTML = svg(lp.isMicrophoneEnabled ? 'mic' : 'micOff');
      $('gcv').classList.toggle('off', !lp.isCameraEnabled); $('gcv').innerHTML = svg(lp.isCameraEnabled ? 'cam' : 'camOff');
      $('gcf').parentElement.style.display = lp.isCameraEnabled ? '' : 'none';
    };
    const temporary = String(o.chat_id||'').startsWith('tmp:');
    let readyTimer, feedbackTimer, pendingFeedback=false;
    const cards=document.createElement('div');
    cards.style.cssText='position:absolute;top:calc(76px + env(safe-area-inset-top));left:12px;right:12px;z-index:3;max-height:28%;overflow:auto;pointer-events:none';
    const feedback=async()=>{
      if(closed||pendingFeedback)return;
      pendingFeedback=true;
      try{
        const r=await api('feedback'); if(closed||!r.members)return;
        cards.replaceChildren();
        for(const m of r.members){
          if(!['declined','missed','waiting'].includes(m.state))continue;
          const row=document.createElement('div');
          row.style.cssText='display:flex;align-items:center;gap:8px;max-width:410px;margin:4px auto;padding:10px 14px;background:#17192be6;color:#fff;border-radius:20px;font:14px system-ui;pointer-events:auto';
          const title=document.createElement('span');title.style.flex='1';title.style.overflowWrap='anywhere';
          title.textContent=m.name+' · '+({declined:'Вызов отклонён',missed:'Нет ответа',waiting:'Вызов…'})[m.state];
          row.append(title);
          if(m.state!=='waiting'){
            const again=document.createElement('button');again.textContent='Пригласить ещё раз';
            again.style.cssText='border:0;border-radius:15px;padding:10px;background:#6955ec;color:white;font:600 13px system-ui';
            again.onclick=async()=>{again.disabled=true;const res=await api('invite',{user_ids:[m.id]}).catch(()=>null);
              if(res?.sent){row.remove();toast('Приглашение отправлено')}else{again.disabled=false;toast(res?.error||'Не удалось пригласить')}};
            row.append(again);
          }
          cards.append(row);
        }
      }catch{}finally{pendingFeedback=false}
    };
    const activate=async(attempt=0)=>{
      if(closed)return;
      const r=await api('ready').catch(()=>null);
      if(closed)return;
      if((!r||r.pending||r.error)&&attempt<12){readyTimer=setTimeout(()=>activate(attempt+1),1100);return}
      if(r?.sent)toast('Приглашения отправлены');
      if(!r||r.error||r.pending)toast('Проверьте участников через «Добавить»');
      feedback();feedbackTimer=setInterval(feedback,4200);
    };
    const leave = async () => {
      if (closed) return; closed = true; clearInterval(timer); clearTimeout(readyTimer);clearInterval(feedbackTimer); if(temporary)api("leave").catch(()=>{});
      try { await room.disconnect(); } catch (e) {}
      w.classList.add('out'); setTimeout(() => { w.remove(); }, 260);
      GCall.active = false; o.onLeave && o.onLeave();
    };
    room
      .on(RoomEvent.ParticipantConnected, layout)
      .on(RoomEvent.ParticipantDisconnected, layout)
      .on(RoomEvent.TrackSubscribed, (track) => { if (track.kind === 'audio') { const a = track.attach(); $('gca').appendChild(a); } layout(); })
      .on(RoomEvent.TrackUnsubscribed, (track) => { track.detach().forEach(el => el.remove()); layout(); })
      .on(RoomEvent.TrackMuted, layout).on(RoomEvent.TrackUnmuted, layout)
      .on(RoomEvent.LocalTrackPublished, () => { layout(); syncBtns(); })
      .on(RoomEvent.LocalTrackUnpublished, () => { layout(); syncBtns(); })
      .on(RoomEvent.ParticipantMetadataChanged, layout).on(RoomEvent.ParticipantNameChanged, layout)
      .on(RoomEvent.ActiveSpeakersChanged, (sp) => { const s = new Set(sp.map(p => p.identity)); for (const [id, t] of tiles) t.classList.toggle('sp', s.has(id)); })
      .on(RoomEvent.Reconnecting, () => { $('gcs').textContent = 'Переподключение…'; })
      .on(RoomEvent.Reconnected, status)
      .on(RoomEvent.Disconnected, () => { if (!closed) leave(); });
    $('gce').onclick = leave;
    const api = o.api || (async (action, extra) => {
      const r = await fetch(o.fn, { method: 'POST', headers: { 'Content-Type': 'application/json', apikey: o.apikey || '', Authorization: 'Bearer ' + (o.auth || '') },
        body: JSON.stringify(Object.assign({ chat_id: o.chat_id, action }, extra || {})) });
      return await r.json().catch(() => ({}));
    });
    const toast = t => { const d = document.createElement('div'); d.className = 'toast'; d.textContent = t; w.appendChild(d); setTimeout(() => d.remove(), 2200); };
    $('gcadd').onclick = async () => {
      const sh = document.createElement('div'); sh.className = 'sheet';
      sh.innerHTML = `<div class="pn"><div class="ph"><span>Добавить в звонок</span><button data-x>Закрыть</button></div><div class="ls"><div style="padding:20px;text-align:center;opacity:.6">Загрузка…</div></div><button class="go" disabled>Пригласить</button></div>`;
      w.appendChild(sh);
      const close = () => sh.remove();
      sh.onclick = e => { if (e.target === sh) close(); };
      sh.querySelector('[data-x]').onclick = close;
      const r = await api('members').catch(() => ({}));
      const inRoom = new Set([room.localParticipant.identity, ...room.remoteParticipants.keys()]);
      const L = (r.members || []).filter(m => !inRoom.has(m.id) && m.state !== 'waiting');
      const sel = new Set();
      const ls = sh.querySelector('.ls'), go = sh.querySelector('.go');
      ls.innerHTML = L.length ? L.map(m => `<div class="r" data-u="${esc(m.id)}">${avatarHtml(m.name, JSON.stringify({ avatar: m.avatar, color: m.color }))}<b>${esc(m.name || 'Участник')}</b>${m.in_call ? '<small>в звонке</small>' : ''}<span class="ck">${svg('ok')}</span></div>`).join('')
        : '<div style="padding:20px;text-align:center;opacity:.6">Нет доступных участников</div>';
      ls.querySelectorAll('[data-u]').forEach(el => el.onclick = () => { const u = el.dataset.u; sel.has(u) ? sel.delete(u) : sel.add(u); el.classList.toggle('on', sel.has(u)); go.disabled = !sel.size; go.textContent = sel.size ? 'Пригласить (' + sel.size + ')' : 'Пригласить'; });
      go.onclick = async () => { go.disabled = true; const res = await api('invite', { user_ids: [...sel] }).catch(() => ({})); close(); if(temporary) feedback(); toast(res && res.sent ? 'Приглашение отправлено' : (res.error || 'Не удалось пригласить')); };
    };
    $('gcm').onclick = async () => { await room.localParticipant.setMicrophoneEnabled(!room.localParticipant.isMicrophoneEnabled).catch(() => {}); syncBtns(); layout(); };
    $('gcv').onclick = async () => { await room.localParticipant.setCameraEnabled(!room.localParticipant.isCameraEnabled, { facingMode: front ? 'user' : 'environment' }).catch(() => {}); syncBtns(); layout(); };
    $('gcf').onclick = async () => {
      const pub = room.localParticipant.getTrackPublication(Track.Source.Camera);
      if (!pub || !pub.videoTrack) return;
      front = !front;
      try { await pub.videoTrack.restartTrack({ facingMode: front ? 'user' : 'environment' }); } catch (e) { front = !front; }
      const t = tiles.get(room.localParticipant.identity); if (t) t.classList.toggle('back', !front);
    };
    window.addEventListener('resize', layout);
    this.leave = leave;
    try {
      await room.connect(o.url, o.token);
      if(temporary&&!closed){w.append(cards);activate()}
      t0 = Date.now(); timer = setInterval(status, 1000);
      if (!o.startMuted) await room.localParticipant.setMicrophoneEnabled(true).catch(() => {});
      if (o.video) await room.localParticipant.setCameraEnabled(true).catch(() => {});
      try { await room.startAudio(); } catch (e) {}
      layout(); syncBtns();
    } catch (e) {
      $('gcs').textContent = 'Не удалось подключиться';
      setTimeout(leave, 1800);
    }
  }
};
})();
</script></head><body><script>/*CFG*/
function bye(){ try{window.webkit.messageHandlers.lumo.postMessage('leave')}catch(e){} try{LumoBridge.leave()}catch(e){} }
function go(){ GCall.open(Object.assign({}, window.LUMO_CALL||{}, {onLeave:bye})); }
if(window.LivekitClient) go(); else { var s=document.createElement('script'); s.src='https://unpkg.com/livekit-client@2.18.10/dist/livekit-client.umd.js'; s.onload=go; s.onerror=go; document.head.appendChild(s); }
</script></body></html>
"""#
