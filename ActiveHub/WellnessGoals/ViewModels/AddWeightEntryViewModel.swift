import Foundation
import Observation

@Observable
final class AddWeightEntryViewModel {

    var weightKg: Double
    var date = Date.now
    var note = ""

    var triedToSave = false

    // shows "replace the entry?" when there is already one on that day
    var showReplaceDialog = false

    // true when changing an old entry from Weight History
    let isEditing: Bool

    // a new entry starts with the current weight
    init(currentWeight: Double) {
        weightKg = currentWeight
        isEditing = false
    }

    // editing an entry that is already saved
    init(entry: WeightEntry) {
        weightKg = entry.weightKg
        date = entry.date
        note = entry.note
        isEditing = true
    }

    // MARK: - Validation

    var weightError: String? {
        (30...300).contains(weightKg) ? nil : "Weight must be between 30 and 300 kg"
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
