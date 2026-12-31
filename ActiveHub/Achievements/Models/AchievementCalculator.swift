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

    // 150 minutes of exercise a week is the usual health guideline for adults
    static let activeWeekMinutes = 150

    // "On target" means a day with calories within 10% of the member's calorie target
    static let onTargetMargin = 0.10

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
        let waterLoggedDays = Set(activity.wellnessDays
            .filter { $0.litres > 0 }
            .map { calendar.startOfDay(for: $0.day) })
        let waterGoal = activity.waterGoalLitres ?? defaultWaterGoal
        let waterGoalDays = Set(activity.wellnessDays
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

        // Habit builder, 150-minute week and All-rounder (Feature 3)
        let sortedWorkouts = activity.workouts.sorted { $0.date < $1.date }
        var habitBuilderDate: Date?
        if sortedWorkouts.count >= 10 {
            habitBuilderDate = calendar.startOfDay(for: sortedWorkouts[9].date)
        }

        var minutesByWeek: [Date: Int] = [:]
        var activeWeekDate: Date?
        for workout in sortedWorkouts {
            let week = weekStart(of: workout.date, calendar: calendar)
            minutesByWeek[week, default: 0] += workout.minutes
            if activeWeekDate == nil, (minutesByWeek[week] ?? 0) >= activeWeekMinutes {
                activeWeekDate = calendar.startOfDay(for: workout.date)
            }
        }
        let minutesThisWeek = minutesByWeek[weekStart(of: today, calendar: calendar)] ?? 0

        var seenTypes = Set<String>()
        var allRounderDate: Date?
        for workout in sortedWorkouts {
            seenTypes.insert(workout.type)
            if allRounderDate == nil, seenTypes.count >= 3 {
                allRounderDate = calendar.startOfDay(for: workout.date)
            }
        }

        // Full day logged and On target (Feature 4)
        var mealsByDay: [Date: Set<String>] = [:]
        var caloriesByDay: [Date: Double] = [:]
        for meal in activity.meals {
            let day = calendar.startOfDay(for: meal.day)
            mealsByDay[day, default: []].insert(meal.meal)
            caloriesByDay[day, default: 0] += meal.calories
        }
        let mainMeals: Set<String> = ["breakfast", "lunch", "dinner"]
        let fullDays = mealsByDay.filter { mainMeals.isSubset(of: $0.value) }.keys.sorted()
        let mainMealsToday = mealsByDay[today]?.intersection(mainMeals).count ?? 0

        // Only finished days count, so a day that is still being logged cannot add the badge and then lose it
        var onTargetDays: [Date] = []
        if let target = activity.calorieTarget, target > 0 {
            let low = Double(target) * (1 - onTargetMargin)
            let high = Double(target) * (1 + onTargetMargin)
            onTargetDays = caloriesByDay
                .filter { $0.key < today && $0.value >= low && $0.value <= high }
                .keys.sorted()
        }

        // Well rested and Step streak (Feature 6). They need goals, so no goals means no days.
        var sleepGoalDays = Set<Date>()
        if let goal = activity.sleepGoalHours {
            sleepGoalDays = Set(activity.wellnessDays
                .filter { $0.sleepHours > 0 && $0.sleepHours >= goal }
                .map { calendar.startOfDay(for: $0.day) })
        }
        var stepGoalDays = Set<Date>()
        if let goal = activity.stepGoal, goal > 0 {
            stepGoalDays = Set(activity.wellnessDays
                .filter { $0.steps >= goal }
                .map { calendar.startOfDay(for: $0.day) })
        }
        let sleepRuns = runs(of: sleepGoalDays, step: .day, calendar: calendar)
        let sleepStreak = currentRun(of: sleepGoalDays, endingAt: today, step: .day, calendar: calendar)
        let stepRuns = runs(of: stepGoalDays, step: .day, calendar: calendar)
        let stepStreak = currentRun(of: stepGoalDays, endingAt: today, step: .day, calendar: calendar)

        // Goal reached: the first weigh-in that is at the goal weight, coming from the first weigh-in
        let sortedWeights = activity.weights.sorted { $0.date < $1.date }
        var goalReachedDate: Date?
        var goalDone = 0
        var goalTotal = 1
        if let goal = activity.goalWeightKg, let first = sortedWeights.first, let latest = sortedWeights.last,
           first.kg != goal {
            let losing = first.kg > goal
            let reached = sortedWeights.first { losing ? $0.kg <= goal : $0.kg >= goal }
            goalReachedDate = reached.map { calendar.startOfDay(for: $0.date) }
            let total = abs(first.kg - goal)
            let done = losing ? first.kg - latest.kg : latest.kg - first.kg
            goalTotal = max(Int(total.rounded()), 1)
            goalDone = min(max(Int(done.rounded()), 0), goalTotal)
        }

        // Which badges are earned, and when
        var earned: [String: Date] = [:]
        if let first = workoutDays.min() { earned["firstWorkout"] = first }
        if let date = dateReaching(7, in: loggedRuns) { earned["streak7"] = date }
        if let date = dateReaching(30, in: loggedRuns) { earned["streak30"] = date }
        if let date = foodTrackerDate { earned["foodTracker"] = date }
        if let date = dateReaching(7, in: waterRuns) { earned["hydrationHero"] = date }
        if let date = weighInHabitDate { earned["weighInHabit"] = date }
        if let date = habitBuilderDate { earned["habitBuilder"] = date }
        if let date = activeWeekDate { earned["activeWeek"] = date }
        if let date = allRounderDate { earned["allRounder"] = date }
        if let date = fullDays.first { earned["fullDay"] = date }
        if onTargetDays.count >= 3 { earned["onTarget"] = onTargetDays[2] }
        if let date = dateReaching(5, in: sleepRuns) { earned["wellRested"] = date }
        if let date = dateReaching(5, in: stepRuns) { earned["stepStreak"] = date }
        if let date = goalReachedDate { earned["goalReached"] = date }
        if let date = activity.firstFriendDate {
            earned["betterTogether"] = savedDates["betterTogether"] ?? calendar.startOfDay(for: date)
        }

        // These have no log to read the day from, so the first day we saw them is kept
        var withoutDate: [String] = []
        if activity.hasWellnessGoals { withoutDate.append("goalSetter") }
        if activity.challengesJoined >= 1 { withoutDate.append("teamPlayer") }
        if activity.challengesJoined >= 3 { withoutDate.append("challengeRegular") }
        if activity.groupCount >= 1 { withoutDate.append("groupMember") }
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
            "challengeWinner": BadgeProgress(current: min(activity.challengeWins, 1), target: 1, unit: "challenge won"),
            "habitBuilder": BadgeProgress(current: activity.workouts.count, target: 10, unit: "workouts"),
            "activeWeek": BadgeProgress(current: minutesThisWeek, target: activeWeekMinutes, unit: "minutes this week"),
            "allRounder": BadgeProgress(current: seenTypes.count, target: 3, unit: "workout types"),
            "fullDay": BadgeProgress(current: mainMealsToday, target: 3, unit: "meals today"),
            "onTarget": BadgeProgress(current: onTargetDays.count, target: 3, unit: "days on target"),
            "wellRested": BadgeProgress(current: sleepStreak, target: 5, unit: "nights in a row"),
            "stepStreak": BadgeProgress(current: stepStreak, target: 5, unit: "days in a row"),
            "goalReached": BadgeProgress(current: goalDone, target: goalTotal, unit: "kg"),
            "challengeRegular": BadgeProgress(current: activity.challengesJoined, target: 3, unit: "challenges joined"),
            "betterTogether": BadgeProgress(current: activity.firstFriendDate == nil ? 0 : 1, target: 1, unit: "friend added"),
            "groupMember": BadgeProgress(current: min(activity.groupCount, 1), target: 1, unit: "group joined")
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
