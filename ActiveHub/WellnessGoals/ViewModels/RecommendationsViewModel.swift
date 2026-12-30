import Foundation
import Observation

@Observable
final class RecommendationsViewModel {

    // one line in "What we look at"
    struct DataRow: Identifiable {
        let title: String
        let icon: String
        let value: String
        var id: String { title }
    }

    // the suggestions come from the main view model
    let wellness: WellnessGoalsViewModel

    // nil = show all types
    var filter: Recommendation.Kind?

    var showWhy = false

    init(wellness: WellnessGoalsViewModel) {
        self.wellness = wellness
    }

    // MARK: - Lists

    var shownRecommendations: [Recommendation] {
        guard let filter else { return wellness.allRecommendations }
        return wellness.allRecommendations.filter { $0.kind == filter }
    }

    var allRecommendations: [Recommendation] {
        wellness.allRecommendations
    }

    var hasHidden: Bool {
        wellness.hasHiddenRecommendations
    }

    // the data the rules look at, with today's values
    var dataRows: [DataRow] {
        let goals = wellness.goals
        let today = wellness.today

        return [
            DataRow(title: "Water", icon: "drop.fill",
                    value: "\(today.waterLitres.formatted(.number.precision(.fractionLength(0...2)))) of \(goals.waterLitres.formatted()) L"),
            DataRow(title: "Steps", icon: "figure.walk",
                    value: "\(today.steps.formatted()) of \(goals.steps.formatted())"),
            DataRow(title: "Sleep", icon: "moon.fill",
                    value: "\(SleepFormat.number(today.sleepHours)) of \(SleepFormat.text(goals.sleepHours))"),
            DataRow(title: "Mood", icon: "face.smiling",
                    value: today.mood?.title ?? "No check-in yet"),
            DataRow(title: "Weight (2 weeks)", icon: "scalemass",
                    value: weightChangeText)
        ]
    }

    private var weightChangeText: String {
        guard let change = wellness.weightChange else { return "Not enough weigh-ins" }
        return WeightFormat.change(change)
    }

    // MARK: - Actions

    func add(_ recommendation: Recommendation) {
        wellness.add(recommendation)
    }

    func dismiss(_ recommendation: Recommendation) {
        wellness.dismiss(recommendation)
    }

    func showHidden() {
        wellness.showHiddenRecommendations()
    }
}
