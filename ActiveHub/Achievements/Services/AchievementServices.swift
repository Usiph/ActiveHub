//
//  AchievementServices.swift
//  ActiveHub
//
//  Created by BP-36-215-01 on 14/12/2026.
//

import Foundation
import FirebaseFirestore

// What was saved last time. It shows which badges and levels are new, and keeps earned dates.
struct SavedAchievements {
    var exists = false
    var points = 0
    var currentStreak = 0
    var longestStreak = 0
    var workoutCount = 0
    var level = Level.starter
    var earned: [String: Date] = [:]
}

enum AchievementService {

    private static var db: Firestore { Firestore.firestore() }

    // Where the other features save their logs. Feature 4 and Feature 7 are not merged yet,
    // so check these two names with Yousuf and Hussain.
    private static let workoutSessions = "workoutSessions"   // Feature 3: users/uid/workoutSessions, field startedAt
    private static let wellnessDays = "wellnessDays"         // Feature 6: users/uid/wellnessDays/yyyy-MM-dd, field waterLitres
    private static let weights = "weights"                   // Feature 6: users/uid/weights/yyyy-MM-dd, field date
    private static let wellnessFolder = "wellness"           // Feature 6: users/uid/wellness/goals
    private static let wellnessGoalsDocument = "goals"
    private static let meals = "foodDiary"                   // Feature 4: users/uid/foodDiary, one document per logged meal, field date
    private static let challengeStats = "challengeStats"     // Feature 7: users/uid/challengeStats/summary, fields joined and wins
    private static let challengeStatsDocument = "summary"
    private static let notifications = "notifications"       // Feature 2 reads users/uid/notifications
    private static let communityPosts = "posts"              // Feature 8: posts

    private static func userReference(_ userID: String) -> DocumentReference {
        db.collection(Collections.users).document(userID)
    }

    private static func summaryReference(_ userID: String) -> DocumentReference {
        userReference(userID).collection(Collections.achievements).document("summary")
    }

    // Saved summary

    static func loadSaved(userID: String) async throws -> SavedAchievements {
        let snapshot = try await summaryReference(userID).getDocument()
        guard let data = snapshot.data() else { return SavedAchievements() }

        var saved = SavedAchievements()
        saved.exists = true
        saved.points = (data["points"] as? NSNumber)?.intValue ?? 0
        saved.currentStreak = (data["currentStreak"] as? NSNumber)?.intValue ?? 0
        saved.longestStreak = (data["longestStreak"] as? NSNumber)?.intValue ?? 0
        saved.workoutCount = (data["workoutCount"] as? NSNumber)?.intValue ?? 0
        saved.level = Level(rawValue: data["level"] as? String ?? "") ?? .starter
        if let list = data["earnedBadges"] as? [[String: Any]] {
            for item in list {
                if let id = item["id"] as? String, let stamp = item["earnedAt"] as? Timestamp {
                    saved.earned[id] = stamp.dateValue()
                }
            }
        }
        return saved
    }

    // true when there is something new to save
    static func hasChanged(_ result: AchievementResult, from saved: SavedAchievements) -> Bool {
        if !saved.exists { return true }
        return result.points != saved.points
            || result.currentStreak != saved.currentStreak
            || result.longestStreak != saved.longestStreak
            || result.workoutCount != saved.workoutCount
            || result.level != saved.level
            || Set(result.earned.keys) != Set(saved.earned.keys)
    }

    // merge keeps any other field somebody added to the document
    static func save(_ result: AchievementResult, userID: String) async throws {
        var earnedList: [[String: Any]] = []
        for (id, date) in result.earned.sorted(by: { $0.key < $1.key }) {
            earnedList.append(["id": id, "earnedAt": Timestamp(date: date)])
        }
        let data: [String: Any] = [
            "points": result.points,
            "level": result.level.rawValue,
            "currentStreak": result.currentStreak,
            "longestStreak": result.longestStreak,
            "workoutCount": result.workoutCount,
            "earnedBadges": earnedList,
            "updatedAt": Timestamp(date: Date())
        ]
        try await summaryReference(userID).setData(data, merge: true)
    }

    // Reading the logs of the other features

    // Feature 3, Feature 6, and the optional Feature 4 and Feature 7.
    // If a required read fails, this throws, so a bad connection never lowers the points.
    static func loadActivity(userID: String) async throws -> ActivityData {
        let user = userReference(userID)
        var activity = ActivityData()

        // Feature 3: finished workouts
        let sessions = try await user.collection(workoutSessions).getDocuments()
        activity.workoutDates = sessions.documents.compactMap { date(from: $0.data()["startedAt"]) }

        // Feature 6: water, weigh-ins and goals
        let days = try await user.collection(wellnessDays).getDocuments()
        for document in days.documents {
            let data = document.data()
            let litres = (data["waterLitres"] as? NSNumber)?.doubleValue ?? 0
            if let day = date(from: data["date"]) ?? date(fromDayID: document.documentID) {
                activity.waterDays.append(WaterDay(day: day, litres: litres))
            }
        }

        let weighIns = try await user.collection(weights).getDocuments()
        for document in weighIns.documents {
            if let day = date(from: document.data()["date"]) ?? date(fromDayID: document.documentID) {
                activity.weighInDates.append(day)
            }
        }

        let goals = try await user.collection(wellnessFolder).document(wellnessGoalsDocument).getDocument()
        if let data = goals.data() {
            activity.hasWellnessGoals = true
            activity.waterGoalLitres = (data["waterLitres"] as? NSNumber)?.doubleValue
        }

        // Feature 4: logged meals (a missing collection simply has no meals)
        let mealDocuments = try await optionalDocuments(user.collection(meals))
        for document in mealDocuments {
            let data = document.data()
            if let day = date(from: data["date"]) ?? date(from: data["loggedAt"]) ?? date(from: data["createdAt"]) {
                activity.mealDates.append(day)
            }
        }

        // Feature 7: challenges joined and won
        let stats = try await optionalDocument(user.collection(challengeStats).document(challengeStatsDocument))
        activity.challengesJoined = (stats?["joined"] as? NSNumber)?.intValue ?? 0
        activity.challengeWins = (stats?["wins"] as? NSNumber)?.intValue ?? 0

        return activity
    }

    // A collection the app owner of another feature may not allow us to read yet
    private static func optionalDocuments(_ collection: CollectionReference) async throws -> [QueryDocumentSnapshot] {
        do {
            return try await collection.getDocuments().documents
        } catch {
            if isPermissionDenied(error) { return [] }
            throw error
        }
    }

    private static func optionalDocument(_ reference: DocumentReference) async throws -> [String: Any]? {
        do {
            return try await reference.getDocument().data()
        } catch {
            if isPermissionDenied(error) { return nil }
            throw error
        }
    }

    private static func isPermissionDenied(_ error: Error) -> Bool {
        let nsError = error as NSError
        return nsError.domain == "FIRFirestoreErrorDomain" && nsError.code == 7
    }

    private static func date(from value: Any?) -> Date? {
        (value as? Timestamp)?.dateValue()
    }

    // wellnessDays and weights name each document by its day, like "2026-12-11"
    private static func date(fromDayID id: String) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: id)
    }

    // Notifications (Feature 2 shows them)

    // One document for each new badge and one for a new level. A failure is ignored:
    // a missing notification must never stop the points from being saved.
    static func notify(userID: String, newBadges: [Badge], newLevel: Level?) async {
        let collection = userReference(userID).collection(notifications)

        for badge in newBadges {
            let data: [String: Any] = [
                "type": "badge",
                "title": "New badge: \(badge.name)",
                "body": "\(badge.requirement) +\(badge.points) points",
                "badgeID": badge.id,
                "isRead": false,
                "createdAt": Timestamp(date: Date())
            ]
            _ = try? await collection.addDocument(data: data)
        }

        if let level = newLevel {
            let data: [String: Any] = [
                "type": "level",
                "title": "You reached the \(level.rawValue) level",
                "body": "Keep your streak going to reach the next one.",
                "isRead": false,
                "createdAt": Timestamp(date: Date())
            ]
            _ = try? await collection.addDocument(data: data)
        }
    }

    // Share to community (Feature 8 shows the post)

    static func postBadge(userID: String, authorName: String, text: String, visibility: String) async throws {
        let data: [String: Any] = [
            "authorId": userID,
            "authorName": authorName,
            "text": text,
            "attachmentType": "badge",
            "visibility": visibility,
            "likedBy": [String](),
            "createdAt": Timestamp(date: Date())
        ]
        try await db.collection(communityPosts).document().setData(data)
    }
}
