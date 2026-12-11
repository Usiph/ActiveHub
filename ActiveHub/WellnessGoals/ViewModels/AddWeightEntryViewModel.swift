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

    init(currentWeight: Double) {
        weightKg = currentWeight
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
