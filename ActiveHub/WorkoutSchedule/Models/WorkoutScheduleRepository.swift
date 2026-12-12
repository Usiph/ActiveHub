import Foundation

/// Where the weekly plan and the finished sessions are stored.
/// FirestoreWorkoutRepository is the real one; LocalWorkoutScheduleRepository keeps
/// everything on the phone when Firebase can't be reached, and for previews.
protocol WorkoutScheduleRepository {
    func loadWorkouts() async throws -> [PlannedWorkout]
    func saveWorkout(_ workout: PlannedWorkout) async throws
    func deleteWorkout(_ workout: PlannedWorkout) async throws

    func loadSessions() async throws -> [WorkoutSession]
    func saveSession(_ session: WorkoutSession) async throws
    func deleteSession(_ session: WorkoutSession) async throws
}

/// Saves the plan and sessions on the device as JSON in UserDefaults.
/// The first launch starts with the sample week and sample history.
final class LocalWorkoutScheduleRepository: WorkoutScheduleRepository {
    private let defaults: UserDefaults
    private let workoutsKey = "workoutSchedule.plannedWorkouts.v1"
    private let sessionsKey = "workoutSchedule.sessions.v1"

    init(defaults: UserDefaults? = nil) {
        self.defaults = defaults ?? .standard
    }

    /// What this phone saved before, if anything. Used to move it to Firebase once.
    func storedWorkouts() -> [PlannedWorkout]? {
        guard let data = defaults.data(forKey: workoutsKey) else { return nil }
        return try? JSONDecoder().decode([PlannedWorkout].self, from: data)
    }

    func storedSessions() -> [WorkoutSession]? {
        guard let data = defaults.data(forKey: sessionsKey) else { return nil }
        return try? JSONDecoder().decode([WorkoutSession].self, from: data)
    }

    // MARK: Plan

    func loadWorkouts() async throws -> [PlannedWorkout] {
        if let stored = storedWorkouts() { return stored }
        let samples = PlannedWorkout.samples
        writeWorkouts(samples)
        return samples
    }

    func saveWorkout(_ workout: PlannedWorkout) async throws {
        var all = try await loadWorkouts()
        if let index = all.firstIndex(where: { $0.id == workout.id }) {
            all[index] = workout
        } else {
            all.append(workout)
        }
        writeWorkouts(all)
    }

    func deleteWorkout(_ workout: PlannedWorkout) async throws {
        var all = try await loadWorkouts()
        all.removeAll { $0.id == workout.id }
        writeWorkouts(all)
    }

    // MARK: Sessions

    func loadSessions() async throws -> [WorkoutSession] {
        if let stored = storedSessions() { return stored }
        let samples = WorkoutSession.samples(for: try await loadWorkouts(), today: Date(),
                                             calendar: ScheduleCalendar.calendar)
        writeSessions(samples)
        return samples
    }

    func saveSession(_ session: WorkoutSession) async throws {
        var all = try await loadSessions()
        if let index = all.firstIndex(where: { $0.id == session.id }) {
            all[index] = session
        } else {
            all.append(session)
        }
        writeSessions(all)
    }

    func deleteSession(_ session: WorkoutSession) async throws {
        var all = try await loadSessions()
        all.removeAll { $0.id == session.id }
        writeSessions(all)
    }

    // MARK: Writing

    private func writeWorkouts(_ workouts: [PlannedWorkout]) {
        guard let data = try? JSONEncoder().encode(workouts) else { return }
        defaults.set(data, forKey: workoutsKey)
    }

    private func writeSessions(_ sessions: [WorkoutSession]) {
        guard let data = try? JSONEncoder().encode(sessions) else { return }
        defaults.set(data, forKey: sessionsKey)
    }
}
