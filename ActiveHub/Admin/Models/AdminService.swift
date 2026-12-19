import FirebaseFirestore
import Foundation

/// Every Firestore read and write the admin screens make.
/// Screens never call Firestore directly; they go through AdminViewModel, which calls this.
enum AdminService {
    private static var db: Firestore { Firestore.firestore() }

    private static func userRef(_ id: String) -> DocumentReference {
        db.collection(Collections.users).document(id)
    }

    // MARK: Users

    /// All member and coach accounts (admins are left out), sorted by name.
    static func loadUsers() async throws -> [AdminUser] {
        let snapshot = try await db.collection(Collections.users).getDocuments()
        return snapshot.documents
            .compactMap { AdminUser(id: $0.documentID, document: $0.data()) }
            .filter { $0.role != .admin }
            .sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
    }

    /// The user's warnings, suspensions and restores, newest first.
    static func loadHistory(userID: String) async throws -> [ModerationEntry] {
        let snapshot = try await userRef(userID).collection(AdminCollections.moderationHistory)
            .order(by: "createdAt", descending: true)
            .getDocuments()
        return snapshot.documents.compactMap { ModerationEntry(id: $0.documentID, document: $0.data()) }
    }

    /// Sets the account to suspended. Feature 1 then shows the "Account suspended" screen at login.
    static func suspend(userID: String, reason: ModerationReason, duration: SuspensionDuration) async throws {
        let now = Date()
        var fields: [String: Any] = [
            "status": AccountStatus.suspended.rawValue,
            AdminCollections.suspensionReason: reason.title,
            AdminCollections.suspendedAt: Timestamp(date: now),
            AdminCollections.suspensionCount: FieldValue.increment(Int64(1))
        ]
        if let until = duration.endDate(from: now) {
            fields[AdminCollections.suspendedUntil] = Timestamp(date: until)
        } else {
            fields[AdminCollections.suspendedUntil] = FieldValue.delete()
        }
        try await userRef(userID).setData(fields, merge: true)
        try await addHistory(userID: userID, kind: .suspension, detail: "\(reason.title) · \(duration.title)")
    }

    static func restore(userID: String) async throws {
        let fields: [String: Any] = [
            "status": AccountStatus.active.rawValue,
            AdminCollections.suspensionReason: FieldValue.delete(),
            AdminCollections.suspendedUntil: FieldValue.delete()
        ]
        try await userRef(userID).setData(fields, merge: true)
        try await addHistory(userID: userID, kind: .restore, detail: "Suspension lifted by admin")
    }

    static func warn(userID: String, message: String) async throws {
        try await userRef(userID).setData([AdminCollections.warningCount: FieldValue.increment(Int64(1))], merge: true)
        try await addHistory(userID: userID, kind: .warning, detail: message)
    }

    private static func addHistory(userID: String, kind: ModerationEntry.Kind, detail: String) async throws {
        let entry: [String: Any] = [
            "kind": kind.rawValue,
            "detail": detail,
            "createdAt": Timestamp(date: Date())
        ]
        _ = try await userRef(userID).collection(AdminCollections.moderationHistory).addDocument(data: entry)
    }

    // MARK: Coach approvals

    /// Coaches whose coachStatus is pending, with their application form.
    static func loadCoachRequests() async throws -> [CoachRequest] {
        let snapshot = try await db.collection(Collections.users)
            .whereField("role", isEqualTo: UserRole.coach.rawValue)
            .getDocuments()
        let pending = snapshot.documents
            .compactMap { AppUser(id: $0.documentID, document: $0.data()) }
            .filter { $0.coachStatus == .pending }

        var requests: [CoachRequest] = []
        for coach in pending {
            let form = (try? await db.collection(Collections.coachApplications).document(coach.id).getDocument())?.data()
            requests.append(CoachRequest(user: coach, application: form ?? [:]))
        }
        return requests.sorted { ($0.submittedAt ?? .distantPast) < ($1.submittedAt ?? .distantPast) }
    }

    /// The coach can sign in to the coach tab bar from now on.
    static func approveCoach(userID: String) async throws {
        try await userRef(userID).setData([
            "coachStatus": CoachStatus.approved.rawValue,
            "coachRejectionReason": ""
        ], merge: true)
        try await db.collection(Collections.coachApplications).document(userID).setData([
            "status": CoachStatus.approved.rawValue,
            "reviewedAt": Timestamp(date: Date())
        ], merge: true)
    }

    /// Feature 1 shows the coach this reason and an "Apply again" button.
    static func rejectCoach(userID: String, reason: CoachRejectionReason) async throws {
        try await userRef(userID).setData([
            "coachStatus": CoachStatus.rejected.rawValue,
            "coachRejectionReason": reason.message
        ], merge: true)
        try await db.collection(Collections.coachApplications).document(userID).setData([
            "status": CoachStatus.rejected.rawValue,
            "rejectionReason": reason.title,
            "reviewedAt": Timestamp(date: Date())
        ], merge: true)
    }
}
