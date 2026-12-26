import ActivityKit
import WidgetKit
import SwiftUI

@main struct RailWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for:Journey.self) { c in
            VStack(alignment:.leading,spacing:9) {
                Label(c.attributes.title,systemImage:"tram.fill").font(.caption).lineLimit(1)
                Text(c.state.station).font(.headline)
                HStack {
                    Text(c.isStale ? "Нет обновлений":c.state.speed+" км/ч")
                    Spacer()
                    Text(c.state.left)
                    if !c.isStale {Text("≈ "+c.state.eta)}
                }.monospacedDigit()
                ProgressView(value:c.state.progress).tint(.red)
            }.padding()
        } dynamicIsland: { c in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {Image(systemName:"tram.fill").foregroundStyle(.red)}
                DynamicIslandExpandedRegion(.center) {Text(c.state.station).lineLimit(1)}
                DynamicIslandExpandedRegion(.trailing) {Text(c.isStale ? "—":c.state.speed)}
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {Text(c.state.left);ProgressView(value:c.state.progress).tint(.red);Text(c.isStale ? "—":c.state.eta)}
                }
            } compactLeading: {Image(systemName:"tram.fill").foregroundStyle(.red)}
              compactTrailing: {Text(c.isStale ? "—":c.state.speed)}
              minimal: {Image(systemName:"tram.fill")}
        }
    }
}
