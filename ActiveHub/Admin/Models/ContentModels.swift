import Foundation

// MARK: - Reports

enum ReportStatus: String, CaseIterable, Identifiable {
    case open = "Open"
    case resolved = "Resolved"

    var id: String { rawValue }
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

/// A community post that members reported.
struct PostReport: Identifiable, Hashable {
    var id = UUID()
    var postText: String
    var authorID: String
    var authorName: String
    var reason: ModerationReason
    var reportCount: Int
    var createdAt: Date
    var status: ReportStatus = .open
    var outcome: ReportOutcome?
    var resolvedAt: Date?

    /// "by user_83 · 3 reports · 1 hour ago" or "by user_41 · Post removed · 2 days ago"
    var subtitle: String {
        if let outcome, let resolvedAt {
            return "by \(authorName) · \(outcome.title) · \(AdminFormat.relative(resolvedAt))"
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

/// An exercise or food members can find when they search.
struct LibraryItem: Identifiable, Hashable {
    var id = UUID()
    var kind: LibraryKind
    var name: String
    var category: String
    var details: String
    var isVisible = true
}
