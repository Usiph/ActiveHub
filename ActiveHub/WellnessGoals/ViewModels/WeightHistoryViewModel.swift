import Foundation
import Observation

@Observable
final class WeightHistoryViewModel {

    // the time ranges in the picker above the chart
    enum Range: String, CaseIterable, Identifiable {
        case month = "1M"
        case threeMonths = "3M"
        case all = "All"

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
