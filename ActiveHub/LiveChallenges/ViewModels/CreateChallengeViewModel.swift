import Foundation
import Observation

@Observable
final class CreateChallengeViewModel {

    private let service = ChallengeService()

    var title = ""
    var metric: ChallengeMetric = .water
    var mode: ChallengeMode = .mostTotal
    var targetText = ""

    // called by the view when the type or mode changes
    func resetTarget() {
        targetText = Self.suggestedTarget(metric, mode)
    }
    var startDate = Date.now
    var lengthDays = 7
    var friends: [AppUser] = []          // picked in Select Friends

    var triedToSave = false
    var isSaving = false
    var errorMessage: String?

    let lengthOptions = [3, 7, 14, 30]
    static let maxFriends = 10

    var endDate: Date {
        let calendar = Calendar.current
        let lastDay = calendar.date(byAdding: .day, value: lengthDays - 1, to: calendar.startOfDay(for: startDate)) ?? startDate
        // the end of the last day
        return calendar.date(bySettingHour: 23, minute: 59, second: 59, of: lastDay) ?? lastDay
    }

    // MARK: - Validation

    var titleError: String? {
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { return "Give your challenge a name" }
        if trimmed.count < 3 { return "Use at least 3 characters" }
        if trimmed.count > 40 { return "Keep it under 40 characters" }
        return nil
    }

    var friendsError: String? {
        if friends.isEmpty { return "Pick at least one friend" }
        if friends.count > Self.maxFriends { return "You can invite up to \(Self.maxFriends) friends" }
        return nil
    }

    // MARK: - Target

    // a sensible starting number when the type or mode changes
    static func suggestedTarget(_ metric: ChallengeMetric, _ mode: ChallengeMode) -> String {
        switch (mode, metric) {
        case (.mostTotal, _): return ""
        case (.dailyGoal, .water): return "2"
        case (.dailyGoal, .steps): return "10000"
        case (.dailyGoal, .sleep): return "8"
        case (.firstToTarget, .water): return "10"
        case (.firstToTarget, .steps): return "50000"
        case (.firstToTarget, .sleep): return "40"
        }
    }

    var target: Double? {
        // steps like "50,000" drop the comma, litres and hours read "," as "."
        let number = Double(targetText.replacingOccurrences(of: ",", with: metric == .steps ? "" : ".").trimmingCharacters(in: .whitespaces))
        return number?.isFinite == true ? number : nil
    }

    // the smallest and biggest target that make sense
    // a daily goal can't be over the daily cap, and "First to" has to be reachable in the time given
    var targetRange: ClosedRange<Double> {
        let cap = metric.dailyCap
        switch mode {
        case .mostTotal: return 0...0
        case .dailyGoal:
            switch metric {
            case .water: return 0.5...cap
            case .steps: return 1_000...cap
            case .sleep: return 4...cap
            }
        case .firstToTarget:
            let most = cap * Double(lengthDays)
            switch metric {
            case .water: return 1...most
            case .steps: return 5_000...most
            case .sleep: return 6...most
            }
        }
    }

    var targetError: String? {
        guard mode != .mostTotal else { return nil }
        guard let value = target, value > 0 else { return "Enter a target" }
        if metric == .steps && value.rounded() != value { return "Steps have to be a whole number" }
        let range = targetRange
        if value < range.lowerBound { return "At least \(metric.format(range.lowerBound))" }
        if value > range.upperBound {
            return mode == .dailyGoal
                ? "A day counts up to \(metric.format(range.upperBound))"
                : "Too high to reach in \(lengthDays) days (max \(metric.format(range.upperBound)))"
        }
        return nil
    }

    var targetUnit: String {
        switch metric {
        case .water: return "L"
        case .steps: return "steps"
        case .sleep: return "hours"
        }
    }

    var isValid: Bool {
        titleError == nil && friendsError == nil && targetError == nil
    }

    var friendsText: String {
        switch friends.count {
        case 0: return "None yet"
        case 1: return friends[0].name
        default: return "\(friends[0].name) and \(friends.count - 1) more"
        }
    }

    // MARK: - Save

    // true when saved, so the screen can close
    func create() async -> Bool {
        triedToSave = true
        guard isValid else { return false }

        isSaving = true
        defer { isSaving = false }

        let myID = service.currentUserID
        let challenge = Challenge(id: "",
                                  title: title.trimmingCharacters(in: .whitespaces),
                                  metric: metric,
                                  startDate: Calendar.current.startOfDay(for: startDate),
                                  endDate: endDate,
                                  creatorID: myID,
                                  participantIDs: [myID] + friends.map(\.id),
                                  mode: mode,
                                  target: mode == .mostTotal ? 0 : (target ?? 0))

        guard service.isAvailable else { return true }

        var names = Dictionary(uniqueKeysWithValues: friends.map { ($0.id, $0.name) })
        names[myID] = await service.myName()

        // today's water or steps from Feature 6, so my score doesn't start at 0
        let wellness = WellnessService()
        var myToday: (dayID: String, value: Double)?
        if let today = try? await wellness.loadToday() {
            myToday = (wellness.dayID(for: .now),
                       metric.value(water: today.waterLitres, steps: today.steps, sleep: today.sleepHours))
        }

        do {
            try await service.createChallenge(challenge, names: names, myToday: myToday)
            return true
        } catch {
            print("Create challenge error:", error.localizedDescription)
            errorMessage = "Couldn't create the challenge. Check your connection."
            return false
        }
    }
}
