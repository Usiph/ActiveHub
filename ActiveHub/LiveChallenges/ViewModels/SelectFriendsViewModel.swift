import Foundation
import Observation

@Observable
final class SelectFriendsViewModel {

    private let service = ChallengeService()

    // friends from Community Friends (Feature 8) show first,
    // then other members who allow it in their privacy settings
    var friends: [AppUser] = [
        AppUser(id: "a", email: "", name: "Ahmed Ibrahim", role: .member),
        AppUser(id: "b", email: "", name: "Saud Janahi", role: .member)
    ]
    var others: [AppUser] = [
        AppUser(id: "c", email: "", name: "Saeed Shaikh Hasan", role: .member),
        AppUser(id: "d", email: "", name: "Yousuf Houth", role: .member)
    ]
    var selectedIDs: Set<String>
    let lockedIDs: Set<String>      // already in the challenge (when editing), can't be removed
    var search = ""
    var isLoading = false
    var errorMessage: String?

    init(selected: [AppUser], locked: Set<String> = []) {
        selectedIDs = Set(selected.map(\.id)).union(locked)
        lockedIDs = locked
    }

    private func matches(_ list: [AppUser]) -> [AppUser] {
        let text = search.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return list }
        return list.filter { $0.name.localizedCaseInsensitiveContains(text) }
    }

    var shownFriends: [AppUser] { matches(friends) }
    var shownOthers: [AppUser] { matches(others) }
    var isEmpty: Bool { shownFriends.isEmpty && shownOthers.isEmpty }

    // only the new picks go back, the locked ones are already in
    var selectedMembers: [AppUser] {
        (friends + others).filter { selectedIDs.contains($0.id) && !lockedIDs.contains($0.id) }
    }

    var canPickMore: Bool {
        selectedIDs.count < CreateChallengeViewModel.maxFriends
    }

    func isLocked(_ member: AppUser) -> Bool { lockedIDs.contains(member.id) }

    func toggle(_ member: AppUser) {
        guard !isLocked(member) else { return }
        if selectedIDs.contains(member.id) {
            selectedIDs.remove(member.id)
        } else if canPickMore {
            selectedIDs.insert(member.id)
        }
    }

    func load() async {
        guard service.isAvailable else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            // friends can fail on their own (e.g. no friends collection yet), the members list still works
            let myFriends = (try? await service.loadFriends()) ?? []
            let friendIDs = Set(myFriends.map(\.id))
            let members = try await service.loadMembers()
            friends = myFriends.sorted { $0.name < $1.name }
            others = members.filter { !friendIDs.contains($0.id) }
        } catch {
            print("Members load error:", error.localizedDescription)
            errorMessage = "Couldn't load members. Check your connection."
        }
    }
}
