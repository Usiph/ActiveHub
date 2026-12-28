import Foundation

/// A day of the week. Raw values follow Calendar's weekday numbering (1 = Sunday).
enum Weekday: Int, Codable, CaseIterable, Identifiable, Comparable {
    case sunday = 1, monday, tuesday, wednesday, thursday, friday, saturday

    var id: Int { rawValue }

    var name: String {
        switch self {
        case .sunday: return "Sunday"
        case .monday: return "Monday"
        case .tuesday: return "Tuesday"
        case .wednesday: return "Wednesday"
        case .thursday: return "Thursday"
        case .friday: return "Friday"
        case .saturday: return "Saturday"
        }
    }

    /// "Sun", "Mon", ... used in the week strip.
    var shortName: String { String(name.prefix(3)) }

    /// Order used by the day dropdown (Monday first, as in the design).
    static var mondayFirst: [Weekday] {
        [.monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday]
    }

    init(date: Date, calendar: Calendar? = nil) {
        let calendar = calendar ?? ScheduleCalendar.calendar
        self = Weekday(rawValue: calendar.component(.weekday, from: date)) ?? .sunday
    }

    static func < (lhs: Weekday, rhs: Weekday) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// One shared Gregorian calendar and date text helpers, so dates look the same
/// whatever calendar the phone is set to.
enum ScheduleCalendar {
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 1 // Sunday, like the week strip
        return calendar
    }()

    /// "Saturday, 24 Nov"
    static func dayTitle(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "EEEE, d MMM"
        return formatter.string(from: date)
    }
}
