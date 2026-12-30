import Foundation

// sleep is saved as hours with a decimal, like 7.5
// the part after the dot is part of an hour, not minutes: 7.5 = 7 h 30 min, 7.3 = 7 h 18 min
enum SleepFormat {

    // "7.5 h", "7.25 h" or "8 h": up to 2 decimals, the saved number is never changed
    static func text(_ hours: Double) -> String {
        "\(number(hours)) h"
    }

    static func number(_ hours: Double) -> String {
        hours.formatted(.number.precision(.fractionLength(0...2)))
    }

    // "7 h 30 min", used in the guide
    static func hoursAndMinutes(_ hours: Double) -> String {
        let totalMinutes = Int((hours * 60).rounded())
        let h = totalMinutes / 60, m = totalMinutes % 60
        return m == 0 ? "\(h) h" : "\(h) h \(m) min"
    }
}
