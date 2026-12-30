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

// Water drunk on one day
struct WaterDay {
    var day: Date
    var litres: Double
}

// Everything the other features saved that counts for points, streaks and badges
struct ActivityData {
    var workoutDates: [Date] = []      // one date per finished workout (Feature 3)
    var mealDates: [Date] = []         // one date per logged meal (Feature 4)
    var waterDays: [WaterDay] = []     // one entry per day with water (Feature 6)
    var weighInDates: [Date] = []      // one date per weigh-in (Feature 6)
    var waterGoalLitres: Double?       // the daily water goal (Feature 6)
    var hasWellnessGoals = false       // goals were saved at least once (Feature 6)
    var challengesJoined = 0           // Feature 7
    var challengeWins = 0              // Feature 7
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
                "challengeWinner": BadgeProgress(current: 0, target: 1, unit: "challenge won")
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
