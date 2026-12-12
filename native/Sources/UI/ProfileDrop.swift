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
        let joinsIsland = islandBottom > 0 && !reduced && !expanded
        let blend = joinsIsland ? min(1, max(0, (122 - gap) / 18)) : 0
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
        .scaleEffect(scale)
        .opacity(Double(fade * (1 - blend)))
        .anchorPreference(key: IslandPortraitKey.self, value: .center) { center in
            guard joinsIsland, gap < 122, gap > -24 else { return nil }
            return IslandPortraitAnchor(center: center, bottom: islandBottom,
                                        name: avatar.name, url: avatar.url, color: avatar.color)
        }
        .position(x: w / 2, y: h / 2 - (expanded ? topExtension / 2 : preview * 8))
    }
}

private struct IslandPortraitAnchor {
    let center: Anchor<CGPoint>
    let bottom: CGFloat
    let name: String
    let url: String?
    let color: Int
}

private struct IslandPortraitKey: PreferenceKey {
    static var defaultValue: IslandPortraitAnchor? { nil }
    static func reduce(value: inout IslandPortraitAnchor?, nextValue: () -> IslandPortraitAnchor?) {
        if let next = nextValue() { value = next }
    }
}

extension View {
    // Draw the joining part outside the scroll viewport so the toolbar cannot
    // cut the neck off as the portrait passes beneath it.
    func islandPortraitOverlay() -> some View {
        overlayPreferenceValue(IslandPortraitKey.self) { anchor in
            GeometryReader { geo in
                if let anchor {
                    let center = geo[anchor.center]
                    let top = anchor.bottom - geo.frame(in: .global).minY
                    IslandPortrait(anchor: anchor, gap: center.y - top)
                        .position(x: center.x, y: top)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

private struct IslandPortrait: View {
    let anchor: IslandPortraitAnchor
    let gap: CGFloat

    var body: some View {
        let blend = min(1, max(0, (122 - gap) / 18))
        let approach = min(1, max(0, (110 - gap) / 110))
        let join = min(1, max(0, (64 - gap) / 36))
        let absorbed = min(1, max(0, (25 - gap) / 46))
        let radius = 56 * (1 - 0.69 * approach) * (1 - absorbed)
        let stretch = 1 + 0.29 * sin(.pi * join)
        let rx = max(0.1, radius / stretch)
        let ry = max(0.1, radius * stretch)
        let surface = IslandSurface(gap: gap, rx: rx, ry: ry, join: join)
        ZStack {
            // The very same silhouette clips the photograph, body and highlight.
            Color.black
            AvatarView(name: anchor.name, url: anchor.url, color: anchor.color, size: 112)
                .scaleEffect(x: rx / 56, y: ry / 56)
                .offset(y: gap)
            LinearGradient(colors: [.black, .black.opacity(0.94), .black.opacity(0.28)],
                           startPoint: .center, endPoint: .bottom)
                .opacity(Double(join))
        }
        .frame(width: 128, height: 360)
        .clipShape(surface)
        .overlay {
            if join > 0 {
                Color.clear
                    .lumoGlass(surface, tint: .black.opacity(0.20))
                    .opacity(Double(0.56 * join * (1 - absorbed)))
            }
        }
        .overlay {
            surface.stroke(LinearGradient(colors: [.clear, .white.opacity(0.45), .clear],
                                          startPoint: .leading, endPoint: .trailing), lineWidth: 0.8)
                .opacity(Double(join * (1 - absorbed)))
        }
        .opacity(Double(blend * (1 - absorbed)))
    }
}

// Two tangent curves join the lower lobe to the island. Their endpoints
// coincide before contact and widen as the photograph is absorbed.
private struct IslandSurface: Shape {
    let gap: CGFloat
    let rx: CGFloat
    let ry: CGFloat
    let join: CGFloat

    func path(in rect: CGRect) -> Path {
        let x = rect.midX
        let y = rect.midY + gap
        var path = Path()
        path.addEllipse(in: CGRect(x: x - rx, y: y - ry, width: 2 * rx, height: 2 * ry))
        guard join > 0 else { return path }
        let shoulder = rx * 0.86 * join
        let contactY = y - ry * sqrt(max(0, 1 - (shoulder / rx) * (shoulder / rx)))
        let lipY = contactY + (rect.midY - 3 - contactY) * join
        let lip = shoulder + 22 * join
        let neck = shoulder * (0.32 + 0.48 * join)
        path.move(to: CGPoint(x: x - lip, y: lipY))
        path.addLine(to: CGPoint(x: x + lip, y: lipY))
        path.addCurve(to: CGPoint(x: x + shoulder, y: contactY),
                      control1: CGPoint(x: x + neck, y: lipY),
                      control2: CGPoint(x: x + neck, y: contactY - (contactY - lipY) * 0.28))
        path.addLine(to: CGPoint(x: x - shoulder, y: contactY))
        path.addCurve(to: CGPoint(x: x - lip, y: lipY),
                      control1: CGPoint(x: x - neck, y: contactY - (contactY - lipY) * 0.28),
                      control2: CGPoint(x: x - neck, y: lipY))
        path.closeSubpath()
        return path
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
