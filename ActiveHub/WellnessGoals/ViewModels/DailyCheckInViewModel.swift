import Foundation
import Observation

@Observable
final class DailyCheckInViewModel {

    // MARK: - Form values (copied from today)

    var waterLitres: Double
    var sleepHours: Double
    var steps: Int
    var mood: Mood?
    var note: String

    var triedToSave = false

    // the rest of the day (like the weight) stays the same
    private let day: DailyWellness

    init(day: DailyWellness) {
        self.day = day
        waterLitres = day.waterLitres
        sleepHours = day.sleepHours
        steps = day.steps
        mood = day.mood
        note = day.note
    }

    // MARK: - Validation

    var waterError: String? {
        (0...8).contains(waterLitres) ? nil : "Water must be between 0 and 8 L"
    }

    var sleepError: String? {
        // same limit as logging sleep in a challenge
        (0...16).contains(sleepHours) ? nil : "Sleep must be between 0 and 16 hours"
    }

    var stepsError: String? {
        (0...100_000).contains(steps) ? nil : "Steps must be between 0 and 100,000"
    }

    var isValid: Bool {
        waterError == nil && sleepError == nil && stepsError == nil
    }

    // MARK: - Save

    // gives back the updated day, or nil if something is wrong
    func makeDay() -> DailyWellness? {
        triedToSave = true
        guard isValid else { return nil }

        var updated = day
        updated.waterLitres = waterLitres
        updated.sleepHours = sleepHours
        updated.steps = steps
        updated.mood = mood
        updated.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        return updated
    }
}
