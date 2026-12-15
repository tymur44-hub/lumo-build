# Server decorations
lm_get_config returns app.decorations. Old clients ignore the key. Server never sends executable code. Known presets golden_holiday, celebration, custom. Flags enabled/header/dock/stories/gifts/motion; local preferences and reduced-motion override them.
Custom example:
```json
{"version":1,"enabled":true,"preset":"custom","header":true,"dock":true,"motion":false,"stories":false,"gifts":false,"art":{"header":[{"commands":[["M",0,18],["Q",180,0,360,18]],"stroke":"#c89b56","width":1.5}],"chats":[{"commands":[["M",30,3],["L",32,7],["L",36,9],["L",32,11],["L",30,15],["L",28,11],["L",24,9],["L",28,7],["Z"]],"fill":"#ffd08a"}]}}
```
Slots header (360x36), calls/chats/settings/contacts (40x40), edge_left/edge_right (48x25). Commands M/L/Q/C/Z; #RRGGBB fill/stroke, width .25–4, opacity 0–1. At most 24 shapes and 192 total commands per slot, 48 commands per shape; coordinates within dimensions plus 12 units. Invalid shapes ignored. Missing custom slots are empty. New surfaces and motion algorithms need an app update. Update only app.decorations in lm_config, preserving unrelated configuration.
