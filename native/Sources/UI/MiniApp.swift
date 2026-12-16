import SwiftUI
import WebKit

private func hexStr(_ v: UInt32) -> String { String(format: "#%06x", v & 0xffffff) }

/// Мини-приложение бота на весь экран (как Web Apps в Telegram)
struct MiniAppView: View {
    let req: MiniAppReq
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var title = ""
    @State private var html: String?
    @State private var url: URL?
    @State private var bridge = ""
    @State private var error: String?
    @State private var backVisible = false
    @State private var pageReady = false
    @State private var retry = 0
    @Environment(\.accessibilityReduceMotion) private var reducedMotion
    @StateObject private var ref = WebRef()

    private var dark: Bool { scheme == .dark }
    private var theme: [String: String] {
        [
            "bg_color": hexStr(dark ? 0x0c0d1a : 0xeef0fb), "text_color": hexStr(dark ? 0xeef0ff : 0x14163a),
            "hint_color": hexStr(dark ? 0x8d90b8 : 0x7276a0), "link_color": hexStr(Appearance.shared.pair.0),
            "button_color": hexStr(Appearance.shared.pair.0), "button_text_color": "#ffffff",
            "secondary_bg_color": hexStr(dark ? 0x13142a : 0xffffff),
        ]
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                Button {
                    goBack()
                } label: {
                    Image(systemName: "chevron.left").font(.system(size: 18, weight: .semibold))
                        .foregroundColor(Theme.text).frame(width: 44, height: 44)
                }
                Text(title.isEmpty ? (model.profiles[req.botId]?.name ?? "Мини-приложение") : title)
                    .font(.system(size: 17, weight: .bold)).foregroundColor(Theme.text).lineLimit(1)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Theme.text).frame(width: 44, height: 44)
                }
                .accessibilityLabel("Закрыть")
            }
            .padding(.horizontal, 6).padding(.vertical, 4)
            .background(Theme.panel)
            ZStack {
                Theme.bg
                if html != nil || url != nil {
                    MiniWeb(ref: ref, html: html, url: url, bridge: bridge, bg: dark ? UIColor(red: 0.047, green: 0.051, blue: 0.102, alpha: 1) : UIColor(red: 0.933, green: 0.941, blue: 0.984, alpha: 1)) { ev, d in handle(ev, d) }
                    .id(retry)
                    .opacity(pageReady ? 1 : 0)
                    .allowsHitTesting(pageReady && error == nil)
                }
                if let e = error {
                    VStack(spacing: 14) {
                        Image(systemName: "exclamationmark.circle").font(.system(size: 34)).foregroundColor(Theme.muted)
                        Text(e).foregroundColor(Theme.muted).multilineTextAlignment(.center)
                        Button("Повторить") { retry += 1 }.foregroundColor(Theme.a1)
                    }.padding(30)
                } else if !pageReady {
                    VStack(spacing: 14) {
                        ProgressView().tint(Theme.a1).scaleEffect(1.12)
                        Text("Загрузка мини-приложения…").font(.system(size: 13)).foregroundColor(Theme.muted)
                    }.transition(.opacity)
                }
            }
        }
        .background(Theme.bg.ignoresSafeArea())
        .animation(reducedMotion ? nil : .easeInOut(duration: 0.24), value: pageReady)
        .task(id: retry) {
            pageReady = false; backVisible = false; error = nil; html = nil; url = nil
            await load()
        }
    }

    private func goBack() {
        if backVisible, let w = ref.web {
            w.evaluateJavaScript("window.__lumoBack&&window.__lumoBack()")
        } else if let w = ref.web, w.canGoBack {
            w.goBack()
        } else { dismiss() }
    }

    private func load() async {
        var body: [String: Any] = ["bot_id": req.botId, "theme": theme, "scheme": dark ? "dark" : "light", "platform": "ios"]
        if let u = req.url { body["url"] = u }
        do {
            guard let r = try await API.shared.botFunction("/webapp/init", body: body) as? [String: Any], (r["ok"] as? Bool) == true else {
                error = "Не удалось открыть"; return
            }
            title = r["title"] as? String ?? "Мини-приложение"
            bridge = r["bridge"] as? String ?? ""
            if let h = r["html"] as? String { html = h }
            else if let u = r["url"] as? String, let uu = URL(string: u) { url = uu }
            else { error = "Не удалось открыть" }
        } catch { self.error = error.localizedDescription }
    }

    private func handle(_ ev: String, _ d: [String: Any]) {
        switch ev {
        case "close": dismiss()
        case "sendData":
            let data = d["data"] as? String ?? ""
            Task {
                _ = try? await API.shared.botFunction("/webapp/data", body: ["bot_id": req.botId, "data": data])
                dismiss()
            }
        case "openLink":
            if let u = d["url"] as? String, let uu = URL(string: u), uu.scheme == "https" || uu.scheme == "http" { UIApplication.shared.open(uu) }
        case "copy": UIPasteboard.general.string = d["text"] as? String ?? ""
        case "haptic":
            let s = d["style"] as? String ?? "light"
            if s == "error" || s == "success" || s == "warning" {
                UINotificationFeedbackGenerator().notificationOccurred(s == "error" ? .error : s == "warning" ? .warning : .success)
            } else { UIImpactFeedbackGenerator(style: s == "heavy" ? .heavy : s == "medium" ? .medium : .light).impactOccurred() }
        case "backButton": backVisible = d["visible"] as? Bool ?? false
        case "pageReady": pageReady = true; error = nil
        case "pageError": error = "Не удалось загрузить страницу"; pageReady = false
        default: break
        }
    }
}

final class WebRef: ObservableObject { weak var web: WKWebView? }

private struct MiniWeb: UIViewRepresentable {
    let ref: WebRef
    let html: String?
    let url: URL?
    let bridge: String
    let bg: UIColor
    let onEvent: (String, [String: Any]) -> Void

    func makeCoordinator() -> Coord { Coord(onEvent) }

    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        let pre = "window.__lumoPost=function(e,d){window.webkit.messageHandlers.lumo.postMessage({e:e,d:d||{}})};"
        cfg.userContentController.addUserScript(WKUserScript(source: pre + bridge, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        cfg.userContentController.add(context.coordinator, name: "lumo")
        let w = WKWebView(frame: .zero, configuration: cfg)
        w.navigationDelegate = context.coordinator
        w.isOpaque = false
        w.backgroundColor = bg
        w.scrollView.backgroundColor = bg
        w.scrollView.contentInsetAdjustmentBehavior = .never
        ref.web = w
        if let h = html { w.loadHTMLString(h, baseURL: URL(string: "https://miniapp.lumo.local/")) }
        else if let u = url { w.load(URLRequest(url: u)) }
        return w
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    static func dismantleUIView(_ uiView: WKWebView, coordinator: Coord) {
        uiView.navigationDelegate = nil
        uiView.configuration.userContentController.removeScriptMessageHandler(forName: "lumo")
        uiView.stopLoading()
    }

    final class Coord: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        let onEvent: (String, [String: Any]) -> Void
        init(_ f: @escaping (String, [String: Any]) -> Void) { onEvent = f }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            DispatchQueue.main.async { self.onEvent("pageReady", [:]) }
        }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            if (error as NSError).code != NSURLErrorCancelled { DispatchQueue.main.async { self.onEvent("pageError", [:]) } }
        }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            if (error as NSError).code != NSURLErrorCancelled { DispatchQueue.main.async { self.onEvent("pageError", [:]) } }
        }
        func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
            guard let b = m.body as? [String: Any], let e = b["e"] as? String else { return }
            let d = b["d"] as? [String: Any] ?? [:]
            DispatchQueue.main.async { self.onEvent(e, d) }
        }
    }
}
