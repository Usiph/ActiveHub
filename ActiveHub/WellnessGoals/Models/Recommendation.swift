import Foundation

struct Recommendation: Identifiable {
    // the 3 types of suggestions
    enum Kind: String, CaseIterable, Identifiable {
        case workout, meal, tip

        var id: String { rawValue }

        var icon: String {
            switch self {
            case .workout: return "dumbbell.fill"
            case .meal:    return "fork.knife"
            case .tip:     return "lightbulb.fill"
            }
        }

        // small label on the card
        var label: String {
            rawValue.uppercased()   // "workout" -> "WORKOUT"
        }

        // used in the filter picker
        var pluralTitle: String {
            switch self {
            case .workout: return "Workouts"
            case .meal:    return "Meals"
            case .tip:     return "Tips"
            }
        }
    }

    // how important the suggestion is, the higher ones show first
    enum Priority: Int, Comparable {
        case low = 1, medium, high

        var label: String {
            switch self {
            case .high:   return "High priority"
            case .medium: return "Medium"
            case .low:    return "Low"
            }
        }

        var icon: String {
            switch self {
            case .high:   return "exclamationmark.circle.fill"
            case .medium: return "arrow.up.circle.fill"
            case .low:    return "minus.circle.fill"
            }
        }

        static func < (lhs: Priority, rhs: Priority) -> Bool {
            lhs.rawValue < rhs.rawValue
        }
    }

    // the rule's name, like "water", so it stays the same every time the rules run
    // (this way we remember which ones were added or hidden)
    let id: String
    var kind: Kind
    var title: String
    var detail: String
    var reason: String        // shown in "Why these suggestions?"
    var buttonTitle: String
    var priority: Priority = .medium
    var isAdded = false       // true after the user taps the button
}
