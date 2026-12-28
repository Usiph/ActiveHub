import FirebaseFirestore
import Foundation

// MARK: - Reports

enum ReportStatus: String, CaseIterable, Identifiable {
    case open = "Open"
    case resolved = "Resolved"

    var id: String { rawValue }

    /// The value saved in Firestore.
    var key: String { self == .open ? "open" : "resolved" }

    init(key: String) {
        self = key == "resolved" ? .resolved : .open
    }
}

/// Whether the reported content is a post or a comment.
enum ReportContentType: String {
    case post, comment

    var title: String { self == .post ? "Post" : "Comment" }
    var lowercased: String { rawValue }
}

/// What the admin decided about a report.
enum ReportOutcome: String {
    case postRemoved, userWarned, dismissed

    var title: String {
        switch self {
        case .postRemoved: return "Post removed"
        case .userWarned: return "Warning issued"
        case .dismissed: return "Dismissed"
        }
    }
}

/// A community post that members reported: reports/{postId}.
struct PostReport: Identifiable, Hashable {
    var id = UUID().uuidString     // the post's id, so every report of the same post adds to one document
    var postText: String
    var authorID: String
    var authorName: String
    var reason: ModerationReason
    var reportCount: Int
    var createdAt: Date
    var status: ReportStatus = .open
    var outcome: ReportOutcome?
    var resolvedAt: Date?
    var postPath: String?          // where the post lives, e.g. "posts/abc123", so Remove post can delete it
    var isSample = false           // sample reports uploaded for the demo, until Feature 8 adds real ones
    var contentType: ReportContentType = .post
    var authorWarned = false       // the admin also warned the author when removing it

    init(id: String = UUID().uuidString, postText: String, authorID: String, authorName: String,
         reason: ModerationReason, reportCount: Int, createdAt: Date,
         status: ReportStatus = .open, outcome: ReportOutcome? = nil, resolvedAt: Date? = nil,
         postPath: String? = nil, isSample: Bool = false, contentType: ReportContentType = .post) {
        self.id = id
        self.postText = postText
        self.authorID = authorID
        self.authorName = authorName
        self.reason = reason
        self.reportCount = reportCount
        self.createdAt = createdAt
        self.status = status
        self.outcome = outcome
        self.resolvedAt = resolvedAt
        self.postPath = postPath
        self.isSample = isSample
        self.contentType = contentType
    }

    init?(id: String, document: [String: Any]) {
        guard let text = document["postText"] as? String else { return nil }
        let reporters = document["reporterIDs"] as? [String] ?? []
        self.id = id
        self.postText = text
        self.authorID = document["authorID"] as? String ?? ""
        self.authorName = document["authorName"] as? String ?? "Unknown member"
        self.reason = ModerationReason(rawValue: document["reason"] as? String ?? "") ?? .other
        self.reportCount = max(reporters.count, document["reportCount"] as? Int ?? 0, 1)
        self.createdAt = (document["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        self.status = ReportStatus(key: document["status"] as? String ?? "open")
        self.outcome = (document["outcome"] as? String).flatMap { ReportOutcome(rawValue: $0) }
        self.resolvedAt = (document["resolvedAt"] as? Timestamp)?.dateValue()
        self.postPath = document["postPath"] as? String
        self.isSample = document["isSample"] as? Bool ?? false
        self.contentType = ReportContentType(rawValue: document["contentType"] as? String ?? "") ?? .post
        self.authorWarned = document["authorWarned"] as? Bool ?? false
    }

    /// The fields saved to Firestore (used when uploading the sample reports).
    var document: [String: Any] {
        var data: [String: Any] = [
            "postText": postText,
            "authorID": authorID,
            "authorName": authorName,
            "reason": reason.rawValue,
            "reportCount": reportCount,
            "createdAt": Timestamp(date: createdAt),
            "status": status.key,
            "isSample": isSample,
            "contentType": contentType.rawValue
        ]
        if let outcome { data["outcome"] = outcome.rawValue }
        if let resolvedAt { data["resolvedAt"] = Timestamp(date: resolvedAt) }
        if let postPath { data["postPath"] = postPath }
        return data
    }

    /// "Post removed", "Comment removed and user warned", "Warning issued" or "Dismissed"
    var outcomeTitle: String {
        guard let outcome else { return "" }
        if outcome == .postRemoved {
            return authorWarned ? "\(contentType.title) removed and user warned" : "\(contentType.title) removed"
        }
        return outcome.title
    }

    /// "by user_83 · 3 reports · 1 hour ago" or "by user_41 · Post removed · 2 days ago"
    var subtitle: String {
        if outcome != nil, let resolvedAt {
            return "by \(authorName) · \(outcomeTitle) · \(AdminFormat.relative(resolvedAt))"
        }
        let reports = reportCount == 1 ? "1 report" : "\(reportCount) reports"
        return "by \(authorName) · \(reports) · \(AdminFormat.relative(createdAt))"
    }
}

// MARK: - Library

enum LibraryKind: String, CaseIterable, Identifiable {
    case exercise, food

    var id: String { rawValue }

    var pluralTitle: String { self == .exercise ? "Exercises" : "Foods" }
    var title: String { self == .exercise ? "Exercise" : "Food" }

    var categories: [String] {
        switch self {
        case .exercise: return ["Strength", "Cardio", "Yoga", "Mobility"]
        case .food: return ["Local dish", "Protein", "Dairy", "Bread", "Fruit and vegetables", "Snack"]
        }
    }

    var detailsHint: String {
        switch self {
        case .exercise: return "Muscle group and type, e.g. Legs · Strength"
        case .food: return "Nutrition per serving, e.g. Calories 620 · Protein 34 g"
        }
    }
}

/// An exercise or food members can find when they search: libraryItems/{itemId}.
struct LibraryItem: Identifiable, Hashable {
    var id = UUID().uuidString
    var kind: LibraryKind
    var name: String
    var category: String
    var details: String
    var isVisible = true

    init(id: String = UUID().uuidString, kind: LibraryKind, name: String, category: String,
         details: String, isVisible: Bool = true) {
        self.id = id
        self.kind = kind
        self.name = name
        self.category = category
        self.details = details
        self.isVisible = isVisible
    }

    init?(id: String, document: [String: Any]) {
        guard let name = document["name"] as? String,
              let kind = LibraryKind(rawValue: document["kind"] as? String ?? "") else { return nil }
        self.id = id
        self.kind = kind
        self.name = name
        self.category = document["category"] as? String ?? kind.categories[0]
        self.details = document["details"] as? String ?? ""
        self.isVisible = document["isVisible"] as? Bool ?? true
    }

    var document: [String: Any] {
        [
            "kind": kind.rawValue,
            "name": name,
            "category": category,
            "details": details,
            "isVisible": isVisible,
            "updatedAt": Timestamp(date: Date())
        ]
    }
}
