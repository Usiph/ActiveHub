import Foundation

/// Where the weekly plan is stored. The view models only talk to this protocol,
/// so a Firestore version can replace the local one later without touching the UI.
protocol WorkoutScheduleRepository {
    func loadWorkouts() -> [PlannedWorkout]
    func saveWorkouts(_ workouts: [PlannedWorkout])
}

/// Saves the plan on the device as JSON in UserDefaults.
/// The first launch starts with the sample week from the design.
final class LocalWorkoutScheduleRepository: WorkoutScheduleRepository {
    private let defaults: UserDefaults
    private let storageKey = "workoutSchedule.plannedWorkouts.v1"

    init(defaults: UserDefaults? = nil) {
        self.defaults = defaults ?? .standard
    }

    func loadWorkouts() -> [PlannedWorkout] {
        guard let data = defaults.data(forKey: storageKey) else {
            return PlannedWorkout.samples
        }
        return (try? JSONDecoder().decode([PlannedWorkout].self, from: data)) ?? PlannedWorkout.samples
    }

    func saveWorkouts(_ workouts: [PlannedWorkout]) {
        guard let data = try? JSONEncoder().encode(workouts) else { return }
        defaults.set(data, forKey: storageKey)
    }
}
