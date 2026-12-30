import Foundation

/// A workout on the weekly plan. It repeats every week on the same day and time.
struct PlannedWorkout: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var weekday: Weekday
    var hour: Int
    var minute: Int = 0
    var type: WorkoutType
    var durationMinutes: Int
    var remindMe: Bool
    var repeatsWeekly: Bool = true
    var exercises: [PlannedExercise]

    /// "18:00"
    var timeText: String { String(format: "%02d:%02d", hour, minute) }

    /// "Squats · Deadlift · Leg press"
    var exerciseSummary: String {
        exercises.map(\.name).joined(separator: " · ")
    }

    /// Minutes since midnight, for sorting a day's workouts.
    var startMinute: Int { hour * 60 + minute }
}

// MARK: - Sample week (matches the design)

extension PlannedWorkout {
    static var samples: [PlannedWorkout] {
        let lower = exercises("squats", "deadlift", "leg-press")
        let upper = exercises("bench-press", "barbell-row", "shoulder-press")
        let run = exercises("easy-running")

        return [
            PlannedWorkout(name: "Lower body", weekday: .sunday, hour: 18, type: .strength,
                           durationMinutes: 40, remindMe: true, exercises: lower),
            PlannedWorkout(name: "Upper body", weekday: .monday, hour: 18, type: .strength,
                           durationMinutes: 45, remindMe: true, exercises: upper),
            PlannedWorkout(name: "Lower body", weekday: .tuesday, hour: 18, type: .strength,
                           durationMinutes: 40, remindMe: true, exercises: lower),
            PlannedWorkout(name: "Easy run", weekday: .wednesday, hour: 18, type: .cardio,
                           durationMinutes: 30, remindMe: true, exercises: run),
            PlannedWorkout(name: "Lower body", weekday: .thursday, hour: 18, type: .strength,
                           durationMinutes: 40, remindMe: true, exercises: lower),
            PlannedWorkout(name: "Upper body", weekday: .friday, hour: 18, type: .strength,
                           durationMinutes: 45, remindMe: true, exercises: upper),
            PlannedWorkout(name: "Easy run", weekday: .saturday, hour: 18, type: .cardio,
                           durationMinutes: 30, remindMe: true, exercises: run)
        ]
    }

    private static func exercises(_ ids: String...) -> [PlannedExercise] {
        ids.compactMap { LibraryExercise.find($0) }
            .map { PlannedExercise(libraryExercise: $0) }    }
}
