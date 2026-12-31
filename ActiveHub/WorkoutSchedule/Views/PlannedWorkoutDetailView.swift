import Combine
import Combine
import SwiftUI

/// Details of one planned workout ("Lower body", "Sunday, 18 Nov").
struct PlannedWorkoutDetailView: View {
    @ObservedObject var viewModel: WeeklyScheduleViewModel
    let workoutID: UUID
    let onStart: () -> Void
    let onViewSession: (UUID) -> Void

    @State private var confirmDelete = false
    @State private var showOnlyTodayAlert = false
    @State private var savedPresetName: String?
    @Environment(\.dismiss) private var dismiss

    init(viewModel: WeeklyScheduleViewModel,
         workoutID: UUID,
         onStart: @escaping () -> Void,
         onViewSession: @escaping (UUID) -> Void) {
        self.viewModel = viewModel
        self.workoutID = workoutID
        self.onStart = onStart
        self.onViewSession = onViewSession
    }

    var body: some View {
        Group {
            if let workout = viewModel.workout(withID: workoutID) {
                content(for: workout)
            } else {
                VStack(alignment: .leading) {
                    WSBackHeader(title: "Workout")
                    Spacer()
                    Text("This workout was removed from your schedule.")
                        .foregroundStyle(WSTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                    Spacer()
                }
                .padding(20)
            }
        }
        .background(WSTheme.screenBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .hidesTabBar()
    }

    private func content(for workout: PlannedWorkout) -> some View {
        let date = viewModel.date(for: workout)
        let status = viewModel.status(of: date)
        let completed = viewModel.completedSession(for: workout, on: date)

        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                WSBackHeader(title: workout.name)

                HStack {
                    Text(ScheduleCalendar.dayTitle(for: date))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(WSTheme.brandPrimary)
                    Spacer()
                    WSTypeChip(type: workout.type, filled: true)
                }

                VStack(spacing: 0) {
                    infoRow("Day", workout.weekday.name)
                    Divider()
                    infoRow("Time", workout.timeText)
                    Divider()
                    infoRow("Duration", "\(workout.durationMinutes) min")
                    Divider()
                    infoRow("Repeat", workout.repeatsWeekly ? "Every week" : "Once")
                    Divider()
                    infoRow("Reminder", workout.remindMe ? "\(WorkoutReminderScheduler.leadMinutes) min before" : "Off")
                }
                .wsCard(padding: 0)

                HStack {
                    Text("Exercises")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(WSTheme.brandPrimary)
                    Spacer()
                    Button {
                        savedPresetName = viewModel.savePreset(from: workout).name
                    } label: {
                        Label("Save as preset", systemImage: "bookmark")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(WSTheme.brandPrimary)
                    }
                }

                if workout.exercises.isEmpty {
                    Text("No exercises added to this workout.")
                        .font(.footnote)
                        .foregroundStyle(WSTheme.textSecondary)
                        .wsCard()
                } else {
                    VStack(spacing: 0) {
                        ForEach(workout.exercises) { exercise in
                            if exercise.id != workout.exercises.first?.id {
                                Divider()
                            }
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
                                Text(exercise.type.rawValue)
                                    .font(.caption)
                                    .foregroundStyle(WSTheme.textSecondary)
                            }
                            .padding(14)
                        }
                    }
                    .wsCard(padding: 0)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 12) {
                if let completed {
                    Button("View completed session") { onViewSession(completed.id) }
                        .buttonStyle(WSSecondaryButtonStyle())
                } else {
                    switch status {
                    case .past:
                        Button("Workout ended") {}
                            .buttonStyle(WSPrimaryButtonStyle())
                            .disabled(true)
                    case .today:
                        if viewModel.hasTimePassed(workout) {
                            Button("Workout time has passed") {}
                                .buttonStyle(WSPrimaryButtonStyle())
                                .disabled(true)
                        } else {
                            Button("Start workout", action: onStart)
                                .buttonStyle(WSPrimaryButtonStyle())
                        }
                    case .upcoming:
                        Button("Start workout") { showOnlyTodayAlert = true }
                            .buttonStyle(WSPrimaryButtonStyle())
                    }
                }

                Button("Delete workout") { confirmDelete = true }
                    .buttonStyle(WSSecondaryButtonStyle(textColor: WSTheme.dangerText))
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(WSTheme.screenBackground)
        }
        .alert("Saved as a preset",
               isPresented: Binding(get: { savedPresetName != nil },
                                    set: { if !$0 { savedPresetName = nil } })) {
            Button("OK", role: .cancel) { savedPresetName = nil }
        } message: {
            Text("You can pick \"\(savedPresetName ?? "")\" next time you plan a workout.")
        }
        .alert("You can only start today's workouts!", isPresented: $showOnlyTodayAlert) {
            Button("Close", role: .cancel) {}
        }
        .alert("Delete this workout?", isPresented: $confirmDelete) {
            Button("Delete", role: .destructive) {
                viewModel.delete(workout)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the workout from your schedule, along with its weekly repeats.")
        }
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(WSTheme.textSecondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
                .foregroundStyle(WSTheme.textPrimary)
        }
        .font(.subheadline)
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
    }
}
