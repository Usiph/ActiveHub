import Foundation

struct Recommendation: Identifiable {
    // the 3 types of suggestions
    enum Kind {
        case workout, meal, tip
    }

    let id = UUID()
    var kind: Kind
    var title: String
    var detail: String
    var isAdded = false   // true after the user taps the button
}
