import SwiftUI

// Compatibility for remaining static layout branches. Seasonal rendering and
// server activation were removed; these values cannot enable an event.
enum Vice {
    static let available = false, on = false, generic = false
    static let title = "", description = "", offKey = "vice_off"
    static var pink: Color { Theme.a1 }
    static var orange: Color { Theme.a2 }
    static var sun: Color { Theme.a1 }
    static var teal: Color { Theme.a2 }
    static var night: Color { Theme.bg }
    static var violet: Color { Theme.a1 }
    static var outGrad: LinearGradient { LinearGradient(colors: [pink, orange], startPoint: .topLeading, endPoint: .bottomTrailing) }
    static func color(_ key: String, _ fallback: UInt32) -> Color { Color(hex: fallback) }
}
final class ViceState: ObservableObject {
    static let shared = ViceState()
    var off: Bool { get { true } set {} }
    @MainActor var on: Bool { false }
}
struct EventArt: View { let slot: String; var body: some View { EmptyView() } }
struct ViceSky: View { var height: CGFloat = 250; var body: some View { EmptyView() } }
struct ViceNightWall: View { var body: some View { EmptyView() } }
struct VicePalmArt: View { var body: some View { EmptyView() } }
struct ViceStars: View { let n: Int; var body: some View { EmptyView() } }
struct ViceCallSunset: View { var body: some View { EmptyView() } }
struct VicePlaque: View { let text: String; var body: some View { Text(text).font(.caption) } }
struct ViceIntro: View { var onDone: () -> Void; var body: some View { Color.clear.onAppear(perform: onDone) } }
extension Text {
    func viceTitle(_ size: CGFloat) -> Text { self.font(.system(size: size, weight: .semibold)) }
}
