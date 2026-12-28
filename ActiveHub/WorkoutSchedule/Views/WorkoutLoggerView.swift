import Combine
import SwiftUI

/// Which text field has the keyboard.
enum LoggerField: Hashable {
    case weight(UUID), reps(UUID), distance(UUID), minutes(UUID)
}

/// The active workout screen: timer, stat tiles, exercises and Finish workout.
struct WorkoutLoggerView: View {
    @StateObject private var viewModel: WorkoutLoggerViewModel
    @State private var showLibrary = false
    @State private var confirmLeave = false
    @FocusState private var focusedField: LoggerField?
    @Environment(\.dismiss) private var dismiss

    let onFinish: (WorkoutSession) -> Void

    init(planned: PlannedWorkout, onFinish: @escaping (WorkoutSession) -> Void) {
        _viewModel = StateObject(wrappedValue: WorkoutLoggerViewModel(planned: planned))
        self.onFinish = onFinish
    }

    init(editing session: WorkoutSession, onFinish: @escaping (WorkoutSession) -> Void) {
        _viewModel = StateObject(wrappedValue: WorkoutLoggerViewModel(editing: session))
        self.onFinish = onFinish
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header

                TimelineView(.periodic(from: .now, by: 1)) { context in
                    HStack(spacing: 10) {
                        WSStatTile(title: viewModel.isEditing ? "Duration" : "Elapsed",
                                   value: ScheduleCalendar.clockText(seconds: viewModel.elapsedSeconds(at: context.date)))
                        WSStatTile(title: "Sets done", value: "\(viewModel.setsDone) / \(viewModel.totalSets)")
                        WSStatTile(title: "Calories", value: "\(viewModel.calories(at: context.date)) kcal")
                    }
                }

                ForEach($viewModel.exercises) { $exercise in
                    LoggedExerciseCard(
                        exercise: $exercise,
                        focusedField: $focusedField,
                        onAddSet: { viewModel.addSet(to: exercise.id) },
                        onRemoveSet: { setID in viewModel.removeSet(setID, from: exercise.id) },
                        onRemove: { viewModel.removeExercise(exercise.id) }
                    )
                }

                Button("+ Add exercise") {
                    focusedField = nil
                    showLibrary = true
                }
                .buttonStyle(WSSecondaryButtonStyle())
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(WSTheme.screenBackground.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) { finishBar }
        .toolbar(.hidden, for: .navigationBar)
        .hidesTabBar()
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focusedField = nil }
            }
        }
        .navigationDestination(isPresented: $showLibrary) {
            ExerciseLibraryView(initialSelection: []) { selection in
                viewModel.addExercises(selection)
            }
        }
        .alert("Leave this workout?", isPresented: $confirmLeave) {
            Button("Leave", role: .destructive) { dismiss() }
            Button("Keep logging", role: .cancel) {}
        } message: {
            Text("The sets you logged will not be saved.")
        }
    }

    // MARK: Parts

    private var header: some View {
        HStack(spacing: 12) {
            WSBackButton {
                focusedField = nil
                if viewModel.isEditing || viewModel.setsDone == 0 {
                    dismiss()
                } else {
                    confirmLeave = true
                }
            }

            Text(viewModel.name)
                .font(.title2.weight(.semibold))
                .foregroundStyle(WSTheme.textPrimary)
                .lineLimit(1)

            Spacer()

            if !viewModel.isEditing {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    Text(ScheduleCalendar.clockText(seconds: viewModel.elapsedSeconds(at: context.date)))
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(WSTheme.brandPrimary)
                }
            }
        }
    }

    private var finishBar: some View {
        VStack(spacing: 10) {
            if !viewModel.canFinish {
                Text("Tick at least one set as done to finish.")
                    .font(.footnote)
                    .foregroundStyle(WSTheme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Button(viewModel.isEditing ? "Save changes" : "Finish workout") {
                focusedField = nil
                guard let session = viewModel.makeSession(at: Date()) else { return }
                onFinish(session)
            }
            .buttonStyle(WSPrimaryButtonStyle())
            .disabled(!viewModel.canFinish)
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(WSTheme.screenBackground)
    }
}

/// One exercise in the logger. Strength shows a set table; cardio and yoga show distance/time.
struct LoggedExerciseCard: View {
    @Binding var exercise: LoggedExercise
    var focusedField: FocusState<LoggerField?>.Binding
    let onAddSet: () -> Void
    let onRemoveSet: (UUID) -> Void
    let onRemove: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(exercise.name)
                    .font(.headline)
                    .foregroundStyle(WSTheme.textPrimary)
                Spacer()
                WSTypeChip(type: exercise.type)
                Menu {
                    Button("Remove exercise", role: .destructive, action: onRemove)
                } label: {
                    Image(systemName: "ellipsis")
                        .foregroundStyle(WSTheme.textSecondary)
                        .frame(width: 30, height: 30)
                }
                .accessibilityLabel("More options for \(exercise.name)")
            }

            if exercise.usesSets {
                HStack {
                    Text("SET").frame(width: 34, alignment: .leading)
                    Text("KG").frame(maxWidth: .infinity)
                    Text("REPS").frame(maxWidth: .infinity)
                    Text("DONE").frame(width: 44)
                }
                .font(.caption2.weight(.semibold))
                .foregroundStyle(WSTheme.textSecondary)

                ForEach($exercise.sets) { $set in
                    let number = (exercise.sets.firstIndex { $0.id == set.id } ?? 0) + 1
                    LoggedSetRow(number: number, set: $set, focusedField: focusedField)
                        .contextMenu {
                            Button("Delete set", role: .destructive) { onRemoveSet(set.id) }
                        }
                }

                Button("+ Add set", action: onAddSet)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(WSTheme.brandPrimary)
            } else {
                TimedExerciseRow(exercise: $exercise, focusedField: focusedField)
            }
        }
        .wsCard(padding: 14)
    }
}

/// One row of the set table. Keeps its own text so typing "62." does not jump back to "62".
struct LoggedSetRow: View {
    let number: Int
    @Binding var set: LoggedSet
    var focusedField: FocusState<LoggerField?>.Binding
    @State private var weightText: String
    @State private var repsText: String

    init(number: Int, set: Binding<LoggedSet>, focusedField: FocusState<LoggerField?>.Binding) {
        self.number = number
        _set = set
        self.focusedField = focusedField
        let value = set.wrappedValue
        _weightText = State(initialValue: value.weightKg == 0 ? "" : LoggedExercise.weightText(value.weightKg))
        _repsText = State(initialValue: String(value.reps))
    }

    var body: some View {
        HStack {
            Text("\(number)")
                .font(.subheadline)
                .foregroundStyle(WSTheme.textPrimary)
                .frame(width: 34, alignment: .leading)

            TextField("0", text: $weightText)
                .keyboardType(.decimalPad)
                .focused(focusedField, equals: .weight(set.id))
                .loggerFieldStyle()
                .onChange(of: weightText) { _, newValue in
                    set.weightKg = Double(newValue.replacingOccurrences(of: ",", with: ".")) ?? 0
                }
                .accessibilityLabel("Set \(number) weight in kilograms")

            TextField("0", text: $repsText)
                .keyboardType(.numberPad)
                .focused(focusedField, equals: .reps(set.id))
                .loggerFieldStyle()
                .onChange(of: repsText) { _, newValue in
                    set.reps = Int(newValue) ?? 0
                }
                .accessibilityLabel("Set \(number) reps")

            Button {
                set.isDone.toggle()
            } label: {
                Image(systemName: set.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(set.isDone ? WSTheme.brandPrimary : WSTheme.textSecondary.opacity(0.5))
            }
            .buttonStyle(.plain)
            .frame(width: 44)
            .accessibilityLabel(set.isDone ? "Set \(number) done" : "Mark set \(number) as done")
        }
    }
}

/// Distance (cardio only), time and a done tick.
struct TimedExerciseRow: View {
    @Binding var exercise: LoggedExercise
    var focusedField: FocusState<LoggerField?>.Binding
    @State private var distanceText: String
    @State private var minutesText: String

    init(exercise: Binding<LoggedExercise>, focusedField: FocusState<LoggerField?>.Binding) {
        _exercise = exercise
        self.focusedField = focusedField
        let value = exercise.wrappedValue
        _distanceText = State(initialValue: value.distanceKm.map { PlannedExercise.formatKm($0) } ?? "")
        _minutesText = State(initialValue: value.minutes.map { String($0) } ?? "")
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: 12) {
            if exercise.type == .cardio {
                VStack(alignment: .leading, spacing: 4) {
                    WSSectionLabel("DISTANCE (KM)")
                    TextField("0", text: $distanceText)
                        .keyboardType(.decimalPad)
                        .focused(focusedField, equals: .distance(exercise.id))
                        .loggerFieldStyle()
                        .onChange(of: distanceText) { _, newValue in
                            exercise.distanceKm = Double(newValue.replacingOccurrences(of: ",", with: "."))
                        }
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                WSSectionLabel("TIME (MIN)")
                TextField("0", text: $minutesText)
                    .keyboardType(.numberPad)
                    .focused(focusedField, equals: .minutes(exercise.id))
                    .loggerFieldStyle()
                    .onChange(of: minutesText) { _, newValue in
                        exercise.minutes = Int(newValue)
                    }
            }

            VStack(spacing: 4) {
                WSSectionLabel("DONE")
                Button {
                    exercise.isDone.toggle()
                } label: {
                    Image(systemName: exercise.isDone ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundStyle(exercise.isDone ? WSTheme.brandPrimary : WSTheme.textSecondary.opacity(0.5))
                        .frame(height: 36)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(exercise.isDone ? "\(exercise.name) done" : "Mark \(exercise.name) as done")
            }
            .frame(width: 50)
        }
    }
}

private extension View {
    /// Small grey number box used in the set table.
    func loggerFieldStyle() -> some View {
        self
            .font(.subheadline.monospacedDigit())
            .multilineTextAlignment(.center)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(WSTheme.screenBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
