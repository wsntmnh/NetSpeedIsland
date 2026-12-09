import Foundation
import ActivityKit

/// Live Activity 的数据契约。App 与 Widget 扩展共用同一份定义。
struct SpeedAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var downText: String
        var upText: String
        var downCompact: String
        var upCompact: String
        var sessionDownText: String
        var sessionUpText: String
        var updatedAt: Date
    }

    var startedAt: Date
}
