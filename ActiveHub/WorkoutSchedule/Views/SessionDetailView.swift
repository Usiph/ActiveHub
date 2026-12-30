import Combine
import SwiftUI

/// "Session details": everything logged in one past session.
struct SessionDetailView: View {
    @ObservedObject var viewModel: WeeklyScheduleViewModel
    let sessionID: UUID
    let onEdit: () -> Void

    @State private var confirmDelete = false
    @Environment(\.dismiss) private var dismiss

    init(viewModel: WeeklyScheduleViewModel, sessionID: UUID, onEdit: @escaping () -> Void) {
        self.viewModel = viewModel
        self.sessionID = sessionID
        self.onEdit = onEdit
    }

    var body: some View {
        Group {
            if let session = viewModel.session(withID: sessionID) {
                content(for: session)
            } else {
                VStack(alignment: .leading) {
                    WSBackHeader(title: "Session details")
                    Spacer()
                    Text("This session was deleted.")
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

    private func content(for session: WorkoutSession) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                WSBackHeader(title: "Session details")

                VStack(alignment: .leading, spacing: 4) {
                    Text(session.name)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(WSTheme.textPrimary)
                    Text(ScheduleCalendar.shortDayTitle(for: session.startedAt))
                        .font(.subheadline)
                        .foregroundStyle(WSTheme.brandPrimary)
                }

                HStack(spacing: 10) {
                    WSStatTile(title: "Duration", value: "\(session.durationMinutes) min")
                    WSStatTile(title: "Sets", value: "\(session.completedSets)")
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
                Button("Edit session", action: onEdit)
                    .buttonStyle(WSSecondaryButtonStyle())
                Button("Delete session") { confirmDelete = true }
                    .buttonStyle(WSSecondaryButtonStyle(textColor: WSTheme.dangerText))
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(WSTheme.screenBackground)
        }
        .alert("Delete this session?", isPresented: $confirmDelete) {
            Button("Delete", role: .destructive) {
                viewModel.deleteSession(session)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The session will be removed and your charts, streaks, points and challenge scores will update.")
        }
    }
}
