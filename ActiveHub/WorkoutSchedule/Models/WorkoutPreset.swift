import Foundation

/// A saved workout setup (type, duration and exercises) that can be reused
/// when planning, so the member doesn't have to build the same workout again.
struct WorkoutPreset: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var type: WorkoutType
    var durationMinutes: Int
    var exercises: [PlannedExercise]
    var createdAt = Date()

    /// "Strength · 45 min · 3 exercises"
    var detailText: String {
        let count = exercises.count
        let exerciseText = count == 1 ? "1 exercise" : "\(count) exercises"
        return "\(type.rawValue) · \(durationMinutes) min · \(exerciseText)"
    }

    /// "Bench press · Barbell row · Shoulder press"
    var exerciseSummary: String {
        exercises.map { $0.name }.joined(separator: " · ")
    }

    /// Copies of the exercises with new ids, so a workout made from the preset
    /// can be edited without changing the preset.
    func freshExercises() -> [PlannedExercise] {
        exercises.map { exercise -> PlannedExercise in
            var copy = exercise
            copy.id = UUID()
            return copy
        }
    }
}
