import SwiftUI

/// Short, cancellable one-shot effects. No timers in scrolling lists.
/// Exported reports and Reduce Motion render the final values immediately.
private struct StudioEntrance: ViewModifier {
    let enabled: Bool
    let index: Int
    let style: StudioEntranceStyle
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var visible = false
    private var shown: Bool { visible || !enabled || reduced }

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(x: shown ? 0 : style.x, y: shown ? 0 : style.y)
            .scaleEffect(shown ? 1 : style.scale, anchor: .center)
            .task(id: enabled && !reduced) {
                guard enabled, !reduced, !visible else { return }
                let delay = UInt64(min(7, max(0, index))) * 48_000_000
                do { try await Task.sleep(nanoseconds: delay + 16_000_000) } catch { return }
                guard !Task.isCancelled else { return }
                withAnimation(style.animation) { visible = true }
            }
    }
}

enum StudioEntranceStyle {
    case rise, slide, focus, calm
    var x: CGFloat { self == .slide ? -12 : 0 }
    var y: CGFloat { self == .rise ? 14 : self == .focus ? 6 : 0 }
    var scale: CGFloat { self == .focus ? 0.965 : 1 }
    var animation: Animation {
        switch self {
        case .rise: return .spring(response: 0.46, dampingFraction: 0.86)
        case .slide: return .easeOut(duration: 0.34)
        case .focus: return .spring(response: 0.5, dampingFraction: 0.79)
        case .calm: return .easeInOut(duration: 0.28)
        }
    }
}

extension View {
    func studioEntrance(_ index: Int = 0, style: StudioEntranceStyle = .rise, enabled: Bool = true) -> some View {
        modifier(StudioEntrance(enabled: enabled, index: index, style: style))
    }
}

/// Animated amount between zero and a measured share. No repeated animation when idle.
struct StudioShareBar: View {
    let fraction: Double
    var tint: Color = Theme.gold
    var enabled = true
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var progress = 0.0
    private var target: Double { fraction.isFinite ? min(1,max(0,fraction)) : 0 }
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(tint.opacity(0.13))
                Capsule().fill(tint.gradient)
                    .frame(width: geo.size.width * CGFloat(reduced || !enabled ? target : progress))
            }
        }
        .frame(height: 6)
        .accessibilityLabel("Доля")
        .accessibilityValue(target.formatted(.percent.precision(.fractionLength(1))))
        .task(id: target) {
            guard enabled, !reduced else { progress = target; return }
            do { try await Task.sleep(nanoseconds: 45_000_000) } catch { return }
            withAnimation(.easeOut(duration: 0.65)) { progress = target }
        }
    }
}

/// Stable zero-inclusive scale prevents bars from growing merely because axes resize.
enum StudioChartDomain {
    static func range(_ values: [Double]) -> ClosedRange<Double> {
        let finite = values.filter(\.isFinite)
        let lower = min(0, finite.min() ?? 0)
        let upper = max(0, finite.max() ?? 0)
        return (lower < 0 ? lower * 1.08 : 0)...(upper > 0 ? upper * 1.08 : (lower == 0 ? 1 : 0))
    }
}

/// One-shot animation of each bar, staggered across an animatable scalar.
/// The actual final chart and its scale remain independent of animation.
struct StudioBarGrowth: AnimatableModifier {
    var progress: Double
    var horizontal: Bool
    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }
    func body(content: Content) -> some View {
        content
            .mask(alignment: horizontal ? .leading : .bottom) {
                Rectangle().scaleEffect(x: horizontal ? CGFloat(progress) : 1, y: horizontal ? 1 : CGFloat(progress), anchor: horizontal ? .leading : .bottom)
            }
    }
}

/// Each navigation tab has its own restrained finite motion signature.
struct StudioTabIcon: View {
    let tab: AppTab
    let active: Bool
    let trigger: Int
    @Environment(\.accessibilityReduceMotion) private var reduced
    struct Pose {
        var scale: Double = 1
        var rotation: Double = 0
        var lift: Double = 0
    }
    var body: some View {
        if reduced {
            icon
        } else {
            icon
                .keyframeAnimator(initialValue: Pose(), trigger: trigger) { image, pose in
                    image
                        .scaleEffect(pose.scale)
                        .rotationEffect(.degrees(pose.rotation))
                        .offset(y: pose.lift)
                } keyframes: { _ in
                    KeyframeTrack(\.scale) {
                        CubicKeyframe(tab == .profile ? 0.83 : 1.17, duration: 0.13)
                        SpringKeyframe(1, duration: 0.39, spring: .snappy)
                    }
                    KeyframeTrack(\.rotation) {
                        CubicKeyframe(tab == .tips ? -12 : tab == .profile ? 9 : 0, duration: 0.16)
                        SpringKeyframe(0, duration: 0.36, spring: .snappy)
                    }
                    KeyframeTrack(\.lift) {
                        CubicKeyframe(tab == .home ? -5 : tab == .reports ? -3 : 0, duration: 0.15)
                        SpringKeyframe(0, duration: 0.37, spring: .snappy)
                    }
                }
        }
    }
    private var icon: some View {
        Image(systemName: active ? tab.activeIcon : tab.icon)
            .font(.system(size: 19, weight: .semibold))
            .contentTransition(.symbolEffect(.replace))
            .frame(width: 28, height: 24)
    }
}
