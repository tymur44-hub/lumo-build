/* LUMO_WEB_CHANNEL_POST_FOOTER_20261216 */
/* A post has one metadata footer; reactions and lumens share its left side,
   and views and time stay together on the right, above the comment button. */
function lmChannelTipMarkup(id,tips,gem){
  return `<button type="button" class="lxreact" data-lxr="${id}" aria-label="Реакция люменами${tips?', '+tips:''}">${gem(15)}${tips?`<b>${tips}</b>`:''}</button>`;
}
function lmChannelViewsMarkup(views,vShort){
  return Number.isFinite(views)&&views>=0?`<span class="lxviews" aria-label="Просмотры: ${views}">${ic('eye','mini')}<span>${vShort(views)}</span></span>`:'';
}
function lmChannelFooterHtml(m){
  const cached=m.id>0?window.lumoChannelPostMetrics?.(m.id):null;
  const tipKey=cached?` data-key="${Number(cached.tips)||0}"`:'',viewKey=cached?` data-key="${Number.isFinite(cached.views)&&cached.views>=0?cached.views:''}"`:'';
  return `<div class="lxrow lm-channel-footer"><div class="lm-channel-actions">${reactsHtml(m)}<span class="lm-channel-tip-slot"${tipKey}>${cached?lmChannelTipMarkup(m.id,cached.tips,cached.gem):''}</span></div><div class="lm-channel-stats"><span class="lm-channel-views-slot"${viewKey}>${cached?lmChannelViewsMarkup(cached.views,cached.vShort):''}</span>${metaHtml(m,'lm-channel-time')}</div></div>`;
}
function lmChannelDecorateFooter(b,id,tips,views,gem,vShort){
  let footer=b.querySelector(':scope > .lm-channel-footer');
  if(!footer){
    // Compatibility with specialised post renderers (albums, polls, etc.).
    const old=b.querySelector(':scope > .lxrow');
    old?.remove();
    const meta=b.querySelector('.meta'),reacts=b.querySelector(':scope > .reacts');
    footer=document.createElement('div');footer.className='lxrow lm-channel-footer';
    footer.innerHTML='<div class="lm-channel-actions"><span class="lm-channel-tip-slot"></span></div><div class="lm-channel-stats"><span class="lm-channel-views-slot"></span></div>';
    const actions=footer.querySelector('.lm-channel-actions'),stats=footer.querySelector('.lm-channel-stats');
    if(reacts)actions.prepend(reacts);
    if(meta){meta.classList.remove('ov');meta.classList.add('lm-channel-time');stats.append(meta)}
    else {const m=findMsg(id);if(m)stats.insertAdjacentHTML('beforeend',metaHtml(m,'lm-channel-time'))}
    b.insertBefore(footer,b.querySelector(':scope > .lxcm'));
  }
  const tip=footer.querySelector('.lm-channel-tip-slot'),view=footer.querySelector('.lm-channel-views-slot');
  // Do not replace reaction buttons or time on an asynchronous views update.
  const tipKey=String(tips||0),viewKey=Number.isFinite(views)&&views>=0?String(views):'';
  if(tip&&tip.dataset.key!==tipKey){
    tip.dataset.key=tipKey;
    tip.innerHTML=lmChannelTipMarkup(id,tips,gem);
  }
  if(view&&view.dataset.key!==viewKey){
    view.dataset.key=viewKey;
    view.innerHTML=lmChannelViewsMarkup(views,vShort);
  }
}
;(function(){
  const style=document.createElement('style');style.id='lm-channel-footer-style';
  style.textContent=`
#mw .b>.lm-channel-footer{display:flex;align-items:center;justify-content:space-between;flex-wrap:wrap;gap:6px 10px;clear:both;margin:7px 0 0;padding:0;min-width:0;max-width:100%;line-height:1.2;box-sizing:border-box}
#mw .lm-channel-actions{display:flex;flex-wrap:wrap;align-items:center;gap:4px;flex:1 1 auto;min-width:0;max-width:100%;margin:0}
#mw .lm-channel-actions>.reacts{display:contents;float:none;clear:none;margin:0;padding:0}
#mw .lm-channel-actions .rc,#mw .lm-channel-actions .lxreact{display:inline-flex;align-items:center;justify-content:center;flex:none;min-height:26px;box-sizing:border-box;margin:0;white-space:nowrap;line-height:1}
#mw .lm-channel-actions .lxreact{min-width:32px}
#mw .lm-channel-tip-slot,#mw .lm-channel-views-slot{display:inline-flex;flex:none;align-items:center}
#mw .lm-channel-tip-slot:empty,#mw .lm-channel-views-slot:empty{display:none}
#mw .lm-channel-stats{display:flex;flex:none;align-items:center;gap:6px;white-space:nowrap;margin-left:auto;color:var(--muted);font-size:11.5px;line-height:1.2}
#mw .m.me .lm-channel-stats{color:var(--out-muted)}
#mw .lm-channel-stats .lxviews{display:inline-flex;align-items:center;gap:3px;margin:0;opacity:1;color:inherit;font-size:inherit;line-height:inherit;white-space:nowrap}
#mw .lm-channel-stats .lxviews svg{width:15px;height:15px;flex:none}
#mw .b .lm-channel-footer .meta.lm-channel-time{position:static;inset:auto;float:none;display:inline-flex;align-items:center;flex:none;gap:3px;margin:0;padding:0;border:0;border-radius:0;background:none;color:inherit;font-size:inherit;font-weight:500;line-height:inherit;white-space:nowrap;max-width:none;transform:none}
#mw .b.media>.lm-channel-footer{padding:0 6px 3px}
#mw .b.stk>.lm-channel-footer,#mw .b.vnb>.lm-channel-footer{padding:5px 7px;background:var(--in);color:var(--text);border-radius:14px}
#mw .b>.lm-channel-footer+.lxcm{margin-top:7px;padding-top:8px;clear:both;min-width:0}
#mw .b.media>.lxcm{margin-inline:6px}
#mw .b.vnb>.lxcm,#mw .b.stk>.lxcm{background:var(--in);border-radius:12px;padding:8px}
#mw .lm-channel-footer .lxreact:focus-visible{outline:2px solid var(--a1);outline-offset:2px}
`;
  document.head.append(style);
})();
