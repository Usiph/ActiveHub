import Foundation
import Observation

@Observable
final class CreateChallengeViewModel {

    private let service = ChallengeService()

    var title = ""
    var metric: ChallengeMetric = .water
    var startDate = Date.now
    var lengthDays = 7
    var friends: [AppUser] = []          // picked in Select Friends

    var triedToSave = false
    var isSaving = false
    var errorMessage: String?

    let lengthOptions = [3, 7, 14, 30]
    static let maxFriends = 10

    var endDate: Date {
        let calendar = Calendar.current
        let lastDay = calendar.date(byAdding: .day, value: lengthDays - 1, to: calendar.startOfDay(for: startDate)) ?? startDate
        // the end of the last day
        return calendar.date(bySettingHour: 23, minute: 59, second: 59, of: lastDay) ?? lastDay
    }

    // MARK: - Validation

    var titleError: String? {
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { return "Give your challenge a name" }
        if trimmed.count < 3 { return "Use at least 3 characters" }
        if trimmed.count > 40 { return "Keep it under 40 characters" }
        return nil
    }

    var friendsError: String? {
        if friends.isEmpty { return "Pick at least one friend" }
        if friends.count > Self.maxFriends { return "You can invite up to \(Self.maxFriends) friends" }
        return nil
    }

    var isValid: Bool {
        titleError == nil && friendsError == nil
    }

    var friendsText: String {
        switch friends.count {
        case 0: return "None yet"
        case 1: return friends[0].name
        default: return "\(friends[0].name) and \(friends.count - 1) more"
        }
    }

    // MARK: - Save

    // true when saved, so the screen can close
    func create() async -> Bool {
        triedToSave = true
        guard isValid else { return false }

        isSaving = true
        defer { isSaving = false }

        let myID = service.currentUserID
        let challenge = Challenge(id: "",
                                  title: title.trimmingCharacters(in: .whitespaces),
                                  metric: metric,
                                  startDate: Calendar.current.startOfDay(for: startDate),
                                  endDate: endDate,
                                  creatorID: myID,
                                  participantIDs: [myID] + friends.map(\.id))

        guard service.isAvailable else { return true }

        var names = Dictionary(uniqueKeysWithValues: friends.map { ($0.id, $0.name) })
        names[myID] = await service.myName()

        // today's water or steps from Feature 6, so my score doesn't start at 0
        let wellness = WellnessService()
        var myToday: (dayID: String, value: Double)?
        if let today = try? await wellness.loadToday() {
            myToday = (wellness.dayID(for: .now),
                       metric == .water ? today.waterLitres : Double(today.steps))
        }

        do {
            try await service.createChallenge(challenge, names: names, myToday: myToday)
            return true
        } catch {
            print("Create challenge error:", error.localizedDescription)
            errorMessage = "Couldn't create the challenge. Check your connection."
            return false
        }
    }
}
