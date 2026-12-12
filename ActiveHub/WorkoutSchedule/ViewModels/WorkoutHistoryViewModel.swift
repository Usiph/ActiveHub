import Combine
import Foundation
import SwiftUI

/// The filter chips on the History screen.
enum HistoryFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case strength = "Strength"
    case cardio = "Cardio"

    var id: String { rawValue }

    func includes(_ type: WorkoutType) -> Bool {
        switch self {
        case .all: return true
        case .strength: return type == .strength
        case .cardio: return type == .cardio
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

@MainActor
final class WorkoutHistoryViewModel: ObservableObject {
    @Published var filter: HistoryFilter = .all

    let weeksShown = 4

    func filtered(_ sessions: [WorkoutSession]) -> [WorkoutSession] {
        sessions.filter { filter.includes($0.type) }
    }

    /// Number of sessions in each of the last four weeks (oldest first),
    /// using the selected filter.
    func weeklyCounts(_ sessions: [WorkoutSession], today: Date) -> [WeekCount] {
        let calendar = ScheduleCalendar.calendar
        let thisWeek = ScheduleCalendar.startOfWeek(for: today)
        let matching = filtered(sessions)

        return (0..<weeksShown).reversed().compactMap { weeksAgo in
            guard let start = calendar.date(byAdding: .day, value: -7 * weeksAgo, to: thisWeek),
                  let end = calendar.date(byAdding: .day, value: 7, to: start) else { return nil }
            let count = matching.filter { $0.startedAt >= start && $0.startedAt < end }.count
            return WeekCount(weekStart: start, count: count)
        }
    }
}
