//
//  AchievementCalculator.swift
//  ActiveHub
//
//  Created by BP-36-215-01 on 24/12/2026.
//

import Foundation

enum AchievementCalculator {

    // Used until the member saves a water goal in Wellness goals
    static let defaultWaterGoal = 2.0

    // savedDates keeps the earned date of badges that have no log to read it from
    static func calculate(activity: ActivityData,
                          savedDates: [String: Date] = [:],
                          now: Date = .now,
                          calendar: Calendar = .current) -> AchievementResult {

        let today = calendar.startOfDay(for: now)

        // Every log becomes a plain day (no time)
        let workoutDays = Set(activity.workoutDates.map { calendar.startOfDay(for: $0) })
        let mealDays = Set(activity.mealDates.map { calendar.startOfDay(for: $0) })
        let weighInDays = Set(activity.weighInDates.map { calendar.startOfDay(for: $0) })
        let waterLoggedDays = Set(activity.waterDays
            .filter { $0.litres > 0 }
            .map { calendar.startOfDay(for: $0.day) })
        let waterGoal = activity.waterGoalLitres ?? defaultWaterGoal
        let waterGoalDays = Set(activity.waterDays
            .filter { $0.litres > 0 && $0.litres >= waterGoal }
            .map { calendar.startOfDay(for: $0.day) })

        // Streak: a day counts when a workout, a meal or water was logged
        let loggedDays = workoutDays.union(mealDays).union(waterLoggedDays)
        let loggedRuns = runs(of: loggedDays, step: .day, calendar: calendar)
        let currentStreak = currentRun(of: loggedDays, endingAt: today, step: .day, calendar: calendar)
        let longestStreak = loggedRuns.map { $0.count }.max() ?? 0

        // Hydration hero: the water goal on days in a row
        let waterRuns = runs(of: waterGoalDays, step: .day, calendar: calendar)
        let waterStreak = currentRun(of: waterGoalDays, endingAt: today, step: .day, calendar: calendar)

        // Food tracker: meals on 5 days of the same week
        var mealsByWeek: [Date: [Date]] = [:]
        for day in mealDays {
            mealsByWeek[weekStart(of: day, calendar: calendar), default: []].append(day)
        }
        let foodTrackerDate = mealsByWeek.values
            .compactMap { days -> Date? in
                let sorted = days.sorted()
                return sorted.count >= 5 ? sorted[4] : nil
            }
            .min()
        let mealDaysThisWeek = mealsByWeek[weekStart(of: today, calendar: calendar)]?.count ?? 0

        // Weigh-in habit: a weigh-in in 4 weeks in a row
        let weighWeeks = Set(weighInDays.map { weekStart(of: $0, calendar: calendar) })
        let weighRuns = runs(of: weighWeeks, step: .weekOfYear, calendar: calendar)
        let weighStreak = currentRun(of: weighWeeks,
                                     endingAt: weekStart(of: today, calendar: calendar),
                                     step: .weekOfYear, calendar: calendar)
        var weighInHabitDate: Date?
        if let run = weighRuns.first(where: { $0.count >= 4 }) {
            let fourthWeek = run[3]
            weighInHabitDate = weighInDays
                .filter { weekStart(of: $0, calendar: calendar) == fourthWeek }
                .min() ?? fourthWeek
        }

        // Which badges are earned, and when
        var earned: [String: Date] = [:]
        if let first = workoutDays.min() { earned["firstWorkout"] = first }
        if let date = dateReaching(7, in: loggedRuns) { earned["streak7"] = date }
        if let date = dateReaching(30, in: loggedRuns) { earned["streak30"] = date }
        if let date = foodTrackerDate { earned["foodTracker"] = date }
        if let date = dateReaching(7, in: waterRuns) { earned["hydrationHero"] = date }
        if let date = weighInHabitDate { earned["weighInHabit"] = date }

        // These have no log to read the day from, so the first day we saw them is kept
        var withoutDate: [String] = []
        if activity.hasWellnessGoals { withoutDate.append("goalSetter") }
        if activity.challengesJoined >= 1 { withoutDate.append("teamPlayer") }
        if activity.challengeWins >= 1 { withoutDate.append("challengeWinner") }
        for id in withoutDate {
            earned[id] = savedDates[id] ?? today
        }

        // Points: every action, plus the points of each earned badge
        var points = activity.workoutDates.count * PointRule.workout
        points += mealDays.count * PointRule.mealsLoggedDay
        points += waterGoalDays.count * PointRule.waterGoal
        points += weighInDays.count * PointRule.weighIn
        points += activity.challengeWins * PointRule.challengeWin
        for badge in Badge.all where earned[badge.id] != nil {
            points += badge.points
        }

        // Progress of every badge, for the screens
        var progress: [String: BadgeProgress] = [
            "firstWorkout": BadgeProgress(current: min(activity.workoutDates.count, 1), target: 1, unit: "workout"),
            "streak7": BadgeProgress(current: currentStreak, target: 7, unit: "days"),
            "streak30": BadgeProgress(current: currentStreak, target: 30, unit: "days"),
            "foodTracker": BadgeProgress(current: mealDaysThisWeek, target: 5, unit: "days this week"),
            "hydrationHero": BadgeProgress(current: waterStreak, target: 7, unit: "days"),
            "weighInHabit": BadgeProgress(current: weighStreak, target: 4, unit: "weeks"),
            "goalSetter": BadgeProgress(current: activity.hasWellnessGoals ? 1 : 0, target: 1, unit: "wellness goals set"),
            "teamPlayer": BadgeProgress(current: min(activity.challengesJoined, 1), target: 1, unit: "challenge joined"),
            "challengeWinner": BadgeProgress(current: min(activity.challengeWins, 1), target: 1, unit: "challenge won")
        ]
        // A badge that is earned stays full, even if the streak is lower now
        for id in earned.keys {
            if let target = progress[id]?.target {
                progress[id]?.current = target
            }
        }

        return AchievementResult(points: points,
                                 currentStreak: currentStreak,
                                 longestStreak: longestStreak,
                                 workoutCount: activity.workoutDates.count,
                                 earned: earned,
                                 badgeProgress: progress)
    }

    // Helpers

    // Groups days (or weeks) that follow each other, oldest first
    private static func runs(of dates: Set<Date>,
                             step: Calendar.Component,
                             calendar: Calendar) -> [[Date]] {
        var result: [[Date]] = []
        var current: [Date] = []
        for date in dates.sorted() {
            if let last = current.last, calendar.date(byAdding: step, value: 1, to: last) == date {
                current.append(date)
            } else {
                if !current.isEmpty { result.append(current) }
                current = [date]
            }
        }
        if !current.isEmpty { result.append(current) }
        return result
    }

    // The run that is still alive: it ends today, or yesterday if today has nothing yet
    // (the streak only breaks after a full day with nothing logged)
    private static func currentRun(of dates: Set<Date>,
                                   endingAt today: Date,
                                   step: Calendar.Component,
                                   calendar: Calendar) -> Int {
        var cursor = today
        if !dates.contains(cursor) {
            guard let previous = calendar.date(byAdding: step, value: -1, to: today) else { return 0 }
            cursor = previous
        }
        var count = 0
        while dates.contains(cursor) {
            count += 1
            guard let previous = calendar.date(byAdding: step, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return count
    }

    // The day a run first reached the given length
    private static func dateReaching(_ length: Int, in runs: [[Date]]) -> Date? {
        runs.filter { $0.count >= length }.map { $0[length - 1] }.min()
    }

    private static func weekStart(of date: Date, calendar: Calendar) -> Date {
        calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? calendar.startOfDay(for: date)
    }
}
