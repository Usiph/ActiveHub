import Foundation

/// An exercise inside a planned workout, with its own sets/reps or distance/time.
struct PlannedExercise: Identifiable, Codable, Hashable {
    var id = UUID()
    var libraryID: String
    var name: String
    var type: WorkoutType
    var sets: Int?
    var reps: Int?
    var distanceKm: Double?
    var minutes: Int?

    init(libraryExercise: LibraryExercise) {
        libraryID = libraryExercise.id
        name = libraryExercise.name
        type = libraryExercise.type
        sets = libraryExercise.defaultSets
        reps = libraryExercise.defaultReps
        distanceKm = libraryExercise.defaultDistanceKm
        minutes = libraryExercise.defaultMinutes
    }

    /// "4 sets · 8 reps" or "5 km · 30 min"
    var summary: String {
        if let sets, let reps {
            return "\(sets) sets · \(reps) reps"
        }
        var parts: [String] = []
        if let distanceKm { parts.append("\(Self.formatKm(distanceKm)) km") }
        if let minutes { parts.append("\(minutes) min") }
        return parts.isEmpty ? type.rawValue : parts.joined(separator: " · ")
    }

    static func formatKm(_ value: Double) -> String {
        value == value.rounded() ? String(Int(value)) : String(format: "%.1f", value)
    }
}
