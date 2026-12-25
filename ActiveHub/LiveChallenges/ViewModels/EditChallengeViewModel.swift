import Foundation
import Observation

// the creator can rename the challenge, move the end date and add people
// the type (water or steps) and the start date stay the same, so the scores don't break
@Observable
final class EditChallengeViewModel {

    private let service = ChallengeService()

    let original: Challenge
    var title: String
    var endDay: Date
    var newFriends: [AppUser] = []

    var triedToSave = false
    var isSaving = false
    var errorMessage: String?

    static let maxDays = 60

    init(challenge: Challenge) {
        original = challenge
        title = challenge.title
        endDay = Calendar.current.startOfDay(for: challenge.endDate)
    }

    // the people already in, without me (they stay ticked in Select Friends)
    var currentMemberIDs: Set<String> {
        Set(original.participantIDs).subtracting([original.creatorID])
    }

    // the end date can't be before today or the start, and a challenge is 60 days at most
    var endRange: ClosedRange<Date> {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: original.startDate)
        let today = calendar.startOfDay(for: .now)
        let earliest = max(start, today)
        let latest = calendar.date(byAdding: .day, value: Self.maxDays - 1, to: start) ?? start
        return earliest...max(latest, earliest)
    }

    // the end of the chosen day
    var endDate: Date {
        Calendar.current.date(bySettingHour: 23, minute: 59, second: 59, of: endDay) ?? endDay
    }

    var lengthText: String {
        let calendar = Calendar.current
        let days = (calendar.dateComponents([.day], from: calendar.startOfDay(for: original.startDate),
                                            to: endDay).day ?? 0) + 1
        return days == 1 ? "1 day" : "\(days) days"
    }

    // MARK: - Validation

    var titleError: String? {
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { return "Give your challenge a name" }
        if trimmed.count < 3 { return "Use at least 3 characters" }
        if trimmed.count > 40 { return "Keep it under 40 characters" }
        return nil
    }

    var membersError: String? {
        currentMemberIDs.count + newFriends.count > CreateChallengeViewModel.maxFriends
            ? "A challenge can have up to \(CreateChallengeViewModel.maxFriends) friends" : nil
    }

    var hasChanges: Bool {
        title.trimmingCharacters(in: .whitespaces) != original.title
            || !Calendar.current.isDate(endDay, inSameDayAs: original.endDate)
            || !newFriends.isEmpty
    }

    var newFriendsText: String {
        switch newFriends.count {
        case 0: return "None"
        case 1: return newFriends[0].name
        default: return "\(newFriends[0].name) and \(newFriends.count - 1) more"
        }
    }

    // MARK: - Save

    // gives back the updated challenge, or nil if it didn't save
    func save() async -> Challenge? {
        triedToSave = true
        guard titleError == nil, membersError == nil else { return nil }

        var updated = original
        updated.title = title.trimmingCharacters(in: .whitespaces)
        updated.endDate = endDate
        updated.participantIDs = original.participantIDs + newFriends.map(\.id)
            .filter { !original.participantIDs.contains($0) }

        guard service.isAvailable else { return updated }

        isSaving = true
        defer { isSaving = false }
        do {
            let names = Dictionary(uniqueKeysWithValues: newFriends.map { ($0.id, $0.name) })
            try await service.updateChallenge(updated, newMembers: names)
            return updated
        } catch {
            print("Edit challenge error:", error.localizedDescription)
            errorMessage = "Couldn't save the changes. Check your connection."
            return nil
        }
    }
}
