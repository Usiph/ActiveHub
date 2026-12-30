import Foundation

/// The kind of workout. Matches the type chips on the "Plan a workout" screen.
enum WorkoutType: String, Codable, CaseIterable, Identifiable {
    case strength = "Strength"
    case cardio = "Cardio"
    case yoga = "Yoga"
    case other = "Other"

    var id: String { rawValue }
}
