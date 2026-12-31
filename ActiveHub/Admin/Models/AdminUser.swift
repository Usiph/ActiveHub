import FirebaseFirestore
import Foundation

/// A member or coach account as the admin sees it: the Feature 1 user document
/// plus the moderation fields the admin adds.
struct AdminUser: Identifiable, Hashable {
    let id: String
    var name: String
    var email: String
    var role: UserRole
    var accountStatus: AccountStatus
    var coachStatus: CoachStatus
    var joinedAt: Date
    var warningCount: Int
    var suspensionCount: Int
    var suspensionReason: String?
    var suspendedUntil: Date?

    init?(id: String, document: [String: Any]) {
        guard let user = AppUser(id: id, document: document) else { return nil }
        self.id = id
        self.name = user.name
        self.email = user.email
        self.role = user.role
        self.accountStatus = user.accountStatus
        self.coachStatus = user.coachStatus
        self.joinedAt = user.createdAt
        self.warningCount = document[AdminCollections.warningCount] as? Int ?? 0
        self.suspensionCount = document[AdminCollections.suspensionCount] as? Int ?? 0
        self.suspensionReason = document[AdminCollections.suspensionReason] as? String
        self.suspendedUntil = (document[AdminCollections.suspendedUntil] as? Timestamp)?.dateValue()
    }

    /// Accounts that just signed up have no name yet, so the email is shown instead.
    var displayName: String {
        if !name.isEmpty { return name }
        if !email.isEmpty { return email }
        return "New user"
    }

    /// A suspension whose end time has passed counts as over, even before the
    /// member opens the app and the account is saved as active again.
    var isSuspended: Bool {
        guard accountStatus == .suspended else { return false }
        if let suspendedUntil, suspendedUntil <= Date() { return false }
        return true
    }

    /// The tag on the user row.
    var statusTitle: String {
        if isSuspended { return "Suspended" }
        if warningCount > 0 { return "Warned" }
        return "Active"
    }

    /// "Member · Joined October 2026"
    var subtitle: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "MMMM yyyy"
        return "\(role.title) · Joined \(formatter.string(from: joinedAt))"
    }

    /// "Until 21 Nov 2026" or "Permanent"
    var suspensionText: String {
        guard let suspendedUntil else { return "Permanent" }
        return "Until \(AdminFormat.dayAndTime(suspendedUntil))"
    }
}

/// The filter chips on the Users screen.
enum AdminUserFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case members = "Members"
    case coaches = "Coaches"
    case suspended = "Suspended"

    var id: String { rawValue }

    func includes(_ user: AdminUser) -> Bool {
        switch self {
        case .all: return true
        case .members: return user.role == .member
        case .coaches: return user.role == .coach
        case .suspended: return user.isSuspended
        }
    }
}

/// One line in a user's moderation history.
struct ModerationEntry: Identifiable, Hashable {
    enum Kind: String {
        case warning, suspension, restore, contentRemoved, appealApproved, appealDenied

        var title: String {
            switch self {
            case .warning: return "Warning issued"
            case .suspension: return "Suspended"
            case .restore: return "Account restored"
            case .contentRemoved: return "Content removed"
            case .appealApproved: return "Appeal approved"
            case .appealDenied: return "Appeal denied"
            }
        }
    }

    let id: String
    let kind: Kind
    let detail: String
    let createdAt: Date

    init?(id: String, document: [String: Any]) {
        guard let kindText = document["kind"] as? String, let kind = Kind(rawValue: kindText) else { return nil }
        self.id = id
        self.kind = kind
        self.detail = document["detail"] as? String ?? ""
        self.createdAt = (document["createdAt"] as? Timestamp)?.dateValue() ?? Date()
    }
}

/// Date text used on the admin screens.
enum AdminFormat {
    /// "21 Nov 2026"
    static func day(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "d MMM yyyy"
        return formatter.string(from: date)
    }

    /// "21 Nov 2026 at 14:30"
    static func dayAndTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "d MMM yyyy 'at' HH:mm"
        return formatter.string(from: date)
    }

    /// "3 hours ago"
    static func relative(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}
