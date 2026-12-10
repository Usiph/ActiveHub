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

    // Posts by the given authors plus my own, newest first.
    // Needs a Firestore index on posts: authorId + createdAt. The first time it is missing,
    // Xcode prints an error with a link that creates it.
    func fetchFeed(authorIds: [String]) async throws -> [Post] {
        let me = try requireUid()
        let blocked = try await blockedIds()
        var posts: [Post] = []
        for chunk in (authorIds + [me]).chunked(into: 30) {
            let snapshot = try await db.collection(Collections.posts)
                .whereField("authorId", in: chunk)
                .order(by: "createdAt", descending: true)
                .limit(to: 50)
                .getDocuments()
            posts += try snapshot.documents.map { try $0.data(as: Post.self) }
        }
        return posts
            .filter { post in
                if blocked.contains(post.authorId) { return false }
                if post.authorId == me { return true }
                return post.visibility == "friends"   // "Only me" posts stay private
            }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func createPost(text: String, visibility: String, photoUrl: String? = nil,
                    attachmentType: String? = nil, groupId: String? = nil) async throws {
        let me = try requireUid()
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw CommunityError.invalid("A post can't be empty.") }
        guard trimmed.count <= 500 else { throw CommunityError.invalid("A post can have up to 500 characters.") }
        let author = try await fetchMember(me)
        let post = Post(authorId: me, authorName: author.name, text: trimmed, photoUrl: photoUrl,
                        attachmentType: attachmentType, visibility: visibility, groupId: groupId,
                        likedBy: [], createdAt: Date())
        try await write(post, to: db.collection(Collections.posts).document())
    }

    func setLike(postId: String, liked: Bool) async throws {
        let me = try requireUid()
        try await db.collection(Collections.posts).document(postId).updateData([
            "likedBy": liked ? FieldValue.arrayUnion([me]) : FieldValue.arrayRemove([me])
        ])
    }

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
        return try snapshot.documents.map { try $0.data(as: Comment.self) }
    }

    func addComment(postId: String, text: String) async throws {
        let me = try requireUid()
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw CommunityError.invalid("A comment can't be empty.") }
        guard trimmed.count <= 200 else { throw CommunityError.invalid("A comment can have up to 200 characters.") }
        let author = try await fetchMember(me)
        let comment = Comment(authorId: me, authorName: author.name, text: trimmed, createdAt: Date())
        let ref = db.collection(Collections.posts).document(postId)
            .collection(Collections.comments).document()
        try await write(comment, to: ref)
    }

    func deleteComment(postId: String, commentId: String) async throws {
        try await db.collection(Collections.posts).document(postId)
            .collection(Collections.comments).document(commentId).delete()
    }

    // MARK: - Reports (the admin reads these in Feature 10)

    func report(targetType: String, targetId: String, reason: String, details: String) async throws {
        let me = try requireUid()
        let report = Report(reporterId: me, targetType: targetType, targetId: targetId,
                            reason: reason, details: details, status: "open", createdAt: Date())
        try await write(report, to: db.collection(Collections.reports).document())
    }
}
