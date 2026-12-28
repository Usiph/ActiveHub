import Foundation

/// A finished workout, saved when the member taps "Finish workout".
struct WorkoutSession: Identifiable, Codable, Hashable {
    var id = UUID()
    var plannedWorkoutID: UUID?
    var name: String
    var type: WorkoutType
    var startedAt: Date
    var durationSeconds: Int
    var calories: Int
    var exercises: [LoggedExercise]

    var durationMinutes: Int {
        max(1, Int((Double(durationSeconds) / 60).rounded()))
    }

    /// Sets ticked as done (a finished cardio exercise counts as one).
    var completedSets: Int {
        exercises.reduce(0) { $0 + $1.completedSetCount }
    }
}

/// Rough calorie estimate: MET value × body weight × hours.
/// Uses 70 kg until the member's weight from their profile is available.
enum CalorieEstimator {
    static let bodyWeightKg = 70.0

    static func calories(for type: WorkoutType, seconds: Int) -> Int {
        let met: Double
        switch type {
        case .strength: met = 6.5
        case .cardio: met = 8.5
        case .yoga: met = 3.0
        case .other: met = 4.5
        }
        return Int((met * bodyWeightKg * Double(seconds) / 3600).rounded())
    }
}

// MARK: - Sample history (first launch only)

extension WorkoutSession {
    /// Past sessions for the last four weeks, following the sample plan,
    /// with a few days skipped so the weekly chart has some variety.
    static func samples(for plan: [PlannedWorkout], today: Date, calendar: Calendar) -> [WorkoutSession] {
        var result: [WorkoutSession] = []
        let startOfToday = calendar.startOfDay(for: today)

        for daysAgo in 1...27 where daysAgo % 5 != 3 {
            guard let day = calendar.date(byAdding: .day, value: -daysAgo, to: startOfToday) else { continue }
            let weekday = Weekday(date: day, calendar: calendar)

            for planned in plan where planned.weekday == weekday {
                guard let start = calendar.date(bySettingHour: planned.hour, minute: planned.minute,
                                                second: 0, of: day) else { continue }
                let seconds = planned.durationMinutes * 60
                result.append(WorkoutSession(
                    plannedWorkoutID: planned.id,
                    name: planned.name,
                    type: planned.type,
                    startedAt: start,
                    durationSeconds: seconds,
                    calories: CalorieEstimator.calories(for: planned.type, seconds: seconds),
                    exercises: planned.exercises.map { sampleLog(for: $0) }
                ))
            }
        }
        return result
    }

    /// Weights and reps from the Session details screens in the design.
    private static let sampleSets: [String: [(Double, Int)]] = [
        "squats": [(60, 8), (70, 8), (70, 8), (70, 6)],
        "deadlift": [(80, 5), (90, 5), (90, 5)],
        "leg-press": [(120, 12), (130, 12), (130, 10)],
        "bench-press": [(50, 10), (50, 10), (55, 8), (60, 8)],
        "barbell-row": [(60, 8), (65, 6), (65, 8)],
        "shoulder-press": [(30, 10), (30, 10), (32, 8)]
    ]

    private static func sampleLog(for planned: PlannedExercise) -> LoggedExercise {
        var log = LoggedExercise(planned: planned)
        if log.usesSets {
            let pattern = sampleSets[planned.libraryID]
                ?? Array(repeating: (40.0, planned.reps ?? 10), count: planned.sets ?? 3)
            log.sets = pattern.map { LoggedSet(weightKg: $0.0, reps: $0.1, isDone: true) }
        } else {
            log.isDone = true
        }
        return log
    }
}
