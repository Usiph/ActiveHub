import Foundation

/// Why a post was reported, or why an account is suspended.
enum ModerationReason: String, CaseIterable, Identifiable {
    case spam, harassment, inappropriate, other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .spam: return "Spam"
        case .harassment: return "Harassment"
        case .inappropriate: return "Inappropriate"
        case .other: return "Other"
        }
    }
}

/// How long a suspension lasts.
enum SuspensionDuration: String, CaseIterable, Identifiable {
    case oneDay, sevenDays, thirtyDays, permanent

    var id: String { rawValue }

    var title: String {
        switch self {
        case .oneDay: return "1 day"
        case .sevenDays: return "7 days"
        case .thirtyDays: return "30 days"
        case .permanent: return "Permanent"
        }
    }

    /// When the suspension ends, or nil when it is permanent.
    func endDate(from start: Date) -> Date? {
        let days: Int
        switch self {
        case .oneDay: days = 1
        case .sevenDays: days = 7
        case .thirtyDays: days = 30
        case .permanent: return nil
        }
        return Calendar.current.date(byAdding: .day, value: days, to: start)
    }
}

/// Why a coach application is rejected. The coach sees the message.
enum CoachRejectionReason: String, CaseIterable, Identifiable {
    case unreadableCertificate, notVerified, incompleteDetails, other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .unreadableCertificate: return "Unreadable certificate"
        case .notVerified: return "Not verified"
        case .incompleteDetails: return "Incomplete details"
        case .other: return "Other"
        }
    }

    /// The sentence saved in coachRejectionReason and shown on the coach's status screen.
    var message: String {
        switch self {
        case .unreadableCertificate: return "We could not read your certificate. Please upload a clearer copy."
        case .notVerified: return "We could not verify your certificate with the issuer."
        case .incompleteDetails: return "Some details in your application are missing. Please complete them and apply again."
        case .other: return "Your application did not meet our coach requirements."
        }
    }
}
