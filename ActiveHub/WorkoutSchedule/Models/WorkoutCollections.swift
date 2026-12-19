import Foundation

// Firestore names for Feature 3 (Saeed). Both live under the member's user document,
// next to the achievements collection in Shared/Models/Collections.swift.
enum WorkoutCollections {
    static let plannedWorkouts = "plannedWorkouts"   // users/uid/plannedWorkouts/workoutId: the weekly plan
    static let workoutSessions = "workoutSessions"   // users/uid/workoutSessions/sessionId: finished workouts
    static let workoutPresets = "workoutPresets"     // users/uid/workoutPresets/presetId: saved workout presets
}
