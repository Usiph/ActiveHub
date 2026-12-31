//
//  CommunityService.swift
//  ActiveHub
//
//  Feature 8: every Firestore call for friends, posts, comments and reports lives here,
//  so the screens and view models stay simple.
//

import Foundation
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore

final class CommunityService {
    static let shared = CommunityService()
    private init() {}

    // computed, so previews (where Firebase is not configured) do not crash
    private var db: Firestore { Firestore.firestore() }

    // uid of the logged in user, or nil when nobody is logged in
    var uid: String? {
        guard FirebaseApp.app() != nil else { return nil }
        return Auth.auth().currentUser?.uid
    }

    private func requireUid() throws -> String {
        guard let uid else { throw CommunityError.notSignedIn }
        return uid
    }

    private func write<T: Encodable>(_ value: T, to ref: DocumentReference) async throws {
        let data = try Firestore.Encoder().encode(value)
        try await ref.setData(data)
    }

    // MARK: - Members

    func fetchMember(_ id: String) async throws -> CommunityMember {
        let snapshot = try await db.collection(Collections.users).document(id).getDocument()
        guard let data = snapshot.data(), let member = CommunityMember(id: id, document: data) else {
            throw CommunityError.invalid("Member not found.")
        }
        return member
    }

    func fetchMembers(ids: [String]) async throws -> [CommunityMember] {
        var result: [CommunityMember] = []
        for chunk in ids.chunked(into: 30) {
            let snapshot = try await db.collection(Collections.users)
                .whereField(FieldPath.documentID(), in: chunk)
                .getDocuments()
            result += snapshot.documents.compactMap { CommunityMember(id: $0.documentID, document: $0.data()) }
        }
        return result
    }

    func findMember(byCode code: String) async throws -> CommunityMember? {
        let snapshot = try await db.collection(Collections.users)
            .whereField("userCode", isEqualTo: code.trimmingCharacters(in: .whitespaces).uppercased())
            .limit(to: 1)
            .getDocuments()
        guard let doc = snapshot.documents.first else { return nil }
        return CommunityMember(id: doc.documentID, document: doc.data())
    }

    // The user code friends type to add me. Created the first time it is needed.
    func ensureMyUserCode() async throws -> String {
        let me = try requireUid()
        let ref = db.collection(Collections.users).document(me)
        if let code = try await ref.getDocument().data()?["userCode"] as? String, !code.isEmpty {
            return code
        }
        // codes look like AH-48291, as in the Figma design
        for _ in 0..<10 {
            let code = "AH-\(Int.random(in: 10_000...99_999))"
            let clash = try await db.collection(Collections.users)
                .whereField("userCode", isEqualTo: code)
                .limit(to: 1)
                .getDocuments()
            if clash.isEmpty {
                try await ref.setData(["userCode": code], merge: true)
                return code
            }
        }
        throw CommunityError.invalid("Could not create your user code. Try again.")
    }

    // Keeps stored authorName on the user's own posts up to date after a display name change.
    func updateAuthorName(userId: String, newName: String) async throws {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !userId.isEmpty, !trimmed.isEmpty else { return }
        let snapshot = try await db.collection(Collections.posts)
            .whereField("authorId", isEqualTo: userId)
            .getDocuments()
        for chunk in snapshot.documents.chunked(into: 500) {
            let batch = db.batch()
            for doc in chunk {
                batch.updateData(["authorName": trimmed], forDocument: doc.reference)
            }
            try await batch.commit()
        }
    }

    // Looks up current display names from users/{id} for any ids not already provided.
    // Falls back gracefully so a single lookup failure never hides posts or comments.
    private func resolveAuthorNames(for ids: [String], known: [String: String] = [:]) async -> [String: String] {
        var names = known
        let missing = Array(Set(ids)).filter { !$0.isEmpty && names[$0] == nil }
        guard !missing.isEmpty else { return names }
        if let members = try? await fetchMembers(ids: missing) {
            for member in members where !member.name.isEmpty {
                names[member.id] = member.name
            }
        }
        return names
    }

    private func applyCurrentAuthorNames(to posts: [Post], known: [String: String] = [:]) async -> [Post] {
        let names = await resolveAuthorNames(for: posts.map(\.authorId), known: known)
        return posts.map { post in
            var updated = post
            if let currentName = names[post.authorId] {
                updated.authorName = currentName
            }
            return updated
        }
    }

    private func applyCurrentAuthorNames(to comments: [Comment]) async -> [Comment] {
        let names = await resolveAuthorNames(for: comments.map(\.authorId))
        return comments.map { comment in
            var updated = comment
            if let currentName = names[comment.authorId] {
                updated.authorName = currentName
            }
            return updated
        }
    }

    // MARK: - Friends

    private func friendshipId(_ a: String, _ b: String) -> String {
        [a, b].sorted().joined(separator: "_")
    }

    func loadFriendships() async throws -> [Friendship] {
        let me = try requireUid()
        let snapshot = try await db.collection(Collections.friendships)
            .whereField("userIds", arrayContains: me)
            .getDocuments()
        return try snapshot.documents.map { try $0.data(as: Friendship.self) }
    }

    func sendFriendRequest(to other: CommunityMember) async throws {
        let me = try requireUid()
        guard other.id != me else {
            throw CommunityError.invalid("You can't add yourself.")
        }
        if try await blockedIds().contains(other.id) {
            throw CommunityError.invalid("You can't send a request to this member.")
        }
        let ref = db.collection(Collections.friendships).document(friendshipId(me, other.id))
        if try await ref.getDocument().exists {
            throw CommunityError.invalid("You are already friends, or a request is waiting.")
        }
        try await write(
            Friendship(userIds: [me, other.id], requesterId: me, status: "pending", createdAt: Date()),
            to: ref
        )
    }

    func acceptRequest(_ friendship: Friendship) async throws {
        guard let id = friendship.id else { return }
        try await db.collection(Collections.friendships).document(id).updateData(["status": "accepted"])
    }

    // Used to decline a request, cancel a sent request, or remove a friend
    func deleteFriendship(with other: String) async throws {
        let me = try requireUid()
        try await db.collection(Collections.friendships).document(friendshipId(me, other)).delete()
    }

    func block(_ other: String) async throws {
        let me = try requireUid()
        try await write(
            BlockRecord(blockerId: me, blockedId: other, createdAt: Date()),
            to: db.collection(Collections.blocks).document("\(me)_\(other)")
        )
        // blocking also ends the friendship
        try? await db.collection(Collections.friendships).document(friendshipId(me, other)).delete()
    }

    func fetchBlockedMembers() async throws -> [CommunityMember] {
        let me = try requireUid()
        let snapshot = try await db.collection(Collections.blocks)
            .whereField("blockerId", isEqualTo: me)
            .getDocuments()
        let ids = snapshot.documents.compactMap { $0.data()["blockedId"] as? String }
        return try await fetchMembers(ids: ids).sorted {
            $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
        }
    }

    func unblock(_ other: String) async throws {
        let me = try requireUid()
        try await db.collection(Collections.blocks).document("\(me)_\(other)").delete()
    }

    // Everyone I blocked and everyone who blocked me. They are hidden from each other.
    func blockedIds() async throws -> Set<String> {
        let me = try requireUid()
        async let blockedByMe = db.collection(Collections.blocks).whereField("blockerId", isEqualTo: me).getDocuments()
        async let blockedMe = db.collection(Collections.blocks).whereField("blockedId", isEqualTo: me).getDocuments()
        var ids = Set<String>()
        for doc in try await blockedByMe.documents {
            if let id = doc["blockedId"] as? String { ids.insert(id) }
        }
        for doc in try await blockedMe.documents {
            if let id = doc["blockerId"] as? String { ids.insert(id) }
        }
        return ids
    }

    // MARK: - Posts

    // Everything that belongs in my feed, newest first:
    //  - my own posts (any audience) and my friends' "Friends" posts
    //  - posts shared to the groups I am a member of (they say which group they are from)
    //  - public coach tips
    // Needs Firestore indexes on posts: authorId + createdAt, groupId + createdAt and
    // visibility + createdAt (see firestore.indexes.json). The first time one is missing,
    // Xcode prints an error with a link that creates it.
    func fetchFeed(authorIds: [String], groupIds: [String], knownMembers: [CommunityMember] = []) async throws -> [Post] {
        let me = try requireUid()
        let blocked = try await blockedIds()

        var authored: [Post] = []
        for chunk in (authorIds + [me]).chunked(into: 30) {
            let snapshot = try await db.collection(Collections.posts)
                .whereField("authorId", in: chunk)
                .order(by: "createdAt", descending: true)
                .limit(to: 50)
                .getDocuments()
            authored += try snapshot.documents.map { try $0.data(as: Post.self) }
        }
        let fromPeople = authored.filter { post in
            if blocked.contains(post.authorId) { return false }
            if post.authorId == me { return true }
            return post.visibility == "friends"   // "Only me" and group posts of friends are not shown here
        }

        let fromGroups = try await fetchPostsInGroups(groupIds, blocked: blocked)
        let tips = await fetchCoachTips(blocked: blocked)

        // a post can come from two queries (my own group post), keep it once
        var seen = Set<String>()
        let posts = (fromPeople + fromGroups + tips)
            .filter { post in
                guard let id = post.id else { return false }
                return seen.insert(id).inserted
            }
            .sorted { $0.createdAt > $1.createdAt }
        let known = Dictionary(knownMembers.map { ($0.id, $0.name) }, uniquingKeysWith: { _, latest in latest })
        return await applyCurrentAuthorNames(to: posts, known: known)
    }

    private func fetchPostsInGroups(_ groupIds: [String], blocked: Set<String>) async throws -> [Post] {
        var posts: [Post] = []
        for chunk in groupIds.filter({ !$0.isEmpty }).chunked(into: 30) {
            let snapshot = try await db.collection(Collections.posts)
                .whereField("groupId", in: chunk)
                .order(by: "createdAt", descending: true)
                .limit(to: 50)
                .getDocuments()
            posts += try snapshot.documents.map { try $0.data(as: Post.self) }
        }
        return posts.filter { $0.visibility == "group" && !blocked.contains($0.authorId) }
    }

    // Coach tips that the coach made public (Feature 9 saves them as visibility "public").
    // A problem here (for example a missing index) must not empty the whole feed.
    private func fetchCoachTips(blocked: Set<String>) async -> [Post] {
        do {
            let snapshot = try await db.collection(Collections.posts)
                .whereField("visibility", isEqualTo: "public")
                .order(by: "createdAt", descending: true)
                .limit(to: 20)
                .getDocuments()
            return try snapshot.documents
                .map { try $0.data(as: Post.self) }
                .filter { $0.attachmentType == "coachTip" && !blocked.contains($0.authorId) }
        } catch {
            print("Coach tips not loaded: \(error)")
            return []
        }
    }

    // The posts of one group, for the group screen. Only members can read them.
    func fetchGroupPosts(groupId: String, knownMembers: [CommunityMember] = []) async throws -> [Post] {
        _ = try requireUid()
        guard !groupId.isEmpty else { return [] }
        let blocked = try await blockedIds()
        let snapshot = try await db.collection(Collections.posts)
            .whereField("groupId", isEqualTo: groupId)
            .order(by: "createdAt", descending: true)
            .limit(to: 100)
            .getDocuments()
        let posts = try snapshot.documents
            .map { try $0.data(as: Post.self) }
            .filter { $0.visibility == "group" && !blocked.contains($0.authorId) }
        let known = Dictionary(knownMembers.map { ($0.id, $0.name) }, uniquingKeysWith: { _, latest in latest })
        return await applyCurrentAuthorNames(to: posts, known: known)
    }

    @discardableResult
    func createPost(text: String, visibility: String, photoUrl: String? = nil,
                    attachmentType: String? = nil, attachmentTitle: String? = nil,
                    attachmentDetail: String? = nil, group: CommunityGroup? = nil) async throws -> Post {
        let me = try requireUid()
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasPhoto = !(photoUrl?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
        let hasShareableAttachment = attachmentType == "badge" || attachmentType == "workout"
        guard !trimmed.isEmpty || hasPhoto || hasShareableAttachment else {
            throw CommunityError.invalid("A post can't be empty.")
        }
        guard trimmed.count <= 500 else { throw CommunityError.invalid("A post can have up to 500 characters.") }

        // a group post must go to a group the author is still a member of
        var groupId: String?
        var groupName: String?
        if visibility == "group" {
            guard let id = group?.id else { throw CommunityError.invalid("Choose a group for this post.") }
            let current = try await fetchGroup(id)
            guard current.isMember(me) else {
                throw CommunityError.invalid("You are not a member of \(current.name) anymore.")
            }
            groupId = id
            groupName = current.name
        }

        let author = try await fetchMember(me)
        var post = Post(authorId: me, authorName: author.name, text: trimmed, photoUrl: photoUrl,
                        attachmentType: attachmentType, attachmentTitle: attachmentTitle,
                        attachmentDetail: attachmentDetail, visibility: visibility,
                        groupId: groupId, groupName: groupName,
                        likedBy: [], commentCount: 0, createdAt: Date())
        let ref = db.collection(Collections.posts).document()
        try await write(post, to: ref)
        post.id = ref.documentID
        return post
    }

    func setLike(postId: String, liked: Bool) async throws {
        let me = try requireUid()
        try await db.collection(Collections.posts).document(postId).updateData([
            "likedBy": liked ? FieldValue.arrayUnion([me]) : FieldValue.arrayRemove([me])
        ])
    }

    // The author can delete their own post, and so can the organizer of the group the post is in
    func deletePost(_ postId: String) async throws {
        let postRef = db.collection(Collections.posts).document(postId)
        let comments = try await postRef.collection(Collections.comments).getDocuments()
        for doc in comments.documents {
            try await doc.reference.delete()
        }
        try await postRef.delete()
    }

    // MARK: - Comments

    func fetchComments(postId: String) async throws -> [Comment] {
        let snapshot = try await db.collection(Collections.posts).document(postId)
            .collection(Collections.comments)
            .order(by: "createdAt")
            .getDocuments()
        let comments = try snapshot.documents.map { try $0.data(as: Comment.self) }
        return await applyCurrentAuthorNames(to: comments)
    }

    func addComment(postId: String, text: String) async throws {
        let me = try requireUid()
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw CommunityError.invalid("A comment can't be empty.") }
        guard trimmed.count <= 200 else { throw CommunityError.invalid("A comment can have up to 200 characters.") }
        let author = try await fetchMember(me)
        let comment = Comment(authorId: me, authorName: author.name, text: trimmed, createdAt: Date())
        let postRef = db.collection(Collections.posts).document(postId)
        try await write(comment, to: postRef.collection(Collections.comments).document())
        // the number shown on the post card
        try? await postRef.updateData(["commentCount": FieldValue.increment(Int64(1))])
    }

    func deleteComment(postId: String, commentId: String) async throws {
        let postRef = db.collection(Collections.posts).document(postId)
        try await postRef.collection(Collections.comments).document(commentId).delete()
        try? await postRef.updateData(["commentCount": FieldValue.increment(Int64(-1))])
    }

    // MARK: - Groups

    func fetchGroup(_ id: String) async throws -> CommunityGroup {
        guard !id.isEmpty else { throw CommunityError.invalid("This group is not available.") }
        let snapshot = try await db.collection(Collections.groups).document(id).getDocument()
        guard snapshot.exists else { throw CommunityError.invalid("This group no longer exists.") }
        return try snapshot.data(as: CommunityGroup.self)
    }

    func fetchMyGroups() async throws -> [CommunityGroup] {
        let me = try requireUid()
        let snapshot = try await db.collection(Collections.groups)
            .whereField("memberIds", arrayContains: me)
            .getDocuments()
        return try snapshot.documents
            .map { try $0.data(as: CommunityGroup.self) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    // Public groups to browse. Private groups never appear here, members are added by the organizer.
    func fetchPublicGroups() async throws -> [CommunityGroup] {
        _ = try requireUid()
        let snapshot = try await db.collection(Collections.groups)
            .whereField("privacy", isEqualTo: "public")
            .limit(to: 100)
            .getDocuments()
        return try snapshot.documents
            .map { try $0.data(as: CommunityGroup.self) }
            .sorted { $0.memberCount > $1.memberCount }
    }

    func createGroup(name: String, interest: String, privacy: String, about: String) async throws -> CommunityGroup {
        let me = try requireUid()
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedAbout = about.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedName.count >= 3 else { throw CommunityError.invalid("A group name needs at least 3 characters.") }
        guard trimmedName.count <= 40 else { throw CommunityError.invalid("A group name can have up to 40 characters.") }
        guard GroupInterest.all.contains(interest) else { throw CommunityError.invalid("Choose an interest for the group.") }
        guard trimmedAbout.count <= 150 else { throw CommunityError.invalid("The description can have up to 150 characters.") }

        let owner = try await fetchMember(me)
        var group = CommunityGroup(name: trimmedName, interest: interest, privacy: privacy,
                                   about: trimmedAbout.isEmpty ? nil : trimmedAbout,
                                   ownerId: me, ownerName: owner.name, memberIds: [me], createdAt: Date())
        let ref = db.collection(Collections.groups).document()
        try await write(group, to: ref)
        group.id = ref.documentID
        return group
    }

    func joinGroup(_ id: String) async throws {
        let me = try requireUid()
        let group = try await fetchGroup(id)
        if group.isMember(me) { return }
        guard !group.isBanned(me) else { throw CommunityError.invalid("You can't join this group.") }
        guard group.isPublic else { throw CommunityError.invalid("This group is invite only.") }
        try await db.collection(Collections.groups).document(id).updateData([
            "memberIds": FieldValue.arrayUnion([me])
        ])
    }

    func leaveGroup(_ group: CommunityGroup) async throws {
        let me = try requireUid()
        guard let id = group.id else { return }
        guard group.ownerId != me else {
            throw CommunityError.invalid("You created this group, so you can't leave it.")
        }
        try await db.collection(Collections.groups).document(id).updateData([
            "memberIds": FieldValue.arrayRemove([me])
        ])
    }

    // The organizer removes a member. The member is also blocked from joining again on their own.
    func removeMember(_ memberId: String, from group: CommunityGroup) async throws {
        let me = try requireUid()
        guard let id = group.id else { return }
        guard group.ownerId == me else { throw CommunityError.invalid("Only the person who created the group can remove members.") }
        guard memberId != me else { throw CommunityError.invalid("You can't remove yourself from your own group.") }
        try await db.collection(Collections.groups).document(id).updateData([
            "memberIds": FieldValue.arrayRemove([memberId]),
            "bannedIds": FieldValue.arrayUnion([memberId])
        ])
    }

    // The organizer adds friends (this is how people join a private group)
    func addMembers(_ ids: [String], to group: CommunityGroup) async throws {
        let me = try requireUid()
        guard let id = group.id, !ids.isEmpty else { return }
        guard group.ownerId == me else { throw CommunityError.invalid("Only the person who created the group can add members.") }
        try await db.collection(Collections.groups).document(id).updateData([
            "memberIds": FieldValue.arrayUnion(ids),
            "bannedIds": FieldValue.arrayRemove(ids)
        ])
    }

    // MARK: - Group events

    // The events of a group that have not started yet, soonest first
    func fetchEvents(groupId: String) async throws -> [GroupEvent] {
        _ = try requireUid()
        guard !groupId.isEmpty else { return [] }
        let snapshot = try await db.collection(Collections.groupEvents)
            .whereField("groupId", isEqualTo: groupId)
            .limit(to: 100)
            .getDocuments()
        let now = Date()
        return try snapshot.documents
            .map { try $0.data(as: GroupEvent.self) }
            .filter { $0.startsAt >= now }
            .sorted { $0.startsAt < $1.startsAt }
    }

    func createEvent(group: CommunityGroup, title: String, startsAt: Date, place: String) async throws -> GroupEvent {
        let me = try requireUid()
        guard let groupId = group.id, group.isMember(me) else {
            throw CommunityError.invalid("Only group members can add events.")
        }
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedPlace = place.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedTitle.count >= 3 else { throw CommunityError.invalid("An event name needs at least 3 characters.") }
        guard trimmedTitle.count <= 60 else { throw CommunityError.invalid("An event name can have up to 60 characters.") }
        guard trimmedPlace.count <= 80 else { throw CommunityError.invalid("The meeting place can have up to 80 characters.") }
        guard startsAt > Date() else { throw CommunityError.invalid("Event date must be in the future.") }

        let creator = try await fetchMember(me)
        var event = GroupEvent(groupId: groupId, title: trimmedTitle, startsAt: startsAt,
                               place: trimmedPlace.isEmpty ? nil : trimmedPlace,
                               createdBy: me, createdByName: creator.name,
                               attendeeIds: [me], createdAt: Date())   // the person who plans it is going
        let ref = db.collection(Collections.groupEvents).document()
        try await write(event, to: ref)
        event.id = ref.documentID
        return event
    }

    func setGoing(eventId: String, going: Bool) async throws {
        let me = try requireUid()
        guard !eventId.isEmpty else { return }
        try await db.collection(Collections.groupEvents).document(eventId).updateData([
            "attendeeIds": going ? FieldValue.arrayUnion([me]) : FieldValue.arrayRemove([me])
        ])
    }

    func deleteEvent(id: String) async throws {
        guard !id.isEmpty else { return }
        try await db.collection(Collections.groupEvents).document(id).delete()
    }

    // The organizer deletes the whole group with its posts and events
    func deleteGroup(_ group: CommunityGroup) async throws {
        let me = try requireUid()
        guard let id = group.id else { return }
        guard group.ownerId == me else { throw CommunityError.invalid("Only the person who created the group can delete it.") }

        let posts = try await db.collection(Collections.posts).whereField("groupId", isEqualTo: id).getDocuments()
        for doc in posts.documents {
            try await deletePost(doc.documentID)
        }
        let events = try await db.collection(Collections.groupEvents).whereField("groupId", isEqualTo: id).getDocuments()
        for doc in events.documents {
            try await doc.reference.delete()
        }
        try await db.collection(Collections.groups).document(id).delete()
    }

    // The posts a friend shared with their friends (for "View community feed" on their profile)
    func fetchFriendPosts(authorId: String) async throws -> [Post] {
        _ = try requireUid()
        guard !authorId.isEmpty else { return [] }
        let snapshot = try await db.collection(Collections.posts)
            .whereField("authorId", isEqualTo: authorId)
            .order(by: "createdAt", descending: true)
            .limit(to: 50)
            .getDocuments()
        let posts = try snapshot.documents
            .map { try $0.data(as: Post.self) }
            .filter { $0.visibility == "friends" }
        return await applyCurrentAuthorNames(to: posts)
    }

    // Accepted friends, used to pick who to add to a group
    func fetchFriends() async throws -> [CommunityMember] {
        let me = try requireUid()
        let ids = try await loadFriendships()
            .filter { $0.status == "accepted" }
            .compactMap { $0.userIds.first { $0 != me } }
        return try await fetchMembers(ids: ids).sorted { $0.name < $1.name }
    }

    // MARK: - Reports (the admin reads these in Feature 10)

    func report(targetType: String, targetId: String, reason: String, details: String) async throws {
        let me = try requireUid()
        let report = Report(reporterId: me, targetType: targetType, targetId: targetId,
                            reason: reason, details: details, status: "open", createdAt: Date())
        try await write(report, to: db.collection(Collections.reports).document())
    }
}
