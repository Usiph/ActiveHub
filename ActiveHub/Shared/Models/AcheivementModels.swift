//
//  AcheivementModels.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 03/12/2026.
//

import Foundation

// Feature 5 (Ahmed): badges, levels and points. The first 9 badges come from the "Badge and streak rules"
// table of the Feature List. The others are built on the data that Features 3, 4, 6, 7 and 8 already save.

// The groups the badges are shown in
enum BadgeCategory: String, CaseIterable, Identifiable {
    case consistency = "Consistency"
    case workouts = "Workouts"
    case nutrition = "Nutrition"
    case wellness = "Wellness"
    case challenges = "Challenges"
    case community = "Community"

    var id: String { rawValue }
}

struct Badge: Identifiable {
    let id: String
    let name: String
    let requirement: String
    let points: Int
    let icon: String   // SF Symbol name
    var category: BadgeCategory = .consistency
    var why: String = ""   // why the badge is worth earning, shown on Badge details

    // Every badge and how to earn it
    static let all = [
        // Consistency
        Badge(id: "streak7", name: "7-day streak", requirement: "Log something on 7 days in a row.",
              points: 30, icon: "flame.fill", category: .consistency,
              why: "A week in a row is when logging stops feeling like effort and starts to feel like a routine."),
        Badge(id: "streak30", name: "30-day streak", requirement: "Keep the streak for 30 days.",
              points: 100, icon: "flame.circle.fill", category: .consistency,
              why: "A month of daily activity is a real habit, and it is the hardest badge to earn."),

        // Workouts (Feature 3)
        Badge(id: "firstWorkout", name: "First workout", requirement: "Finish your first workout.",
              points: 10, icon: "figure.run", category: .workouts,
              why: "Starting is the hardest part. One finished workout shows you have begun."),
        Badge(id: "habitBuilder", name: "Habit builder", requirement: "Finish 10 workouts.",
              points: 30, icon: "repeat", category: .workouts,
              why: "Ten workouts is where exercise turns from a plan into a routine."),
        Badge(id: "activeWeek", name: "150-minute week", requirement: "Work out for 150 minutes in one week.",
              points: 30, icon: "timer", category: .workouts,
              why: "150 minutes a week is the amount that health guidelines, like the WHO's, recommend for adults."),
        Badge(id: "allRounder", name: "All-rounder", requirement: "Log 3 different types of workout.",
              points: 20, icon: "figure.mixed.cardio", category: .workouts,
              why: "Mixing strength, cardio and yoga trains your whole body and keeps training interesting."),

        // Nutrition (Feature 4)
        Badge(id: "foodTracker", name: "Food tracker", requirement: "Log meals on 5 days in a week.",
              points: 20, icon: "fork.knife", category: .nutrition,
              why: "Five days of logging gives an honest picture of how you really eat."),
        Badge(id: "fullDay", name: "Full day logged", requirement: "Log breakfast, lunch and dinner on the same day.",
              points: 15, icon: "list.clipboard.fill", category: .nutrition,
              why: "Skipped meals leave gaps in your diary, so your calorie and protein totals cannot be trusted."),
        Badge(id: "onTarget", name: "On target", requirement: "Finish 3 days within 10% of your calorie target.",
              points: 30, icon: "scope", category: .nutrition,
              why: "Your calorie target is what your plan is built on. Hitting it is what moves your weight."),

        // Wellness (Feature 6)
        Badge(id: "goalSetter", name: "Goal setter", requirement: "Set your first wellness goals.",
              points: 10, icon: "target", category: .wellness,
              why: "A goal turns \"get fitter\" into something you can measure."),
        Badge(id: "hydrationHero", name: "Hydration hero", requirement: "Reach the water goal on 7 days in a row.",
              points: 30, icon: "drop.fill", category: .wellness,
              why: "Water supports your energy and recovery. A week at your goal shows it is a habit."),
        Badge(id: "wellRested", name: "Well rested", requirement: "Reach your sleep goal 5 nights in a row.",
              points: 25, icon: "bed.double.fill", category: .wellness,
              why: "Your body recovers from training while you sleep, and tiredness makes it harder to stick to your plan."),
        Badge(id: "stepStreak", name: "Step streak", requirement: "Reach your step goal 5 days in a row.",
              points: 25, icon: "figure.walk", category: .wellness,
              why: "Daily steps add up to most of the movement you do, including on rest days."),
        Badge(id: "weighInHabit", name: "Weigh-in habit", requirement: "Record a weight for 4 weeks in a row.",
              points: 20, icon: "scalemass.fill", category: .wellness,
              why: "One reading can mislead. Four weeks in a row shows your real trend."),
        Badge(id: "goalReached", name: "Goal reached", requirement: "Reach your goal weight.",
              points: 100, icon: "flag.checkered", category: .wellness,
              why: "It is the target you set in Wellness goals, and the reason the whole plan exists."),

        // Challenges (Feature 7)
        Badge(id: "teamPlayer", name: "Team player", requirement: "Join your first challenge.",
              points: 10, icon: "person.3.fill", category: .challenges,
              why: "Training against friends keeps you showing up on the days you would skip."),
        Badge(id: "challengeRegular", name: "Challenge regular", requirement: "Join 3 challenges.",
              points: 20, icon: "person.badge.plus", category: .challenges,
              why: "Joining once is curiosity. Joining three times shows that friendly competition works for you."),
        Badge(id: "challengeWinner", name: "Challenge winner", requirement: "Finish first in a challenge.",
              points: 50, icon: "trophy.fill", category: .challenges,
              why: "Competing pushes you further than you would go alone."),

        // Community (Feature 8)
        Badge(id: "betterTogether", name: "Better together", requirement: "Add your first friend.",
              points: 10, icon: "person.2.fill", category: .community,
              why: "People with someone to train with tend to stay consistent for longer."),
        Badge(id: "groupMember", name: "Group member", requirement: "Join or start a group.",
              points: 10, icon: "person.3.sequence.fill", category: .community,
              why: "Groups give you a place to share progress and meet people with the same interest.")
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
