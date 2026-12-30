import Foundation
import Observation

@Observable
final class WeightHistoryViewModel {

    // the time ranges in the picker above the chart
    enum Range: String, CaseIterable, Identifiable {
        case month = "1 month"
        case threeMonths = "3 months"
        case all = "All time"

        var id: String { rawValue }

        // nil means show everything
        var startDate: Date? {
            switch self {
            case .month:       return Calendar.current.date(byAdding: .month, value: -1, to: .now)
            case .threeMonths: return Calendar.current.date(byAdding: .month, value: -3, to: .now)
            case .all:         return nil
            }
        }
    }

    // the weigh-ins live in the main view model, so every screen sees the same list
    let wellness: WellnessGoalsViewModel

    var range: Range = .all

    // the entry the user swiped to delete (shows the confirm dialog)
    var entryToDelete: WeightEntry?

    init(wellness: WellnessGoalsViewModel) {
        self.wellness = wellness
    }

    // MARK: - Lists

    // entries in the picked range, oldest first (for the chart)
    var shownEntries: [WeightEntry] {
        guard let start = range.startDate else { return wellness.weights }
        return wellness.weights.filter { $0.date >= start }
    }

    // newest first (for the list)
    var newestFirst: [WeightEntry] {
        shownEntries.reversed()
    }

    var goalWeight: Double {
        wellness.goals.goalWeightKg
    }

    // MARK: - Chart

    // the day the user tapped or dragged to on the chart
    var selectedDate: Date?

    // the weigh-in closest to where the user tapped
    var selectedEntry: WeightEntry? {
        guard let selectedDate else { return nil }
        return shownEntries.min {
            abs($0.date.timeIntervalSince(selectedDate)) < abs($1.date.timeIntervalSince(selectedDate))
        }
    }

    // "16 Dec – 29 Dec"
    var rangeText: String {
        guard let first = shownEntries.first else { return "No weigh-ins yet" }
        let start = (range.startDate.map { max($0, first.date) } ?? first.date)
        return "\(start.formatted(.dateTime.day().month(.abbreviated))) – \(Date.now.formatted(.dateTime.day().month(.abbreviated)))"
    }

    var countText: String {
        shownEntries.count == 1 ? "1 weigh-in" : "\(shownEntries.count) weigh-ins"
    }

    // the chart's height: the weights and the goal, with a little room, in kg or lb
    var yDomain: ClosedRange<Double> {
        let values = shownEntries.map { WeightFormat.display($0.weightKg) } + [WeightFormat.display(goalWeight)]
        let low = values.min() ?? 0, high = values.max() ?? 100
        let pad = max((high - low) * 0.15, 2)
        return (low - pad)...(high + pad)
    }

    // how far from the goal the last weigh-in is
    var toGoalText: String {
        guard let last = wellness.weights.last else { return "-" }
        let left = goalWeight - last.weightKg
        if abs(left) <= 0.5 { return "Reached!" }
        return "\(WeightFormat.text(abs(left))) \(left > 0 ? "to gain" : "to lose")"
    }

    func dateText(_ entry: WeightEntry) -> String {
        if Calendar.current.isDateInToday(entry.date) { return "Today" }
        if Calendar.current.isDateInYesterday(entry.date) { return "Yesterday" }
        return entry.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }

    // MARK: - Summary text

    // difference between the first and last weigh-in in the range
    var changeText: String {
        guard let first = shownEntries.first, let last = shownEntries.last,
              shownEntries.count > 1 else { return "-" }
        return WeightFormat.change(last.weightKg - first.weightKg)
    }

    var lowestText: String {
        guard let lowest = shownEntries.map(\.weightKg).min() else { return "-" }
        return WeightFormat.text(lowest)
    }

    var highestText: String {
        guard let highest = shownEntries.map(\.weightKg).max() else { return "-" }
        return WeightFormat.text(highest)
    }

    // change from the weigh-in before this one, like "-0.8"
    func changeFromPrevious(_ entry: WeightEntry) -> String? {
        let all = wellness.weights
        guard let index = all.firstIndex(where: { $0.id == entry.id }), index > 0 else { return nil }
        return WeightFormat.changeNumber(entry.weightKg - all[index - 1].weightKg)
    }

    // MARK: - Actions

    func load() async {
        await wellness.loadWeights()
    }

    // the item is passed in, because closing the dialog clears entryToDelete before this runs
    func confirmDelete(_ entry: WeightEntry?) async {
        guard let entry else { return }
        entryToDelete = nil
        await wellness.deleteWeightEntry(entry)
    }
}
