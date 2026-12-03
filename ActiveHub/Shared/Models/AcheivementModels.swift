//
//  AcheivementModels.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 03/12/2026.
//

import Foundation

// Feature 5 (Ahmed): badges, levels and points. The rules come from the "Badge and streak rules"
// table of the Feature List.

struct Badge: Identifiable {
    let id: String
    let name: String
    let requirement: String
    let points: Int
    let icon: String   // SF Symbol name

    // Every badge and how to earn it
    static let all = [
        Badge(id: "firstWorkout", name: "First workout", requirement: "Finish your first workout.",
              points: 10, icon: "figure.run"),
        Badge(id: "streak7", name: "7-day streak", requirement: "Log something on 7 days in a row.",
              points: 30, icon: "flame.fill"),
        Badge(id: "streak30", name: "30-day streak", requirement: "Keep the streak for 30 days.",
              points: 100, icon: "flame.circle.fill"),
        Badge(id: "foodTracker", name: "Food tracker", requirement: "Log meals on 5 days in a week.",
              points: 20, icon: "fork.knife"),
        Badge(id: "hydrationHero", name: "Hydration hero", requirement: "Reach the water goal on 7 days in a row.",
              points: 30, icon: "drop.fill"),
        Badge(id: "weighInHabit", name: "Weigh-in habit", requirement: "Record a weight for 4 weeks in a row.",
              points: 20, icon: "scalemass.fill"),
        Badge(id: "goalSetter", name: "Goal setter", requirement: "Set your first wellness goals.",
              points: 10, icon: "target"),
        Badge(id: "teamPlayer", name: "Team player", requirement: "Join your first challenge.",
              points: 10, icon: "person.3.fill"),
        Badge(id: "challengeWinner", name: "Challenge winner", requirement: "Finish first in a challenge.",
              points: 50, icon: "trophy.fill")
    ]
}

// Points for each action
enum PointRule {
    static let workout = 20
    static let mealsLoggedDay = 5
    static let waterGoal = 10
    static let weighIn = 10
    static let challengeWin = 50
}

enum Level: String, CaseIterable {
    case starter = "Starter"
    case mover = "Mover"
    case active = "Active"
    case champion = "Champion"

    // Points needed to reach the level
    var minPoints: Int {
        switch self {
        case .starter: return 0
        case .mover: return 100
        case .active: return 300
        case .champion: return 600
        }
    }

    // The level for a number of points
    static func level(for points: Int) -> Level {
        var result = Level.starter
        for level in Level.allCases where points >= level.minPoints {
            result = level
        }
        return result
    }
}

// What is saved for one member in users/uid/achievements
struct AchievementState {
    var points = 0
    var currentStreak = 0
    var longestStreak = 0
    var earnedBadgeIDs: [String] = []

    var level: Level {
        Level.level(for: points)
    }
}
