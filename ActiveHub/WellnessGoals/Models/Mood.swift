import Foundation

// how the user feels in the daily check-in
enum Mood: String, CaseIterable, Identifiable {
    case great, good, tired, low

    var id: String { rawValue }

    var title: String {
        rawValue.capitalized   // "great" -> "Great"
    }

    // shown in Check-in history
    var icon: String {
        switch self {
        case .great: return "sun.max.fill"
        case .good:  return "face.smiling"
        case .tired: return "moon.zzz.fill"
        case .low:   return "cloud.rain.fill"
        }
    }

    // tired and low count as a hard day, for the summary in Check-in history
    var isHardDay: Bool { self == .tired || self == .low }
}
