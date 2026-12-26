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

    var challenge: Challenge
    var scores: [ChallengeScore] = ChallengeScore.samples
    var lastUpdate: Date?

    // "You passed Ahmed!" shows for a few seconds when my rank goes up
    var passedMessage: String?
    private var lastRank: Int?

    var isLeaving = false
    var isDeleting = false
    var errorMessage: String?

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

    // only the person who made it can edit it
    var isCreator: Bool {
        challenge.creatorID == service.currentUserID || (!service.isAvailable && challenge.creatorID == "me")
    }

    // logging only makes sense while it's running
    var canLog: Bool { challenge.status == .active && myRow != nil }

    // MARK: - Passing someone

    // compares my rank with the last update, so I get a small "you passed" message
    private func checkIfIPassedSomeone() {
        guard let me = myRow else { return }
        defer { lastRank = me.rank }
        guard let old = lastRank, me.rank < old, me.total > 0 else { return }
        // the person who is now just below me
        let passed = rows.first { $0.rank == me.rank + 1 }?.name ?? "someone"
        passedMessage = me.rank == 1 ? "You took the lead from \(passed)!" : "You passed \(passed)!"
    }

    // MARK: - Delete

    // true when deleted, so the screen can close
    func delete() async -> Bool {
        guard isCreator else { return false }
        guard service.isAvailable else { return true }
        isDeleting = true
        defer { isDeleting = false }
        stopListening()
        do {
            try await service.deleteChallenge(challenge)
            return true
        } catch {
            print("Delete challenge error:", error.localizedDescription)
            errorMessage = "Couldn't delete the challenge. Check your connection."
            startListening()
            return false
        }
    }

    // MARK: - Leave

    // true when I left, so the screen can close
    func leave() async -> Bool {
        guard service.isAvailable else { return true }
        isLeaving = true
        defer { isLeaving = false }
        do {
            try await service.leaveChallenge(challenge)
            return true
        } catch {
            print("Leave challenge error:", error.localizedDescription)
            errorMessage = "Couldn't leave the challenge. Check your connection."
            return false
        }
    }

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
            guard let self else { return }
            let isFirstLoad = lastUpdate == nil
            self.scores = scores
            lastUpdate = .now
            // no "you passed" message when the screen first opens
            if isFirstLoad {
                lastRank = myRow?.rank
            } else {
                checkIfIPassedSomeone()
            }
        }
    }

    // stop listening when the screen closes, so we don't keep downloading
    func stopListening() {
        listener?.remove()
        listener = nil
    }
}
