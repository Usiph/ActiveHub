import Foundation
import Observation

@Observable
final class ChallengesViewModel {

    private let service = ChallengeService()

    // samples are for previews only; in the app the list starts empty and shows the loading state
    init() {
        if service.isAvailable { challenges = [] }
    }

    var challenges: [Challenge] = Challenge.samples
    var filter: Challenge.Status = .active
    var isLoading = false

    // challenges with a chat message I haven't seen yet (red dot on the card)
    var unreadChats: Set<String> = []
    var errorMessage: String?

    var shownChallenges: [Challenge] {
        challenges
            .filter { $0.status == filter }
            .sorted { $0.startDate > $1.startDate }
    }

    func count(for status: Challenge.Status) -> Int {
        challenges.filter { $0.status == status }.count
    }

    var emptyText: String {
        switch filter {
        case .active:   return "No active challenges. Start one and invite your friends!"
        case .upcoming: return "Nothing coming up yet."
        case .finished: return "Completed challenges will show here."
        }
    }

    func isCreator(of challenge: Challenge) -> Bool {
        challenge.creatorID == service.currentUserID
    }

    // long press on a card: the creator deletes, everyone else leaves
    func remove(_ challenge: Challenge) async {
        guard service.isAvailable else {
            challenges.removeAll { $0.id == challenge.id }
            ChallengeReminders.remove(challenge)
            return
        }
        do {
            if isCreator(of: challenge) {
                try await service.deleteChallenge(challenge)
            } else {
                try await service.leaveChallenge(challenge)
            }
            challenges.removeAll { $0.id == challenge.id }
            ChallengeReminders.remove(challenge)
        } catch {
            print("Remove challenge error:", error.localizedDescription)
            errorMessage = isCreator(of: challenge)
                ? "Couldn't delete the challenge. Check your connection."
                : "Couldn't leave the challenge. Check your connection."
        }
    }

    // what I logged today in Wellness Goals, so the 8 pm reminder only shows if I haven't
    private func refreshReminders() async {
        var logged = Set<ChallengeMetric>()
        if let today = try? await WellnessService().loadToday() {
            for metric in ChallengeMetric.allCases
            where metric.value(water: today.waterLitres, steps: today.steps, sleep: today.sleepHours) > 0 {
                logged.insert(metric)
            }
        }
        await ChallengeReminders.refresh(challenges: challenges, loggedToday: logged)
    }

    // one read per active challenge: is its newest message new for me?
    func refreshUnread() async {
        guard service.isAvailable else { return }
        var unread = Set<String>()
        for challenge in challenges where challenge.status == .active {
            let latest = await service.latestMessage(challengeID: challenge.id)
            if ChatReadState.isUnread(latest, challengeID: challenge.id, myID: service.currentUserID) {
                unread.insert(challenge.id)
            }
        }
        unreadChats = unread
    }

    func load() async {
        guard service.isAvailable else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            challenges = try await service.loadMyChallenges()
            await refreshReminders()
            // joined and won, for the badges in Achievements (Feature 5)
            await service.saveMyStats(challenges: challenges)
            await refreshUnread()
        } catch {
            print("Challenges load error:", error.localizedDescription)
            errorMessage = "Couldn't load your challenges. Check your connection."
        }
    }
}
