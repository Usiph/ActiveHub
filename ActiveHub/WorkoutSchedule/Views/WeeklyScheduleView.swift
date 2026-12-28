import Combine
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

                    if let message = viewModel.syncMessage {
                        syncBanner(message)
                    }

                    WeekStripView(dates: viewModel.weekDates,
                                  selectedDate: viewModel.selectedDate,
                                  calendar: viewModel.calendar) { date in
                        viewModel.select(date)
                    }

                    Text(viewModel.selectedDateTitle)
                        .font(.subheadline)
                        .foregroundStyle(WSTheme.textSecondary)

                    if viewModel.isLoading {
                        ProgressView("Loading your plan…")
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                    } else if viewModel.selectedDayWorkouts.isEmpty {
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
            .task { await viewModel.load() }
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

    private func syncBanner(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "icloud.slash")
                .foregroundStyle(WSTheme.dangerText)
            Text(message)
                .font(.footnote)
                .foregroundStyle(WSTheme.textPrimary)
            Spacer(minLength: 4)
            Button {
                viewModel.syncMessage = nil
            } label: {
                Image(systemName: "xmark")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(WSTheme.textSecondary)
            }
            .accessibilityLabel("Dismiss message")
        }
        .wsCard(padding: 12)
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
        if let session = viewModel.completedSession(for: workout, on: viewModel.selectedDate) {
            Button("View completed session") {
                path.append(.sessionDetail(sessionID: session.id))
            }
            .buttonStyle(WSSecondaryButtonStyle())
        } else {
            plannedActionButton(for: workout)
        }
    }

    @ViewBuilder
    private func plannedActionButton(for workout: PlannedWorkout) -> some View {
        switch viewModel.selectedDayStatus {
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
                Button("Start workout") {
                    path.append(.workoutLogger(plannedWorkoutID: workout.id))
                }
                .buttonStyle(WSPrimaryButtonStyle())
            }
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
            PlanWorkoutView(schedule: viewModel, preselectedDay: day)

        case .workoutDetail(let id):
            PlannedWorkoutDetailView(
                viewModel: viewModel,
                workoutID: id,
                onStart: { path.append(.workoutLogger(plannedWorkoutID: id)) },
                onViewSession: { sessionID in path.append(.sessionDetail(sessionID: sessionID)) }
            )

        case .workoutLogger(let plannedID):
            if let planned = viewModel.workout(withID: plannedID) {
                WorkoutLoggerView(planned: planned) { session in
                    viewModel.saveSession(session)
                    // Swap the logger for the "Workout saved" screen.
                    path.removeLast()
                    path.append(.workoutSaved(sessionID: session.id))
                }
            } else {
                WorkoutSchedulePlaceholderView(title: "Workout",
                                               message: "This workout is no longer on your plan.")
            }

        case .workoutSaved(let sessionID):
            WorkoutSavedView(
                viewModel: viewModel,
                sessionID: sessionID,
                onBackToPlan: { path.removeAll() },
                onViewHistory: { path = [.history] }
            )

        case .history:
            WorkoutHistoryView(viewModel: viewModel) { sessionID in
                path.append(.sessionDetail(sessionID: sessionID))
            }

        case .sessionDetail(let sessionID):
            SessionDetailView(viewModel: viewModel, sessionID: sessionID) {
                path.append(.editSession(sessionID: sessionID))
            }

        case .editSession(let sessionID):
            if let session = viewModel.session(withID: sessionID) {
                WorkoutLoggerView(editing: session) { edited in
                    viewModel.saveSession(edited)
                    path.removeLast()
                }
            } else {
                WorkoutSchedulePlaceholderView(title: "Session",
                                               message: "This session was deleted.")
            }
        }
    }
}

#Preview {
    WeeklyScheduleView()
}
