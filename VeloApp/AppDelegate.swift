import UIKit
import WebKit
import CoreLocation

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let w = UIWindow(frame: UIScreen.main.bounds)
        w.rootViewController = VeloController()
        w.backgroundColor = .systemBackground
        w.makeKeyAndVisible()
        window = w
        return true
    }
}
private final class WeakScriptHandler: NSObject, WKScriptMessageHandler {
    weak var owner: VeloController?
    init(_ owner: VeloController) { self.owner = owner }
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) { owner?.receive(message) }
}
final class VeloController: UIViewController, WKNavigationDelegate, WKUIDelegate, CLLocationManagerDelegate {
    private static let serviceHost = "velo-food-moscow-472.quietpage16.chatgpt.site"
    private let startURL: URL = {
        let fallback = "https://velo-food-moscow-472.quietpage16.chatgpt.site/velo/index.html"
        guard let raw = Bundle.main.object(forInfoDictionaryKey: "VeloStartURL") as? String,
              let url = URL(string: raw), url.scheme == "https", url.host == VeloController.serviceHost else { return URL(string: fallback)! }
        return url
    }()
    private var web: WKWebView!
    private let cover = UIView(), status = UILabel(), retry = UIButton(type: .system)
    private let spinner = UIActivityIndicatorView(style: .medium)
    private let orange = UIColor(red: 1, green: 0.325, blue: 0.11, alpha: 1)
    private let manager = CLLocationManager()
    private var subscriptions: [Int: Bool] = [:]
    private var foreground = true, initialLoaded = false, authNavigation = false
    private var initialTimer: Timer?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = .all
        let content = config.userContentController
        if let locationURL = Bundle.main.url(forResource: "location-bridge", withExtension: "js"),
           let script = try? String(contentsOf: locationURL, encoding: .utf8) {
            content.addUserScript(WKUserScript(source: script, injectionTime: .atDocumentStart, forMainFrameOnly: true))
            content.add(WeakScriptHandler(self), name: "veloLocation")
        }
        web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = self; web.uiDelegate = self
        web.allowsBackForwardNavigationGestures = true
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.scrollView.keyboardDismissMode = .interactive
        web.scrollView.bounces = true
        web.isOpaque = false
        web.backgroundColor = .systemBackground
        web.scrollView.backgroundColor = .systemBackground
        web.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(web)
        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            web.topAnchor.constraint(equalTo: safe.topAnchor), web.bottomAnchor.constraint(equalTo: safe.bottomAnchor),
            web.leadingAnchor.constraint(equalTo: safe.leadingAnchor), web.trailingAnchor.constraint(equalTo: safe.trailingAnchor)
        ])
        setupCover()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 4
        manager.activityType = .otherNavigation
        manager.pausesLocationUpdatesAutomatically = true
        NotificationCenter.default.addObserver(self, selector: #selector(didEnterBackground), name: UIApplication.didEnterBackgroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(didBecomeActive), name: UIApplication.didBecomeActiveNotification, object: nil)
        openStart()
    }
    deinit {
        NotificationCenter.default.removeObserver(self)
        initialTimer?.invalidate()
        manager.stopUpdatingLocation()
        web?.configuration.userContentController.removeScriptMessageHandler(forName: "veloLocation")
    }
    private func setupCover() {
        cover.backgroundColor = .systemBackground; cover.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(cover)
        NSLayoutConstraint.activate([cover.topAnchor.constraint(equalTo: view.topAnchor),cover.bottomAnchor.constraint(equalTo: view.bottomAnchor),cover.leadingAnchor.constraint(equalTo: view.leadingAnchor),cover.trailingAnchor.constraint(equalTo: view.trailingAnchor)])
        let badge = UIView(); badge.backgroundColor = orange; badge.layer.cornerRadius = 24
        badge.translatesAutoresizingMaskIntoConstraints = false
        badge.widthAnchor.constraint(equalToConstant: 94).isActive = true; badge.heightAnchor.constraint(equalToConstant: 94).isActive = true
        let logo = UILabel(); logo.text = "V"; logo.textColor = .white; logo.font = .systemFont(ofSize: 61, weight: .black); logo.textAlignment = .center
        logo.translatesAutoresizingMaskIntoConstraints = false; badge.addSubview(logo)
        NSLayoutConstraint.activate([logo.centerXAnchor.constraint(equalTo: badge.centerXAnchor),logo.centerYAnchor.constraint(equalTo: badge.centerYAnchor)])
        let title = UILabel()
        title.text = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "Velo"
        title.font = .systemFont(ofSize: 28, weight: .bold); title.textColor = .label
        status.textColor = .secondaryLabel; status.font = .systemFont(ofSize: 15, weight: .medium); status.numberOfLines = 0; status.textAlignment = .center
        spinner.color = orange
        var buttonConfig = UIButton.Configuration.filled()
        buttonConfig.title = "Повторить"; buttonConfig.baseBackgroundColor = orange; buttonConfig.cornerStyle = .large
        buttonConfig.contentInsets = NSDirectionalEdgeInsets(top: 14, leading: 35, bottom: 14, trailing: 35)
        retry.configuration = buttonConfig
        retry.addTarget(self, action: #selector(openStart), for: .touchUpInside)
        let stack = UIStackView(arrangedSubviews: [badge,title,status,spinner,retry]); stack.axis = .vertical; stack.alignment = .center; stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false; cover.addSubview(stack)
        NSLayoutConstraint.activate([stack.centerXAnchor.constraint(equalTo: cover.centerXAnchor),stack.centerYAnchor.constraint(equalTo: cover.centerYAnchor),stack.leadingAnchor.constraint(greaterThanOrEqualTo: cover.leadingAnchor,constant: 28),stack.trailingAnchor.constraint(lessThanOrEqualTo: cover.trailingAnchor,constant: -28)])
    }
    private func showLoading() {
        cover.isHidden = false; cover.alpha = 1; status.text = "Подключаемся к Velo…"; retry.isHidden = true; spinner.startAnimating()
        initialTimer?.invalidate()
        initialTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: false) { [weak self] _ in
            guard let self, !self.initialLoaded else { return }
            self.web.stopLoading(); self.showError("Не удалось подключиться. Проверьте интернет и повторите.")
        }
    }
    private func showError(_ message: String) {
        initialTimer?.invalidate(); cover.isHidden = false; cover.alpha = 1; spinner.stopAnimating(); retry.isHidden = false; status.text = message
    }
    private func reveal() {
        initialTimer?.invalidate(); initialLoaded = true; spinner.stopAnimating()
        guard !cover.isHidden else { return }
        UIView.animate(withDuration: UIAccessibility.isReduceMotionEnabled ? 0 : 0.24, animations: { self.cover.alpha = 0 }, completion: { _ in self.cover.isHidden = true })
    }
    @objc private func openStart() {
        initialLoaded = false; authNavigation = false; stopLocation(); showLoading()
        web.load(URLRequest(url: startURL, cachePolicy: .useProtocolCachePolicy, timeoutInterval: 30))
    }
    private func isSite(_ url: URL?) -> Bool { url?.scheme == "https" && url?.host == Self.serviceHost }
    private func isLoginHost(_ host: String) -> Bool {
        host == "chatgpt.com" || host.hasSuffix(".chatgpt.com") || host == "auth.openai.com" || host == "auth0.openai.com" || host == "accounts.google.com" || host == "appleid.apple.com" || host == "login.microsoftonline.com" || host == "auth0.com"
    }
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { decisionHandler(.cancel); return }
        if navigationAction.targetFrame?.isMainFrame == false { decisionHandler(.allow); return }
        if isSite(url) {
            if url.path.hasPrefix("/signin-with-chatgpt") || url.path.hasPrefix("/signout-with-chatgpt") { authNavigation = true }
            decisionHandler(.allow); return
        }
        if authNavigation, url.scheme == "https", isLoginHost(url.host ?? "") { decisionHandler(.allow); return }
        if url.scheme == "about" || url.scheme == "blob" { decisionHandler(.allow); return }
        if navigationAction.navigationType == .linkActivated || navigationAction.targetFrame == nil {
            if ["https","http","tel","mailto"].contains(url.scheme ?? "") { UIApplication.shared.open(url) }
        }
        decisionHandler(.cancel)
    }
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
            if isSite(url) || (authNavigation && url.scheme == "https" && isLoginHost(url.host ?? "")) { webView.load(navigationAction.request) }
            else if ["https","http","tel","mailto"].contains(url.scheme ?? "") { UIApplication.shared.open(url) }
        }
        return nil
    }
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) { stopLocation() }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if isSite(webView.url), webView.url?.path.hasPrefix("/velo/") == true { authNavigation = false }
        reveal()
    }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if (error as NSError).code == NSURLErrorCancelled { return }
        if !initialLoaded { showError("Сайт Velo недоступен. Проверьте соединение и повторите.") }
    }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        if (error as NSError).code != NSURLErrorCancelled && !initialLoaded { showError("Не удалось открыть Velo. Попробуйте ещё раз.") }
    }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { stopLocation(); showError("Приложение было приостановлено. Откройте Velo снова.") }
    func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin, initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType, decisionHandler: @escaping (WKPermissionDecision) -> Void) {
        decisionHandler(origin.host == Self.serviceHost && frame.isMainFrame && type == .camera ? .prompt : .deny)
    }
    fileprivate func receive(_ message: WKScriptMessage) {
        guard message.name == "veloLocation", message.frameInfo.isMainFrame, isSite(message.frameInfo.request.url), isSite(web.url),
              let data = message.body as? [String: Any], let id = data["id"] as? Int, id > 0, id < 1_000_000_000,
              let command = data["command"] as? String else { return }
        if command == "clear" {
            subscriptions.removeValue(forKey: id); if subscriptions.isEmpty { manager.stopUpdatingLocation() }; return
        }
        guard command == "get" || command == "watch", subscriptions.count < 16 || subscriptions[id] != nil else { return }
        subscriptions[id] = command == "watch"
        if command == "watch" || data["highAccuracy"] as? Bool == true { manager.desiredAccuracy = kCLLocationAccuracyBest }
        startLocationIfPossible()
    }
    private func startLocationIfPossible() {
        guard foreground, !subscriptions.isEmpty else { return }
        switch manager.authorizationStatus {
        case .notDetermined: manager.requestWhenInUseAuthorization()
        case .authorizedAlways,.authorizedWhenInUse: manager.startUpdatingLocation()
        case .restricted,.denied: failAll(code: 1, message: "Разрешите геопозицию для Velo в настройках iPhone", remove: true)
        @unknown default: failAll(code: 2, message: "Геопозиция недоступна", remove: true)
        }
    }
    private func stopLocation() { subscriptions.removeAll(); manager.stopUpdatingLocation() }
    @objc private func didEnterBackground() { foreground = false; manager.stopUpdatingLocation() }
    @objc private func didBecomeActive() { foreground = true; if isSite(web.url) { startLocationIfPossible() } }
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) { startLocationIfPossible() }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard foreground, isSite(web.url), let point = locations.last, point.horizontalAccuracy >= 0, abs(point.timestamp.timeIntervalSinceNow) < 20 else { return }
        let optionalNumber: (Double, Bool) -> Any = { value, valid in
            if valid && value.isFinite { return value }; return NSNull()
        }
        let coords: [String: Any] = ["latitude":point.coordinate.latitude,"longitude":point.coordinate.longitude,"accuracy":point.horizontalAccuracy,
            "altitude":optionalNumber(point.altitude, point.verticalAccuracy >= 0),"altitudeAccuracy":optionalNumber(point.verticalAccuracy, point.verticalAccuracy >= 0),
            "heading":optionalNumber(point.course, point.course >= 0),"speed":optionalNumber(point.speed, point.speed >= 0)]
        let active = subscriptions
        for (id, watch) in active {
            sendToSite(["id":id,"position":["coords":coords,"timestamp":point.timestamp.timeIntervalSince1970*1000]])
            if !watch { subscriptions.removeValue(forKey: id) }
        }
        if subscriptions.isEmpty { manager.stopUpdatingLocation() }
    }
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        if let e = error as? CLError, e.code == .locationUnknown { return }
        let denied = (error as? CLError)?.code == .denied
        failAll(code: denied ? 1 : 2, message: denied ? "Нет разрешения на геолокацию" : "Не удалось получить GPS", remove: denied)
    }
    private func failAll(code: Int, message: String, remove: Bool) {
        let active = subscriptions
        for (id, watch) in active {
            sendToSite(["id":id,"error":["code":code,"message":message]])
            if remove || !watch { subscriptions.removeValue(forKey:id) }
        }
        if subscriptions.isEmpty { manager.stopUpdatingLocation() }
    }
    private func sendToSite(_ data: [String: Any]) {
        guard isSite(web.url), let json = try? JSONSerialization.data(withJSONObject: data), let value = String(data: json, encoding: .utf8) else { return }
        web.evaluateJavaScript("window.__veloNativeLocationReceive && window.__veloNativeLocationReceive(" + value + ")", completionHandler: nil)
    }
}
