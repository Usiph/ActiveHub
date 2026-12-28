import Foundation
import FirebaseFirestore

// what a challenge counts
enum ChallengeMetric: String, CaseIterable, Identifiable {
    case water, steps, sleep

    var id: String { rawValue }

    var title: String {
        switch self {
        case .water: return "Water"
        case .steps: return "Steps"
        case .sleep: return "Sleep"
        }
    }

    var icon: String {
        switch self {
        case .water: return "drop.fill"
        case .steps: return "figure.walk"
        case .sleep: return "bed.double.fill"
        }
    }

    // how a score looks on screen, like "12.5 L", "48,200 steps" or "7.5 h"
    func format(_ value: Double) -> String {
        switch self {
        // up to 2 decimals, so 0.25 L shows as 0.25 and not 0.3
        case .water: return "\(value.formatted(.number.precision(.fractionLength(0...2)))) L"
        case .steps: return "\(Int(value).formatted()) steps"
        case .sleep: return "\(value.formatted(.number.precision(.fractionLength(0...1)))) h"
        }
    }

    // the most one day can count in a challenge, so nobody wins by typing a huge number once
    // logging more is still fine, it just doesn't count past this
    var dailyCap: Double {
        switch self {
        case .water: return 5
        case .steps: return 30_000
        case .sleep: return 12
        }
    }

    // today's score unlocks bit by bit: this much per hour from 6 am
    // logging is never blocked, a big number logged early just counts in full later in the day
    // sleep is logged once in the morning, so it has no hourly limit
    var hourlyRate: Double? {
        switch self {
        case .water: return 0.75
        case .steps: return 4_000
        case .sleep: return nil
        }
    }

    static let dayStartHour = 6

    // how much a day ("2026-12-18") can count right now
    func allowance(for dayID: String, now: Date = .now) -> Double {
        guard let rate = hourlyRate, dayID == Self.dayID(for: now) else { return dailyCap }
        let calendar = Calendar.current
        let start = calendar.date(bySettingHour: Self.dayStartHour, minute: 0, second: 0, of: now) ?? now
        // at least one hour, so a 5 am walk still counts something straight away
        let hours = max(now.timeIntervalSince(start) / 3_600, 1)
        return min(rate * hours, dailyCap)
    }

    static func dayID(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    // water and steps add up during the day, sleep is one number for the night
    var logAdds: Bool { self != .sleep }

    // today's number for this metric from Wellness Goals (Feature 6)
    func value(water: Double, steps: Int, sleep: Double) -> Double {
        switch self {
        case .water: return water
        case .steps: return Double(steps)
        case .sleep: return sleep
        }
    }
}

// how the winner is picked
enum ChallengeMode: String, CaseIterable, Identifiable {
    case mostTotal, firstToTarget, dailyGoal

    var id: String { rawValue }

    var title: String {
        switch self {
        case .mostTotal: return "Most total"
        case .firstToTarget: return "First to"
        case .dailyGoal: return "Daily goal"
        }
    }

    var explanation: String {
        switch self {
        case .mostTotal: return "Whoever has the highest total when time runs out wins."
        case .firstToTarget: return "The first person to reach the target wins, and the challenge ends."
        case .dailyGoal: return "Hit the goal every day. Most days hit wins; going over still counts toward the total, which breaks ties."
        }
    }
}

// one challenge between friends, saved in challenges/{id}
struct Challenge: Identifiable {
    enum Status: String, CaseIterable, Identifiable {
        case active = "Active"
        case upcoming = "Upcoming"
        case finished = "Completed"
        var id: String { rawValue }
    }

    var id: String
    var title: String
    var metric: ChallengeMetric
    var startDate: Date
    var endDate: Date
    var creatorID: String
    var participantIDs: [String]
    var mode: ChallengeMode = .mostTotal
    var target: Double = 0          // the total for "First to", or the daily goal
    var finishedAt: Date?           // set when someone reaches the target in "First to"

    var status: Status {
        let now = Date.now
        if finishedAt != nil { return .finished }
        if now < startDate { return .upcoming }
        if now > endDate { return .finished }
        return .active
    }

    var days: Int {
        let calendar = Calendar.current
        return (calendar.dateComponents([.day], from: calendar.startOfDay(for: startDate),
                                        to: calendar.startOfDay(for: endDate)).day ?? 0) + 1
    }

    // "Daily goal · 10,000 steps a day" for the cards
    var modeText: String {
        switch mode {
        case .mostTotal: return "Most total wins"
        case .firstToTarget: return "First to \(metric.format(target))"
        case .dailyGoal: return "Goal: \(metric.format(target)) a day"
        }
    }

    // "3 days left", "Starts in 2 days" or "Completed 1 Dec"
    var timeText: String {
        let calendar = Calendar.current
        switch status {
        case .upcoming:
            let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: .now),
                                               to: calendar.startOfDay(for: startDate)).day ?? 0
            return days <= 1 ? "Starts tomorrow" : "Starts in \(days) days"
        case .active:
            let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: .now),
                                               to: calendar.startOfDay(for: endDate)).day ?? 0
            return days == 0 ? "Last day" : "\(days + 1) days left"
        case .finished:
            let end = finishedAt ?? endDate
            return "Completed \(end.formatted(.dateTime.day().month(.abbreviated)))"
        }
    }

    // "2d 5h 12m left", for the live countdown on the leaderboard
    func countdownText(now: Date = .now) -> String {
        switch status {
        case .upcoming:
            return "Starts in " + Self.duration(from: now, to: startDate)
        case .active:
            return Self.duration(from: now, to: endDate) + " left"
        case .finished:
            return timeText
        }
    }

    private static func duration(from start: Date, to end: Date) -> String {
        let seconds = max(Int(end.timeIntervalSince(start)), 0)
        let days = seconds / 86_400
        let hours = (seconds % 86_400) / 3_600
        let minutes = (seconds % 3_600) / 60
        if days > 0 { return "\(days)d \(hours)h \(minutes)m" }
        if hours > 0 { return "\(hours)h \(minutes)m" }
        return "\(minutes)m"
    }

    // true if a day (like "2026-12-18") is inside the challenge
    func includes(dayID: String) -> Bool {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        guard let day = formatter.date(from: dayID) else { return false }
        let calendar = Calendar.current
        return day >= calendar.startOfDay(for: startDate) && day <= endDate
    }
}

// MARK: - Firestore

extension Challenge {
    var document: [String: Any] {
        [
            "title": title,
            "metric": metric.rawValue,
            "mode": mode.rawValue,
            "target": target,
            "startDate": Timestamp(date: startDate),
            "endDate": Timestamp(date: endDate),
            "creatorID": creatorID,
            "participantIDs": participantIDs,
            "createdAt": Timestamp(date: .now)
        ]
    }

    init?(id: String, document: [String: Any]) {
        guard let title = document["title"] as? String,
              let metric = ChallengeMetric(rawValue: document["metric"] as? String ?? ""),
              let start = (document["startDate"] as? Timestamp)?.dateValue(),
              let end = (document["endDate"] as? Timestamp)?.dateValue() else {
            return nil
        }
        // older challenges have no mode saved, so they stay "Most total"
        let target = (document["target"] as? Double) ?? Double(document["target"] as? Int ?? 0)
        self.init(id: id, title: title, metric: metric, startDate: start, endDate: end,
                  creatorID: document["creatorID"] as? String ?? "",
                  participantIDs: document["participantIDs"] as? [String] ?? [],
                  mode: ChallengeMode(rawValue: document["mode"] as? String ?? "") ?? .mostTotal,
                  target: target,
                  finishedAt: (document["finishedAt"] as? Timestamp)?.dateValue())
    }
}

// MARK: - Sample data

extension Challenge {
    static let samples: [Challenge] = [
        Challenge(id: "s1", title: "Hydration Week", metric: .water,
                  startDate: .now.addingTimeInterval(-2 * 86_400), endDate: .now.addingTimeInterval(4 * 86_400),
                  creatorID: "me", participantIDs: ["me", "a", "b", "c"]),
        Challenge(id: "s2", title: "10K Steps Every Day", metric: .steps,
                  startDate: .now.addingTimeInterval(-1 * 86_400), endDate: .now.addingTimeInterval(5 * 86_400),
                  creatorID: "a", participantIDs: ["me", "a"], mode: .dailyGoal, target: 10_000),
        Challenge(id: "s3", title: "November Walk Off", metric: .steps,
                  startDate: .now.addingTimeInterval(-30 * 86_400), endDate: .now.addingTimeInterval(-23 * 86_400),
                  creatorID: "me", participantIDs: ["me", "b"])
    ]
}
