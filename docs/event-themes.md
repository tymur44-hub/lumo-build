# Lumo event themes — schema v1

The four independent clients read public.lm_get_config().look.event. The built-in vice event is unchanged. For a new event choose a unique id and set design.version=1. The server supplies data only, not executable client code.

Example (not activated):
```json
{
  "id": "winter-lights",
  "title": "Winter Lights",
  "description": "Северное сияние",
  "starts_at": "2026-12-20T00:00:00Z",
  "until": "2027-01-08T00:00:00Z",
  "design": {
    "version": 1,
    "colors": {"bg":"#10243E","end":"#24566D","a1":"#46C7FF","a2":"#7B83EE","badge":"#D7F2FF","badge_text":"#183650"},
    "images": {
      "header": "https://YOUR-PUBLIC-ASSET-HOST/theme/header.webp",
      "wall": "https://YOUR-PUBLIC-ASSET-HOST/theme/wall.webp",
      "call": "https://YOUR-PUBLIC-ASSET-HOST/theme/call.webp",
      "intro": "https://YOUR-PUBLIC-ASSET-HOST/theme/intro.webp"
    },
    "palette": {
      "dark": {"bg":"#10243E","panel":"#162E49","panel2":"#1D3A54","chatBg":"#10243E","bubble":"#23425C","text":"#F5FAFF","muted":"#A8C6D9","a1":"#46C7FF","a2":"#7B83EE"},
      "light": {"bg":"#EAF6FF","panel":"#FFFFFF","panel2":"#DDEEFF","chatBg":"#E5F4FF","bubble":"#FFFFFF","text":"#183650","muted":"#47647C","a1":"#287FCA","a2":"#626BCB"}
    }
  }
}
```

Upload original static image assets to a public HTTPS bucket. Use actual URLs, not placeholders. Prefer compressed WebP/PNG/JPEG at sensible sizes. Missing images fall back to a gradient or wall image. Each native client renders its own components. The appearance switch controls event appearance; all clients preserve the user's opt-out separately for each event ID. The intro uses a built-in presentation (not an arbitrary custom animation). Windows supports the dark palette. Custom chat wallpapers take precedence where already supported.

Activate with an admin-only UPDATE on lm_config key='look', replacing value.event using jsonb_set. Preserve other look settings. Expiration and start time use ISO 8601 UTC. To end an event, set its until timestamp to now or remove look.event. No new builds are required for events using this schema after compatible clients are installed. New behavior outside the schema (custom motion logic, alternate app icons, new widgets) still needs a client update.
