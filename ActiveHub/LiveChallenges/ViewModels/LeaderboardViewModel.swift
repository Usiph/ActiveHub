import Foundation
import Observation
import FirebaseFirestore

@Observable
final class LeaderboardViewModel {

    // one line on the leaderboard
    struct Row: Identifiable, Equatable {
        let id: String
        let rank: Int
        let name: String
        let total: Double
        let share: Double      // 0 to 1, compared to the leader, for the bar
        let isMe: Bool
    }

    private let service = ChallengeService()
    private var listener: ListenerRegistration?

    let challenge: Challenge
    var scores: [ChallengeScore] = ChallengeScore.samples
    var lastUpdate: Date?

    init(challenge: Challenge) {
        self.challenge = challenge
    }

    // highest score first, only days inside the challenge count
    var rows: [Row] {
        let totals = scores.map { score -> (ChallengeScore, Double) in
            let total = score.days
                .filter { service.isAvailable ? challenge.includes(dayID: $0.key) : true }
                .values.reduce(0, +)
            return (score, total)
        }
        .sorted { $0.1 > $1.1 }

        let best = max(totals.first?.1 ?? 0, 0.0001)
        return totals.enumerated().map { index, item in
            Row(id: item.0.id, rank: index + 1, name: item.0.name, total: item.1,
                share: item.1 / best, isMe: item.0.id == service.currentUserID)
        }
    }

    var myRow: Row? { rows.first { $0.isMe } }

    // a short line about where I stand
    var myStatusText: String {
        guard let me = myRow else { return "You're not in this challenge" }
        if challenge.status == .upcoming { return "The challenge hasn't started yet" }
        if rows.allSatisfy({ $0.total == 0 }) {
            return "No scores yet. Log some \(challenge.metric.title.lowercased()) to take the lead!"
        }
        if me.rank == 1 {
            return challenge.status == .finished ? "You won the challenge!" : "You're in the lead! Keep it up!"
        }
        let ahead = rows[me.rank - 2]
        if ahead.total == me.total {
            return "You're tied with \(ahead.name). One more push!"
        }
        let gap = challenge.metric.format(ahead.total - me.total)
        return "\(gap) behind \(ahead.name). You can catch up!"
    }

    // MARK: - Live updates

    func startListening() {
        guard service.isAvailable, listener == nil else { return }
        listener = service.listenToScores(challengeID: challenge.id) { [weak self] scores in
            self?.scores = scores
            self?.lastUpdate = .now
        }
    }

    // stop listening when the screen closes, so we don't keep downloading
    func stopListening() {
        listener?.remove()
        listener = nil
    }
}
