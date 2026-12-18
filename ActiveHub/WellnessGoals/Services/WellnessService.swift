import Foundation
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore

// Firestore names for Feature 6
// users/uid/wellness/goals            -> the user's goals
// users/uid/wellnessDays/2026-12-11   -> one document per day
// users/uid/weights/2026-12-11         -> one weigh-in per day
enum WellnessCollections {
    static let wellness = "wellness"
    static let goalsDocument = "goals"
    static let days = "wellnessDays"
    static let weights = "weights"
}

// talks to Firestore, so the view model doesn't need to know how the data is saved
final class WellnessService {

    // false in Xcode previews, so they keep the sample data
    var isAvailable: Bool {
        let isPreview = ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
        return FirebaseApp.app() != nil && !isPreview
    }

    // the current user's document: users/uid
    private var userRef: DocumentReference {
        // until the login (Feature 1) is ready we use a demo user
        let uid = Auth.auth().currentUser?.uid ?? "demo-user"
        return Firestore.firestore().collection(Collections.users).document(uid)
    }

    private var goalsRef: DocumentReference {
        userRef.collection(WellnessCollections.wellness).document(WellnessCollections.goalsDocument)
    }

    private var daysRef: CollectionReference {
        userRef.collection(WellnessCollections.days)
    }

    private var weightsRef: CollectionReference {
        userRef.collection(WellnessCollections.weights)
    }

    // MARK: - Goals

    func loadGoals() async throws -> WellnessGoals? {
        let snapshot = try await goalsRef.getDocument()
        guard let data = snapshot.data() else { return nil }
        return WellnessGoals(document: data)
    }

    func saveGoals(_ goals: WellnessGoals) async throws {
        try await goalsRef.setData(goals.document)
    }

    // MARK: - Days

    func loadToday() async throws -> DailyWellness? {
        let snapshot = try await daysRef.document(dayID(for: .now)).getDocument()
        guard let data = snapshot.data() else { return nil }
        return DailyWellness(document: data)
    }

    // the last day that was saved, so a new day can keep the weight
    func loadLatestDay() async throws -> DailyWellness? {
        let snapshot = try await daysRef
            .order(by: "date", descending: true)
            .limit(to: 1)
            .getDocuments()
        guard let data = snapshot.documents.first?.data() else { return nil }
        return DailyWellness(document: data)
    }

    // the last few saved days with their date names ("2026-12-18"), newest first, for the streak
    func loadRecentDays(limit: Int = 30) async throws -> [String: DailyWellness] {
        let snapshot = try await daysRef
            .order(by: "date", descending: true)
            .limit(to: limit)
            .getDocuments()
        var days: [String: DailyWellness] = [:]
        for document in snapshot.documents {
            if let day = DailyWellness(document: document.data()) {
                days[document.documentID] = day
            }
        }
        return days
    }

    func saveToday(_ day: DailyWellness) async throws {
        var data = day.document
        data["date"] = Timestamp(date: .now)   // used to find the latest day
        try await daysRef.document(dayID(for: .now)).setData(data)
    }

    // MARK: - Weights

    // true if there is already a weigh-in on that day
    func hasWeight(on date: Date) async throws -> Bool {
        try await weightsRef.document(dayID(for: date)).getDocument().exists
    }

    func saveWeight(_ entry: WeightEntry) async throws {
        try await weightsRef.document(dayID(for: entry.date)).setData(entry.document)
    }

    // all weigh-ins, oldest first (for the chart)
    func loadWeights() async throws -> [WeightEntry] {
        let snapshot = try await weightsRef.order(by: "date").getDocuments()
        return snapshot.documents.compactMap { WeightEntry(document: $0.data()) }
    }

    func deleteWeight(on date: Date) async throws {
        try await weightsRef.document(dayID(for: date)).delete()
    }

    // MARK: - Profile (Feature 1)

    // the user's profile from sign up, it has the weight and goal weight
    func loadProfile() async throws -> AppUser? {
        guard let uid = Auth.auth().currentUser?.uid else { return nil }
        return try await UserService.loadUser(id: uid)
    }

    // keep the profile in step when the weight or goal weight changes here
    func updateProfile(_ fields: [String: Any]) async throws {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        try await UserService.updateFields(id: uid, fields)
    }

    // MARK: - Helpers

    // the document name for a day, like "2026-12-11"
    func dayID(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
