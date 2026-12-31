import Foundation

// Firestore names for Feature 10, Admin Moderation (Saeed).
// The admin also reads and writes the shared users and coachApplications collections
// from Shared/Models/Collections.swift.
enum AdminCollections {
    // reports/{postId}: one document per reported post (Feature 8 adds them with MemberModerationService.reportPost)
    static let reports = "reports"
    // libraryItems/{itemId}: the exercises and foods members can search
    static let libraryItems = "libraryItems"
    // dailyActivity/{yyyy-MM-dd}: userIDs = everyone who opened the app that day (for the Active members chart)
    static let dailyActivity = "dailyActivity"
    // users/{uid}/moderationHistory/{entryId}: every warning, suspension and restore for that account
    static let moderationHistory = "moderationHistory"
    // appeals/{userID}: a suspended member asking for the suspension to be lifted
    static let appeals = "appeals"

    // Fields the admin adds to users/{uid}. Feature 1 already reads "status".
    static let warningCount = "warningCount"
    static let suspensionCount = "suspensionCount"
    static let suspensionReason = "suspensionReason"
    static let suspendedAt = "suspendedAt"
    static let suspendedUntil = "suspendedUntil"   // missing = permanent
    static let pendingWarning = "pendingWarning"   // { message, createdAt }, cleared when the member reads it
    static let contentRemovedNotice = "contentRemovedNotice" // { contentType, contentText, reason, createdAt }, cleared when read
    static let appealApprovedNotice = "appealApprovedNotice" // { note, createdAt }, cleared when read
}
