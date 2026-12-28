import Foundation

// how the user feels in the daily check-in
enum Mood: String, CaseIterable, Identifiable {
    case great, good, tired, low

    var id: String { rawValue }

    var title: String {
        rawValue.capitalized   // "great" -> "Great"
    }
}
