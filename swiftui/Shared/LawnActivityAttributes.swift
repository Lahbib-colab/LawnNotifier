import Foundation
import ActivityKit

/// Partagé entre l'app et l'extension (Dynamic Island / écran verrouillé).
struct LawnActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var startDate: Date
        var temp: Int
        var symbol: String
    }
    var city: String
}
