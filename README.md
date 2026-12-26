# Velo 5.0 · iPhone
Two separate iOS applications using the production Velo interface without approximating its design or duplicating server data.
- Velo — app.velo.food.ios opens the customer site.
- Velo Курьер — app.velo.courier.ios opens the courier cabinet.
- Both load the same live HTTPS server, preserve the web interface, role authorization, chat, map and order workflows. Site edits are automatically visible.
- Native, permission-based Core Location bridge is scoped to the production origin and main frame; browser camera/photo input uses iOS WebKit. Location is only collected for an active web geolocation request while the app is in use, and stops on page navigation or backgrounding.
- No notifications, background tracking, new payment processor or separate authentication backend added. Site sign-in is handled by its existing ChatGPT login; the app offers sign-in on anonymous profile and checkout screens. Physical-device GPS, document upload and sign-in still must be verified.
- GitHub Actions uses macOS/Xcode and creates two arm64 unsigned IPAs; sign each with valid provisioning and certificate before installing.
- Build on a Mac: bash scripts/build-ios.sh customer and bash scripts/build-ios.sh courier.
