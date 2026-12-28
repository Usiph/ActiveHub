import Foundation
import Observation

@Observable
final class AddWeightEntryViewModel {

    // the number typed, in kg or lb (Settings), saved as kg
    var weightValue: Double
    var date = Date.now
    var note = ""

    var triedToSave = false

    // shows "replace the entry?" when there is already one on that day
    var showReplaceDialog = false

    // true when changing an old entry from Weight History
    let isEditing: Bool

    // a new entry starts with the current weight
    init(currentWeight: Double) {
        weightValue = WeightFormat.display(currentWeight)
        isEditing = false
    }

    // editing an entry that is already saved
    init(entry: WeightEntry) {
        weightValue = WeightFormat.display(entry.weightKg)
        date = entry.date
        note = entry.note
        isEditing = true
    }

    var weightKg: Double { WeightFormat.toKg(weightValue) }
    var unit: String { WeightFormat.unit }

    // MARK: - Validation

    var weightError: String? {
        WeightFormat.allowedKg.contains(weightKg) ? nil : "Weight must be \(WeightFormat.rangeText)"
    }

    // MARK: - Save

    // gives back the entry, or nil if something is wrong
    func makeEntry() -> WeightEntry? {
        triedToSave = true
        guard weightError == nil else { return nil }
        return WeightEntry(weightKg: weightKg,
                           date: date,
                           note: note.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}
