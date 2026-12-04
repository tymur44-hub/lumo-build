# FaceTime for Windows — integration build 0.2.0

This development build adds the first Windows-to-iPhone bridge.

Included in source:
- Native WinUI 3 Windows desktop shell.
- QR-based pairing page for a Windows PC and iPhone on the same Wi-Fi network.
- Local Kestrel HTTPS bridge with a random session token and certificate fingerprint pinning.
- iPhone Companion SwiftUI source project.
- iOS Contacts Framework permission flow and contact export to Windows.
- WebSocket command channel for requesting FaceTime audio/video launch on the paired iPhone.
- FaceTime URL launch from the iPhone companion using Apple's `facetime` and `facetime-audio` URL schemes.
- Windows x64 self-contained installer workflow and native-window smoke test.

Validation status:
- Windows .NET publish and native-window smoke test passed for the integration build.
- The Windows installer artifact was created by GitHub Actions.
- iOS Companion Xcode project generation passed. Swift compilation is being validated separately; do not treat the iPhone companion package as ready until its build and device test pass.

Known platform limits:
- The app does not collect or store an Apple ID password.
- Apple does not provide a public API for a third-party Windows app to sign in as a native FaceTime client or read the complete system FaceTime call history.
- A call request from Windows is sent to the iPhone; FaceTime opens and places the call on the iPhone. The Windows PC does not become the FaceTime audio/video endpoint through this bridge.
- The iPhone Companion must remain in the foreground for its live WebSocket command connection. iOS may suspend it in the background or when the phone is locked.
- FaceTime link joining in the embedded WebView2 area is a separate browser-based path and requires real-device testing.

This is an integration milestone, not a fully compatible Apple FaceTime for Windows client.