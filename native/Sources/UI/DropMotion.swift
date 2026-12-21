import SwiftUI

/// A single highlight for segmented controls. The label stays sharp while the
/// background travels between segments, even when the titles differ in width.
struct DropPill: View {
    let tint: Color
    var body: some View {
        Capsule().fill(tint)
            .overlay {
                Capsule().strokeBorder(
                    LinearGradient(colors: [.white.opacity(0.52), .white.opacity(0.03), .white.opacity(0.18)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 0.8)
            }
            .allowsHitTesting(false)
    }
}

/// Keep the hit area and gesture coordinates fixed. Only the rendered
/// microphone stretches toward the lock or the cancel direction.
struct RecordingDrop: ViewModifier {
    let held: Bool
    let level: CGFloat
    let dx: CGFloat
    let dy: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduced

    func body(content: Content) -> some View {
        let x = held && !reduced ? min(1, max(0, -dx / 60)) : 0
        let y = held && !reduced ? min(1, max(0, -dy / 120)) : 0
        let pulse: CGFloat = reduced ? 1 : 1 + min(1, max(0, level)) * 0.19
        let press: CGFloat = held && !reduced ? 1.08 : 1
        return content
            .background(alignment: .bottom) {
                if held && !reduced && y > 0 {
                    RecordingTether(progress: y).fill(Theme.a1.opacity(0.72))
                        .frame(width: 55,height: 45 + y * 100).offset(y: -5).allowsHitTesting(false)
                }
            }
            .scaleEffect(x: pulse * press + x * 0.18 - y * 0.06,
                         y: pulse * press + y * 0.22 - x * 0.06)
            .offset(x: -15 * x, y: -74 * y)
            .animation(reduced ? nil : .interactiveSpring(response: 0.13, dampingFraction: 0.86), value: y)
            .animation(reduced ? nil : .interactiveSpring(response: 0.13, dampingFraction: 0.86), value: x)
            .animation(reduced ? nil : .easeOut(duration: 0.09), value: level)
            .animation(reduced ? nil : .interactiveSpring(response: 0.21, dampingFraction: 0.78), value: held)
    }
}

/// Reuse the long-press recognizer for feedback, without adding a drag
/// recognizer that could interfere with editing or sending.
struct SendDrop: ViewModifier {
    let send: () -> Void
    let menu: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var down = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(x: down && !reduced ? 1.07 : 1, y: down && !reduced ? 1.17 : 1)
            .brightness(down ? 0.1 : 0)
            .animation(reduced ? nil : .interactiveSpring(response: down ? 0.14 : 0.26,
                                                           dampingFraction: 0.78), value: down)
            .contentShape(Circle())
            .onTapGesture(perform: send)
            .onLongPressGesture(minimumDuration: 0.4, pressing: { down = $0 }, perform: menu)
            .accessibilityAddTraits(.isButton)
    }
}

/// Continuous bezier neck; the geometry follows the finger without intermediate animations.
struct RecordingTether: Shape {
    var progress: CGFloat
    var animatableData: CGFloat { get { progress } set { progress = newValue } }
    func path(in r: CGRect) -> Path {
        let x = r.midX, top = r.minY + 9, bottom = r.maxY, w: CGFloat = 20
        var p = Path()
        p.move(to: CGPoint(x:x,y:top-8))
        p.addQuadCurve(to: CGPoint(x:x-w,y:top+18),control: CGPoint(x:x-w*1.35,y:top-8))
        p.addQuadCurve(to: CGPoint(x:x-7,y:bottom-19),control: CGPoint(x:x-3,y:r.midY))
        p.addQuadCurve(to: CGPoint(x:x,y:bottom),control: CGPoint(x:x-w,y:bottom))
        p.addQuadCurve(to: CGPoint(x:x+7,y:bottom-19),control: CGPoint(x:x+w,y:bottom))
        p.addQuadCurve(to: CGPoint(x:x+w,y:top+18),control: CGPoint(x:x+3,y:r.midY))
        p.addQuadCurve(to: CGPoint(x:x,y:top-8),control: CGPoint(x:x+w*1.35,y:top-8))
        p.closeSubpath(); return p
    }
}
