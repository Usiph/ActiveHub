import Foundation

// makes suggestions from the user's own data using simple rules
// each rule looks at one thing (water, steps, sleep, mood, weight)
struct RecommendationEngine {

    func suggestions(goals: WellnessGoals, today: DailyWellness,
                     weights: [WeightEntry]) -> [Recommendation] {
        var list: [Recommendation] = []

        if let water = waterRule(goals: goals, today: today) { list.append(water) }
        if let steps = stepsRule(goals: goals, today: today) { list.append(steps) }
        if let weight = weightRule(goals: goals, weights: weights) { list.append(weight) }
        if let mood = moodRule(today: today) { list.append(mood) }
        if let sleep = sleepRule(goals: goals, today: today) { list.append(sleep) }

        // nothing to fix today
        if list.isEmpty {
            list.append(Recommendation(
                id: "onTrack", kind: .tip,
                title: "You're on track today",
                detail: "Keep it up!",
                reason: "Your water, steps and sleep are all close to your goals.",
                buttonTitle: "Got it",
                priority: .low))
        }
        return list
    }

    // weight change in the last 2 weeks, nil if there are less than 2 weigh-ins
    func weightChangeLastTwoWeeks(_ weights: [WeightEntry]) -> Double? {
        let twoWeeksAgo = Calendar.current.date(byAdding: .day, value: -14, to: .now) ?? .now
        let recent = weights.filter { $0.date >= twoWeeksAgo }
        guard let first = recent.first, let last = recent.last, recent.count > 1 else { return nil }
        return last.weightKg - first.weightKg
    }

    // MARK: - Rules

    // not at the water goal yet
    private func waterRule(goals: WellnessGoals, today: DailyWellness) -> Recommendation? {
        let left = goals.waterLitres - today.waterLitres
        guard left > 0 else { return nil }

        return Recommendation(
            id: "water", kind: .tip,
            title: "Drink a glass of water",
            detail: String(format: "You are %.1f L away from your water goal", left),
            reason: String(format: "You had %.1f L of your %.1f L water goal today.",
                           today.waterLitres, goals.waterLitres),
            buttonTitle: "+1 glass",
            priority: left > goals.waterLitres / 2 ? .medium : .low)
    }

    // walked less than 70% of the step goal
    private func stepsRule(goals: WellnessGoals, today: DailyWellness) -> Recommendation? {
        guard Double(today.steps) < Double(goals.steps) * 0.7 else { return nil }

        let left = goals.steps - today.steps
        // about 100 steps in a minute, between 10 and 45 minutes, rounded to 5
        let minutes = min(max(left / 100, 10), 45) / 5 * 5

        return Recommendation(
            id: "steps", kind: .workout,
            title: "\(minutes) minute walk",
            detail: "About \(left.formatted()) steps left today",
            reason: "You walked \(today.steps.formatted()) of your \(goals.steps.formatted()) step goal.",
            buttonTitle: "Plan it",
            priority: Double(today.steps) < Double(goals.steps) * 0.3 ? .high : .medium)
    }

    // slept more than 1 hour less than the goal
    private func sleepRule(goals: WellnessGoals, today: DailyWellness) -> Recommendation? {
        guard today.sleepHours > 0, today.sleepHours < goals.sleepHours - 1 else { return nil }

        return Recommendation(
            id: "sleep", kind: .tip,
            title: "Go to bed 30 minutes earlier",
            detail: "You slept \(SleepFormat.text(today.sleepHours)) last night",
            reason: "Your sleep goal is \(SleepFormat.text(goals.sleepHours)), but you slept \(SleepFormat.text(today.sleepHours)).",
            buttonTitle: "Got it",
            priority: goals.sleepHours - today.sleepHours >= 2 ? .high : .medium)
    }

    // felt tired or low in the daily check-in
    private func moodRule(today: DailyWellness) -> Recommendation? {
        guard today.mood == .tired || today.mood == .low, let mood = today.mood else { return nil }

        return Recommendation(
            id: "mood", kind: .workout,
            title: "10 minute stretching",
            detail: "Light movement can help when you feel \(mood.rawValue)",
            reason: "You said you feel \(mood.rawValue) in today's check-in.",
            buttonTitle: "Plan it",
            priority: mood == .low ? .high : .medium)
    }

    // looks at the weight in the last 2 weeks and the goal weight
    private func weightRule(goals: WellnessGoals, weights: [WeightEntry]) -> Recommendation? {
        guard let latest = weights.last,
              let change = weightChangeLastTwoWeeks(weights) else {
            return Recommendation(
                id: "weighIn", kind: .tip,
                title: "Log your weight",
                detail: "Weigh in once a week to see your progress",
                reason: "You don't have 2 weigh-ins in the last 2 weeks yet.",
                buttonTitle: "Got it",
            priority: .medium)
        }

        let goal = goals.goalWeightKg
        let current = latest.weightKg

        // reached the goal (half a kg up or down is fine)
        if abs(current - goal) <= 0.5 {
            return Recommendation(
                id: "goalReached", kind: .tip,
                title: "You reached your goal weight!",
                detail: "Set a new goal to keep going",
                reason: "Your last weigh-in (\(WeightFormat.text(current))) is at your goal of \(WeightFormat.whole(goal)).",
                buttonTitle: "Nice!",
            priority: .low)
        }

        // wants to gain weight
        if current < goal {
            return Recommendation(
                id: "gain", kind: .meal,
                title: "Add a healthy snack",
                detail: "Nuts, yogurt or a fruit smoothie",
                reason: "Your goal (\(WeightFormat.whole(goal))) is higher than your last weigh-in (\(WeightFormat.text(current))).",
                buttonTitle: "I'll do it",
            priority: .medium)
        }

        // wants to lose weight and it's going down
        if change < 0 {
            return Recommendation(
                id: "strength", kind: .workout,
                title: "20 minute strength session",
                detail: "Helps you keep muscle while you lose weight",
                reason: "You lost \(WeightFormat.text(-change)) in the last 2 weeks. Nice work!",
                buttonTitle: "Plan it",
            priority: .low)
        }

        // wants to lose weight but it's the same or going up
        return Recommendation(
            id: "protein", kind: .meal,
            title: "Protein-rich lunch bowl",
            detail: "Keeps you full for longer",
            reason: change > 0
                ? "Your weight went up \(WeightFormat.text(change)) in the last 2 weeks, and your goal is lower."
                : "Your weight stayed the same in the last 2 weeks, and your goal is lower.",
            buttonTitle: "I'll do it",
            priority: change > 0 ? .high : .medium)
    }
}
