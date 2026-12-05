/* Seasonal event themes retired. Clear old cached flags once; no observers,
   polling, seasonal CSS, rendering or remote configuration. */
try {
    for (const k of Object.keys(localStorage)) {
        if (k === "vice_av" || k === "vice_off" || k === "lm_event_theme_v1" || k.startsWith("lm_event_theme_off_v1:")) localStorage.removeItem(k);
    }
} catch {}
