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
        metric == .water ? [0.25, 0.5, 1.0] : [1_000, 2_500, 5_000]
    }

    func label(for amount: Double) -> String {
        metric == .water ? "+\(amount.formatted()) L" : "+\(Int(amount).formatted())"
    }

    var customPlaceholder: String {
        metric == .water ? "Other amount (L)" : "Other amount (steps)"
    }

    // the typed amount, nil if it's empty or not allowed
    var customAmount: Double? {
        let text = customText.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces)
        guard let value = Double(text), value > 0 else { return nil }
        return value
    }

    var customError: String? {
        guard !customText.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        guard let value = customAmount else { return "Enter a number above 0" }
        switch metric {
        case .water where value > 3:      return "Up to 3 L at a time"
        case .steps where value > 30_000: return "Up to 30,000 steps at a time"
        case .steps where value.rounded() != value: return "Steps have to be a whole number"
        default: return nil
        }
    }

    var canAddCustom: Bool { customAmount != nil && customError == nil && !isSaving }

    // the daily limits from Feature 6 (8 L, 100,000 steps)
    var isAtLimit: Bool {
        metric == .water ? today >= 8 : today >= 100_000
    }

    func load() async {
        guard service.isAvailable else { return }
        today = await service.todayValue(metric: metric)
    }

    // true when saved
    func add(_ amount: Double) async -> Bool {
        guard !isSaving else { return false }
        guard service.isAvailable else {
            today += amount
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
