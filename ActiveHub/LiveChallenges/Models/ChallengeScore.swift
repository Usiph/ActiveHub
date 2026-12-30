import Foundation
import FirebaseFirestore

// one person's score in a challenge, saved in challenges/{id}/scores/{uid}
// each day is saved on its own ("2026-12-18": 2.5), so changing today's water
// replaces today's value instead of adding it twice
struct ChallengeScore: Identifiable, Equatable {
    var id: String          // the user's uid
    var name: String
    var days: [String: Double] = [:]
    var updatedAt: Date = .now
    var reachedAt: Date?    // when this person reached the target ("First to" challenges)

    var total: Double {
        days.values.reduce(0, +)
    }

    // only days inside the challenge count, each day up to the daily cap,
    // and today only up to what has unlocked by this hour
    func countedDays(in challenge: Challenge, checkDates: Bool = true, now: Date = .now) -> [String: Double] {
        var counted: [String: Double] = [:]
        for (day, value) in days where !checkDates || challenge.includes(dayID: day) {
            counted[day] = min(value, challenge.metric.allowance(for: day, now: now))
        }
        return counted
    }

    func total(in challenge: Challenge, checkDates: Bool = true, now: Date = .now) -> Double {
        countedDays(in: challenge, checkDates: checkDates, now: now).values.reduce(0, +)
    }

    // "Daily goal" challenges: how many days the goal was hit
    func daysHit(in challenge: Challenge, checkDates: Bool = true, now: Date = .now) -> Int {
        guard challenge.target > 0 else { return 0 }
        return countedDays(in: challenge, checkDates: checkDates, now: now).values.filter { $0 >= challenge.target }.count
    }
}

// MARK: - Firestore

extension ChallengeScore {
    init?(id: String, document: [String: Any]) {
        guard let name = document["name"] as? String else { return nil }
        var days: [String: Double] = [:]
        for (key, value) in document["days"] as? [String: Any] ?? [:] {
            if let number = value as? Double {
                days[key] = number
            } else if let number = value as? Int {
                days[key] = Double(number)
            }
        }
        self.init(id: id, name: name, days: days,
                  updatedAt: (document["updatedAt"] as? Timestamp)?.dateValue() ?? .now,
                  reachedAt: (document["reachedAt"] as? Timestamp)?.dateValue())
    }
}

// MARK: - Sample data

extension ChallengeScore {
    static let samples: [ChallengeScore] = [
        ChallengeScore(id: "me", name: "Hussain", days: ["d1": 2.5, "d2": 2.0, "d3": 1.5]),
        ChallengeScore(id: "a", name: "Ahmed", days: ["d1": 3.0, "d2": 2.5, "d3": 2.0]),
        ChallengeScore(id: "b", name: "Saud", days: ["d1": 1.5, "d2": 2.0]),
        ChallengeScore(id: "c", name: "Saeed", days: ["d1": 1.0])
    ]
}
