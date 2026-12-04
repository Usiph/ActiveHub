import Foundation
import Observation

@Observable
final class WellnessGoalsViewModel {

    // MARK: - Data (fake data for now, Firebase later)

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

    // fake suggestions for now, later they will depend on the user's data
    var recommendations: [Recommendation] = [
        Recommendation(kind: .workout,
                       title: "20 minute strength session",
                       detail: "You did less than 150 minutes this week"),
        Recommendation(kind: .meal,
                       title: "Protein-rich lunch bowl",
                       detail: "Fits the calories you have left today"),
        Recommendation(kind: .tip,
                       title: "Drink a glass of water",
                       detail: "You are 1 L away from your water goal")
    ]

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
    var weightProgress: Double {
        let totalToLose = today.startWeightKg - goals.goalWeightKg
        let lostSoFar = today.startWeightKg - today.currentWeightKg
        return progress(lostSoFar, of: totalToLose)
    }

    // MARK: - Text for the screen

    var waterText: String       { String(format: "%.1f L", today.waterLitres) }
    var waterGoalText: String   { String(format: "of %.1f L", goals.waterLitres) }
    var waterPercentText: String { "\(Int(waterProgress * 100))%" }
    var weightText: String      { String(format: "%.1f kg", today.currentWeightKg) }
    var weightGoalText: String  { "Goal \(Int(goals.goalWeightKg)) kg" }
    var sleepText: String       { "\(Int(today.sleepHours)) / \(Int(goals.sleepHours)) h" }
    var stepsText: String       { "\(today.steps.formatted()) / \(goals.steps.formatted())" }

    // MARK: - Actions

    // 1 glass = 250 ml
    func addGlass() {
        addWater(litres: 0.25)
    }

    func addHalfLitre() {
        addWater(litres: 0.5)
    }

    // add water, max is 8 L
    func addWater(litres: Double) {
        today.waterLitres = min(today.waterLitres + litres, 8)
    }

    // mark a suggestion as added
    func add(_ recommendation: Recommendation) {
        if let index = recommendations.firstIndex(where: { $0.id == recommendation.id }) {
            recommendations[index].isAdded = true
        }
        // the water tip also adds a glass
        if recommendation.kind == .tip {
            addGlass()
        }
    }

    // remove a suggestion from the list
    func dismiss(_ recommendation: Recommendation) {
        recommendations.removeAll { $0.id == recommendation.id }
    }

    // MARK: - Helpers

    // divides value by total and keeps it between 0 and 1
    private func progress(_ value: Double, of total: Double) -> Double {
        guard total > 0 else { return 0 }
        return min(max(value / total, 0), 1)
    }
}
