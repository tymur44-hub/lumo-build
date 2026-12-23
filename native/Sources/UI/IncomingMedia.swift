import SwiftUI
import Combine

// Share progress only between views displaying the same attachment.
private final class TransferSignal {
    static let pool = NSMapTable<NSURL, TransferSignal>.strongToWeakObjects()
    static let lock = NSLock()
    static func forURL(_ url: URL) -> TransferSignal {
        lock.lock()
        defer { lock.unlock() }
        if let signal = pool.object(forKey: url as NSURL) { return signal }
        let signal = TransferSignal()
        pool.setObject(signal, forKey: url as NSURL)
        return signal
    }
    let fraction = CurrentValueSubject<Double?, Never>(nil)
}

final class IncomingDownload: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    private let signal: TransferSignal
    private var last: TimeInterval = 0
    private init(_ url: URL) { signal = TransferSignal.forURL(url) }
    static func fetch(_ url: URL) async throws -> (URL, URLResponse) {
        let observer = IncomingDownload(url)
        observer.signal.fraction.send(0)
        defer { observer.signal.fraction.send(nil) }
        return try await Net.session.download(for: URLRequest(url: url.px), delegate: observer)
    }
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {}
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64,
                    totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        let now = ProcessInfo.processInfo.systemUptime
        guard totalBytesExpectedToWrite > 0, now - last >= 0.1 else { return }
        last = now
        signal.fraction.send(min(1, Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)))
    }
}

struct IncomingRing: View {
    let url: URL
    var pending = false
    var side: CGFloat = 42
    @State private var value: Double?
    var body: some View {
        Group {
            if pending || value != nil {
                ZStack {
                    Circle().fill(Color.black.opacity(0.66))
                    if let p = value, p > 0 {
                        Circle().stroke(Color.white.opacity(0.25), lineWidth: 2).padding(4)
                        Circle().trim(from: 0, to: p).stroke(.white, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                            .rotationEffect(.degrees(-90)).padding(4).animation(.linear(duration: 0.1), value: p)
                        Text("\(Int(p * 100))%").font(.system(size: 10, weight: .semibold)).monospacedDigit().foregroundColor(.white)
                    } else { ProgressView().tint(.white) }
                }
                .frame(width: side, height: side)
                .accessibilityLabel("Загрузка")
            } else { Color.clear.frame(width: 0, height: 0) }
        }
        .allowsHitTesting(false)
        .task(id: url) {
            let signal = TransferSignal.forURL(url)
            defer { withExtendedLifetime(signal) {} }
            for await progress in signal.fraction.values {
                if Task.isCancelled { break }
                value = progress
            }
        }
    }
}

private struct ChatMediaSpace: EnvironmentKey {
    static let defaultValue: Namespace.ID? = nil
}
extension EnvironmentValues {
    var chatMediaSpace: Namespace.ID? {
        get { self[ChatMediaSpace.self] }
        set { self[ChatMediaSpace.self] = newValue }
    }
}
private struct MediaOrigin: ViewModifier {
    let id: Int
    @Environment(\.chatMediaSpace) private var space
    func body(content: Content) -> some View {
        if #available(iOS 18, *), let space { content.matchedTransitionSource(id: id, in: space) }
        else { content }
    }
}
extension View {
    func mediaOrigin(_ id: Int) -> some View { modifier(MediaOrigin(id: id)) }
    @ViewBuilder func mediaZoom(_ id: Int?, in space: Namespace.ID) -> some View {
        if #available(iOS 18, *), let id { navigationTransition(.zoom(sourceID: id, in: space)) }
        else { self }
    }
}

extension View {
    @ViewBuilder func clipVisibility(_ update: @escaping (Bool) -> Void) -> some View {
        if #available(iOS 18, *) {
            onScrollVisibilityChange(threshold: 0.45, update)
        } else {
            background(GeometryReader { proxy in
                let frame = proxy.frame(in: .global)
                let visible = frame.intersection(UIScreen.main.bounds).height >= frame.height * 0.45
                Color.clear.onAppear { update(visible) }.onChange(of: visible, perform: update)
            })
        }
    }
}

// Short-lived, bounded handoff between a muted preview and the viewer.
enum ClipPosition {
    private static let times: NSCache<NSURL, NSNumber> = {
        let c = NSCache<NSURL, NSNumber>()
        c.countLimit = 64
        return c
    }()
    static func remember(_ seconds: Double, for file: URL) {
        if seconds.isFinite { times.setObject(NSNumber(value: seconds), forKey: file as NSURL) }
    }
    static func read(_ file: URL) -> Double? { times.object(forKey: file as NSURL)?.doubleValue }
}
