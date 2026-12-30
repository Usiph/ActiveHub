import Foundation

/// One set logged during a workout.
struct LoggedSet: Identifiable, Codable, Hashable {
    var id = UUID()
    var weightKg: Double
    var reps: Int
    var isDone = false
}

/// An exercise as it was done in a session. Strength exercises have sets;
/// cardio, yoga and other exercises have a distance and/or time instead.
struct LoggedExercise: Identifiable, Codable, Hashable {
    var id = UUID()
    var libraryID: String
    var name: String
    var type: WorkoutType
    var sets: [LoggedSet] = []
    var distanceKm: Double?
    var minutes: Int?
    var isDone = false

    var usesSets: Bool { type == .strength }

    /// Starts the log from the plan: the planned number of sets with the planned reps.
    init(planned: PlannedExercise) {
        libraryID = planned.libraryID
        name = planned.name
        type = planned.type
        if planned.type == .strength {
            let count = max(1, planned.sets ?? 3)
            sets = (0..<count).map { _ in LoggedSet(weightKg: 0, reps: planned.reps ?? 10) }
        } else {
            distanceKm = planned.distanceKm
            minutes = planned.minutes
        }
    }

    init(libraryExercise: LibraryExercise) {
        self.init(planned: PlannedExercise(libraryExercise: libraryExercise))
    }

    /// A cardio or yoga exercise counts as one "set" when it is ticked.
    var completedSetCount: Int {
        usesSets ? sets.filter { $0.isDone }.count : (isDone ? 1 : 0)
    }

    var totalSetCount: Int {
        usesSets ? sets.count : 1
    }

    /// A copy with only the finished work, or nil if nothing was finished.
    func keepingCompletedWork() -> LoggedExercise? {
        var copy = self
        if usesSets {
            copy.sets = sets.filter { $0.isDone }
            return copy.sets.isEmpty ? nil : copy
        }
        return isDone ? copy : nil
    }

    /// "6:00 /km"
    var paceText: String? {
        guard let distanceKm, distanceKm > 0, let minutes, minutes > 0 else { return nil }
        let secondsPerKm = Int((Double(minutes * 60) / distanceKm).rounded())
        return String(format: "%d:%02d /km", secondsPerKm / 60, secondsPerKm % 60)
    }

    static func weightText(_ kg: Double) -> String {
        kg == kg.rounded() ? String(Int(kg)) : String(format: "%.1f", kg)
    }
}
