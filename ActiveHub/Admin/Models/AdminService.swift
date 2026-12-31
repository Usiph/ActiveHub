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

    /// Counts the warning and leaves it for the member, who sees it the next time they open the app.
    static func warn(userID: String, message: String) async throws {
        try await userRef(userID).setData([
            AdminCollections.warningCount: FieldValue.increment(Int64(1)),
            AdminCollections.pendingWarning: [
                "message": message,
                "createdAt": Timestamp(date: Date())
            ]
        ], merge: true)
        try await addHistory(userID: userID, kind: .warning, detail: message)
    }

    static func addHistory(userID: String, kind: ModerationEntry.Kind, detail: String) async throws {
        let entry: [String: Any] = [
            "kind": kind.rawValue,
            "detail": detail,
            "createdAt": Timestamp(date: Date())
        ]
        _ = try await userRef(userID).collection(AdminCollections.moderationHistory).addDocument(data: entry)
    }

    // MARK: Reports

    private static var reportsCollection: CollectionReference {
        db.collection(AdminCollections.reports)
    }

    static func loadReports() async throws -> [PostReport] {
        let snapshot = try await reportsCollection.getDocuments()
        return snapshot.documents.compactMap { PostReport(id: $0.documentID, document: $0.data()) }
    }

    /// Closes a report. For "Remove post" the post itself is deleted too, using the
    /// path Feature 8 saved with the report.
    static func resolveReport(_ report: PostReport, outcome: ReportOutcome, authorWarned: Bool = false) async throws {
        if outcome == .postRemoved, let path = report.postPath, isDocumentPath(path) {
            try await db.document(path).delete()
        }
        try await reportsCollection.document(report.id).setData([
            "status": ReportStatus.resolved.key,
            "outcome": outcome.rawValue,
            "authorWarned": authorWarned,
            "resolvedAt": Timestamp(date: Date())
        ], merge: true)
    }

    /// Tells the author their post or comment was removed. They see it the next time they open the app.
    static func notifyContentRemoved(userID: String, report: PostReport) async throws {
        try await userRef(userID).setData([
            AdminCollections.contentRemovedNotice: [
                "contentType": report.contentType.rawValue,
                "contentText": report.postText,
                "reason": report.reason.title,
                "createdAt": Timestamp(date: Date())
            ]
        ], merge: true)
        try await addHistory(userID: userID, kind: .contentRemoved,
                             detail: "\(report.contentType.title) removed for \(report.reason.title.lowercased()): \"\(report.postText)\"")
    }

    /// A document path has an even number of parts: collection/document(/collection/document...).
    private static func isDocumentPath(_ path: String) -> Bool {
        let parts = path.split(separator: "/")
        return !parts.isEmpty && parts.count % 2 == 0
    }

    // MARK: Appeals

    static func loadAppeals() async throws -> [SuspensionAppeal] {
        let snapshot = try await db.collection(AdminCollections.appeals).getDocuments()
        return snapshot.documents.compactMap { SuspensionAppeal(id: $0.documentID, document: $0.data()) }
    }

    /// Approve: the account is made active again and the member is told when they next open the app.
    /// Deny: the suspension stays and the member sees the decision on the Account suspended screen.
    static func decideAppeal(_ appeal: SuspensionAppeal, approve: Bool, note: String) async throws {
        let now = Timestamp(date: Date())
        try await db.collection(AdminCollections.appeals).document(appeal.id).setData([
            "status": (approve ? AppealStatus.approved : AppealStatus.denied).rawValue,
            "decisionNote": note.isEmpty ? FieldValue.delete() as Any : note as Any,
            "decidedAt": now
        ], merge: true)

        if approve {
            try await userRef(appeal.userID).setData([
                "status": AccountStatus.active.rawValue,
                AdminCollections.suspensionReason: FieldValue.delete(),
                AdminCollections.suspendedUntil: FieldValue.delete(),
                AdminCollections.appealApprovedNotice: ["note": note, "createdAt": now]
            ], merge: true)
            try await addHistory(userID: appeal.userID, kind: .appealApproved,
                                 detail: note.isEmpty ? "Suspension lifted after appeal" : "Suspension lifted after appeal: \(note)")
        } else {
            try await addHistory(userID: appeal.userID, kind: .appealDenied,
                                 detail: note.isEmpty ? "Suspension kept" : "Suspension kept: \(note)")
        }
    }

    // MARK: Library

    private static var libraryCollection: CollectionReference {
        db.collection(AdminCollections.libraryItems)
    }

    static func loadLibrary() async throws -> [LibraryItem] {
        let snapshot = try await libraryCollection.getDocuments()
        return snapshot.documents.compactMap { LibraryItem(id: $0.documentID, document: $0.data()) }
    }

    static func saveLibraryItem(_ item: LibraryItem) async throws {
        try await libraryCollection.document(item.id).setData(item.document)
    }

    static func deleteLibraryItem(id: String) async throws {
        try await libraryCollection.document(id).delete()
    }

    // MARK: First start

    /// Uploads the sample reports and the starter library in one batch.
    static func uploadStartingData(reports: [PostReport], library: [LibraryItem]) async throws {
        let batch = db.batch()
        for report in reports {
            batch.setData(report.document, forDocument: reportsCollection.document(report.id))
        }
        for item in library {
            batch.setData(item.document, forDocument: libraryCollection.document(item.id))
        }
        try await batch.commit()
    }

    // MARK: Activity

    /// How many people opened the app on each day, from dailyActivity/{yyyy-MM-dd}.
    static func loadActiveCounts(for days: [Date]) async throws -> [Date: Int] {
        var counts: [Date: Int] = [:]
        for day in days {
            let snapshot = try await db.collection(AdminCollections.dailyActivity)
                .document(MemberModerationService.dayKey(for: day))
                .getDocument()
            counts[day] = (snapshot.data()?["userIDs"] as? [String])?.count ?? 0
        }
        return counts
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
