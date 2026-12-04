# FaceTime for Windows — first PC build

This is the first Windows desktop build increment.

Included:
- Native WinUI 3 desktop shell.
- Recent calls, favorites, contacts, new-call, FaceTime links and settings navigation.
- Embedded WebView2 view for official FaceTime invitation links.
- A GitHub Actions workflow that publishes a self-contained x64 app and creates an Inno Setup installer.

Not yet operational:
- Apple Account sign-in (intentionally not implemented; do not collect Apple passwords).
- iPhone pairing and contacts sync.
- Initiating FaceTime calls through the iPhone companion.
- Reading the complete native FaceTime call history.
- Native incoming FaceTime calls on Windows.

These limitations require the companion app, a deployed bridge service, device testing, and/or Apple-supported APIs. This build must not be presented as a fully compatible Apple FaceTime client.