/* LUMO_WEB_EMOJI_STATUS_FLOW_20261216 */
/* Use the metadata already returned by the existing authenticated chat/profile RPCs. */
function lmStatusFields(c){
  if(!c||!c.peer_id)return {};
  const out={};
  if(typeof c.peer_premium==='boolean')out.premium=c.peer_premium;
  if(Object.prototype.hasOwnProperty.call(c,'peer_emoji'))out.emoji_status=typeof c.peer_emoji==='string'?c.peer_emoji:'';
  if(typeof c.peer_bot==='boolean')out.is_bot=c.peer_bot;
  if(typeof c.peer_verified==='boolean')out.verified=c.peer_verified;
  return out;
}
function lmChatStatusProfile(c){
  if(!c||c.type!=='private'||!c.peer_id)return null;
  if(c.peer_id===S.me?.id)return S.me;
  return {...lmStatusFields(c),...(S.profiles.get(c.peer_id)||{})};
}
;(function(){
  if(document.getElementById('lm-emoji-status-flow'))return;
  const css=document.createElement('style');css.id='lm-emoji-status-flow';
  css.textContent=`
/* Only the name may truncate; verification, premium, and other indicators keep their own space. */
.row .t1 .nm,#chathead .nm{min-width:0}
.row .t1 .nm>.lm-status-name,#chathead .nm>.lm-status-name,.lmsrch-name b>.lm-status-name{display:block;flex:0 1 auto;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.row .t1 .nm>:not(.lm-status-name),#chathead .nm>:not(.lm-status-name){flex-shrink:0}
.row .t1 time{flex:none}
#chathead .who>div:not(.av){min-width:0;flex:1}
.prembadge{display:inline-flex;align-items:center;justify-content:center;flex:none;min-width:1em;line-height:1.2;vertical-align:middle;white-space:nowrap}
.row .t1 .nm>.prembadge,#chathead .nm>.prembadge,.lmsrch-name b>.prembadge{margin-left:0}
.prembadge .aemo{display:inline-block;flex:none;min-width:1.15em;min-height:1.15em}
.prembadge .aemo.lst{width:1.3em;height:1.3em}
#tghead [data-h="emo"]{display:inline-flex;align-items:center;justify-content:center;flex:0 0 24px;width:24px;min-width:24px;height:26px;margin:0;padding:0;border:0;border-radius:8px;background:transparent;color:var(--a1);cursor:pointer}
#tghead [data-h="emo"]:empty{display:none}
#tghead [data-h="emo"]:focus-visible{outline:2px solid var(--a1);outline-offset:2px}
#tghead [data-h="emo"] .aemo{width:22px;height:22px;display:block;flex:none}
#tghead [data-h="emo"] .i{width:22px;height:22px}
#tghead .mid>b{flex:none}
.lmsrch-name b.lm-status-peer{display:flex;align-items:center;gap:4px;min-width:0}
.lmsrch-name b.lm-status-peer>:not(.lm-status-name){flex-shrink:0}
@media(min-width:801px){
  #app #side #tghead{gap:5px;padding-inline:8px}
  #app #side #tghead .mid{gap:4px;min-width:0;justify-content:center}
  #app #side #tghead .ed{height:34px;padding-inline:10px;font-size:13px}
  #app #side #tghead .gb{height:34px}
  #app #side #tghead .pair{padding-inline:3px}
  #app #side #tghead .pair button{width:30px;height:34px}
  #app #side #tghead .cmp{width:36px;height:36px}
  #app #side #tghead .mid b{font-size:17px}
  #app #side #tghead .stk{flex:0 1 auto;min-width:0;max-width:70px;overflow:hidden}
}
`;
  document.head.append(css);
  // Inline animated SVGs deliberately retain the same HTML for diffing/cached
  // renders. Scope references on each mounted instance, not in emoHtml().
  // This avoids duplicate gradient/clip IDs and preserves animation on updates.
  let serial=0;
  const scoped=new WeakSet();
  const urlRef=/url\(\s*['"]?#([a-zA-Z0-9_.:-]+)['"]?\s*\)/g;
  function scope(svg){
    if(scoped.has(svg))return;scoped.add(svg);
    const prefix='lm-status-'+(++serial)+'-',nodes=[svg,...svg.querySelectorAll('*')],ids=new Map();
    for(const node of nodes)if(node.id){const old=node.id;const next=prefix+old;ids.set(old,next);node.id=next}
    if(!ids.size)return;
    const refs=value=>String(value).replace(urlRef,(full,id)=>ids.has(id)?'url(#'+ids.get(id)+')':full);
    for(const node of nodes){
      for(const attr of [...node.attributes]){
        if(attr.localName==='id')continue;
        let v=refs(attr.value);
        if(attr.localName==='href'&&v.startsWith('#')&&ids.has(v.slice(1)))v='#'+ids.get(v.slice(1));
        if(v!==attr.value){if(attr.namespaceURI)node.setAttributeNS(attr.namespaceURI,attr.name,v);else node.setAttribute(attr.name,v)}
      }
      if(node.localName==='style'){const v=refs(node.textContent);if(v!==node.textContent)node.textContent=v}
    }
  }
  function visit(n){
    if(n.nodeType!==1)return;
    if(n.matches('.aemo.lst svg'))scope(n);
    for(const svg of n.querySelectorAll('.aemo.lst svg'))scope(svg);
  }
  visit(document.documentElement);
  new MutationObserver(records=>{for(const r of records)for(const n of r.addedNodes)visit(n)}).observe(document.body,{childList:true,subtree:true});
})();
