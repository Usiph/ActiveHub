//
//  AchievementResult.swift
//  ActiveHub
//
//  Created by BP-36-215-01 on 24/12/2026.
//

import Foundation

// How far the member is from earning one badge, like "3 of 7 days"
struct BadgeProgress: Equatable {
    var current: Int
    var target: Int
    var unit: String

    var fraction: Double {
        target == 0 ? 0 : min(Double(current) / Double(target), 1)
    }

    var text: String {
        "\(min(current, target)) of \(target) \(unit)"
    }
}

// One finished workout (Feature 3)
struct WorkoutLog {
    var date: Date
    var minutes: Int
    var type: String       // Strength, Cardio, Yoga or Other
}

// One food in the diary (Feature 4)
struct MealLog {
    var day: Date
    var meal: String       // breakfast, lunch, dinner or snack
    var calories: Double   // for the whole portion
}

// One day of the wellness check-in (Feature 6)
struct WellnessDay {
    var day: Date
    var litres: Double
    var sleepHours: Double = 0
    var steps: Int = 0
}

// One weigh-in (Feature 6)
struct WeightLog {
    var date: Date
    var kg: Double
}

// Everything the other features saved that counts for points, streaks and badges
struct ActivityData {
    var workouts: [WorkoutLog] = []        // Feature 3
    var meals: [MealLog] = []              // Feature 4
    var wellnessDays: [WellnessDay] = []   // Feature 6
    var weights: [WeightLog] = []          // Feature 6
    var waterGoalLitres: Double?           // the daily goals (Feature 6)
    var sleepGoalHours: Double?
    var stepGoal: Int?
    var goalWeightKg: Double?
    var hasWellnessGoals = false           // goals were saved at least once (Feature 6)
    var calorieTarget: Int?                // from the member's profile (Feature 1)
    var challengesJoined = 0               // Feature 7
    var challengeWins = 0
    var firstFriendDate: Date?             // Feature 8: the first accepted friendship
    var groupCount = 0                     // Feature 8: groups the member is in

    var workoutDates: [Date] { workouts.map { $0.date } }
    var mealDates: [Date] { meals.map { $0.day } }
    var weighInDates: [Date] { weights.map { $0.date } }
}

// The answer: points, streaks and badges worked out from ActivityData
struct AchievementResult {
    var points = 0
    var currentStreak = 0
    var longestStreak = 0
    var workoutCount = 0
    var earned: [String: Date] = [:]                   // badge id -> day it was earned
    var badgeProgress: [String: BadgeProgress] = [:]   // badge id -> progress

    var level: Level {
        Level.level(for: points)
    }

    // The next level up, or nil at the top
    var nextLevel: Level? {
        Level.allCases.first { $0.minPoints > points }
    }

    // 0...1 of the way from this level to the next
    var levelProgress: Double {
        guard let next = nextLevel else { return 1 }
        let span = Double(next.minPoints - level.minPoints)
        return min(max(Double(points - level.minPoints) / span, 0), 1)
    }

    var pointsToNextLevel: Int {
        guard let next = nextLevel else { return 0 }
        return next.minPoints - points
    }

    var earnedCount: Int {
        earned.count
    }

    func isEarned(_ badge: Badge) -> Bool {
        earned[badge.id] != nil
    }

    func earnedDate(_ badge: Badge) -> Date? {
        earned[badge.id]
    }

    func progress(for badge: Badge) -> BadgeProgress {
        badgeProgress[badge.id] ?? BadgeProgress(current: 0, target: 1, unit: "")
    }

    // The locked badge the member is closest to
    var nextBadge: Badge? {
        var best: Badge?
        var bestValue = -1.0
        for badge in Badge.all where earned[badge.id] == nil {
            let value = progress(for: badge).fraction
            if value > bestValue {
                best = badge
                bestValue = value
            }
        }
        return best
    }
}

// Sample for previews

extension AchievementResult {
    static var sample: AchievementResult {
        let day = Calendar.current.date(byAdding: .day, value: -3, to: .now) ?? .now
        return AchievementResult(
            points: 140,
            currentStreak: 5,
            longestStreak: 9,
            workoutCount: 6,
            earned: ["firstWorkout": day, "goalSetter": day],
            badgeProgress: [
                "firstWorkout": BadgeProgress(current: 1, target: 1, unit: "workout"),
                "streak7": BadgeProgress(current: 5, target: 7, unit: "days"),
                "streak30": BadgeProgress(current: 5, target: 30, unit: "days"),
                "foodTracker": BadgeProgress(current: 2, target: 5, unit: "days this week"),
                "hydrationHero": BadgeProgress(current: 3, target: 7, unit: "days"),
                "weighInHabit": BadgeProgress(current: 1, target: 4, unit: "weeks"),
                "goalSetter": BadgeProgress(current: 1, target: 1, unit: "wellness goals set"),
                "teamPlayer": BadgeProgress(current: 0, target: 1, unit: "challenge joined"),
                "challengeWinner": BadgeProgress(current: 0, target: 1, unit: "challenge won"),
                "habitBuilder": BadgeProgress(current: 6, target: 10, unit: "workouts"),
                "activeWeek": BadgeProgress(current: 90, target: 150, unit: "minutes this week"),
                "allRounder": BadgeProgress(current: 2, target: 3, unit: "workout types"),
                "fullDay": BadgeProgress(current: 2, target: 3, unit: "meals today"),
                "onTarget": BadgeProgress(current: 1, target: 3, unit: "days on target"),
                "wellRested": BadgeProgress(current: 2, target: 5, unit: "nights in a row"),
                "stepStreak": BadgeProgress(current: 3, target: 5, unit: "days in a row"),
                "goalReached": BadgeProgress(current: 3, target: 8, unit: "kg"),
                "challengeRegular": BadgeProgress(current: 0, target: 3, unit: "challenges joined"),
                "betterTogether": BadgeProgress(current: 0, target: 1, unit: "friend added"),
                "groupMember": BadgeProgress(current: 0, target: 1, unit: "group joined")
            ]
        )
    }
}

// Level look

extension Level {
    // The SF Symbol shown for the level
    var icon: String {
        switch self {
        case .starter: return "leaf.fill"
        case .mover: return "figure.walk"
        case .active: return "figure.run"
        case .champion: return "trophy.fill"
        }
    }
}

// The way every Achievements screen writes a day
extension Date {
    var achievementDay: String {
        formatted(.dateTime.day().month(.wide).year())
    }
}
