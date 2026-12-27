import Foundation
import ActivityKit

/// Atribut Live Activity. Berkas ini dikompilasi ke target aplikasi DAN widget extension.
enum ManeuverStyle {
    static func symbol(for maneuver: String) -> String {
        switch maneuver {
        case "turn-left": return "arrow.turn.up.left"
        case "turn-right": return "arrow.turn.up.right"
        case "sharp-left": return "arrow.down.left"
        case "sharp-right": return "arrow.down.right"
        case "slight-left": return "arrow.up.left"
        case "slight-right": return "arrow.up.right"
        case "uturn": return "arrow.uturn.down"
        case "roundabout": return "arrow.triangle.turn.up.right.circle"
        case "arrive": return "flag.checkered"
        default: return "arrow.up"
        }
    }

    /// Glyph teks yang sama dengan Android (dipakai di judul notifikasi).
    static func glyph(for maneuver: String) -> String {
        switch maneuver {
        case "turn-left": return "↰"
        case "turn-right": return "↱"
        case "sharp-left": return "↙"
        case "sharp-right": return "↘"
        case "slight-left": return "↖"
        case "slight-right": return "↗"
        case "uturn": return "↶"
        case "roundabout": return "⟲"
        case "arrive": return "⚑"
        default: return "↑"
        }
    }
}

struct NavActivityAttributes: ActivityAttributes, Equatable {
    struct ContentState: Codable, Hashable {
        var maneuver: String
        var distanceText: String
        var instruction: String
        var streetName: String
        var etaText: String
        var remainingText: String
        var speedLimit: Int
        var overspeed: Bool
        var offRoute: Bool
    }

    var destination: String
    var vehicle: String
}
