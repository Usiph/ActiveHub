import Combine
import SwiftUI

/// "Plan a workout" form.
struct PlanWorkoutView: View {
    @StateObject private var viewModel: PlanWorkoutViewModel
    @ObservedObject var schedule: WeeklyScheduleViewModel
    @State private var showLibrary = false
    @State private var showPresets = false
    @State private var confirmNoExercises = false
    @FocusState private var focusedField: Field?
    @Environment(\.dismiss) private var dismiss

    private enum Field { case name, duration }

    init(schedule: WeeklyScheduleViewModel, preselectedDay: Weekday? = nil) {
        _viewModel = StateObject(wrappedValue: PlanWorkoutViewModel(preselectedDay: preselectedDay))
        self.schedule = schedule
    }

    var body: some View {
        VStack(spacing: 0) {
            // The header stays at the top, so the form never scrolls up under the status bar
            WSBackHeader(title: "Plan a workout")
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 12)
                .background(WSTheme.screenBackground)

            formScroll
        }
        .background(WSTheme.screenBackground.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) { saveBar }
        .toolbar(.hidden, for: .navigationBar)
        .hidesTabBar()   // shared helper in Shared/Navigation
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focusedField = nil }
            }
        }
        .navigationDestination(isPresented: $showLibrary) {
            ExerciseLibraryView(initialSelection: viewModel.selectedLibraryIDs) { selection in
                viewModel.applyLibrarySelection(selection)
            }
        }
        .navigationDestination(isPresented: $showPresets) {
            WorkoutPresetsView(schedule: schedule) { preset in
                viewModel.apply(preset)
            }
        }
    }

    private var formScroll: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                presetPicker
                nameField
                dayAndTime
                typeChips
                durationField
                remindMeRow
                saveAsPresetRow
                exercisesSection
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    // MARK: Presets

    /// Chips to fill the form from a saved preset in one tap.
    private var presetPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                WSSectionLabel("START FROM A PRESET")
                Spacer()
                Button(schedule.presets.isEmpty ? "What's this?" : "Manage") {
                    focusedField = nil
                    showPresets = true
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(WSTheme.brandPrimary)
            }

            if schedule.presets.isEmpty {
                Text("No presets yet. Tick \"Save as preset\" below to keep this workout for next time.")
                    .font(.caption)
                    .foregroundStyle(WSTheme.textSecondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(schedule.presets) { preset in
                            WSFilterChip(title: preset.name,
                                         isSelected: viewModel.appliedPresetID == preset.id) {
                                viewModel.apply(preset)
                            }
                        }
                    }
                    .padding(.vertical, 1)
                }
            }
        }
    }

    private var saveAsPresetRow: some View {
        let existing = schedule.preset(named: viewModel.name)

        return Button {
            viewModel.saveAsPreset.toggle()
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Save as preset")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(WSTheme.textPrimary)
                    Text(existing == nil
                         ? "Reuse this workout when you plan again"
                         : "Updates your preset \"\(existing?.name ?? "")\"")
                        .font(.caption)
                        .foregroundStyle(WSTheme.textSecondary)
                }
                Spacer()
                Image(systemName: viewModel.saveAsPreset ? "checkmark.square.fill" : "square")
                    .font(.title2)
                    .foregroundStyle(WSTheme.brandPrimary)
            }
            .wsCard(padding: 14)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(viewModel.saveAsPreset ? .isSelected : [])
    }

    // MARK: Fields

    private var nameField: some View {
        VStack(alignment: .leading, spacing: 8) {
            WSSectionLabel("Workout name")
            TextField("e.g. Lower body", text: $viewModel.name)
                .textInputAutocapitalization(.sentences)
                .submitLabel(.done)
                .focused($focusedField, equals: .name)
                .wsCard(padding: 14)
        }
    }

    private var dayAndTime: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                WSSectionLabel("DAY")
                Menu {
                    ForEach(Weekday.mondayFirst) { day in
                        Button(day.name) { viewModel.weekday = day }
                    }
                } label: {
                    dropdownLabel(viewModel.weekday?.name ?? "Select day",
                                  isPlaceholder: viewModel.weekday == nil)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                WSSectionLabel("TIME")
                Menu {
                    ForEach(viewModel.hours, id: \.self) { hour in
                        Button(viewModel.timeText(for: hour)) { viewModel.hour = hour }
                    }
                } label: {
                    dropdownLabel(viewModel.hour.map { viewModel.timeText(for: $0) } ?? "Select time",                                  isPlaceholder: viewModel.hour == nil)
                }
            }
        }
    }

    private func dropdownLabel(_ text: String, isPlaceholder: Bool) -> some View {
        HStack {
            Text(text)
                .font(.subheadline)
                .foregroundStyle(isPlaceholder ? WSTheme.textSecondary : WSTheme.textPrimary)
            Spacer()
            Image(systemName: "chevron.down")
                .font(.caption.weight(.semibold))
                .foregroundStyle(WSTheme.textPrimary)
        }
        .wsCard(padding: 14)
    }

    private var typeChips: some View {
        VStack(alignment: .leading, spacing: 8) {
            WSSectionLabel("TYPE")
            HStack(spacing: 8) {
                ForEach(WorkoutType.allCases) { type in
                    WSFilterChip(title: type.rawValue, isSelected: viewModel.type == type) {
                        viewModel.type = type
                    }
                }
            }
        }
    }

    private var durationField: some View {
        VStack(alignment: .leading, spacing: 8) {
            WSSectionLabel("DURATION (MINUTES)")
            HStack {
                TextField("40", text: $viewModel.durationText)
                    .keyboardType(.numberPad)
                    .focused($focusedField, equals: .duration)
                Text("min")
                    .foregroundStyle(WSTheme.textSecondary)
            }
            .wsCard(padding: 14)
        }
    }

    private var remindMeRow: some View {
        Button {
            viewModel.remindMe.toggle()
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Remind me")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(WSTheme.textPrimary)
                    Text("\(WorkoutReminderScheduler.leadMinutes) minutes before")
                        .font(.caption)
                        .foregroundStyle(WSTheme.textSecondary)
                }
                Spacer()
                Image(systemName: viewModel.remindMe ? "checkmark.square.fill" : "square")
                    .font(.title2)
                    .foregroundStyle(WSTheme.brandPrimary)
            }
            .wsCard(padding: 14)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(viewModel.remindMe ? .isSelected : [])
    }

    private var exercisesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                focusedField = nil
                showLibrary = true
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Exercises")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(WSTheme.textPrimary)
                        Text(viewModel.exercises.isEmpty
                             ? "Choose from the exercise library"
                             : "\(viewModel.exercises.count) selected · tap to change")
                            .font(.caption)
                            .foregroundStyle(WSTheme.textSecondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(WSTheme.brandPrimary)
                }
                .wsCard(padding: 14)
            }
            .buttonStyle(.plain)

            ForEach($viewModel.exercises) { $exercise in
                PlannedExerciseEditorRow(exercise: $exercise) {
                    viewModel.removeExercise(exercise.id)
                }
            }
        }
    }

    // MARK: Save

    private func save() {
        guard let workout = viewModel.makeWorkout() else { return }
        schedule.add(workout)
        if viewModel.saveAsPreset {
            schedule.savePreset(from: workout)
        }
        dismiss()
    }

    private var saveBar: some View {
        VStack(spacing: 10) {
            Text(viewModel.validationMessage
                 ?? (viewModel.exercises.isEmpty
                     ? "No exercises yet. You can still save and add them later."
                     : "All set. Save it to your week."))
                .font(.footnote)
                .foregroundStyle(WSTheme.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button("Save to schedule") {
                if viewModel.exercises.isEmpty {
                    confirmNoExercises = true
                } else {
                    save()
                }
            }
            .buttonStyle(WSPrimaryButtonStyle())
            .disabled(!viewModel.canSave)
            .alert("Save without exercises?", isPresented: $confirmNoExercises) {
                Button("Save anyway") { save() }
                Button("Add exercises", role: .cancel) { showLibrary = true }
            } message: {
                Text("This workout has no exercises yet. You can add them now, or save it and add them later.")
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(WSTheme.screenBackground)
    }
}

/// Selected exercise in the form, with steppers for its sets/reps or distance/time.
struct PlannedExerciseEditorRow: View {
    @Binding var exercise: PlannedExercise
    let onRemove: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(exercise.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(WSTheme.textPrimary)
                    Text(exercise.summary)
                        .font(.caption)
                        .foregroundStyle(WSTheme.textSecondary)
                }
                Spacer()
                Button(action: onRemove) {
                    Image(systemName: "minus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(WSTheme.danger)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Remove \(exercise.name)")
            }

            if exercise.sets != nil {
                Stepper("Sets: \(exercise.sets ?? 1)",
                        value: Binding(get: { exercise.sets ?? 1 }, set: { exercise.sets = $0 }),
                        in: 1...10)
                Stepper("Reps: \(exercise.reps ?? 1)",
                        value: Binding(get: { exercise.reps ?? 1 }, set: { exercise.reps = $0 }),
                        in: 1...50)
            } else {
                if let distance = exercise.distanceKm {
                    Stepper("Distance: \(PlannedExercise.formatKm(distance)) km",
                            value: Binding(get: { exercise.distanceKm ?? 1 }, set: { exercise.distanceKm = $0 }),
                            in: 0.5...42,
                            step: 0.5)
                }
                Stepper("Time: \(exercise.minutes ?? 10) min",
                        value: Binding(get: { exercise.minutes ?? 10 }, set: { exercise.minutes = $0 }),
                        in: 5...180,
                        step: 5)
            }
        }
        .font(.subheadline)
        .foregroundStyle(WSTheme.textPrimary)
        .wsCard(padding: 14)
    }
}

#Preview {
    NavigationStack {
        PlanWorkoutView(schedule: WeeklyScheduleViewModel(useCloud: false), preselectedDay: .monday)
    }
}
