import Foundation
import UserNotifications

// the water, check-in and weigh-in reminders from the Reminders screen (Feature 1 saves the times)
// this turns those times into real notifications, so they show even when the app is closed
// workout reminders are left for Feature 3
enum WellnessReminders {

    private static let prefix = "wellness-"

    // water reminders stop at 10 pm so nobody gets one at night
    private static let lastWaterHour = 22

    static func refresh(for user: AppUser) async {
        let center = UNUserNotificationCenter.current()

        // remove the old ones first, so changed times don't stack up
        let pending = await center.pendingNotificationRequests()
        let old = pending.map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)

        let anyOn = user.waterReminders || user.dailyCheckInReminder
        guard user.remindersAllowed, anyOn else { return }

        // ask once, if the person says no nothing is scheduled
        let allowed = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        guard allowed else { return }

        if user.waterReminders {
            scheduleWater(startMinutes: user.waterStartMinutes, everyHours: user.waterIntervalHours)
        }
        if user.dailyCheckInReminder {
            scheduleCheckIn(atMinutes: user.checkInMinutes)
        }
        // weigh-in day has no switch, so it goes with the other reminders
        scheduleWeighIn(weekday: user.weighInDay)
    }

    // every few hours from the start time, the same times every day
    private static func scheduleWater(startMinutes: Int, everyHours: Int) {
        let step = max(everyHours, 1) * 60
        var minutes = startMinutes
        var number = 0
        while minutes <= lastWaterHour * 60 {
            let content = UNMutableNotificationContent()
            content.title = "Time for some water"
            content.body = "Have a glass and log it in Wellness Goals."
            content.sound = .default
            add(id: "\(prefix)water-\(number)", content: content,
                time: DateComponents(hour: minutes / 60, minute: minutes % 60))
            minutes += step
            number += 1
        }
    }

    private static func scheduleCheckIn(atMinutes minutes: Int) {
        let content = UNMutableNotificationContent()
        content.title = "Daily check-in"
        content.body = "How was your day? Add your water, sleep and steps."
        content.sound = .default
        add(id: "\(prefix)checkin", content: content,
            time: DateComponents(hour: minutes / 60, minute: minutes % 60))
    }

    // once a week at 9 am on the chosen day (1 is Sunday, like Calendar)
    private static func scheduleWeighIn(weekday: Int) {
        let content = UNMutableNotificationContent()
        content.title = "Weigh-in day"
        content.body = "Step on the scale and add it to your weight history."
        content.sound = .default
        add(id: "\(prefix)weighin", content: content,
            time: DateComponents(hour: 9, minute: 0, weekday: weekday))
    }

    private static func add(id: String, content: UNNotificationContent, time: DateComponents) {
        let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: true)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }
}
