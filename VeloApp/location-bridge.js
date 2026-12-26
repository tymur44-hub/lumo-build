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
