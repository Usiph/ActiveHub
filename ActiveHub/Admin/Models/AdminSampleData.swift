import Foundation

/// Starting data uploaded to Firestore the first time the admin opens the app, so the screens
/// are not empty: sample reports (until Community posts from Feature 8 exist) and a starter library.
enum AdminSampleData {
    static var reports: [PostReport] {
        let now = Date()
        func hoursAgo(_ hours: Double) -> Date { now.addingTimeInterval(-hours * 3600) }

        return [
            PostReport(postText: "Buy cheap followers now!!!", authorID: "sample-user-83", authorName: "user_83",
                       reason: .spam, reportCount: 3, createdAt: hoursAgo(1), isSample: true),
            PostReport(postText: "Nobody wants you in this challenge.", authorID: "sample-user-55", authorName: "user_55",
                       reason: .harassment, reportCount: 2, createdAt: hoursAgo(3), isSample: true),
            PostReport(postText: "Check out my free gym pass link", authorID: "sample-user-41", authorName: "user_41",
                       reason: .spam, reportCount: 4, createdAt: hoursAgo(60),
                       status: .resolved, outcome: .postRemoved, resolvedAt: hoursAgo(48), isSample: true),
            PostReport(postText: "Insults in a group challenge", authorID: "sample-user-77", authorName: "user_77",
                       reason: .harassment, reportCount: 2, createdAt: hoursAgo(80),
                       status: .resolved, outcome: .userWarned, resolvedAt: hoursAgo(72), isSample: true),
            PostReport(postText: "Edited photo reported twice", authorID: "sample-user-09", authorName: "user_09",
                       reason: .inappropriate, reportCount: 2, createdAt: hoursAgo(130),
                       status: .resolved, outcome: .dismissed, resolvedAt: hoursAgo(120), isSample: true)
        ]
    }

    static let libraryItems: [LibraryItem] = [
        LibraryItem(kind: .exercise, name: "Goblet squat", category: "Strength", details: "Legs · Strength"),
        LibraryItem(kind: .exercise, name: "Treadmill run", category: "Cardio", details: "Cardio · Endurance"),
        LibraryItem(kind: .exercise, name: "Cable row", category: "Strength", details: "Back · Strength"),
        LibraryItem(kind: .food, name: "Chicken machboos", category: "Local dish", details: "Calories 620 · Protein 34 g"),
        LibraryItem(kind: .food, name: "Hummus", category: "Snack", details: "Food · 100 g"),
        LibraryItem(kind: .food, name: "Chicken breast", category: "Protein", details: "Protein · 100 g"),
        LibraryItem(kind: .food, name: "Greek yogurt", category: "Dairy", details: "Dairy · 170 g"),
        LibraryItem(kind: .food, name: "Khobz", category: "Bread", details: "Local bread · 1 serving", isVisible: false)
    ]
}
