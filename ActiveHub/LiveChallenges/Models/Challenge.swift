import Foundation
import FirebaseFirestore

// what a challenge counts
enum ChallengeMetric: String, CaseIterable, Identifiable {
    case water, steps

    var id: String { rawValue }

    var title: String {
        switch self {
        case .water: return "Water"
        case .steps: return "Steps"
        }
    }

    var icon: String {
        switch self {
        case .water: return "drop.fill"
        case .steps: return "figure.walk"
        }
    }

    // how a score looks on screen, like "12.5 L" or "48,200 steps"
    func format(_ value: Double) -> String {
        switch self {
        // up to 2 decimals, so 0.25 L shows as 0.25 and not 0.3
        case .water: return "\(value.formatted(.number.precision(.fractionLength(0...2)))) L"
        case .steps: return "\(Int(value).formatted()) steps"
        }
    }
}

// one challenge between friends, saved in challenges/{id}
struct Challenge: Identifiable {
    enum Status: String, CaseIterable, Identifiable {
        case active = "Active"
        case upcoming = "Upcoming"
        case finished = "Finished"
        var id: String { rawValue }
    }

    var id: String
    var title: String
    var metric: ChallengeMetric
    var startDate: Date
    var endDate: Date
    var creatorID: String
    var participantIDs: [String]

    var status: Status {
        let now = Date.now
        if now < startDate { return .upcoming }
        if now > endDate { return .finished }
        return .active
    }

    // "3 days left", "Starts in 2 days" or "Ended 1 Dec"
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
            return "Ended \(endDate.formatted(.dateTime.day().month(.abbreviated)))"
        }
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
        self.init(id: id, title: title, metric: metric, startDate: start, endDate: end,
                  creatorID: document["creatorID"] as? String ?? "",
                  participantIDs: document["participantIDs"] as? [String] ?? [])
    }
}

// MARK: - Sample data

extension Challenge {
    static let samples: [Challenge] = [
        Challenge(id: "s1", title: "Hydration Week", metric: .water,
                  startDate: .now.addingTimeInterval(-2 * 86_400), endDate: .now.addingTimeInterval(4 * 86_400),
                  creatorID: "me", participantIDs: ["me", "a", "b", "c"]),
        Challenge(id: "s2", title: "10K Steps Weekend", metric: .steps,
                  startDate: .now.addingTimeInterval(2 * 86_400), endDate: .now.addingTimeInterval(4 * 86_400),
                  creatorID: "a", participantIDs: ["me", "a"]),
        Challenge(id: "s3", title: "November Walk Off", metric: .steps,
                  startDate: .now.addingTimeInterval(-30 * 86_400), endDate: .now.addingTimeInterval(-23 * 86_400),
                  creatorID: "me", participantIDs: ["me", "b"])
    ]
}
