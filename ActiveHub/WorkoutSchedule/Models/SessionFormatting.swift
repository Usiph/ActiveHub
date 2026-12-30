import Foundation

/// Date and time text used by the logger, history and session screens.
extension ScheduleCalendar {
    /// "Thu 22 Nov"
    static func shortDayTitle(for date: Date) -> String {
        format(date, "EEE d MMM")
    }

    /// "28 Oct", the label under a bar in the weekly chart.
    static func weekLabel(for date: Date) -> String {
        format(date, "d MMM")
    }

    /// The Sunday that starts the week containing the date.
    static func startOfWeek(for date: Date) -> Date {
        let day = calendar.startOfDay(for: date)
        let weekday = calendar.component(.weekday, from: day)
        return calendar.date(byAdding: .day, value: -(weekday - 1), to: day) ?? day
    }

    /// "24:18" or "1:02:05"
    static func clockText(seconds: Int) -> String {
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let secs = seconds % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%02d:%02d", minutes, secs)
    }

    private static func format(_ date: Date, _ pattern: String) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = pattern
        return formatter.string(from: date)
    }
}
