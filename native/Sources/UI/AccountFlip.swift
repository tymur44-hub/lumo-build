import SwiftUI
import UIKit
import CoreHaptics

/// Переключение аккаунтов «как страница книги»: снимок старого экрана переворачивается вокруг левого края,
/// под ним уже открыт новый аккаунт.
@MainActor
final class AccountFlip: ObservableObject {
    static let shared = AccountFlip()
    @Published var page: UIImage?
    @Published var angle: Double = 0
    @Published var switching = false
    @Published var lensSize: CGFloat = 0.8
    @Published var lensOpacity: Double = 1
    @Published var targetName = ""
    @Published var targetAvatar: String?
    private var engine: CHHapticEngine?
    private var player: CHHapticAdvancedPatternPlayer?

    /// снимок текущего экрана (до переключения)
    func capture() {
        guard let w = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
            .flatMap({ $0.windows }).first(where: { $0.isKeyWindow }) else { return }
        let r = UIGraphicsImageRenderer(bounds: w.bounds)
        let im = r.image { _ in w.drawHierarchy(in: w.bounds, afterScreenUpdates: false) }
        angle = 0
        page = im
    }

    @Published var fade: Double = 1
    @Published var fading = false

    /// Плавный переход (смена темы): снимок экрана поверх, под ним меняем, снимок растворяется
    func crossfade(_ change: @escaping () -> Void) {
        capture()
        guard page != nil else { change(); return }
        fading = true
        fade = 1
        DispatchQueue.main.async {
            change()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                withAnimation(.easeInOut(duration: 0.55)) { self.fade = 0 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { self.page = nil; self.fading = false; self.fade = 1 }
            }
        }
    }

    func begin(name: String, avatar: String?) {
        capture()
        targetName = name; targetAvatar = avatar
        lensSize = 0.8; lensOpacity = 1; switching = true
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }

    private func expandingHaptic() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred(); return
        }
        do {
            let e = try CHHapticEngine()
            engine = e
            try e.start()
            let event = CHHapticEvent(eventType: .hapticContinuous, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.8),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.32)
            ], relativeTime: 0, duration: 0.60)
            let curve = CHHapticParameterCurve(parameterID: .hapticIntensityControl, controlPoints: [
                .init(relativeTime: 0, value: 0.12), .init(relativeTime: 0.20, value: 0.4),
                .init(relativeTime: 0.40, value: 1), .init(relativeTime: 0.60, value: 0)
            ], relativeTime: 0)
            let pattern = try CHHapticPattern(events: [event], parameterCurves: [curve])
            let p = try e.makeAdvancedPlayer(with: pattern)
            player = p; try p.start(atTime: CHHapticTimeImmediate)
        } catch { UIImpactFeedbackGenerator(style: .soft).impactOccurred() }
    }

    func turn() {
        guard page != nil else { switching = false; return }
        if UIAccessibility.isReduceMotionEnabled { page = nil; switching = false; return }
        expandingHaptic()
        withAnimation(.spring(response: 0.24, dampingFraction: 0.73)) { lensSize = 1.15 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.20) {
            withAnimation(.timingCurve(0.3, 0, 0.2, 1, duration: 0.32)) { self.lensSize = 18 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.51) {
            self.page = nil
            withAnimation(.easeOut(duration: 0.28)) { self.lensOpacity = 0 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.82) {
            self.switching = false; self.lensSize = 0.8; self.lensOpacity = 1
            self.player = nil; self.engine?.stop(completionHandler: nil); self.engine = nil
        }
    }
}

struct AccountFlipOverlay: View {
    @ObservedObject var flip = AccountFlip.shared
    var body: some View {
        if flip.switching {
            GeometryReader { g in
                ZStack {
                    if let im = flip.page { Image(uiImage: im).resizable().ignoresSafeArea() }
                    Circle().fill(.ultraThinMaterial)
                        .overlay(Circle().fill(RadialGradient(colors: [.white.opacity(0.4), Theme.a1.opacity(0.25), Theme.a1.opacity(0.65)], center: .topLeading, startRadius: 0, endRadius: 64)))
                        .overlay(Circle().strokeBorder(.white.opacity(0.5), lineWidth: 1))
                        .overlay {
                            if flip.lensSize < 2 {
                                AvatarView(name: flip.targetName, url: flip.targetAvatar, color: 0, size: 63)
                            }
                        }
                        .frame(width: 82, height: 82)
                        .scaleEffect(flip.lensSize)
                        .position(x: g.size.width / 2, y: g.size.height * 0.50)
                        .opacity(flip.lensOpacity)
                }.clipped()
            }.ignoresSafeArea().allowsHitTesting(true).zIndex(1000)
        } else if let im = flip.page, flip.fading {
            Image(uiImage: im).resizable().ignoresSafeArea().opacity(flip.fade).allowsHitTesting(false).zIndex(1000)
        }
    }
}
