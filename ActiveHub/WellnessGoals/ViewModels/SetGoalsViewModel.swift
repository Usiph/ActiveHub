import Foundation
import Observation

@Observable
final class SetGoalsViewModel {

    // MARK: - Form values (copied from the current goals)

    var waterLitres: Double
    var goalWeight: Double      // in kg or lb (Settings), saved as kg
    var steps: Int
    var sleepHours: Double
    var hasTargetDate: Bool
    var targetDate: Date

    // errors only show after the user taps Save
    var triedToSave = false

    init(goals: WellnessGoals) {
        waterLitres = goals.waterLitres
        goalWeight = WeightFormat.display(goals.goalWeightKg)
        steps = goals.steps
        sleepHours = goals.sleepHours
        hasTargetDate = goals.targetDate != nil
        // if there is no date yet, start the picker one month from today
        targetDate = goals.targetDate ?? Calendar.current.date(byAdding: .month, value: 1, to: .now) ?? .now
    }

    // MARK: - Validation (rules from the Feature List)

    var waterError: String? {
        (0.5...8).contains(waterLitres) ? nil : "Water goal must be between 0.5 and 8 L"
    }

    var weightUnit: String { WeightFormat.unit }

    var weightError: String? {
        WeightFormat.allowedKg.contains(WeightFormat.toKg(goalWeight)) ? nil : "Goal weight must be \(WeightFormat.rangeText)"
    }

    var stepsError: String? {
        (1_000...50_000).contains(steps) ? nil : "Steps goal must be between 1,000 and 50,000"
    }

    var sleepError: String? {
        (4...12).contains(sleepHours) ? nil : "Sleep goal must be between 4 and 12 hours"
    }

    // true when every field is ok
    var isValid: Bool {
        waterError == nil && weightError == nil && stepsError == nil && sleepError == nil
    }

    // MARK: - Save

    // gives back the new goals, or nil if something is wrong
    func makeGoals() -> WellnessGoals? {
        triedToSave = true
        guard isValid else { return nil }

        return WellnessGoals(
            waterLitres: waterLitres,
            goalWeightKg: WeightFormat.toKg(goalWeight),
            steps: steps,
            sleepHours: sleepHours,
            targetDate: hasTargetDate ? targetDate : nil
        )
    }
}
