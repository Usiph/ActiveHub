import Foundation
import Observation

@Observable
final class SelectFriendsViewModel {

    private let service = ChallengeService()

    var members: [AppUser] = [
        AppUser(id: "a", email: "", name: "Ahmed Ibrahim", role: .member),
        AppUser(id: "b", email: "", name: "Saud Janahi", role: .member),
        AppUser(id: "c", email: "", name: "Saeed Shaikh Hasan", role: .member),
        AppUser(id: "d", email: "", name: "Yousuf Houth", role: .member)
    ]
    var selectedIDs: Set<String>
    var search = ""
    var errorMessage: String?

    init(selected: [AppUser]) {
        selectedIDs = Set(selected.map(\.id))
    }

    var shownMembers: [AppUser] {
        let text = search.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return members }
        return members.filter { $0.name.localizedCaseInsensitiveContains(text) }
    }

    var selectedMembers: [AppUser] {
        members.filter { selectedIDs.contains($0.id) }
    }

    var canPickMore: Bool {
        selectedIDs.count < CreateChallengeViewModel.maxFriends
    }

    func toggle(_ member: AppUser) {
        if selectedIDs.contains(member.id) {
            selectedIDs.remove(member.id)
        } else if canPickMore {
            selectedIDs.insert(member.id)
        }
    }

    func load() async {
        guard service.isAvailable else { return }
        do {
            members = try await service.loadMembers()
        } catch {
            print("Members load error:", error.localizedDescription)
            errorMessage = "Couldn't load members. Check your connection."
        }
    }
}
