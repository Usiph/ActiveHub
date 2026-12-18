import Foundation
import Observation

@Observable
final class ChallengesViewModel {

    private let service = ChallengeService()

    var challenges: [Challenge] = Challenge.samples
    var filter: Challenge.Status = .active
    var isLoading = false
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
        case .finished: return "Finished challenges will show here."
        }
    }

    func load() async {
        guard service.isAvailable else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            challenges = try await service.loadMyChallenges()
        } catch {
            print("Challenges load error:", error.localizedDescription)
            errorMessage = "Couldn't load your challenges. Check your connection."
        }
    }
}
