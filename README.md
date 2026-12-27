# Velo 5.7 — native iOS
Two app bundles built from Swift and SwiftUI, minimum iOS 16. No WebView and no HTML interface. Native MapKit, CoreLocation, Keychain, URLSession. Velo uses its own email and password accounts via Supabase Auth; no ChatGPT sign-in in client or courier. Server: https://velo-food-supabase.acutesorrel65.chatgpt.site — new public gateway to Supabase, with authenticated account and order endpoints.
Build on macOS: bash scripts/build-ios.sh customer and bash scripts/build-ios.sh courier. IPAs are unsigned and need valid signing/provisioning to install.
Routes are pedestrian/bike OSRM routes, not straight lines. GPS runs during an online courier shift (including iOS background location mode); coordinates are sent only for assigned active deliveries. Client uses adaptive foreground polling. Map pins use native animation.
Courier registration submits a test alias, city and transport for administrator approval. Real passport and selfie uploads are disabled in this demo. The new admin panel is /velo/admin.html.
Payment at receipt only (no payment processor), discounts/bonuses not applied by this native version, no real-time traffic signal phase data; the tracking map displays native georeferenced SceneKit courier, restaurant and home models. The bundled catalog is the offline fallback; the server catalog, profile, orders, zones, auth and GPS require the Velo gateway. Location, sign-in, and continuity need real-iPhone acceptance testing.


## Velo 5.2 — Supabase и карта
- Каталог загружается с `/api/velo/catalog` во время работы приложения. Встроенный каталог остаётся офлайн-резервом; цены окончательно проверяет сервер.
- Профиль синхронизируется через `/api/velo/profile`: изменения адресов, корзины, избранного, города и темы отправляются после подключения. Ошибки синхронизации не маскируются.
- Опрос заказов замедляется в простое и при ошибке сети, карта сохраняет метки, поддерживает 2D/3D и плавное обновление GPS с учётом Reduce Motion. Добавлена оригинальная компактная модель транспорта курьера на основе SceneKit; не переносит полностью веб-сцены Three.js.
- При повторном оформлении после сетевого сбоя используется тот же ключ заказа.
- Supabase: рабочая схема `velo` закрыта от анонимных и обычных клиентских ролей; API проксируется доверенным сервером Velo. SQL-представления каталога в `supabase/migrations` выводят категории, города, точки выдачи, рестораны, блюда, зоны и меню из единственного канонического JSON.
- База запущена с чистыми рабочими данными без импорта D1. До реального запуска требуется проверить `/api/velo/health`, `/api/velo/catalog`, `/api/velo/profile` с действующим сеансом, и полный заказ на реальном iPhone. Каталог демонстрационный; старая история и аккаунты не импортировались. Для новой базы используется отдельное пространство настроек и токенов.

## Velo 5.5 — native motion
- SwiftUI direct-add stepper with 600 ms image flight, native haptic feedback, basket spring and reduced-motion support. Dish and hero images are bundled as compressed native assets. Original site add-ons cost 50/70 RUB.
- Synced person fields, nullable address selection, debounced field patches and per-field acknowledgement of concurrent edits; existing Velo 5.4 keychain namespace and server cache preserved.
- Drag-responsive order status sheet, custom pickup/delivery selection, delivery progress, and revised courier enrollment. Existing SceneKit and map features retained.
- No real documents or real card payment; no claim of complete web parity. Requires physical iPhone QA.

## Velo 5.6 — delivery and shift
- Customer: full-screen map, collapsible progress sheet, real coordinates, georeferenced SceneKit miniatures, animated GPS, remaining route and estimate, contact and order actions.
- Courier: shift control, assigned zone, offer details, turn-by-turn route, spoken maneuvers, contextual delivery actions. CoreLocation service persists outside the view and uses courier-only iOS background mode. Force termination, permission revocation and network conditions can interrupt tracking. Live traffic signal phases and regional 3D map geometry are not guaranteed. Physical-device permission, background and route testing remains required.
- No server migration or production data modification; no fabricated location or contact number.

## Velo 5.7 — native customer redesign
- Redesigned storefront, search, dish and restaurant, favorites, two-step checkout, saved addresses, orders, tracking, account, login and chat. Existing Velo session, basket, profile and API contract preserved. No new payment provider or new backend storage.
- Saved addresses are shown first and selected/edited/deleted individually. Search uses OpenStreetMap via Photon with debouncing, city bounds, tolerant country parsing and exact street/house identification; explicit search can use Nominatim as a fallback. Only unambiguous exact matches are automatically selected; ambiguous matches require selection. Manual pin coordinates are preserved independently of reverse-geocoded labels. Public geocoders have usage limits and no production SLA; use an owned/licensed endpoint before scaling. Search queries and manually selected map points are sent to the respective provider, not apartment/entrance details.
- Tracking sheet uses global drag coordinates, three detents, no spring during finger movement, separate full-screen presentation, and native scroll only after full expansion. Actual iPhone interaction and live geocoder availability require acceptance testing.
- When signing in after entering a guest address, the local draft is merged into the authenticated address book rather than overwriting it. Miniature order maps use adaptive padding; manually placed pins require a complete street and building label.

## 5.8 — Delivery lifecycle
- Four-step tracking ring and estimated schedule; server-verified arrival within 80 m, GPS accuracy ≤45 m and age ≤30 s; entry and handover separately confirmed. Animated models are illustrative, not indoor tracking.
- Courier navigation starts from overview; background location is active during authorized shifts. Map routing uses OSM road/path data. OSM markers are best-effort public infrastructure, not live signal phases or congestion measurements.
- Restaurant iOS build adds staff-only dashboard, start/ready/delay controls. Admin must create a dedicated account via same-origin authenticated POST /api/velo/admin/restaurant-staff with email, password (12+ characters), city (moscow/kazan), restaurant (0–19). No public staff registration. Do not send passwords in URLs or store them in the repository.
- Apply backend/delivery-migration.sql before deploying updated Edge modules. The committed index.ts expects a securely configured VELO_BRIDGE_SHA256; never commit the bridge token or service role key. Existing deployed function retains its gateway verifier. The remaining server modules are included; do not overwrite the existing gateway verifier when deploying.
- Run Node 22.18+ or 24: node --experimental-strip-types backend/delivery.test.mjs. GitHub Actions compiles the three independent unsigned arm64 iOS apps. Real-device tests are required for locked-screen GPS, map provider availability, and end-to-end staff/client/courier workflows.

### 5.8.1
- Route deadline countdown (seconds) is distinct from current route ETA. The server keeps original deadlines even after rerouting; durations are estimates, not penalties.
- Free-delivery progress is shown directly in restaurant menus with the sticky cart.
- Tap the order status header to expand/collapse the estimated schedule; drag remains finger-tracked.
- The admin integration module backend/admin-restaurant-staff.ts is ready to mount inside the authenticated web admin cabinet with its existing authenticated request helper. It is not a standalone public admin page.

### 5.9
- Client map is bounded above the home-indicator area. The tracking surface extends to the bottom with square lower corners; compact, middle and expanded states keep a stable header, and the map camera refits when the sheet settles.
- Server reserves one outstanding offer per courier and order for 90 seconds using row locks and partial unique indexes. A courier must explicitly accept. The native custom modal cannot be dismissed by tapping outside; the offer is revalidated on the backend, including expiry, approval, city and active delivery.
- A normal explicit refusal deducts 5 of 100 points and pauses matching for three minutes. Safety/technical refusals end the shift without points loss. Expiry/network loss does not deduct points; a successful handover restores one point. No forced assignment or pay deduction.
- Apply backend/dispatch-migration.sql to Supabase before deploying dispatch.ts, dispatch-rules.ts and the updated velo-api/portal-policy modules. The existing gateway verifier remains private.

### 5.10 — Full-screen courier navigation
- After starting the first leg (and after pickup), the courier sees the map in navigation mode with a compact next-maneuver card and bottom distance / remaining minutes / approximate local arrival time. The previous persistent half-screen sheet is removed.
- The camera follows the courier's direction with a forward road preview; the map can switch between whole-route overview and tracking. Remote map infrastructure markers are filtered while navigating.
- Order information, addresses, contact actions, planned deadline, route maneuvers, 2D/3D and settings live in a separate Velo detail panel. Opening it does not stop GPS or route tracking.
- Arrival confirmation appears only when the existing location/accuracy/time rules allow it; new delivery legs use their own route. Estimated arrival is calculated from actual GPS projection and routing service duration, not a live traffic feed. Invalid or stale route data is shown as unavailable.

### 5.11 — Courier work map and intentional slide actions
- Full-screen shift map, compact online/offline controls, profile points and order history. Zones reflect actual server open/closed state; missing status is explicitly unknown, not simulated demand.
- Tap a zone on the map or open the zone list to inspect it; select a listed zone to frame it. City overview and GPS recenter are separate controls.
- Native slide-to-confirm with proportional drag, threshold haptics, spring reset, VoiceOver activation, duplicate-submission protection and existing server guards. Accepting an offer and each delivery transition use the same component. Safety/technical refusal paths remain available.
- Existing GPS tracking and route navigation remain independent of the screen; order details can also open with an upward drag. 

### 5.12 — Customer catalog, menu and compact cart
- Sticky address/search and cart target, combined category/sort/free-delivery filters, token-based Russian search, visual restaurant grid and real catalog-based shortcuts. No external proprietary graphics or cloned UI.
- Restaurant menu has a pinned category/search bar, delivery/rating/time facts, consistent dish cards and shared quantity controls. Favourite and customised dish flows remain available.
- Cart shows the real delivery threshold before items; price/quantity, pickup, checkout details and payment are kept consistent. Active order still opens tracking. Tracking retains GPS, 3D models and milestone animations with a less crowded intermediate sheet.
- Native automated tests cover search normalization, threshold and progress, and the previous navigation tests remain enabled.
