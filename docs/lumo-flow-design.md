# Lumo Flow — approved direction (2026-12-14)

Mandatory: preserve existing native Liquid Glass via lumoGlass and glassEffect on iOS 26, with material fallback. Use it for interactive buttons, tab bar and menus only; never blur whole chat/file lists. Preserve all user-selected themes, chat wallpaper, privacy, E2EE, calls, gifts, and settings. Avoid remote seasonal visual injection and expensive looping backgrounds.

## Design direction
- Chats: clean list, compact stories next to title and gesture-driven expanded stories, search with frequent contacts and history, folders, smooth navigation, one/two read ticks.
- Calls: quick contacts, recent/missed filter, live group calls, restrained local gradient, glass controls, clear answer/end actions, video with auto-hiding controls, mini-call.
- Peer profile: preserve gesture-driven portrait and island animation; prioritize chat, audio, video, gift and more; retain all secondary actions, shared media, existing privacy.
- Future iterations: measured voice-reactive visualization from real audio levels, movable self-preview, verified screen-sharing capability, pinned gifts and richer collection UI, responsive desktop and Android parity. Do not simulate unsupported network quality or voice activity.

First iOS pass: update existing components in place; preserve underlying call and encryption logic. Compile and device-test before treating the full concept as complete.
