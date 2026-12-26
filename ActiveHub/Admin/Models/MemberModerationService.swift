import FirebaseFirestore
import Foundation

/// A warning the admin sent that the member has not read yet.
struct PendingWarning: Equatable {
    let message: String
    let createdAt: Date
}

/// The parts of Admin Moderation that run for members and coaches, and the functions
/// other features call. Teammates:
///  - Feature 8 (Community): call reportPost(...) when a member reports a post.
///  - Features 3 and 4: call visibleLibraryItems(kind:) to show the admin's library.
enum MemberModerationService {
    private static var db: Firestore { Firestore.firestore() }

    // MARK: For Feature 8

    /// Adds a report for a post. Every report of the same post goes into one document,
    /// and the same member reporting twice only counts once.
    /// - Parameters:
    ///   - postPath: where the post is saved, e.g. "posts/\(postID)", so the admin's Remove post can delete it.
    static func reportPost(postID: String, postPath: String, postText: String,
                           authorID: String, authorName: String,
                           reason: ModerationReason, reporterID: String) async throws {
        let reference = db.collection(AdminCollections.reports).document(postID)
        let snapshot = try await reference.getDocument()

        if snapshot.exists {
            try await reference.updateData([
                "reporterIDs": FieldValue.arrayUnion([reporterID]),
                "lastReportedAt": Timestamp(date: Date()),
                "status": ReportStatus.open.key
            ])
        } else {
            try await reference.setData([
                "postText": postText,
                "postPath": postPath,
                "authorID": authorID,
                "authorName": authorName,
                "reason": reason.rawValue,
                "reporterIDs": [reporterID],
                "createdAt": Timestamp(date: Date()),
                "lastReportedAt": Timestamp(date: Date()),
                "status": ReportStatus.open.key,
                "isSample": false
            ])
        }
    }

    // MARK: For Features 3 and 4

    /// Library items the admin has not hidden, sorted by name.
    static func visibleLibraryItems(kind: LibraryKind) async throws -> [LibraryItem] {
        let snapshot = try await db.collection(AdminCollections.libraryItems)
            .whereField("kind", isEqualTo: kind.rawValue)
            .getDocuments()
        return snapshot.documents
            .compactMap { LibraryItem(id: $0.documentID, document: $0.data()) }
            .filter { $0.isVisible }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    // MARK: Suspensions

    /// Called by Feature 1 at login. When a suspension has reached its end date the account
    /// is made active again. Returns true when the suspension was lifted.
    static func liftSuspensionIfExpired(userID: String) async -> Bool {
        let reference = db.collection(Collections.users).document(userID)
        guard let data = try? await reference.getDocument().data(),
              let until = (data[AdminCollections.suspendedUntil] as? Timestamp)?.dateValue(),
              until <= Date() else { return false }

        do {
            try await reference.setData([
                "status": AccountStatus.active.rawValue,
                AdminCollections.suspensionReason: FieldValue.delete(),
                AdminCollections.suspendedUntil: FieldValue.delete()
            ], merge: true)
            try? await AdminService.addHistory(userID: userID, kind: .restore, detail: "Suspension ended on \(AdminFormat.day(until))")
            return true
        } catch {
            return false
        }
    }

    /// The reason and end date shown on the member's Account suspended screen.
    static func suspensionDetails(userID: String) async -> (reason: String?, until: Date?) {
        guard let data = try? await db.collection(Collections.users).document(userID).getDocument().data() else {
            return (nil, nil)
        }
        return (data[AdminCollections.suspensionReason] as? String,
                (data[AdminCollections.suspendedUntil] as? Timestamp)?.dateValue())
    }

    // MARK: Warnings

    static func pendingWarning(userID: String) async -> PendingWarning? {
        guard let data = try? await db.collection(Collections.users).document(userID).getDocument().data(),
              let warning = data[AdminCollections.pendingWarning] as? [String: Any],
              let message = warning["message"] as? String else { return nil }
        let date = (warning["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        return PendingWarning(message: message, createdAt: date)
    }

    /// The member has read the warning. It stays in their moderation history.
    static func clearPendingWarning(userID: String) async {
        try? await db.collection(Collections.users).document(userID)
            .updateData([AdminCollections.pendingWarning: FieldValue.delete()])
    }

    // MARK: Activity

    /// Adds the user to today's list of active people (once per day).
    static func recordActiveToday(userID: String) async {
        let key = dayKey(for: Date())
        try? await db.collection(AdminCollections.dailyActivity).document(key).setData([
            "day": key,
            "userIDs": FieldValue.arrayUnion([userID])
        ], merge: true)
    }

    /// "2026-12-26"
    static func dayKey(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
