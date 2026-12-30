import Foundation
import Observation

@Observable
final class AddWeightEntryViewModel {

    // the number typed, in kg or lb (Settings), saved as kg
    // kept as text so it changes with every key, not only when the keyboard closes
    // (with a number field, tapping Save straight away could still read the old number)
    var weightText: String
    var weightValue: Double {
        let number = Double(weightText.replacingOccurrences(of: ",", with: ".")
            .trimmingCharacters(in: .whitespaces)) ?? 0
        return number.isFinite ? number : 0
    }
    var date = Date.now
    var note = ""

    var triedToSave = false

    // shows "replace the entry?" when there is already one on that day
    var showReplaceDialog = false

    // shows "is this right?" when the weight jumped a lot since the last weigh-in
    var showGapDialog = false
    var gapMessage = ""

    // true when changing an old entry from Weight History
    let isEditing: Bool

    // a new entry starts with the current weight
    init(currentWeight: Double) {
        weightText = WeightFormat.display(currentWeight).formatted(.number.grouping(.never))
        isEditing = false
    }

    // editing an entry that is already saved
    init(entry: WeightEntry) {
        weightText = WeightFormat.display(entry.weightKg).formatted(.number.grouping(.never))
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

    // MARK: - Unusual change

    // more than 1 kg a day since the weigh-in before this one (and at least 3 kg) is probably a typo
    // it only asks, the person can still save it
    func unusualChange(comparedTo weights: [WeightEntry]) -> String? {
        let calendar = Calendar.current
        let day = calendar.startOfDay(for: date)
        guard let previous = weights
            .filter({ calendar.startOfDay(for: $0.date) < day })
            .max(by: { $0.date < $1.date }) else { return nil }

        let days = max(calendar.dateComponents([.day], from: calendar.startOfDay(for: previous.date), to: day).day ?? 1, 1)
        let change = weightKg - previous.weightKg
        guard abs(change) >= max(3, Double(days)) else { return nil }

        let amount = WeightFormat.text(abs(change))
        let direction = change > 0 ? "more" : "less"
        let when = previous.date.formatted(.dateTime.day().month(.abbreviated))
        return "That's \(amount) \(direction) than your last weigh-in (\(when)). Is this right?"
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
