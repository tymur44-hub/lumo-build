# Server-controlled native palettes

The existing lm_get_config RPC supplies look.palette. Each native client renders its own UI. Supported colors: bg, panel, panel2, chatBg, bubble, text, muted, a1, a2. Values are six-digit hex RGB strings. Windows uses dark; iOS and Android use dark/light. Unspecified or malformed colors use the built-in defaults. Existing look.event (Vice Nights), accents, walls, and stickers are unchanged. Example SQL, run only when a new palette is wanted:

```sql
update public.lm_config
set value=jsonb_set(value,'{palette}', '{"dark":{"bg":"#111827","panel":"#1f2937","panel2":"#263449","chatBg":"#0f172a","bubble":"#24334d","text":"#f8fafc","muted":"#a7b5ca","a1":"#7c5cff","a2":"#22c1ff"}}'::jsonb,true),updated_at=now()
where key='look';
```

Reset to defaults: replace palette with `{}`. Verify with `select lm_get_config()->'look'->'palette';`. No remotely executable code is loaded. Changes apply when configuration refreshes.
