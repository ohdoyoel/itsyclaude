import SwiftUI

/// Maps a 0…1+ usage progress value to a color, mirroring ccum's
/// scientific color scheme thresholds (green → yellow → orange → red).
enum UsageColor {
    static func color(for progress: Double) -> Color {
        switch progress {
        case ..<0.50: return Color(red: 0.30, green: 0.78, blue: 0.40) // green
        case ..<0.80: return Color(red: 0.95, green: 0.78, blue: 0.20) // yellow
        case ..<0.95: return Color(red: 0.96, green: 0.55, blue: 0.15) // orange
        case ..<1.00: return Color(red: 0.92, green: 0.32, blue: 0.20) // red
        default:      return Color(red: 0.78, green: 0.10, blue: 0.10) // dark red
        }
    }

    /// SF Symbol that escalates with severity, like ccum's status icons.
    static func symbol(for progress: Double) -> String {
        switch progress {
        case ..<0.50: return "diamond.fill"
        case ..<0.80: return "diamond.fill"
        case ..<0.95: return "exclamationmark.triangle.fill"
        default:      return "exclamationmark.octagon.fill"
        }
    }
}
