import Foundation
import UserNotifications

/// Schedules the weekly "workout in 30 minutes" local notification.
enum WorkoutReminderScheduler {
    static let leadMinutes = 30

    static func identifier(for workout: PlannedWorkout) -> String {
        "workout-reminder-\(workout.id.uuidString)"
    }

    static func schedule(for workout: PlannedWorkout) {
        Task {
            let center = UNUserNotificationCenter.current()
            center.removePendingNotificationRequests(withIdentifiers: [identifier(for: workout)])
            guard workout.remindMe else { return }

            let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
            guard granted else { return }

            try? await center.add(makeRequest(for: workout))
        }
    }

    static func cancel(for workout: PlannedWorkout) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [identifier(for: workout)])
    }

    private static func makeRequest(for workout: PlannedWorkout) -> UNNotificationRequest {
        // Go back 30 minutes, moving to the previous day if needed.
        var minuteOfDay = workout.startMinute - leadMinutes
        var weekday = workout.weekday.rawValue
        if minuteOfDay < 0 {
            minuteOfDay += 24 * 60
            weekday = weekday == 1 ? 7 : weekday - 1
        }

        var components = DateComponents()
        components.weekday = weekday
        components.hour = minuteOfDay / 60
        components.minute = minuteOfDay % 60

        let content = UNMutableNotificationContent()
        content.title = "\(workout.name) in \(leadMinutes) minutes"
        content.body = "Your \(workout.type.rawValue.lowercased()) workout starts at \(workout.timeText)."
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: workout.repeatsWeekly)
        return UNNotificationRequest(identifier: identifier(for: workout), content: content, trigger: trigger)
    }
}
