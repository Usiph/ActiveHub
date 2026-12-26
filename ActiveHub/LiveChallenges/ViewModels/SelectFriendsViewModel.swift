import Foundation
import Observation

@Observable
final class SelectFriendsViewModel {

    private let service = ChallengeService()

    // only my accepted friends from Community Friends (Feature 8)
    var friends: [AppUser] = [
        AppUser(id: "a", email: "", name: "Ahmed Ibrahim", role: .member),
        AppUser(id: "b", email: "", name: "Saud Janahi", role: .member),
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
        // the sample names are only for previews, real users start empty until load()
        if service.isAvailable { friends = [] }
    }

    private func matches(_ list: [AppUser]) -> [AppUser] {
        let text = search.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return list }
        return list.filter { $0.name.localizedCaseInsensitiveContains(text) }
    }

    var shownFriends: [AppUser] { matches(friends) }

    // "2 of 10 picked", or when editing "4 already in · 1 added"
    var headerText: String {
        let added = selectedIDs.subtracting(lockedIDs).count
        if lockedIDs.isEmpty {
            return "Your friends · \(added) of \(CreateChallengeViewModel.maxFriends) picked"
        }
        return "Your friends · \(lockedIDs.count) already in · \(added) added"
    }
    var isEmpty: Bool { shownFriends.isEmpty }

    // only the new picks go back, the locked ones are already in
    var selectedMembers: [AppUser] {
        friends.filter { selectedIDs.contains($0.id) && !lockedIDs.contains($0.id) }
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
            friends = try await service.loadFriends().sorted { $0.name < $1.name }
        } catch {
            print("Friends load error:", error.localizedDescription)
            errorMessage = "Couldn't load your friends. Check your connection."
        }
    }
}
