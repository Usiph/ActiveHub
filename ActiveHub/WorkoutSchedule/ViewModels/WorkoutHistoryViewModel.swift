import Combine
import Foundation
import SwiftUI

/// The filter chips on the History screen.
/// The filter chips on the History screen: All plus every workout type the plan has.
enum HistoryFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case strength = "Strength"
    case cardio = "Cardio"
    case yoga = "Yoga"
    case other = "Other"

    var id: String { rawValue }

    func includes(_ type: WorkoutType) -> Bool {
        switch self {
        case .all: return true
        case .strength: return type == .strength
        case .cardio: return type == .cardio
        case .yoga: return type == .yoga
        case .other: return type == .other
        }
    }
}

/// One bar in the "Workouts per week" chart.
struct WeekCount: Identifiable {
    let weekStart: Date
    let count: Int

    var id: Date { weekStart }
    var label: String { ScheduleCalendar.weekLabel(for: weekStart) }
}

/// Totals shown under the week picker.
struct HistorySummary {
    let workouts: Int
    let minutes: Int
    let calories: Int
}

@MainActor
final class WorkoutHistoryViewModel: ObservableObject {
    @Published var filter: HistoryFilter = .all
    /// The Sunday of the week being shown, or nil for all weeks.
    @Published var selectedWeekStart: Date?

    let weeksShown = 4
    private let calendar = ScheduleCalendar.calendar

    // MARK: Filtering

    /// Sessions that match the type chip and the selected week.
    func filtered(_ sessions: [WorkoutSession]) -> [WorkoutSession] {
        sessions.filter { filter.includes($0.type) && isInSelectedWeek($0) }
    }

    func summary(of sessions: [WorkoutSession]) -> HistorySummary {
        HistorySummary(
            workouts: sessions.count,
            minutes: sessions.reduce(0) { $0 + $1.durationMinutes },
            calories: sessions.reduce(0) { $0 + $1.calories }
        )
    }

    private func isInSelectedWeek(_ session: WorkoutSession) -> Bool {
        guard let selectedWeekStart else { return true }
        return ScheduleCalendar.startOfWeek(for: session.startedAt) == selectedWeekStart
    }

    // MARK: Chart

    /// Four bars, oldest first, ending with the selected week (or this week when
    /// all weeks are shown). Uses the type chip but not the week, so the bars
    /// can be compared.
    func weeklyCounts(_ sessions: [WorkoutSession], today: Date) -> [WeekCount] {
        let lastWeek = selectedWeekStart ?? ScheduleCalendar.startOfWeek(for: today)
        let matching = sessions.filter { filter.includes($0.type) }

        return (0..<weeksShown).reversed().compactMap { weeksAgo in
            guard let start = calendar.date(byAdding: .day, value: -7 * weeksAgo, to: lastWeek) else { return nil }
            let count = matching.filter { ScheduleCalendar.startOfWeek(for: $0.startedAt) == start }.count
            return WeekCount(weekStart: start, count: count)
        }
    }

    /// Tapping a bar shows that week; tapping the selected bar again shows all weeks.
    func toggleWeek(_ weekStart: Date) {
        selectedWeekStart = (selectedWeekStart == weekStart) ? nil : weekStart
    }

    // MARK: Week picker

    func showPreviousWeek(today: Date) {
        let current = selectedWeekStart ?? nextWeekStart(after: ScheduleCalendar.startOfWeek(for: today))
        selectedWeekStart = calendar.date(byAdding: .day, value: -7, to: current)
    }

    func showNextWeek(today: Date) {
        guard canShowNextWeek(today: today), let current = selectedWeekStart else { return }
        selectedWeekStart = nextWeekStart(after: current)
    }

    /// The week can't move past this week.
    func canShowNextWeek(today: Date) -> Bool {
        guard let selectedWeekStart else { return false }
        return selectedWeekStart < ScheduleCalendar.startOfWeek(for: today)
    }

    func showAllWeeks() {
        selectedWeekStart = nil
    }

    /// "All weeks", "This week", "Last week" or "29 Nov – 5 Dec"
    func weekTitle(today: Date) -> String {
        guard let selectedWeekStart else { return "All weeks" }
        let thisWeek = ScheduleCalendar.startOfWeek(for: today)
        if selectedWeekStart == thisWeek { return "This week" }
        if selectedWeekStart == calendar.date(byAdding: .day, value: -7, to: thisWeek) { return "Last week" }
        return weekRangeText(selectedWeekStart)
    }

    /// "6 – 12 Dec", or "29 Nov – 5 Dec" when the week crosses two months.
    func weekRangeText(_ weekStart: Date) -> String {
        let weekEnd = calendar.date(byAdding: .day, value: 6, to: weekStart) ?? weekStart
        let endText = ScheduleCalendar.weekLabel(for: weekEnd)
        if calendar.component(.month, from: weekStart) == calendar.component(.month, from: weekEnd) {
            return "\(calendar.component(.day, from: weekStart)) – \(endText)"
        }
        return "\(ScheduleCalendar.weekLabel(for: weekStart)) – \(endText)"
    }

    private func nextWeekStart(after weekStart: Date) -> Date {
        calendar.date(byAdding: .day, value: 7, to: weekStart) ?? weekStart
    }
}
