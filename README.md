# Velo 5.2 — native iOS
Two app bundles built from Swift and SwiftUI, minimum iOS 16. No WebView and no HTML interface. Native MapKit, CoreLocation, PhotoKit, Keychain, URLSession. ASWebAuthenticationSession provides the existing server account login only. Server: https://velo-food-moscow-472.quietpage16.chatgpt.site — native authorization endpoints deployed in site version 6.
Build on macOS: bash scripts/build-ios.sh customer and bash scripts/build-ios.sh courier. IPAs are unsigned and need valid signing/provisioning to install.
Routes are pedestrian/bike OSRM routes, not straight lines. GPS is collected only for an active delivery while the courier screen is foregrounded. No background GPS. Client uses adaptive foreground polling. Map pins use native animation.
Courier registration submits JPEGs for manual review. Only synthetic test data until the operator establishes a compliant personal-data policy. No automated passport/OCR verification. The existing admin site stays the management panel.
Payment at receipt only (no payment processor), discounts/bonuses not applied by this native version, no real-time traffic signal phase data; the expanded tracking sheet supports a local 3D courier model. The bundled catalog is the offline fallback; the server catalog, profile, orders, zones, auth and GPS require the Velo gateway. Camera, location, sign-in, and continuity need real-iPhone acceptance testing.


## Velo 5.2 — Supabase и карта
- Каталог загружается с `/api/velo/catalog` во время работы приложения. Встроенный каталог остаётся офлайн-резервом; цены окончательно проверяет сервер.
- Профиль синхронизируется через `/api/velo/profile`: изменения адресов, корзины, избранного, города и темы отправляются после подключения. Ошибки синхронизации не маскируются.
- Опрос заказов замедляется в простое и при ошибке сети, карта сохраняет метки, поддерживает 2D/3D и плавное обновление GPS с учётом Reduce Motion. Добавлена оригинальная компактная модель транспорта курьера на основе SceneKit; не переносит полностью веб-сцены Three.js.
- При повторном оформлении после сетевого сбоя используется тот же ключ заказа.
- Supabase: рабочая схема `velo` закрыта от анонимных и обычных клиентских ролей; API проксируется доверенным сервером Velo. SQL-представления каталога в `supabase/migrations` выводят категории, города, точки выдачи, рестораны, блюда, зоны и меню из единственного канонического JSON.
- Перед вводом в работу требуется завершить импорт существующих данных D1 на основном сайте и проверить `/api/velo/health`, `/api/velo/catalog`, `/api/velo/profile` с действующим сеансом, и полный заказ на реальном iPhone. Данные не выдумываются.
