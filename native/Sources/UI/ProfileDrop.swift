import SwiftUI

// Only the portrait subscribes. Scrolling past the header sends no updates.
final class PortraitPull: ObservableObject {
    @Published private(set) var distance: CGFloat = 0

    func update(_ y: CGFloat) {
        let next = min(200, max(0, y.rounded()))
        if next != distance { distance = next }
    }
}

struct ProfileDrop: View {
    let avatar: AvatarView
    let url: URL?
    let expanded: Bool
    @ObservedObject var pull: PortraitPull
    let width: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var islandBottom: CGFloat = 0

    var body: some View {
        GeometryReader { proxy in
            portrait(proxy)
        }
        .frame(height: expanded ? max(112, width * 1.09) : 112 + extraHeight)
        .contentShape(PortraitTarget(open: expanded))
        .onAppear {
            let window = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
            let inset = window?.safeAreaInsets.top ?? 0
            if window?.traitCollection.userInterfaceIdiom == .phone && inset >= 59 {
                islandBottom = inset - 11
            }
        }
    }

    private var extraHeight: CGFloat {
        guard !reduced, url != nil else { return 0 }
        let t = min(1, pull.distance / 90)
        return max(0, width - 112) * t * t * 0.44 + 16 * t
    }

    private func portrait(_ proxy: GeometryProxy) -> some View {
        let w = proxy.size.width
        let h = proxy.size.height
        let y = proxy.frame(in: .global).midY
        let gap = y - islandBottom
        let shrink = reduced || expanded ? 0 : min(1, max(0, (110 - gap) / 110))
        let drag = reduced ? 0 : pull.distance
        let preview = min(1, drag / 90)
        let growth = url == nil ? 0 : preview * preview * 0.44
        let side = expanded ? w : 112 + max(0, w - 112) * growth
        let topExtension = expanded ? max(0, proxy.frame(in: .global).minY) : 0
        let height = expanded ? h + topExtension : side + 16 * preview
        let radius = expanded ? 0 : side * (0.5 - growth * 0.64)
        let scale = 1 - shrink * 0.69
        let merge = islandBottom > 0 && !reduced && !expanded ? min(1, max(0, (44 - gap) / 18)) : 0
        let fade = reduced || expanded ? 1 : min(1, max(0, (gap + 12) / 24))
        return ZStack {
            if let link = url {
                CachedImage(url: link) { image in
                    image.resizable().scaledToFill()
                } placeholder: { Theme.panel2 }
                .frame(width: side, height: height)
                .clipped()
                .opacity(expanded ? 1 : Double(min(1, growth * 8)))
                .allowsHitTesting(false)
            }
            if !expanded {
                avatar
                    .scaleEffect(x: side / 112, y: height / 112)
                    .opacity(Double(max(0, 1 - growth * 8)))
                    .transition(.opacity)
            }
            if expanded {
                Rectangle().fill(.ultraThinMaterial)
                    .mask(LinearGradient(stops: [
                        .init(color: .clear, location: 0.63),
                        .init(color: .black, location: 0.94)
                    ], startPoint: .top, endPoint: .bottom))
                    .allowsHitTesting(false)
                LinearGradient(stops: [
                    .init(color: .clear, location: 0.64),
                    .init(color: Theme.bg.opacity(0.18), location: 0.73),
                    .init(color: Theme.bg.opacity(0.86), location: 0.88),
                    .init(color: Theme.bg, location: 1)
                ], startPoint: .top, endPoint: .bottom)
                .allowsHitTesting(false)
            }
        }
        .frame(width: side, height: height)
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .circular))
        .overlay {
            if merge > 0 {
                Circle().fill(LinearGradient(colors: [.black, .black.opacity(Double(shrink * shrink))],
                                             startPoint: .top, endPoint: .bottom))
                    .opacity(Double(merge)).allowsHitTesting(false)
            }
        }
        .scaleEffect(scale)
        .overlay {
            if merge > 0 && gap > 0 {
                DropBridge().fill(.black)
                    .frame(width: 80, height: gap + 5)
                    .offset(y: -(gap + 5) / 2)
                    .opacity(Double(merge))
                    .allowsHitTesting(false)
            }
        }
        .opacity(Double(fade))
        .position(x: w / 2, y: h / 2 - (expanded ? topExtension / 2 : preview * 8))
    }
}

private struct DropBridge: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: .zero)
        p.addCurve(to: CGPoint(x: 22, y: r.height),
                   control1: CGPoint(x: 32, y: 0), control2: CGPoint(x: 22, y: r.midY))
        p.addLine(to: CGPoint(x: 58, y: r.height))
        p.addCurve(to: CGPoint(x: 80, y: 0),
                   control1: CGPoint(x: 58, y: r.midY), control2: CGPoint(x: 48, y: 0))
        p.closeSubpath()
        return p
    }
}

private struct PortraitTarget: Shape {
    let open: Bool
    func path(in rect: CGRect) -> Path {
        if open { return Path(rect) }
        let size = min(rect.height, rect.width)
        return Path(ellipseIn: CGRect(x: rect.midX - size / 2, y: rect.midY - size / 2,
                                      width: size, height: size))
    }
}
