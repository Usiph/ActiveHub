import Foundation

// Firestore names for Feature 10, Admin Moderation (Saeed).
// The admin also reads and writes the shared users and coachApplications collections
// from Shared/Models/Collections.swift.
enum AdminCollections {
    // users/{uid}/moderationHistory/{entryId}: every warning, suspension and restore for that account
    static let moderationHistory = "moderationHistory"

    // Fields the admin adds to users/{uid}. Feature 1 already reads "status".
    static let warningCount = "warningCount"
    static let suspensionCount = "suspensionCount"
    static let suspensionReason = "suspensionReason"
    static let suspendedAt = "suspendedAt"
    static let suspendedUntil = "suspendedUntil"   // missing = permanent
}
