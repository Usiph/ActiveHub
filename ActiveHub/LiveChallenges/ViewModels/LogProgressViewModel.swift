import Foundation
import Observation

// log water or steps straight from a challenge, it saves to Wellness Goals too
@Observable
final class LogProgressViewModel {

    private let service = ChallengeService()

    let metric: ChallengeMetric
    var today: Double = 0           // what I already logged today
    var customText = ""
    var isSaving = false
    var savedAmount: Double?        // shows "+0.5 L added" for a moment
    var errorMessage: String?

    init(metric: ChallengeMetric) {
        self.metric = metric
    }

    // the quick buttons
    var quickAmounts: [Double] {
        switch metric {
        case .water: return [0.25, 0.5, 1.0]
        case .steps: return [1_000, 2_500, 5_000]
        case .sleep: return [6, 7, 8]
        }
    }

    func label(for amount: Double) -> String {
        switch metric {
        case .water: return "+\(amount.formatted()) L"
        case .steps: return "+\(Int(amount).formatted())"
        case .sleep: return "\(amount.formatted()) h"
        }
    }

    var customPlaceholder: String {
        switch metric {
        case .water: return "Other amount (L)"
        case .steps: return "Other amount (steps)"
        case .sleep: return "Hours slept"
        }
    }

    // the typed amount, nil if it's empty or not allowed
    var customAmount: Double? {
        // steps like "6,000" drop the comma, litres and hours read "," as "."
        let text = customText.replacingOccurrences(of: ",", with: metric == .steps ? "" : ".").trimmingCharacters(in: .whitespaces)
        guard let value = Double(text), value.isFinite, value > 0 else { return nil }
        return value
    }

    var customError: String? {
        guard !customText.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        guard let value = customAmount else { return "Enter a number above 0" }
        switch metric {
        case .water where value > 3:      return "Up to 3 L at a time"
        case .steps where value > 30_000: return "Up to 30,000 steps at a time"
        case .steps where value.rounded() != value: return "Steps have to be a whole number"
        case .sleep where value > 16:     return "Up to 16 hours"
        default: return nil
        }
    }

    var canAddCustom: Bool { customAmount != nil && customError == nil && !isSaving }

    // shown in the card when part of today doesn't count yet
    var countingText: String? {
        let counting = min(today, metric.allowance(for: ChallengeMetric.dayID(for: .now)))
        guard today > counting else { return nil }
        let rest = today > metric.dailyCap
            ? "Over the daily limit, so it stops at \(metric.format(metric.dailyCap))."
            : "The rest counts as the day goes on."
        return "Counting in challenges now: \(metric.format(counting)). \(rest)"
    }

    // "Counts up to 5 L a day in challenges", so people know extra won't help
    // sleep replaces last night's hours, so the button says Save, not Add
    var addWord: String { metric.logAdds ? "Add" : "Save" }

    var capText: String {
        if let rate = metric.hourlyRate {
            return "Challenges count up to \(metric.format(rate)) an hour from 6 am, and \(metric.format(metric.dailyCap)) a day."
        }
        return "Challenges count up to \(metric.format(metric.dailyCap)) a day."
    }

    // the daily limits from Feature 6 (8 L, 100,000 steps)
    var isAtLimit: Bool {
        switch metric {
        case .water: return today >= 8
        case .steps: return today >= 100_000
        case .sleep: return false     // sleep is set, not added, so it can always change
        }
    }

    func load() async {
        guard service.isAvailable else { return }
        today = await service.todayValue(metric: metric)
    }

    // true when saved
    func add(_ amount: Double) async -> Bool {
        guard !isSaving else { return false }
        guard service.isAvailable else {
            today = metric.logAdds ? today + amount : amount
            savedAmount = amount
            return true
        }
        isSaving = true
        defer { isSaving = false }
        do {
            today = try await service.logToday(metric: metric, amount: amount)
            savedAmount = amount
            customText = ""
            return true
        } catch {
            print("Log from challenge error:", error.localizedDescription)
            errorMessage = "Couldn't save it. Check your connection and try again."
            return false
        }
    }
}
