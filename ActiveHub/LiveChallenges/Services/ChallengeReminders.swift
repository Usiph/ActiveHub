import Foundation
import UserNotifications

// local reminders for challenges: the phone schedules them itself,
// so they show even when the app is closed, without a server
// (real-time pushes like "Ali passed you" would need a server, so they're not here)
enum ChallengeReminders {

    private static var center: UNUserNotificationCenter { .current() }
    private static let prefix = "challenge-"
    private static let nudgeID = "challenge-daily-nudge"

    // MARK: - On / off for each challenge (from the ⋯ menu)

    // saved on this phone only, it's a personal choice and not part of the challenge
    private static let mutedKey = "mutedChallengeReminders"

    static func isMuted(_ challenge: Challenge) -> Bool {
        (UserDefaults.standard.stringArray(forKey: mutedKey) ?? []).contains(challenge.id)
    }

    // turning on asks for permission first; false if notifications are off in Settings
    static func setReminders(on: Bool, for challenge: Challenge) async -> Bool {
        var muted = Set(UserDefaults.standard.stringArray(forKey: mutedKey) ?? [])
        if on {
            guard await askPermission() else { return false }
            muted.remove(challenge.id)
            scheduleEndingSoon(challenge)
        } else {
            muted.insert(challenge.id)
            // the 8 pm nudge may be about this challenge, it's made again next time the list loads
            center.removePendingNotificationRequests(withIdentifiers: [prefix + "end-" + challenge.id, nudgeID])
        }
        UserDefaults.standard.set(Array(muted), forKey: mutedKey)
        return true
    }

    // the first time, iOS asks the user if notifications are allowed
    static func askPermission() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    // called when the challenge list loads: clears our old reminders and schedules them again
    // loggedToday: the metrics the user already logged something for today
    static func refresh(challenges: [Challenge], loggedToday: Set<ChallengeMetric>) async {
        guard await askPermission() else { return }

        let ours = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: ours)

        let running = challenges.filter { $0.status != .finished && !isMuted($0) }
        for challenge in running {
            scheduleEndingSoon(challenge)
        }
        scheduleNudge(active: running.filter { $0.status == .active }, loggedToday: loggedToday)
    }

    // when a challenge is deleted or left
    static func remove(_ challenge: Challenge) {
        center.removePendingNotificationRequests(withIdentifiers: [prefix + "end-" + challenge.id])
    }

    // "Steps Week ends tomorrow", the day before the last day at 6 pm
    static func scheduleEndingSoon(_ challenge: Challenge) {
        let calendar = Calendar.current
        guard let dayBefore = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: challenge.endDate)),
              let fireDate = calendar.date(bySettingHour: 18, minute: 0, second: 0, of: dayBefore),
              fireDate > .now else { return }

        let content = UNMutableNotificationContent()
        content.title = "\(challenge.title) ends tomorrow"
        content.body = "Last chance to move up the leaderboard. Log your \(challenge.metric.title.lowercased()) today!"
        content.sound = .default
        add(id: prefix + "end-" + challenge.id, content: content, at: fireDate)
    }

    // 8 pm: a nudge if nothing was logged today for a running challenge, otherwise tomorrow at 8 pm
    private static func scheduleNudge(active: [Challenge], loggedToday: Set<ChallengeMetric>) {
        guard let first = active.first else { return }
        let calendar = Calendar.current
        let missing = active.filter { !loggedToday.contains($0.metric) }
        guard let todayAt8 = calendar.date(bySettingHour: 20, minute: 0, second: 0, of: .now) else { return }

        let fireDate: Date
        let challenge: Challenge
        if let notLogged = missing.first, todayAt8 > .now {
            fireDate = todayAt8
            challenge = notLogged
        } else {
            fireDate = calendar.date(byAdding: .day, value: 1, to: todayAt8) ?? todayAt8
            challenge = first
        }

        let content = UNMutableNotificationContent()
        content.title = challenge.title
        content.body = challenge.mode == .dailyGoal
            ? "Don't forget today's goal: \(challenge.metric.format(challenge.target))."
            : "You haven't logged your \(challenge.metric.title.lowercased()) today. Don't fall behind!"
        content.sound = .default
        add(id: nudgeID, content: content, at: fireDate)
    }

    private static func add(id: String, content: UNNotificationContent, at date: Date) {
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}
