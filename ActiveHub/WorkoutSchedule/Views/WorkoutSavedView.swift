import Combine
import SwiftUI

/// Shown after "Finish workout": a summary of what was saved.
struct WorkoutSavedView: View {
    @ObservedObject var viewModel: WeeklyScheduleViewModel
    let sessionID: UUID
    let onBackToPlan: () -> Void
    let onViewHistory: () -> Void

    @State private var confirmDelete = false

    init(viewModel: WeeklyScheduleViewModel,
         sessionID: UUID,
         onBackToPlan: @escaping () -> Void,
         onViewHistory: @escaping () -> Void) {
        self.viewModel = viewModel
        self.sessionID = sessionID
        self.onBackToPlan = onBackToPlan
        self.onViewHistory = onViewHistory
    }

    var body: some View {
        Group {
            if let session = viewModel.session(withID: sessionID) {
                content(for: session)
            } else {
                VStack(spacing: 16) {
                    Spacer()
                    Text("This workout was deleted.")
                        .foregroundStyle(WSTheme.textSecondary)
                    Button("Back to your plan", action: onBackToPlan)
                        .buttonStyle(WSSecondaryButtonStyle())
                    Spacer()
                }
                .padding(20)
            }
        }
        .background(WSTheme.screenBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .hidesTabBar()
    }

    private func content(for session: WorkoutSession) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    WSBackButton(action: onBackToPlan)
                    Text("Workout saved")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(WSTheme.textPrimary)
                    Spacer()
                    Text(ScheduleCalendar.clockText(seconds: session.durationSeconds))
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(WSTheme.brandPrimary)
                }

                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(WSTheme.successText)
                    Text("\(session.name) · \(ScheduleCalendar.dayTitle(for: session.startedAt))")
                        .font(.subheadline)
                        .foregroundStyle(WSTheme.textSecondary)
                }

                HStack(spacing: 10) {
                    WSStatTile(title: "Elapsed", value: ScheduleCalendar.clockText(seconds: session.durationSeconds))
                    WSStatTile(title: "Sets done", value: "\(session.completedSets)")
                    WSStatTile(title: "Calories", value: "\(session.calories) kcal")
                }

                ForEach(session.exercises) { exercise in
                    LoggedExerciseSummaryCard(exercise: exercise)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 12) {
                Button("View workout history", action: onViewHistory)
                    .buttonStyle(WSPrimaryButtonStyle())
                Button("Back to your plan", action: onBackToPlan)
                    .buttonStyle(WSSecondaryButtonStyle())
                Button("Delete saved workout") { confirmDelete = true }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(WSTheme.dangerText)
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(WSTheme.screenBackground)
        }
        .alert("Delete this session?", isPresented: $confirmDelete) {
            Button("Delete", role: .destructive) {
                viewModel.deleteSession(session)
                onBackToPlan()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The session will be removed and your charts, streaks, points and challenge scores will update.")
        }
    }
}
