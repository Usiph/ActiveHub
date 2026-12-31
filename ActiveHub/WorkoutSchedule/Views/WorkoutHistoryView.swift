import Charts
import Combine
import SwiftUI

/// Past sessions with type chips, a week picker and a weekly bar chart.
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

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(HistoryFilter.allCases) { filter in
                            WSFilterChip(title: filter.rawValue, isSelected: history.filter == filter) {
                                history.filter = filter
                            }
                        }
                    }
                    .padding(.vertical, 1)
                }

                weekPicker(summary: history.summary(of: sessions))

                weeklyChart(weeks)

                Text(history.selectedWeekStart == nil ? "Recent sessions" : "Sessions this week")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(WSTheme.brandPrimary)

                if sessions.isEmpty {
                    Text(history.selectedWeekStart == nil
                         ? "No sessions yet. Finish a workout and it will show up here."
                         : "No sessions in this week.")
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
        .animation(.easeInOut(duration: 0.2), value: history.selectedWeekStart)
    }

    // MARK: Week picker

    private func weekPicker(summary: HistorySummary) -> some View {
        let today = viewModel.today
        let canGoNext = history.canShowNextWeek(today: today)

        return VStack(spacing: 12) {
            HStack {
                Button {
                    history.showPreviousWeek(today: today)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(WSTheme.brandPrimary)
                        .frame(width: 36, height: 36)
                        .background(WSTheme.tint, in: Circle())
                }
                .accessibilityLabel("Previous week")

                Spacer()

                VStack(spacing: 2) {
                    Text(history.weekTitle(today: today))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(WSTheme.textPrimary)
                    if let start = history.selectedWeekStart {
                        Text(history.weekRangeText(start))
                            .font(.caption)
                            .foregroundStyle(WSTheme.textSecondary)
                    } else {
                        Text("Tap the arrows or a bar to pick a week")
                            .font(.caption)
                            .foregroundStyle(WSTheme.textSecondary)
                    }
                }

                Spacer()

                Button {
                    history.showNextWeek(today: today)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(canGoNext ? WSTheme.brandPrimary : WSTheme.textSecondary.opacity(0.4))
                        .frame(width: 36, height: 36)
                        .background(canGoNext ? WSTheme.tint : WSTheme.screenBackground, in: Circle())
                }
                .disabled(!canGoNext)
                .accessibilityLabel("Next week")
            }

            HStack(spacing: 10) {
                summaryItem("\(summary.workouts)", summary.workouts == 1 ? "workout" : "workouts")
                summaryItem("\(summary.minutes)", "minutes")
                summaryItem("\(summary.calories)", "kcal")
            }

            if history.selectedWeekStart != nil {
                Button("Show all weeks") {
                    history.showAllWeeks()
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(WSTheme.brandPrimary)
            }
        }
        .wsCard(padding: 14)
    }

    private func summaryItem(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.headline.monospacedDigit())
                .foregroundStyle(WSTheme.textPrimary)
            Text(label)
                .font(.caption)
                .foregroundStyle(WSTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(WSTheme.screenBackground, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    // MARK: Chart

    private func weeklyChart(_ weeks: [WeekCount]) -> some View {
        let highest = weeks.map { $0.count }.max() ?? 0
        let selected = history.selectedWeekStart

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Workouts per week")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(WSTheme.textPrimary)
                Spacer()
                Text("Tap a bar")
                    .font(.caption)
                    .foregroundStyle(WSTheme.textSecondary)
            }

            Chart(weeks) { week in
                BarMark(
                    x: .value("Week", week.label),
                    y: .value("Workouts", week.count),
                    width: .ratio(0.5)
                )
                .foregroundStyle(selected == nil || selected == week.weekStart
                                 ? WSTheme.brandPrimary
                                 : WSTheme.brandPrimary.opacity(0.3))
                .cornerRadius(6)
                .annotation(position: .top) {
                    Text("\(week.count)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(WSTheme.textPrimary)
                }
            }
            .chartYAxis(.hidden)
            .chartYScale(domain: 0...max(3, highest + 1))
            .chartOverlay { proxy in
                GeometryReader { geometry in
                    Rectangle()
                        .fill(Color.clear)
                        .contentShape(Rectangle())
                        .onTapGesture { location in
                            guard let plotFrame = proxy.plotFrame else { return }
                            let x = location.x - geometry[plotFrame].origin.x
                            guard let label: String = proxy.value(atX: x),
                                  let week = weeks.first(where: { $0.label == label }) else { return }
                            history.toggleWeek(week.weekStart)
                        }
                }
            }
            .frame(height: 160)
            .accessibilityHint("Tap a bar to show that week's sessions")
        }
        .wsCard()
    }
}
