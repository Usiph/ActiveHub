import Combine
import Foundation
import SwiftUI

/// Holds the "Plan a workout" form.
@MainActor
final class PlanWorkoutViewModel: ObservableObject {
    @Published var name = ""
    @Published var weekday: Weekday?
    @Published var hour: Int?
    @Published var type: WorkoutType = .strength
    @Published var durationText = "40"
    @Published var remindMe = true
    @Published var exercises: [PlannedExercise] = []
    @Published var saveAsPreset = false
    /// The preset the form was last filled from, so its chip shows as selected.
    @Published private(set) var appliedPresetID: UUID?

    let hours = Array(0..<24)

    init(preselectedDay: Weekday? = nil) {
        weekday = preselectedDay
    }

    var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var durationMinutes: Int? {
        guard let minutes = Int(durationText.trimmingCharacters(in: .whitespaces)),
              (1...600).contains(minutes) else { return nil }
        return minutes
    }

    func timeText(for hour: Int) -> String {
        String(format: "%02d:00", hour)
    }

    /// The first thing still missing, or nil when the form can be saved.
    var validationMessage: String? {
        if trimmedName.isEmpty { return "Give your workout a name." }
        if weekday == nil || hour == nil { return "Choose a day and time, then save your workout." }
        if durationMinutes == nil { return "Enter a duration between 1 and 600 minutes." }
        return nil
    }

    var canSave: Bool { validationMessage == nil }

    func makeWorkout() -> PlannedWorkout? {
        guard canSave, let weekday, let hour, let duration = durationMinutes else { return nil }
        return PlannedWorkout(name: trimmedName, weekday: weekday, hour: hour, type: type,
                              durationMinutes: duration, remindMe: remindMe, exercises: exercises)
    }

    // MARK: Presets

    /// Fills the name, type, duration and exercises from a preset.
    /// The day and time stay as they are, because a preset can go on any day.
    func apply(_ preset: WorkoutPreset) {
        name = preset.name
        type = preset.type
        durationText = String(preset.durationMinutes)
        exercises = preset.freshExercises()
        appliedPresetID = preset.id
    }

    // MARK: Exercises

    var selectedLibraryIDs: Set<String> {
        Set(exercises.map(\.libraryID))
    }

    /// Keeps exercises still selected (with their edited sets/reps) and adds new ones.
    func applyLibrarySelection(_ selection: [LibraryExercise]) {
        let selectedIDs = Set(selection.map(\.id))
        exercises.removeAll { !selectedIDs.contains($0.libraryID) }
        let existingIDs = selectedLibraryIDs
        exercises += selection
            .filter { !existingIDs.contains($0.id) }
        .map { PlannedExercise(libraryExercise: $0) }    }

    func removeExercise(_ id: UUID) {
        exercises.removeAll { $0.id == id }
    }
}
