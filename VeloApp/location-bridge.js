(() => {
  "use strict";
  if (location.protocol !== "https:" || location.hostname !== "velo-food-moscow-472.quietpage16.chatgpt.site" ||
      window.top !== window || !window.webkit?.messageHandlers?.veloLocation || !navigator.geolocation) return;
  const bridge = window.webkit.messageHandlers.veloLocation, jobs = new Map();
  let next = 1;
  function clear(id) {
    id = Number(id); const job = jobs.get(id); if (!job) return;
    clearTimeout(job.timer); jobs.delete(id);
    try { bridge.postMessage({id, command:"clear"}); } catch {}
  }
  function issue(command, success, failure, options = {}) {
    if (typeof success !== "function") throw new TypeError("Geolocation callback must be a function");
    const id = next++, watch = command === "watch", job = {success, failure, watch, timer:null};
    const timeout = Number(options?.timeout);
    if (Number.isFinite(timeout) && timeout >= 0 && timeout < 2147483647) {
      job.timer = setTimeout(() => {
        if (!jobs.has(id)) return;
        try { failure?.({code:3, message:"Время ожидания GPS истекло"}); }
        finally { if (!watch) clear(id); }
      }, timeout);
    }
    jobs.set(id, job);
    try { bridge.postMessage({id, command, highAccuracy: !!options?.enableHighAccuracy}); }
    catch { clear(id); queueMicrotask(() => failure?.({code:2,message:"Геолокация недоступна"})); }
    return id;
  }
  window.__veloNativeLocationReceive = message => {
    const job = jobs.get(message?.id); if (!job) return;
    clearTimeout(job.timer);
    if (message.error) {
      try { job.failure?.(message.error); }
      finally { if (!job.watch || message.error.code === 1) clear(message.id); }
    } else if (message.position) {
      try { job.success(message.position); }
      finally { if (!job.watch) clear(message.id); }
    }
  };
  try {
    Object.defineProperties(navigator.geolocation, {
      getCurrentPosition: {configurable:true, value:(ok,fail,options) => { issue("get",ok,fail,options); }},
      watchPosition: {configurable:true, value:(ok,fail,options) => issue("watch",ok,fail,options)},
      clearWatch: {configurable:true, value:clear}
    });
  } catch {}
  window.addEventListener("pagehide", () => { for (const id of [...jobs.keys()]) clear(id); });
})();

// Fresh app installs have an independent cookie store. Offer the site's existing
// sign-in only when a customer reaches the account or checkout without a session.
(() => {
  if (location.protocol !== "https:" || location.hostname !== "velo-food-moscow-472.quietpage16.chatgpt.site" ||
      window.top !== window || location.pathname !== "/velo/index.html") return;
  let anonymous = false, observer;
  const refresh = () => {
    const page = document.body?.dataset.page, root = document.getElementById("main");
    const existing = document.getElementById("veloAppSignIn");
    if (!anonymous || !root || !["checkout","account"].includes(page)) {
      existing?.remove(); return;
    }
    if (existing && root.contains(existing)) return;
    const card = document.createElement("section");
    card.id = "veloAppSignIn"; card.className = "expCard";
    card.style.cssText = "margin:0 0 16px;padding:16px;display:grid;gap:10px";
    const title = document.createElement("strong");
    title.textContent = "Войдите в Velo";
    const detail = document.createElement("p");
    detail.className = "expMuted";
    detail.textContent = "Войдите, чтобы отправлять заказы на сервер и отслеживать доставку.";
    const button = document.createElement("a");
    button.className = "cta"; button.textContent = "Войти через ChatGPT";
    button.href = "/signin-with-chatgpt?return_to=" + encodeURIComponent("/velo/index.html");
    button.target = "_top"; button.style.cssText = "text-decoration:none;text-align:center";
    card.append(title,detail,button);
    const heading = root.querySelector(".expHeading");
    if (heading) heading.after(card); else root.prepend(card);
  };
  const init = async () => {
    try {
      const session = await fetch("/api/velo/session",{credentials:"same-origin",cache:"no-store"});
      anonymous = session.status === 401;
      if (!anonymous) return;
      observer = new MutationObserver(refresh);
      observer.observe(document.body,{attributes:true,attributeFilter:["data-page"]});
      const root=document.getElementById("main"); if(root) observer.observe(root,{childList:true});
      refresh();
    } catch {}
  };
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded",init,{once:true}); else init();
  window.addEventListener("pagehide",()=>observer?.disconnect());
})();
