import Foundation
import Observation

@Observable
final class WellnessGoalsViewModel {

    // talks to Firestore
    private let service = WellnessService()

    // the sample values are only for Xcode previews; in the app the screen starts empty
    // until Firestore loads, so made-up numbers never flash on screen
    init() {
        guard service.isAvailable else { return }
        today = DailyWellness(waterLitres: 0, sleepHours: 0, steps: 0, currentWeightKg: 0, startWeightKg: 0)
        weights = []
        waterStreak = 0
    }

    // shown in an alert when loading or saving fails
    var errorMessage: String?

    // MARK: - Data (sample values until Firestore loads)

    var goals = WellnessGoals(
        waterLitres: 2.5,
        goalWeightKg: 70,
        steps: 8_000,
        sleepHours: 8
    )

    var today = DailyWellness(
        waterLitres: 1.5,
        sleepHours: 7,
        steps: 6_400,
        currentWeightKg: 73.8,
        startWeightKg: 80
    )

    // all weigh-ins, oldest first (sample values until Firestore loads)
    var weights: [WeightEntry] = WeightEntry.samples

    // MARK: - Streak and encouragement

    // days in a row the water goal was reached (today counts once it is reached)
    var waterStreak = 3   // sample value until Firestore loads

    // past days from Firestore, used to work out the streak and in Check-in history
    private(set) var pastDays: [String: DailyWellness] = [:]

    // a short message shown at the top when a goal is reached (hides by itself)
    var celebration: Celebration?

    struct Celebration: Identifiable, Equatable {
        let id = UUID()
        let title: String
        let message: String
        let icon: String
    }

    // the line under the title, it changes with today's progress
    // it looks at water, steps, sleep and weight, and talks about the one that matters most now
    var encouragement: String {
        let waterLeft = goals.waterLitres - today.waterLitres
        let glassesLeft = Int((waterLeft / 0.25).rounded(.up))
        let stepsLeft = goals.steps - today.steps
        let sleepShort = goals.sleepHours - today.sleepHours
        let weightPercent = Int(weightProgress * 100)

        // nothing logged yet today
        if today.waterLitres == 0 && today.steps == 0 && today.sleepHours == 0 {
            return waterStreak > 0
                ? "Keep your \(waterStreak)-day streak going. Start with a glass of water."
                : "New day, fresh start. Log your first glass of water."
        }

        // every daily goal reached
        if waterLeft <= 0 && stepsLeft <= 0 && sleepShort <= 0 {
            return "Every goal done today. You're on fire!"
        }

        // almost there: the closest goal first, so it feels easy to finish
        if waterLeft > 0 && glassesLeft <= 2 {
            return "Only \(glassesLeft) more \(glassesLeft == 1 ? "glass" : "glasses") to reach your water goal!"
        }
        if stepsLeft > 0 && stepsProgress >= 0.8 {
            return "Just \(stepsLeft.formatted()) steps left. A short walk will do it!"
        }

        // slept badly: be kind
        if today.sleepHours > 0 && sleepShort >= 2 {
            return "Short night. Take it easy today and aim for bed a bit earlier."
        }

        // far behind on steps
        if stepsLeft > 0 && stepsProgress < 0.5 {
            return "\(stepsLeft.formatted()) steps to go. A 20 minute walk is about 2,000."
        }

        // close to the goal weight
        if weightPercent >= 50 && weightPercent < 100 {
            return "You're \(weightPercent)% of the way to your goal weight. Keep it up!"
        }

        if waterLeft > 0 {
            return "You're \(Int(waterProgress * 100))% of the way to your water goal. Keep going!"
        }
        return "Water goal done! \(max(stepsLeft, 0).formatted()) steps to go."
    }

    var streakText: String {
        waterStreak == 1 ? "1 day" : "\(waterStreak) days"
    }

    // works out the streak from the saved days
    private func updateStreak() {
        let calendar = Calendar.current
        var streak = 0
        var date = Date.now

        // today only counts once its goal is reached, so start from yesterday if not yet
        if today.waterLitres < goals.waterLitres {
            date = calendar.date(byAdding: .day, value: -1, to: date) ?? date
        }

        while true {
            let id = service.dayID(for: date)
            let water = calendar.isDateInToday(date) ? today.waterLitres : pastDays[id]?.waterLitres ?? 0
            guard water >= goals.waterLitres else { break }
            streak += 1
            date = calendar.date(byAdding: .day, value: -1, to: date) ?? date
        }
        waterStreak = streak
    }

    // shows a celebration when a goal goes from not reached to reached
    private func celebrateIfReached(waterBefore: Double, stepsBefore: Int, sleepBefore: Double) {
        if waterBefore < goals.waterLitres && today.waterLitres >= goals.waterLitres {
            updateStreak()
            celebration = Celebration(title: "Water goal reached!",
                                      message: waterStreak > 1 ? "That's a \(waterStreak)-day streak!" : "Nice start, keep it up tomorrow",
                                      icon: "drop.fill")
        } else if stepsBefore < goals.steps && today.steps >= goals.steps {
            celebration = Celebration(title: "Step goal reached!",
                                      message: "\(today.steps.formatted()) steps today",
                                      icon: "figure.walk")
        } else if sleepBefore < goals.sleepHours && today.sleepHours >= goals.sleepHours {
            celebration = Celebration(title: "Well rested!",
                                      message: "You hit your sleep goal",
                                      icon: "moon.fill")
        }
    }

    // MARK: - Recommendations

    // makes the suggestions from the data above
    private let engine = RecommendationEngine()

    // ids of the suggestions the user added or hid today
    // kept on the phone for the day, so they don't come back after closing the app
    private var addedIDs: Set<String> = WellnessGoalsViewModel.savedIDs("added")
    private var hiddenIDs: Set<String> = WellnessGoalsViewModel.savedIDs("hidden")

    // one key per day, so tomorrow starts fresh
    private static func suggestionsKey(_ kind: String) -> String {
        let day = Date.now.formatted(.iso8601.year().month().day())
        return "suggestions-\(kind)-\(day)"
    }

    private static func savedIDs(_ kind: String) -> Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: suggestionsKey(kind)) ?? [])
    }

    private static func saveIDs(_ ids: Set<String>, _ kind: String) {
        UserDefaults.standard.set(Array(ids), forKey: suggestionsKey(kind))
    }

    // all of today's suggestions, they change when the data changes
    var allRecommendations: [Recommendation] {
        engine.suggestions(goals: goals, today: today, weights: weights)
            .filter { !hiddenIDs.contains($0.id) }
            // the most important ones come first
            .sorted { $0.priority.rawValue > $1.priority.rawValue }
            .map { recommendation in
                var copy = recommendation
                copy.isAdded = addedIDs.contains(recommendation.id)
                return copy
            }
    }

    // the main screen only shows the first 3
    var topRecommendations: [Recommendation] {
        Array(allRecommendations.prefix(3))
    }

    var hasHiddenRecommendations: Bool {
        !hiddenIDs.isEmpty
    }

    // change in the last 2 weeks, used in "Why these suggestions?"
    var weightChange: Double? {
        engine.weightChangeLastTwoWeeks(weights)
    }

    // MARK: - Progress (from 0 to 1)

    var waterProgress: Double {
        progress(today.waterLitres, of: goals.waterLitres)
    }

    var sleepProgress: Double {
        progress(today.sleepHours, of: goals.sleepHours)
    }

    var stepsProgress: Double {
        progress(Double(today.steps), of: Double(goals.steps))
    }

    // how close the user is to the goal weight
    // works both ways: losing weight (goal lower) or gaining weight (goal higher)
    var weightProgress: Double {
        let totalChange = goals.goalWeightKg - today.startWeightKg
        let changeSoFar = today.currentWeightKg - today.startWeightKg
        guard totalChange != 0 else { return 1 }
        return min(max(changeSoFar / totalChange, 0), 1)
    }

    // MARK: - Text for the screen

    var waterText: String       { String(format: "%.1f L", today.waterLitres) }
    var waterGoalText: String   { String(format: "of %.1f L", goals.waterLitres) }
    var waterPercentText: String { "\(Int(waterProgress * 100))%" }
    var weightText: String      { WeightFormat.text(today.currentWeightKg) }
    var weightGoalText: String  { "Goal \(WeightFormat.whole(goals.goalWeightKg))" }
    var sleepText: String       { "\(SleepFormat.number(today.sleepHours)) / \(SleepFormat.text(goals.sleepHours))" }
    var stepsText: String       { "\(today.steps.formatted()) / \(goals.steps.formatted())" }

    // MARK: - Actions

    // save new goals from the Set Goals screen
    func updateGoals(_ newGoals: WellnessGoals) {
        let weightChanged = newGoals.goalWeightKg != goals.goalWeightKg
        goals = newGoals
        saveGoals()
        // the goal weight is also in the profile, so both stay the same
        if weightChanged {
            updateProfile(["goalWeightKg": newGoals.goalWeightKg])
        }
    }

    // save the form from the Daily Check-in screen
    func saveCheckIn(_ day: DailyWellness) {
        let before = today
        today = day
        saveToday()
        celebrateIfReached(waterBefore: before.waterLitres, stepsBefore: before.steps, sleepBefore: before.sleepHours)
        updateStreak()
    }

    // clear today's check-in, the weight stays
    func deleteCheckIn() {
        today.waterLitres = 0
        today.sleepHours = 0
        today.steps = 0
        today.mood = nil
        today.note = ""
        saveToday()
    }

    // clear the check-in of an older day (from Check-in history)
    // its challenge score for that day goes back to 0 too, and the streak is worked out again
    func deleteCheckIn(dayID: String) async {
        if dayID == service.dayID(for: .now) {
            deleteCheckIn()
            return
        }
        pastDays[dayID]?.waterLitres = 0
        pastDays[dayID]?.sleepHours = 0
        pastDays[dayID]?.steps = 0
        pastDays[dayID]?.mood = nil
        pastDays[dayID]?.note = ""
        updateStreak()

        guard service.isAvailable else { return }
        do {
            try await service.clearCheckIn(dayID: dayID)
            await challengeService.updateMyScores(dayID: dayID, water: 0, steps: 0, sleep: 0)
        } catch {
            errorMessage = "Couldn't delete this check-in. Check your connection."
        }
    }

    // true if a weigh-in already exists on that day (asks before replacing it)
    func hasWeightEntry(on date: Date) async -> Bool {
        if weights.contains(where: { isSameDay($0.date, date) }) { return true }
        guard service.isAvailable else { return false }
        return (try? await service.hasWeight(on: date)) ?? false
    }

    // save a weigh-in (or replace the one on that day), and update today's weight if it is for today
    func addWeightEntry(_ entry: WeightEntry) async {
        weights.removeAll { isSameDay($0.date, entry.date) }
        weights.append(entry)
        weights.sort { $0.date < $1.date }

        // the newest weigh-in is my current weight, even if I added it for an earlier day
        if let latest = weights.last, isSameDay(latest.date, entry.date) {
            today.currentWeightKg = entry.weightKg
            saveToday()
            updateProfile(["weightKg": entry.weightKg])
        }

        guard service.isAvailable else { return }
        do {
            try await service.saveWeight(entry)
        } catch {
            errorMessage = "Couldn't save your weight. Check your connection."
        }
    }

    // load the weight history from Firestore
    func loadWeights() async {
        guard service.isAvailable else { return }
        do {
            weights = try await service.loadWeights()
        } catch {
            print("Weights load error:", error.localizedDescription)
            errorMessage = "Couldn't load your weight history. Check your connection."
        }
    }

    func deleteWeightEntry(_ entry: WeightEntry) async {
        let wasLatest = weights.last.map { isSameDay($0.date, entry.date) } ?? false
        weights.removeAll { isSameDay($0.date, entry.date) }

        // if the newest weigh-in was deleted, the current weight goes back to the one before it
        // (on this screen and in the profile), so a wrong number doesn't stay
        if wasLatest, let previous = weights.last {
            today.currentWeightKg = previous.weightKg
            saveToday()
            updateProfile(["weightKg": previous.weightKg])
        }

        guard service.isAvailable else { return }
        do {
            try await service.deleteWeight(on: entry.date)
        } catch {
            errorMessage = "Couldn't delete this entry. Check your connection."
        }
    }

    // 1 glass = 250 ml
    func addGlass() {
        addWater(litres: 0.25)
    }

    func addHalfLitre() {
        addWater(litres: 0.5)
    }

    // add water, max is 8 L
    func addWater(litres: Double) {
        let before = today
        today.waterLitres = min(today.waterLitres + litres, 8)
        saveToday()
        celebrateIfReached(waterBefore: before.waterLitres, stepsBefore: before.steps, sleepBefore: before.sleepHours)
    }

    // MARK: - Firestore

    // called when the screen opens
    func load() async {
        // in Xcode previews there is no Firebase, so keep the sample values
        guard service.isAvailable else { return }

        do {
            // the weight and goal weight the user entered when signing up
            let profile = try await service.loadProfile()

            if let savedGoals = try await service.loadGoals() {
                goals = savedGoals
            } else {
                // first time: start from the profile's goal weight
                if let goalWeight = profile?.goalWeightKg, goalWeight > 0 {
                    goals.goalWeightKg = goalWeight
                }
                try await service.saveGoals(goals)
            }

            if let savedToday = try await service.loadToday() {
                today = savedToday
            } else {
                // a new day: water, sleep and steps start at 0, the weight stays
                let lastDay = try await service.loadLatestDay()
                // no saved day yet: the weight comes from the profile
                let profileWeight = (profile?.weightKg ?? 0) > 0 ? profile?.weightKg : nil
                let startWeight = lastDay?.startWeightKg ?? profileWeight ?? today.startWeightKg
                today = DailyWellness(
                    waterLitres: 0,
                    sleepHours: 0,
                    steps: 0,
                    currentWeightKg: lastDay?.currentWeightKg ?? profileWeight ?? today.currentWeightKg,
                    startWeightKg: startWeight
                )
                try await service.saveToday(today)
            }

            // the real weigh-ins, so the suggestions use them (not the samples)
            weights = try await service.loadWeights()

            // the weigh-ins are the real record: the first one is where I started, the newest is now
            if let first = weights.first, let latest = weights.last,
               today.startWeightKg != first.weightKg || today.currentWeightKg != latest.weightKg {
                today.startWeightKg = first.weightKg
                today.currentWeightKg = latest.weightKg
                try await service.saveToday(today)
                updateProfile(["weightKg": latest.weightKg])
            }

            // the last 30 days, for the water streak
            pastDays = try await service.loadRecentDays()
            updateStreak()

            // the goal weight lives in the profile, so the profile always wins
            if let goalWeight = profile?.goalWeightKg, goalWeight > 0, goalWeight != goals.goalWeightKg {
                goals.goalWeightKg = goalWeight
                try await service.saveGoals(goals)
            }

            // no weigh-ins yet: the profile from sign up is the only weight we know
            if weights.isEmpty, let profile, profile.weightKg > 0 {
                today.currentWeightKg = profile.weightKg
                today.startWeightKg = profile.weightKg
                try await service.saveToday(today)
            }
        } catch {
            // shows the real reason in the Xcode console
            print("Wellness load error:", error.localizedDescription)
            errorMessage = "Couldn't load your wellness data. Check your connection."
        }
    }

    // Feature 7: today's water and steps also count in my live challenges
    private let challengeService = ChallengeService()

    private func saveToday() {
        guard service.isAvailable else { return }
        let day = today
        Task {
            await challengeService.updateMyScores(dayID: service.dayID(for: .now),
                                                  water: day.waterLitres, steps: day.steps,
                                                  sleep: day.sleepHours)
        }
        Task {
            do {
                try await service.saveToday(today)
            } catch {
                errorMessage = "Couldn't save your water. Check your connection."
            }
        }
    }

    // the view sets this, so the profile kept in memory by Feature 1 changes too
    // (without it Edit Profile shows the old weight until the app restarts)
    var onProfileUpdate: (([String: Any]) -> Void)?

    private func updateProfile(_ fields: [String: Any]) {
        onProfileUpdate?(fields)
        guard service.isAvailable else { return }
        Task {
            try? await service.updateProfile(fields)
        }
    }

    private func saveGoals() {
        guard service.isAvailable else { return }
        Task {
            do {
                try await service.saveGoals(goals)
            } catch {
                errorMessage = "Couldn't save your goals. Check your connection."
            }
        }
    }

    // mark a suggestion as added
    func add(_ recommendation: Recommendation) {
        addedIDs.insert(recommendation.id)
        Self.saveIDs(addedIDs, "added")
        // the water tip also adds a glass
        if recommendation.id == "water" {
            addGlass()
        }
    }

    // hide a suggestion
    func dismiss(_ recommendation: Recommendation) {
        hiddenIDs.insert(recommendation.id)
        Self.saveIDs(hiddenIDs, "hidden")
    }

    // bring back the hidden suggestions
    func showHiddenRecommendations() {
        hiddenIDs.removeAll()
        Self.saveIDs(hiddenIDs, "hidden")
    }

    // MARK: - Helpers

    private func isSameDay(_ first: Date, _ second: Date) -> Bool {
        Calendar.current.isDate(first, inSameDayAs: second)
    }

    // divides value by total and keeps it between 0 and 1
    private func progress(_ value: Double, of total: Double) -> Double {
        guard total > 0 else { return 0 }
        return min(max(value / total, 0), 1)
    }
}
