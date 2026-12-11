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

    // the rule's name, like "water", so it stays the same every time the rules run
    // (this way we remember which ones were added or hidden)
    let id: String
    var kind: Kind
    var title: String
    var detail: String
    var reason: String        // shown in "Why these suggestions?"
    var buttonTitle: String
    var isAdded = false       // true after the user taps the button
}
