//
//  CommunityViewModels.swift
//  ActiveHub
//
//  Feature 8: view models for the feed, comments and friends.
//

import Foundation
import Observation

// MARK: - Feed

@Observable
final class FeedViewModel {
    var posts: [Post] = []
    var storyFriends: [CommunityMember] = []   // the "Friends today" row
    var isLoading = false
    var errorText: String?

    private let service = CommunityService.shared

    var myId: String? { service.uid }

    func load() async {
        // nobody logged in (for example in a preview): keep what is on screen
        guard let me = service.uid else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let friendships = try await service.loadFriendships()
            let friendshipsByFriend = Dictionary(grouping: friendships) {
                $0.userIds.first { $0 != me } ?? ""
            }
            var friendIds: [String] = []
            for (friendId, records) in friendshipsByFriend {
                guard !friendId.isEmpty,
                      records.allSatisfy({ $0.status == "accepted" }) else { continue }
                friendIds.append(friendId)
            }
            let friends = try await service.fetchMembers(ids: Array(Set(friendIds)))
            // only members who turned sharing on appear in feeds
            let visible = friends.filter { $0.sharesWithFriends }
            storyFriends = visible
            posts = try await service.fetchFeed(authorIds: visible.map { $0.id })
            errorText = nil
        } catch {
            errorText = error.localizedDescription
        }
    }

    func createPost(text: String, visibility: String, attachmentType: String?) async -> Bool {
        do {
            try await service.createPost(text: text, visibility: visibility, attachmentType: attachmentType)
            await load()
            return true
        } catch {
            errorText = error.localizedDescription
            return false
        }
    }

    func toggleLike(_ post: Post) async {
        guard let me = myId, let id = post.id,
              let index = posts.firstIndex(where: { $0.id == id }) else { return }
        let liked = !post.likedBy.contains(me)
        // change the screen first, then save
        if liked {
            posts[index].likedBy.append(me)
        } else {
            posts[index].likedBy.removeAll { $0 == me }
        }
        do {
            try await service.setLike(postId: id, liked: liked)
        } catch {
            errorText = error.localizedDescription
            await load()
        }
    }

    func delete(_ post: Post) async {
        guard let id = post.id else { return }
        do {
            try await service.deletePost(id)
            posts.removeAll { $0.id == id }
        } catch {
            errorText = error.localizedDescription
        }
    }
}

// MARK: - Comments

@Observable
final class CommentsViewModel {
    var comments: [Comment] = []
    var input = ""
    var errorText: String?

    let postId: String
    private let service = CommunityService.shared

    var myId: String? { service.uid }

    init(postId: String) {
        self.postId = postId
    }

    var canSend: Bool {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        return !text.isEmpty && text.count <= 200
    }

    func load() async {
        guard service.uid != nil, !postId.isEmpty else { return }
        do {
            comments = try await service.fetchComments(postId: postId)
        } catch {
            errorText = error.localizedDescription
        }
    }

    func send() async {
        do {
            try await service.addComment(postId: postId, text: input)
            input = ""
            errorText = nil
            await load()
        } catch {
            errorText = error.localizedDescription
        }
    }

    func delete(_ comment: Comment) async {
        guard let id = comment.id else { return }
        do {
            try await service.deleteComment(postId: postId, commentId: id)
            comments.removeAll { $0.id == id }
        } catch {
            errorText = error.localizedDescription
        }
    }
}

// MARK: - Friends

@Observable
final class FriendsViewModel {
    var myCode = ""
    var friends: [FriendEntry] = []
    var incoming: [FriendRequest] = []
    var outgoing: [FriendRequest] = []
    var isLoading = false
    var errorText: String?

    // Add a friend screen
    var searchInput = ""
    var searchResult: CommunityMember?
    var searchMessage: String?

    private let service = CommunityService.shared

    func load() async {
        guard let me = service.uid else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            myCode = try await service.ensureMyUserCode()

            let all = try await service.loadFriendships()
            let otherIds = all.compactMap { $0.userIds.first { $0 != me } }
            let members = try await service.fetchMembers(ids: otherIds)
            let byId = Dictionary(uniqueKeysWithValues: members.map { ($0.id, $0) })

            var newFriends: [FriendEntry] = []
            var newIncoming: [FriendRequest] = []
            var newOutgoing: [FriendRequest] = []
            for friendship in all {
                guard let otherId = friendship.userIds.first(where: { $0 != me }),
                      let member = byId[otherId] else { continue }
                if friendship.status == "accepted" {
                    newFriends.append(FriendEntry(member: member, since: friendship.createdAt))
                } else if friendship.requesterId == me {
                    newOutgoing.append(FriendRequest(friendship: friendship, member: member))
                } else {
                    newIncoming.append(FriendRequest(friendship: friendship, member: member))
                }
            }
            friends = newFriends.sorted { $0.member.name < $1.member.name }
            incoming = newIncoming
            outgoing = newOutgoing
            errorText = nil
        } catch {
            errorText = error.localizedDescription
        }
    }

    // Search button: look the code up, the Add button sends the request
    func search() async {
        let code = searchInput.trimmingCharacters(in: .whitespaces)
        guard !code.isEmpty else {
            searchResult = nil
            searchMessage = "Enter a friend code."
            return
        }
        do {
            if let member = try await service.findMember(byCode: code) {
                if member.id == service.uid {
                    searchResult = nil
                    searchMessage = "That is your own code."
                } else {
                    searchResult = member
                    searchMessage = nil
                }
            } else {
                searchResult = nil
                searchMessage = "No member found with that code."
            }
        } catch {
            searchResult = nil
            searchMessage = error.localizedDescription
        }
    }

    func sendRequestToResult() async {
        guard let member = searchResult else { return }
        do {
            try await service.sendFriendRequest(to: member)
            searchMessage = "Request sent to \(member.name)."
            searchResult = nil
            searchInput = ""
            await load()
        } catch {
            searchMessage = error.localizedDescription
        }
    }

    func accept(_ request: FriendRequest) async {
        do {
            try await service.acceptRequest(request.friendship)
            await load()
        } catch {
            errorText = error.localizedDescription
        }
    }

    // decline a request, cancel a sent request, or remove a friend
    func remove(_ member: CommunityMember) async {
        do {
            try await service.deleteFriendship(with: member.id)
            await load()
        } catch {
            errorText = error.localizedDescription
        }
    }

    func block(_ member: CommunityMember) async {
        do {
            try await service.block(member.id)
            await load()
        } catch {
            errorText = error.localizedDescription
        }
    }
}
