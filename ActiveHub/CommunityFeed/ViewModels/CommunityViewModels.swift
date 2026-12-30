//
//  CommunityViewModels.swift
//  ActiveHub
//
//  Feature 8: view models for the feed, comments and friends.
//

import Foundation
import Observation
import UIKit

// MARK: - Feed

@Observable
final class FeedViewModel {
    var posts: [Post] = []
    var storyFriends: [CommunityMember] = []   // the "Friends today" row
    var friendSince: [String: Date] = [:]      // friend id -> date the friendship started
    var myGroups: [CommunityGroup] = []        // groups I am a member of
    var todayWorkouts: [WorkoutSession] = []
    var earnedBadges: [Badge] = []
    var sharesWithFriends = true               // my "share with friends" privacy setting
    var isLoading = false
    var hasLoaded = false
    var errorText: String?

    private let service = CommunityService.shared

    var myId: String? { service.uid }

    // a friend of the "Friends today" row, with the date the friendship started
    func entry(for member: CommunityMember) -> FriendEntry {
        FriendEntry(member: member, since: friendSince[member.id] ?? Date())
    }

    // The organizer of a group can remove any post in that group
    func canModerate(_ post: Post) -> Bool {
        guard let me = myId, let groupId = post.groupId else { return false }
        return myGroups.first { $0.id == groupId }?.ownerId == me
    }

    func load() async {
        // nobody logged in (for example in a preview): keep what is on screen
        guard let me = service.uid, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let friendships = try await service.loadFriendships()
            let friendshipsByFriend = Dictionary(grouping: friendships) {
                $0.userIds.first { $0 != me } ?? ""
            }
            var friendIds: [String] = []
            var since: [String: Date] = [:]
            for (friendId, records) in friendshipsByFriend {
                guard !friendId.isEmpty,
                      records.allSatisfy({ $0.status == "accepted" }) else { continue }
                friendIds.append(friendId)
                since[friendId] = records.first?.createdAt
            }
            friendSince = since
            let friends = try await service.fetchMembers(ids: Array(Set(friendIds)))
            // only members who turned sharing on appear in feeds
            let visible = friends.filter { $0.sharesWithFriends }
            storyFriends = visible
            myGroups = try await service.fetchMyGroups()
            posts = try await service.fetchFeed(authorIds: visible.map { $0.id },
                                                groupIds: myGroups.compactMap { $0.id },
                                                knownMembers: visible)
            hasLoaded = true
            errorText = nil
        } catch {
            errorText = error.localizedDescription
        }
    }

    // Create post screen: the groups I can post to and my sharing setting
    func loadAudience() async {
        guard let me = service.uid else { return }
        if let groups = try? await service.fetchMyGroups() { myGroups = groups }
        if let member = try? await service.fetchMember(me) { sharesWithFriends = member.sharesWithFriends }

        if let saved = try? await AchievementService.loadSaved(userID: me) {
            earnedBadges = Badge.all.filter { saved.earned[$0.id] != nil }
        }

        do {
            let repository: WorkoutScheduleRepository
            if let firestoreRepository = try? await FirestoreWorkoutRepository.connect() {
                repository = firestoreRepository
            } else {
                repository = LocalWorkoutScheduleRepository()
            }
            let sessions = try await repository.loadSessions()
            todayWorkouts = sessions
                .filter { ScheduleCalendar.calendar.isDateInToday($0.startedAt) }
                .sorted { $0.startedAt > $1.startedAt }
        } catch {
            todayWorkouts = []
        }
    }

    // Uploads the photo (Cloudinary) first, then saves the post. Returns the new post, or nil after
    // showing the error.
    func createPost(text: String, visibility: String, attachmentType: String?,
                    attachmentTitle: String? = nil, attachmentDetail: String? = nil,
                    image: UIImage?, group: CommunityGroup?) async -> Post? {
        do {
            var photoUrl: String?
            if let image {
                photoUrl = try await CloudinaryManager.shared.uploadImage(image)
            }
            let post = try await service.createPost(text: text, visibility: visibility, photoUrl: photoUrl,
                                                    attachmentType: attachmentType,
                                                    attachmentTitle: attachmentTitle,
                                                    attachmentDetail: attachmentDetail,
                                                    group: group)
            // show it at the top of the feed straight away
            posts.insert(post, at: 0)
            errorText = nil
            return post
        } catch {
            errorText = error.localizedDescription
            return nil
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
    var isSearching = false
    var isSending = false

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

    // "48291", "ah48291" and "ah-48291" all mean AH-48291
    static func normalizedCode(_ text: String) -> String {
        let cleaned = text.uppercased().filter { $0.isLetter || $0.isNumber }
        if cleaned.hasPrefix("AH") { return "AH-" + cleaned.dropFirst(2) }
        return cleaned.isEmpty ? "" : "AH-" + cleaned
    }

    // Search button: look the code up, the Add button sends the request
    func search() async {
        let code = Self.normalizedCode(searchInput)
        guard !code.isEmpty else {
            searchResult = nil
            searchMessage = "Enter a friend code."
            return
        }
        isSearching = true
        defer { isSearching = false }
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
        guard let member = searchResult, !isSending else { return }
        isSending = true
        defer { isSending = false }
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

    // The next four return true when they worked, so the screen can show the result screen
    @discardableResult
    func accept(_ request: FriendRequest) async -> Bool {
        do {
            try await service.acceptRequest(request.friendship)
            await load()
            return true
        } catch {
            errorText = error.localizedDescription
            return false
        }
    }

    // decline a request, cancel a sent request, or remove a friend
    @discardableResult
    func remove(_ member: CommunityMember) async -> Bool {
        do {
            try await service.deleteFriendship(with: member.id)
            await load()
            return true
        } catch {
            errorText = error.localizedDescription
            return false
        }
    }

    @discardableResult
    func block(_ member: CommunityMember) async -> Bool {
        do {
            try await service.block(member.id)
            await load()
            return true
        } catch {
            errorText = error.localizedDescription
            return false
        }
    }
}

// MARK: - A friend's posts ("View community feed" on their profile)

@Observable
final class FriendFeedViewModel {
    var posts: [Post] = []
    var earnedBadgeIDs: Set<String> = []
    var isLoading = false
    var hasLoaded = false
    var errorText: String?

    var member: CommunityMember
    private let service = CommunityService.shared

    init(member: CommunityMember) {
        self.member = member
    }

    var myId: String? { service.uid }
    var earnedBadges: [Badge] { Badge.all.filter { earnedBadgeIDs.contains($0.id) } }

    func load() async {
        guard service.uid != nil, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let latestMember = try await service.fetchMember(member.id)
            member = latestMember
            guard latestMember.sharesWithFriends else {
                posts = []
                earnedBadgeIDs = []
                hasLoaded = true
                errorText = nil
                return
            }

            async let sharedPosts = service.fetchFriendPosts(authorId: latestMember.id)
            posts = try await sharedPosts
            if let saved = try? await AchievementService.loadSaved(userID: latestMember.id) {
                earnedBadgeIDs = Set(saved.earned.keys)
            } else {
                earnedBadgeIDs = []
            }
            hasLoaded = true
            errorText = nil
        } catch {
            errorText = error.localizedDescription
        }
    }

    func toggleLike(_ post: Post) async {
        guard let me = myId, let id = post.id,
              let index = posts.firstIndex(where: { $0.id == id }) else { return }
        let liked = !post.likedBy.contains(me)
        if liked {
            posts[index].likedBy.append(me)
        } else {
            posts[index].likedBy.removeAll { $0 == me }
        }
        do {
            try await service.setLike(postId: id, liked: liked)
        } catch {
            errorText = error.localizedDescription
            isLoading = false
            await load()
        }
    }
}

// MARK: - Groups list

@Observable
final class GroupsViewModel {
    var myGroups: [CommunityGroup] = []
    var discover: [CommunityGroup] = []     // public groups I am not in
    var selectedInterest = "All"
    var isLoading = false
    var hasLoaded = false
    var errorText: String?

    private let service = CommunityService.shared

    var myId: String? { service.uid }

    var interests: [String] { ["All"] + GroupInterest.all }

    var visibleDiscover: [CommunityGroup] {
        selectedInterest == "All" ? discover : discover.filter { $0.interest == selectedInterest }
    }

    func load() async {
        guard service.uid != nil, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let mine = try await service.fetchMyGroups()
            let publicGroups = try await service.fetchPublicGroups()
            let mineIds = Set(mine.compactMap { $0.id })
            myGroups = mine
            discover = publicGroups.filter { !mineIds.contains($0.id ?? "") && !$0.isBanned(service.uid) }
            hasLoaded = true
            errorText = nil
        } catch {
            errorText = error.localizedDescription
        }
    }

    func join(_ group: CommunityGroup) async {
        guard let id = group.id else { return }
        do {
            try await service.joinGroup(id)
            isLoading = false
            await load()
        } catch {
            errorText = error.localizedDescription
        }
    }

    func create(name: String, interest: String, privacy: String, about: String) async -> CommunityGroup? {
        do {
            let group = try await service.createGroup(name: name, interest: interest, privacy: privacy, about: about)
            myGroups.append(group)
            myGroups.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            errorText = nil
            return group
        } catch {
            errorText = error.localizedDescription
            return nil
        }
    }
}

// MARK: - One group

@Observable
final class GroupDetailViewModel {
    var group: CommunityGroup?
    var members: [CommunityMember] = []
    var posts: [Post] = []
    var events: [GroupEvent] = []           // upcoming events, soonest first
    var isLoading = false
    var hasLoaded = false
    var errorText: String?

    let groupId: String
    private let service = CommunityService.shared

    init(groupId: String) {
        self.groupId = groupId
    }

    var myId: String? { service.uid }
    var isMember: Bool { group?.isMember(myId) ?? false }
    var isOwner: Bool { group?.isOwner(myId) ?? false }
    var isBanned: Bool { group?.isBanned(myId) ?? false }
    var nextEvent: GroupEvent? { events.first }

    // the organizer and the person who planned an event can delete it
    func canDelete(_ event: GroupEvent) -> Bool {
        isOwner || event.createdBy == myId
    }

    func load() async {
        guard service.uid != nil, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let fresh = try await service.fetchGroup(groupId)
            group = fresh
            if fresh.isMember(service.uid) {
                let all = try await service.fetchMembers(ids: fresh.memberIds)
                // Members who turned sharing off stay out of the member list. The organizer sees
                // everyone, so they can still remove someone.
                let me = service.uid
                members = all
                    .filter { fresh.isOwner(me) || $0.id == me || $0.id == fresh.ownerId || $0.sharesWithFriends }
                    .sorted { lhs, rhs in
                        if lhs.id == fresh.ownerId { return true }
                        if rhs.id == fresh.ownerId { return false }
                        return lhs.name < rhs.name
                    }
                posts = try await service.fetchGroupPosts(groupId: groupId, knownMembers: all)
                events = try await service.fetchEvents(groupId: groupId)
            } else {
                members = []
                posts = []
                events = []
            }
            hasLoaded = true
            errorText = nil
        } catch {
            errorText = error.localizedDescription
        }
    }

    func join() async {
        do {
            try await service.joinGroup(groupId)
            isLoading = false
            await load()
        } catch {
            errorText = error.localizedDescription
        }
    }

    // true when the member left, so the screen can close
    func leave() async -> Bool {
        guard let group else { return false }
        do {
            try await service.leaveGroup(group)
            return true
        } catch {
            errorText = error.localizedDescription
            return false
        }
    }

    // Organizer only: remove a member from the group
    func remove(_ member: CommunityMember) async {
        guard let group else { return }
        do {
            try await service.removeMember(member.id, from: group)
            isLoading = false
            await load()
        } catch {
            errorText = error.localizedDescription
        }
    }

    // Organizer only: delete any post in the group
    func deletePost(_ post: Post) async {
        guard let id = post.id else { return }
        do {
            try await service.deletePost(id)
            posts.removeAll { $0.id == id }
        } catch {
            errorText = error.localizedDescription
        }
    }

    func toggleLike(_ post: Post) async {
        guard let me = myId, let id = post.id,
              let index = posts.firstIndex(where: { $0.id == id }) else { return }
        let liked = !post.likedBy.contains(me)
        if liked {
            posts[index].likedBy.append(me)
        } else {
            posts[index].likedBy.removeAll { $0 == me }
        }
        do {
            try await service.setLike(postId: id, liked: liked)
        } catch {
            errorText = error.localizedDescription
            isLoading = false
            await load()
        }
    }

    // Friends who are not in the group yet
    func friendsToAdd() async -> [CommunityMember] {
        guard let group else { return [] }
        do {
            return try await service.fetchFriends().filter { !group.isMember($0.id) }
        } catch {
            errorText = error.localizedDescription
            return []
        }
    }

    func add(_ members: [CommunityMember]) async {
        guard let group else { return }
        do {
            try await service.addMembers(members.map { $0.id }, to: group)
            isLoading = false
            await load()
        } catch {
            errorText = error.localizedDescription
        }
    }

    // MARK: - Events

    // Join or leave an event. Returns the updated event when the person is now going.
    @discardableResult
    func setGoing(_ event: GroupEvent, going: Bool) async -> GroupEvent? {
        guard let id = event.id, let me = myId,
              let index = events.firstIndex(where: { $0.id == id }) else { return nil }
        let before = events[index]
        // change the screen first, then save
        if going {
            if !events[index].attendeeIds.contains(me) { events[index].attendeeIds.append(me) }
        } else {
            events[index].attendeeIds.removeAll { $0 == me }
        }
        do {
            try await service.setGoing(eventId: id, going: going)
            return going ? events[index] : nil
        } catch {
            events[index] = before
            errorText = error.localizedDescription
            return nil
        }
    }

    func createEvent(title: String, startsAt: Date, place: String) async -> Bool {
        guard let group else { return false }
        do {
            let event = try await service.createEvent(group: group, title: title, startsAt: startsAt, place: place)
            events.append(event)
            events.sort { $0.startsAt < $1.startsAt }
            return true
        } catch {
            errorText = error.localizedDescription
            return false
        }
    }

    func deleteEvent(_ event: GroupEvent) async {
        guard let id = event.id else { return }
        do {
            try await service.deleteEvent(id: id)
            events.removeAll { $0.id == id }
        } catch {
            errorText = error.localizedDescription
        }
    }

    // true when the group was deleted, so the screen can close
    func deleteGroup() async -> Bool {
        guard let group else { return false }
        do {
            try await service.deleteGroup(group)
            return true
        } catch {
            errorText = error.localizedDescription
            return false
        }
    }
}
