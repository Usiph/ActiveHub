import FirebaseAuth
import FirebaseCore
import FirebaseFirestore
import Foundation

/// Saves the plan and sessions in Firestore:
///   users/uid/plannedWorkouts/workoutId
///   users/uid/workoutSessions/sessionId
///   users/uid/workoutPresets/presetId
/// Each document id is the item's UUID. Dates are saved as Firestore Timestamps,
/// so other features can query sessions by date.
final class FirestoreWorkoutRepository: WorkoutScheduleRepository {
    enum ConnectionError: LocalizedError {
        case firebaseNotConfigured

        var errorDescription: String? {
            "Firebase is not set up in this run of the app."
        }
    }

    let userID: String
    private let db: Firestore

    private init(userID: String) {
        self.userID = userID
        self.db = Firestore.firestore()
    }

    /// Uses the signed-in member. Until the login screen (Feature 1) is merged,
    /// it signs in anonymously so the data still has a user to belong to.
    static func connect() async throws -> FirestoreWorkoutRepository {
        guard FirebaseApp.app() != nil else { throw ConnectionError.firebaseNotConfigured }

        if let user = Auth.auth().currentUser {
            return FirestoreWorkoutRepository(userID: user.uid)
        }
        let result = try await Auth.auth().signInAnonymously()
        return FirestoreWorkoutRepository(userID: result.user.uid)
    }

    // MARK: Paths

    private var userDocument: DocumentReference {
        db.collection(Collections.users).document(userID)
    }

    private var workoutsCollection: CollectionReference {
        userDocument.collection(WorkoutCollections.plannedWorkouts)
    }

    private var sessionsCollection: CollectionReference {
        userDocument.collection(WorkoutCollections.workoutSessions)
    }

    private var presetsCollection: CollectionReference {
        userDocument.collection(WorkoutCollections.workoutPresets)
    }

    // MARK: Plan

    func loadWorkouts() async throws -> [PlannedWorkout] {
        let snapshot = try await workoutsCollection.getDocuments()
        return snapshot.documents.compactMap { try? $0.data(as: PlannedWorkout.self) }
    }

    func saveWorkout(_ workout: PlannedWorkout) async throws {
        let data = try Firestore.Encoder().encode(workout)
        try await workoutsCollection.document(workout.id.uuidString).setData(data)
    }

    func deleteWorkout(_ workout: PlannedWorkout) async throws {
        try await workoutsCollection.document(workout.id.uuidString).delete()
    }

    // MARK: Sessions

    func loadSessions() async throws -> [WorkoutSession] {
        let snapshot = try await sessionsCollection.getDocuments()
        return snapshot.documents.compactMap { try? $0.data(as: WorkoutSession.self) }
    }

    func saveSession(_ session: WorkoutSession) async throws {
        let data = try Firestore.Encoder().encode(session)
        try await sessionsCollection.document(session.id.uuidString).setData(data)
    }

    func deleteSession(_ session: WorkoutSession) async throws {
        try await sessionsCollection.document(session.id.uuidString).delete()
    }

    // MARK: Presets

    func loadPresets() async throws -> [WorkoutPreset] {
        let snapshot = try await presetsCollection.getDocuments()
        return snapshot.documents.compactMap { try? $0.data(as: WorkoutPreset.self) }
    }

    func savePreset(_ preset: WorkoutPreset) async throws {
        let data = try Firestore.Encoder().encode(preset)
        try await presetsCollection.document(preset.id.uuidString).setData(data)
    }

    func deletePreset(_ preset: WorkoutPreset) async throws {
        try await presetsCollection.document(preset.id.uuidString).delete()
    }

    // MARK: First upload

    /// Uploads a whole plan and history in one batch (used the first time an account connects).
    func uploadAll(workouts: [PlannedWorkout], sessions: [WorkoutSession]) async throws {
        let batch = db.batch()
        for workout in workouts {
            batch.setData(try Firestore.Encoder().encode(workout),
                          forDocument: workoutsCollection.document(workout.id.uuidString))
        }
        for session in sessions {
            batch.setData(try Firestore.Encoder().encode(session),
                          forDocument: sessionsCollection.document(session.id.uuidString))
        }
        try await batch.commit()
    }
}
