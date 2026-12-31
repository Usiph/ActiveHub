import FirebaseFirestore
import Foundation

/// Where an appeal is up to.
enum AppealStatus: String {
    case pending, approved, denied

    var title: String {
        switch self {
        case .pending: return "Waiting"
        case .approved: return "Approved"
        case .denied: return "Denied"
        }
    }
}

/// A suspended member asking the admin to lift their suspension.
/// Saved in appeals/{userID}. A member can appeal once for each suspension:
/// suspendedAt ties the appeal to the suspension it is about.
struct SuspensionAppeal: Identifiable, Hashable {
    let id: String              // the member's user id
    var userName: String
    var email: String
    var message: String
    var suspensionReason: String
    var suspendedAt: Date?
    var suspendedUntil: Date?   // nil = permanent
    var createdAt: Date
    var status: AppealStatus
    var decisionNote: String?
    var decidedAt: Date?

    var userID: String { id }

    init?(id: String, document: [String: Any]) {
        guard let message = document["message"] as? String else { return nil }
        self.id = id
        self.userName = document["userName"] as? String ?? ""
        self.email = document["email"] as? String ?? ""
        self.message = message
        self.suspensionReason = document["suspensionReason"] as? String ?? "Community guideline violations"
        self.suspendedAt = (document["suspendedAt"] as? Timestamp)?.dateValue()
        self.suspendedUntil = (document["suspendedUntil"] as? Timestamp)?.dateValue()
        self.createdAt = (document["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        self.status = AppealStatus(rawValue: document["status"] as? String ?? "") ?? .pending
        self.decisionNote = document["decisionNote"] as? String
        self.decidedAt = (document["decidedAt"] as? Timestamp)?.dateValue()
    }

    var displayName: String {
        if !userName.isEmpty { return userName }
        if !email.isEmpty { return email }
        return "Member"
    }

    /// "Until 21 Nov 2026" or "Permanent"
    var suspensionText: String {
        guard let suspendedUntil else { return "Permanent" }
        return "Until \(AdminFormat.dayAndTime(suspendedUntil))"
    }

    /// True when this appeal is about the suspension that started at `date`.
    func isAbout(suspensionStartedAt date: Date?) -> Bool {
        guard let suspendedAt, let date else { return suspendedAt == nil && date == nil }
        return abs(suspendedAt.timeIntervalSince(date)) < 1
    }
}
