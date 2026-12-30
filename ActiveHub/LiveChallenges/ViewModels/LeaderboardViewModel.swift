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
        let total: Double      // counted total (each day up to the daily cap)
        let daysHit: Int       // "Daily goal" challenges
        let daysLogged: Int    // days with something logged, so the total isn't read as one day
        let reached: Bool      // "First to" challenges
        let share: Double      // 0 to 1, for the bar
        let isMe: Bool
    }

    private let service = ChallengeService()
    private var listener: ListenerRegistration?
    private var chatListener: ListenerRegistration?

    // the newest chat message, and when I last opened the chat, for the red dot
    var latestMessage: ChatMessage?
    var lastRead: Date?

    var hasUnreadChat: Bool {
        guard let latestMessage, latestMessage.senderID != service.currentUserID else { return false }
        guard let lastRead else { return true }
        return latestMessage.sentAt > lastRead
    }

    var challenge: Challenge
    var scores: [ChallengeScore] = ChallengeScore.samples
    var lastUpdate: Date?
    var now = Date.now          // moved on every minute by the view, so today's score unlocks live

    // "You passed Ahmed!" shows for a few seconds when my rank goes up
    var passedMessage: String?
    private var lastRank: Int?

    var isLeaving = false
    var isDeleting = false
    var errorMessage: String?

    init(challenge: Challenge) {
        self.challenge = challenge
        // samples are for previews only, so other names don't flash before the real scores load
        if service.isAvailable { scores = [] }
    }

    // who won depends on the mode; more than one means a tie
    var winners: [LeaderboardViewModel.Row] {
        guard let best = rows.first else { return [] }
        switch challenge.mode {
        case .firstToTarget where best.reached:
            return [best]
        case .dailyGoal:
            guard best.daysHit > 0 || best.total > 0 else { return [] }
            return rows.filter { $0.daysHit == best.daysHit && $0.total == best.total }
        default:
            // most total, or "First to" when time ran out before anyone got there
            guard best.total > 0 else { return [] }
            return rows.filter { $0.total == best.total }
        }
    }

    // the order depends on the mode:
    // most total -> highest total, daily goal -> most days hit (total breaks ties),
    // first to -> whoever reached the target first, then the closest
    var rows: [Row] {
        let checkDates = service.isAvailable
        let items = scores.map { score in
            (score: score,
             total: score.total(in: challenge, checkDates: checkDates, now: now),
             hit: score.daysHit(in: challenge, checkDates: checkDates, now: now),
             logged: score.countedDays(in: challenge, checkDates: checkDates, now: now).values.filter { $0 > 0 }.count)
        }
        .sorted { a, b in
            switch challenge.mode {
            case .mostTotal:
                return a.total > b.total
            case .dailyGoal:
                return a.hit != b.hit ? a.hit > b.hit : a.total > b.total
            case .firstToTarget:
                switch (a.score.reachedAt, b.score.reachedAt) {
                case let (x?, y?): return x < y
                case (_?, nil): return true
                case (nil, _?): return false
                default: return a.total > b.total
                }
            }
        }

        let best = max(items.first?.total ?? 0, 0.0001)
        return items.enumerated().map { index, item in
            let share: Double
            switch challenge.mode {
            case .mostTotal: share = item.total / best
            case .dailyGoal: share = Double(item.hit) / Double(max(challenge.days, 1))
            case .firstToTarget: share = min(item.total / max(challenge.target, 0.0001), 1)
            }
            return Row(id: item.score.id, rank: index + 1, name: item.score.name, total: item.total,
                       daysHit: item.hit, daysLogged: item.logged, reached: item.score.reachedAt != nil,
                       share: share, isMe: item.score.id == service.currentUserID)
        }
    }

    // the big number on each row
    func valueText(for row: Row) -> String {
        let metric = challenge.metric
        switch challenge.mode {
        case .mostTotal: return metric.format(row.total)
        // days the goal was hit, so it isn't mixed up with the days logged below it
        case .dailyGoal: return "Goal hit \(row.daysHit) of \(challenge.days)"
        case .firstToTarget: return row.reached ? "Reached" : "\(metric.format(row.total))"
        }
    }

    // the same, but reads well inside a sentence: "You came 2nd with the goal hit on 3 of 7 days."
    func resultText(for row: Row) -> String {
        challenge.mode == .dailyGoal
            ? "the goal hit on \(row.daysHit) of \(challenge.days) days"
            : valueText(for: row)
    }

    // a smaller line under it, when the mode needs one
    func detailText(for row: Row) -> String? {
        switch challenge.mode {
        // the total is over all the days logged so far, not one day
        case .mostTotal: return row.daysLogged > 0 ? "over \(daysText(row.daysLogged))" : nil
        case .dailyGoal: return "\(challenge.metric.format(row.total)) logged on \(daysText(row.daysLogged))"
        case .firstToTarget: return row.reached ? nil : "of \(challenge.metric.format(challenge.target))"
        }
    }

    private func daysText(_ count: Int) -> String {
        count == 1 ? "1 day" : "\(count) days"
    }

    // "First to" ends as soon as someone gets there, even before the end date
    var isOver: Bool {
        challenge.status == .finished || (challenge.mode == .firstToTarget && rows.contains { $0.reached })
    }

    // what I logged today, and how much of it counts yet
    private var myTodayLogged: Double {
        scores.first { $0.id == service.currentUserID }?.days[ChallengeMetric.dayID(for: now)] ?? 0
    }

    private var myTodayCounted: Double {
        min(myTodayLogged, challenge.metric.allowance(for: ChallengeMetric.dayID(for: now), now: now))
    }

    var myRow: Row? { rows.first { $0.isMe } }

    // only the person who made it can edit it
    var isCreator: Bool {
        challenge.creatorID == service.currentUserID || (!service.isAvailable && challenge.creatorID == "me")
    }

    // logging only makes sense while it's running
    var canLog: Bool { challenge.status == .active && !isOver && myRow != nil }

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
            ChallengeReminders.remove(challenge)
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
            ChallengeReminders.remove(challenge)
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
        let metric = challenge.metric

        switch challenge.mode {
        case .firstToTarget:
            if let winner = rows.first, winner.reached {
                return winner.isMe ? "You reached \(metric.format(challenge.target)) first and won!"
                                   : "\(winner.name) reached the target first."
            }
            let left = max(challenge.target - me.total, 0)
            return "\(metric.format(left)) to go. First to \(metric.format(challenge.target)) wins!"

        case .dailyGoal:
            if isOver {
                return me.rank == 1 ? "You won! Goal hit on \(me.daysHit) days." : "Goal hit on \(me.daysHit) of \(challenge.days) days."
            }
            if myTodayCounted >= challenge.target {
                return "Today's goal done! \(me.daysHit) of \(challenge.days) days so far."
            }
            if myTodayLogged >= challenge.target {
                return "Goal logged! It counts in full as the day goes on."
            }
            return "\(metric.format(challenge.target - myTodayLogged)) left to hit today's goal."

        case .mostTotal:
            if rows.allSatisfy({ $0.total == 0 }) {
                return "No scores yet. Log some \(metric.title.lowercased()) to take the lead!"
            }
            if me.rank == 1 {
                return isOver ? "You won the challenge!" : "You're in the lead! Keep it up!"
            }
            let ahead = rows[me.rank - 2]
            if ahead.total == me.total {
                return "You're tied with \(ahead.name). One more push!"
            }
            return "\(metric.format(ahead.total - me.total)) behind \(ahead.name). You can catch up!"
        }
    }

    // MARK: - Live updates

    func startListening() {
        // read this every time the screen shows, so coming back from the chat clears the dot
        lastRead = ChatReadState.lastRead(challenge.id)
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
        // the chat's newest message, so the dot shows as soon as someone writes
        if chatListener == nil {
            chatListener = service.listenToLatestMessage(challengeID: challenge.id) { [weak self] message in
                self?.latestMessage = message
            }
        }
    }

    // stop listening when the screen closes, so we don't keep downloading
    func stopListening() {
        listener?.remove()
        listener = nil
        chatListener?.remove()
        chatListener = nil
    }
}
