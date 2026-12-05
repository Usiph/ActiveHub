import Combine
import Foundation
import SwiftUI

/// Screens reachable from the weekly schedule.
enum ScheduleRoute: Hashable {
    case planWorkout(preselectedDay: Weekday?)
    case workoutDetail(UUID)
    case workoutLogger(UUID)
    case completedSession(UUID)
    case history
}

/// Where a day sits compared with today.
enum DayStatus {
    case past, today, upcoming
}

@MainActor
final class WeeklyScheduleViewModel: ObservableObject {
    @Published private(set) var workouts: [PlannedWorkout] = []
    @Published private(set) var today: Date
    @Published var selectedDate: Date

    let calendar = ScheduleCalendar.calendar
    private let repository: WorkoutScheduleRepository

    init(repository: WorkoutScheduleRepository? = nil, now: Date = Date()) {
        let repository = repository ?? LocalWorkoutScheduleRepository()
        let startOfToday = ScheduleCalendar.calendar.startOfDay(for: now)
        self.repository = repository
        self.today = startOfToday
        self.selectedDate = startOfToday
        self.workouts = repository.loadWorkouts()
    }

    // MARK: Week

    /// Sunday to Saturday of the current week.
    var weekDates: [Date] {
        let weekday = calendar.component(.weekday, from: today)
        guard let sunday = calendar.date(byAdding: .day, value: -(weekday - 1), to: today) else { return [] }
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: sunday) }
    }

    var selectedWeekday: Weekday { Weekday(date: selectedDate, calendar: calendar) }

    var selectedDateTitle: String { ScheduleCalendar.dayTitle(for: selectedDate) }

    var selectedDayStatus: DayStatus { status(of: selectedDate) }

    var selectedDayWorkouts: [PlannedWorkout] { workouts(on: selectedDate) }

    func select(_ date: Date) {
        selectedDate = calendar.startOfDay(for: date)
    }

    /// Call when the screen appears, so the week moves on after midnight.
    func refreshToday() {
        let startOfToday = calendar.startOfDay(for: Date())
        guard startOfToday != today else { return }
        today = startOfToday
        selectedDate = startOfToday
    }

    func status(of date: Date) -> DayStatus {
        let day = calendar.startOfDay(for: date)
        if day < today { return .past }
        if day > today { return .upcoming }
        return .today
    }

    // MARK: Workouts

    func workouts(on date: Date) -> [PlannedWorkout] {
        let weekday = Weekday(date: date, calendar: calendar)
        return workouts
            .filter { $0.weekday == weekday }
            .sorted { $0.startMinute < $1.startMinute }
    }

    func workout(withID id: UUID) -> PlannedWorkout? {
        workouts.first { $0.id == id }
    }

    /// The date this week on which the workout falls.
    func date(for workout: PlannedWorkout) -> Date {
        weekDates.first { Weekday(date: $0, calendar: calendar) == workout.weekday } ?? today
    }

    func status(of workout: PlannedWorkout) -> DayStatus {
        status(of: date(for: workout))
    }

    func add(_ workout: PlannedWorkout) {
        workouts.append(workout)
        persist()
        WorkoutReminderScheduler.schedule(for: workout)
        select(date(for: workout)) // show the day the workout was added to
    }

    func delete(_ workout: PlannedWorkout) {
        workouts.removeAll { $0.id == workout.id }
        persist()
        WorkoutReminderScheduler.cancel(for: workout)
    }

    private func persist() {
        repository.saveWorkouts(workouts)
    }
}
