import Foundation

/// Category used by the filter chips in the exercise library.
enum ExerciseCategory: String, Codable, CaseIterable, Identifiable {
    case chest = "Chest"
    case back = "Back"
    case legs = "Legs"
    case shoulders = "Shoulders"
    case cardio = "Cardio"
    case yoga = "Yoga"

    var id: String { rawValue }
}

/// An exercise the member can pick from the exercise library.
struct LibraryExercise: Identifiable, Codable, Hashable {
    let id: String
    let name: String
    let category: ExerciseCategory
    let type: WorkoutType
    let defaultSets: Int?
    let defaultReps: Int?
    let defaultDistanceKm: Double?
    let defaultMinutes: Int?

    /// "Chest · Strength", "Cardio · Distance and time", ...
    var subtitle: String {
        switch type {
        case .cardio: return "Cardio · Distance and time"
        case .yoga: return "Yoga · Mobility"
        default: return "\(category.rawValue) · \(type.rawValue)"
        }
    }

    static func find(_ id: String) -> LibraryExercise? {
        catalog.first { $0.id == id }
    }
}

// MARK: - Catalog

extension LibraryExercise {
    static let catalog: [LibraryExercise] = [
        strength("bench-press", "Bench press", .chest, sets: 4, reps: 8),
        strength("push-ups", "Push-ups", .chest, sets: 3, reps: 15),
        strength("incline-press", "Incline dumbbell press", .chest, sets: 3, reps: 10),
        strength("barbell-row", "Barbell row", .back, sets: 4, reps: 10),
        strength("deadlift", "Deadlift", .back, sets: 3, reps: 5),
        strength("lat-pulldown", "Lat pulldown", .back, sets: 3, reps: 10),
        strength("shoulder-press", "Shoulder press", .shoulders, sets: 3, reps: 10),
        strength("lateral-raise", "Lateral raise", .shoulders, sets: 3, reps: 12),
        strength("squats", "Squats", .legs, sets: 4, reps: 8),
        strength("leg-press", "Leg press", .legs, sets: 3, reps: 12),
        strength("lunges", "Lunges", .legs, sets: 3, reps: 10),
        cardio("treadmill-run", "Treadmill run", km: 1.2, minutes: 8),
        cardio("easy-running", "Easy running", km: 5, minutes: 30),
        cardio("cycling", "Cycling", km: 10, minutes: 30),
        cardio("rowing-machine", "Rowing machine", km: 2, minutes: 10),
        cardio("jump-rope", "Jump rope", km: nil, minutes: 10),
        yoga("sun-salutation", "Sun salutation", minutes: 10),
        yoga("yoga-flow", "Yoga flow", minutes: 20),
        yoga("stretching", "Full body stretch", minutes: 10)
    ]

    private static func strength(_ id: String, _ name: String, _ category: ExerciseCategory,
                                 sets: Int, reps: Int) -> LibraryExercise {
        LibraryExercise(id: id, name: name, category: category, type: .strength,
                        defaultSets: sets, defaultReps: reps,
                        defaultDistanceKm: nil, defaultMinutes: nil)
    }

    private static func cardio(_ id: String, _ name: String, km: Double?, minutes: Int) -> LibraryExercise {
        LibraryExercise(id: id, name: name, category: .cardio, type: .cardio,
                        defaultSets: nil, defaultReps: nil,
                        defaultDistanceKm: km, defaultMinutes: minutes)
    }

    private static func yoga(_ id: String, _ name: String, minutes: Int) -> LibraryExercise {
        LibraryExercise(id: id, name: name, category: .yoga, type: .yoga,
                        defaultSets: nil, defaultReps: nil,
                        defaultDistanceKm: nil, defaultMinutes: minutes)
    }
}
