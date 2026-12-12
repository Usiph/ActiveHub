import Charts
import Combine
import SwiftUI

/// Past sessions with filter chips and a weekly bar chart.
struct WorkoutHistoryView: View {
    @ObservedObject var viewModel: WeeklyScheduleViewModel
    @StateObject private var history = WorkoutHistoryViewModel()
    let onOpenSession: (UUID) -> Void

    init(viewModel: WeeklyScheduleViewModel, onOpenSession: @escaping (UUID) -> Void) {
        self.viewModel = viewModel
        self.onOpenSession = onOpenSession
    }

    var body: some View {
        let sessions = history.filtered(viewModel.sessionsNewestFirst)
        let weeks = history.weeklyCounts(viewModel.sessions, today: viewModel.today)

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                WSBackHeader(title: "History")

                HStack(spacing: 8) {
                    ForEach(HistoryFilter.allCases) { filter in
                        WSFilterChip(title: filter.rawValue, isSelected: history.filter == filter) {
                            history.filter = filter
                        }
                    }
                }

                weeklyChart(weeks)

                Text("Recent sessions")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(WSTheme.brandPrimary)

                if sessions.isEmpty {
                    Text("No sessions yet. Finish a workout and it will show up here.")
                        .font(.footnote)
                        .foregroundStyle(WSTheme.textSecondary)
                        .wsCard()
                } else {
                    VStack(spacing: 0) {
                        ForEach(sessions) { session in
                            if session.id != sessions.first?.id {
                                Divider()
                            }
                            Button {
                                onOpenSession(session.id)
                            } label: {
                                SessionRow(session: session)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .wsCard(padding: 0)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .background(WSTheme.screenBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .hidesTabBar()
    }

    private func weeklyChart(_ weeks: [WeekCount]) -> some View {
        let highest = weeks.map { $0.count }.max() ?? 0

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Workouts per week")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(WSTheme.textPrimary)
                Spacer()
                Text("This week: \(weeks.last?.count ?? 0)")
                    .font(.caption)
                    .foregroundStyle(WSTheme.textSecondary)
            }

            Chart(weeks) { week in
                BarMark(
                    x: .value("Week", week.label),
                    y: .value("Workouts", week.count),
                    width: .ratio(0.5)
                )
                .foregroundStyle(WSTheme.brandPrimary)
                .cornerRadius(6)
                .annotation(position: .top) {
                    Text("\(week.count)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(WSTheme.textPrimary)
                }
            }
            .chartYAxis(.hidden)
            .chartYScale(domain: 0...max(3, highest + 1))
            .frame(height: 160)
        }
        .wsCard()
    }
}
