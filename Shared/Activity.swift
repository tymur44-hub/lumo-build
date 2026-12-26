import ActivityKit
import Foundation

struct Journey: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var station:String
        var speed:String
        var left:String
        var eta:String
        var progress:Double
    }
    var title:String
}
