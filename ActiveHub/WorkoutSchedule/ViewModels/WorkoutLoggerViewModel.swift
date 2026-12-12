import Combine
import Foundation
import SwiftUI

/// The active workout: exercises, sets and the timer.
/// Also used to edit a saved session.
@MainActor
final class WorkoutLoggerViewModel: ObservableObject {
    @Published var exercises: [LoggedExercise]

    let name: String
    let type: WorkoutType
    let startedAt: Date
    private let plannedWorkoutID: UUID?
    private let editingSessionID: UUID?
    private let fixedDurationSeconds: Int?

    var isEditing: Bool { editingSessionID != nil }

    /// Start logging a planned workout now.
    init(planned: PlannedWorkout, now: Date = Date()) {
        name = planned.name
        type = planned.type
        startedAt = now
        plannedWorkoutID = planned.id
        editingSessionID = nil
        fixedDurationSeconds = nil
        exercises = planned.exercises.map { LoggedExercise(planned: $0) }
    }

    /// Edit a session that was already saved. The timer does not run.
    init(editing session: WorkoutSession) {
        name = session.name
        type = session.type
        startedAt = session.startedAt
        plannedWorkoutID = session.plannedWorkoutID
        editingSessionID = session.id
        fixedDurationSeconds = session.durationSeconds
        exercises = session.exercises
    }

    // MARK: Stats

    func elapsedSeconds(at date: Date) -> Int {
        fixedDurationSeconds ?? max(0, Int(date.timeIntervalSince(startedAt)))
    }

    func calories(at date: Date) -> Int {
        CalorieEstimator.calories(for: type, seconds: elapsedSeconds(at: date))
    }

    var setsDone: Int {
        exercises.reduce(0) { $0 + $1.completedSetCount }
    }

    var totalSets: Int {
        exercises.reduce(0) { $0 + $1.totalSetCount }
    }

    var canFinish: Bool { setsDone > 0 }

    // MARK: Editing

    /// Adds a set that copies the weight and reps of the last one.
    func addSet(to exerciseID: UUID) {
        guard let index = exercises.firstIndex(where: { $0.id == exerciseID }) else { return }
        let last = exercises[index].sets.last
        exercises[index].sets.append(LoggedSet(weightKg: last?.weightKg ?? 0, reps: last?.reps ?? 10))
    }

    func removeSet(_ setID: UUID, from exerciseID: UUID) {
        guard let index = exercises.firstIndex(where: { $0.id == exerciseID }) else { return }
        exercises[index].sets.removeAll { $0.id == setID }
    }

    func removeExercise(_ exerciseID: UUID) {
        exercises.removeAll { $0.id == exerciseID }
    }

    func addExercises(_ selection: [LibraryExercise]) {
        exercises += selection.map { LoggedExercise(libraryExercise: $0) }
    }

    // MARK: Finish

    /// The session to save, keeping only finished sets. nil if nothing was finished.
    func makeSession(at date: Date) -> WorkoutSession? {
        let finished = exercises.compactMap { $0.keepingCompletedWork() }
        guard !finished.isEmpty else { return nil }
        let seconds = max(60, elapsedSeconds(at: date))
        return WorkoutSession(
            id: editingSessionID ?? UUID(),
            plannedWorkoutID: plannedWorkoutID,
            name: name,
            type: type,
            startedAt: startedAt,
            durationSeconds: seconds,
            calories: CalorieEstimator.calories(for: type, seconds: seconds),
            exercises: finished
        )
    }
}
