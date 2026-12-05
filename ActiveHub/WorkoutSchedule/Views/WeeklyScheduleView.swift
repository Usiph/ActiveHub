import Combine
import SwiftUI

/// "Your plan" screen. Put this in the Plan tab of the app's TabView.
struct WeeklyScheduleView: View {
    @StateObject private var viewModel: WeeklyScheduleViewModel
    @State private var path: [ScheduleRoute] = []
    @State private var showOnlyTodayAlert = false

    init() {
        _viewModel = StateObject(wrappedValue: WeeklyScheduleViewModel())
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header

                    WeekStripView(dates: viewModel.weekDates,
                                  selectedDate: viewModel.selectedDate,
                                  calendar: viewModel.calendar) { date in
                        viewModel.select(date)
                    }

                    Text(viewModel.selectedDateTitle)
                        .font(.subheadline)
                        .foregroundStyle(WSTheme.textSecondary)

                    if viewModel.selectedDayWorkouts.isEmpty {
                        restDayCard
                    } else {
                        ForEach(viewModel.selectedDayWorkouts) { workout in
                            VStack(spacing: 12) {
                                Button {
                                    path.append(.workoutDetail(workout.id))
                                } label: {
                                    PlannedWorkoutCard(workout: workout)
                                }
                                .buttonStyle(.plain)

                                actionButton(for: workout)
                            }
                        }
                    }

                    Button("+ Add planned workout") {
                        let day: Weekday? = viewModel.selectedDayStatus == .past ? nil : viewModel.selectedWeekday
                        path.append(.planWorkout(preselectedDay: day))
                    }
                    .buttonStyle(WSSecondaryButtonStyle())
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .background(WSTheme.screenBackground.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: ScheduleRoute.self) { route in
                destination(for: route)
            }
            .alert("You can only start today's workouts!", isPresented: $showOnlyTodayAlert) {
                Button("Close", role: .cancel) {}
            }
            .onAppear { viewModel.refreshToday() }
        }
        .tint(WSTheme.brandPrimary)
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("ActiveHub")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(WSTheme.brandPrimary)
                Spacer()
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(WSTheme.textSecondary.opacity(0.6))
                    .accessibilityHidden(true)
            }

            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Your plan")
                        .font(.title2)
                        .foregroundStyle(WSTheme.textPrimary)
                    Text("Plan your work, and work your plan.")
                        .font(.footnote)
                        .foregroundStyle(WSTheme.textSecondary)
                }
                Spacer()
                Button {
                    path.append(.history)
                } label: {
                    Label("History", systemImage: "clock.arrow.circlepath")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(WSTheme.textPrimary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(WSTheme.card, in: Capsule())
                        .overlay(Capsule().stroke(WSTheme.border, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var restDayCard: some View {
        VStack(spacing: 8) {
            Image(systemName: "leaf")
                .font(.title2)
                .foregroundStyle(WSTheme.brandPrimary)
            Text("Rest day")
                .font(.headline)
                .foregroundStyle(WSTheme.textPrimary)
            Text("Nothing planned for \(viewModel.selectedWeekday.name).")
                .font(.footnote)
                .foregroundStyle(WSTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .wsCard(padding: 24)
    }

    // MARK: Actions

    @ViewBuilder
    private func actionButton(for workout: PlannedWorkout) -> some View {
        switch viewModel.selectedDayStatus {
        case .past:
            Button("Workout ended") {}
                .buttonStyle(WSPrimaryButtonStyle())
                .disabled(true)
        case .today:
            Button("Start workout") {
                path.append(.workoutLogger(workout.id))
            }
            .buttonStyle(WSPrimaryButtonStyle())
        case .upcoming:
            Button("Start workout") {
                showOnlyTodayAlert = true
            }
            .buttonStyle(WSPrimaryButtonStyle())
        }
    }

    // MARK: Navigation

    @ViewBuilder
    private func destination(for route: ScheduleRoute) -> some View {
        switch route {
        case .planWorkout(let day):
            PlanWorkoutView(preselectedDay: day) { workout in
                viewModel.add(workout)
            }

        case .workoutDetail(let id):
            PlannedWorkoutDetailView(
                viewModel: viewModel,
                workoutID: id,
                onStart: { path.append(.workoutLogger(id)) },
                onViewSession: { path.append(.completedSession(id)) }
            )

        case .workoutLogger(let id):
            // Replace with the Workout Logger screen (second half of the feature).
            WorkoutSchedulePlaceholderView(
                title: viewModel.workout(withID: id)?.name ?? "Workout",
                message: "The workout logger comes in the second half of this feature."
            )

        case .completedSession(let id):
            // Replace with the Session details screen (second half of the feature).
            WorkoutSchedulePlaceholderView(
                title: viewModel.workout(withID: id)?.name ?? "Session",
                message: "Session details come with the workout logger."
            )

        case .history:
            // Replace with the Workout History screen (second half of the feature).
            WorkoutSchedulePlaceholderView(
                title: "History",
                message: "Workout history comes in the second half of this feature."
            )
        }
    }
}

#Preview {
    WeeklyScheduleView()
}
