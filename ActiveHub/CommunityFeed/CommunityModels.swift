//
//  CommunityModels.swift
//  ActiveHub
//
//  Feature 8: Community Feed, Friends and Groups
//

import Foundation
import FirebaseFirestore

// Firestore collection names for Feature 8 (added here, as the note in Collections.swift asks)
extension Collections {
    static let posts = "posts"                  // posts/id
    static let comments = "comments"            // posts/id/comments/id
    static let friendships = "friendships"      // friendships/uidA_uidB (ids sorted)
    static let blocks = "blocks"                // blocks/blockerUid_blockedUid
    static let reports = "reports"              // reports/id, read by the admin (Feature 10)
}

// The part of another member's users/uid document that the community needs.
// Built from the data dictionary, the same way AppUser is.
struct CommunityMember: Identifiable {
    let id: String
    var name: String
    var userCode: String?
    var photoURL: String?
    var sharesWithFriends: Bool

    init?(id: String, document: [String: Any]) {
        guard let name = document["name"] as? String else { return nil }
        self.id = id
        self.name = name
        self.userCode = document["userCode"] as? String
        self.photoURL = document["photoURL"] as? String
        self.sharesWithFriends = document["shareWithFriends"] as? Bool ?? false
    }

    // used for previews
    init(id: String, name: String, userCode: String? = nil, sharesWithFriends: Bool = true) {
        self.id = id
        self.name = name
        self.userCode = userCode
        self.photoURL = nil
        self.sharesWithFriends = sharesWithFriends
    }
}

// friendships/{sorted uids joined with _}
struct Friendship: Identifiable, Codable {
    @DocumentID var id: String?
    var userIds: [String]
    var requesterId: String
    var status: String          // "pending" or "accepted"
    var createdAt: Date
}

// A friend together with the date the friendship started
struct FriendEntry: Identifiable {
    let member: CommunityMember
    let since: Date
    var id: String { member.id }
}

// A friend request together with the other member's details
struct FriendRequest: Identifiable {
    let friendship: Friendship
    let member: CommunityMember
    var id: String { friendship.id ?? member.id }
}

// blocks/{blockerUid_blockedUid}
struct BlockRecord: Codable {
    var blockerId: String
    var blockedId: String
    var createdAt: Date
}

// posts/{id}
struct Post: Identifiable, Codable {
    @DocumentID var id: String?
    var authorId: String
    var authorName: String
    var text: String
    var photoUrl: String?
    var attachmentType: String?     // "workout", "badge" or "milestone". Filled by features 3 and 5 later
    var visibility: String          // "friends", "group" or "onlyMe"
    var groupId: String?
    var likedBy: [String]
    var createdAt: Date
}

// posts/{id}/comments/{id}
struct Comment: Identifiable, Codable {
    @DocumentID var id: String?
    var authorId: String
    var authorName: String
    var text: String
    var createdAt: Date
}

// reports/{id}. The admin screens (Feature 10) read these.
struct Report: Codable {
    var reporterId: String
    var targetType: String      // "post", "comment", "group" or "message"
    var targetId: String
    var reason: String
    var details: String
    var status: String          // "open" or "resolved"
    var createdAt: Date
}

enum CommunityError: LocalizedError {
    case notSignedIn
    case invalid(String)

    var errorDescription: String? {
        switch self {
        case .notSignedIn: return "You need to be logged in."
        case .invalid(let message): return message
        }
    }
}

extension Date {
    // "Now", "5m ago", "2h ago", "3d ago" as shown on the post cards in Figma
    var shortAgo: String {
        let seconds = Int(Date().timeIntervalSince(self))
        if seconds < 60 { return "Now" }
        if seconds < 3_600 { return "\(seconds / 60)m ago" }
        if seconds < 86_400 { return "\(seconds / 3_600)h ago" }
        return "\(seconds / 86_400)d ago"
    }
}

extension String {
    var firstWord: String { split(separator: " ").first.map(String.init) ?? self }
}

extension Array {
    // splits an array into parts of at most `size` (Firestore "in" queries allow 30 values)
    func chunked(into size: Int) -> [[Element]] {
        stride(from: 0, to: count, by: size).map {
            Array(self[$0 ..< Swift.min($0 + size, count)])
        }
    }
}

// Sample values for #Preview
enum CommunitySampleData {
    static let posts = [
        Post(id: "1", authorId: "me", authorName: "Sara Ahmed",
             text: "Finished my first 5 km run this morning!", photoUrl: nil, attachmentType: "workout",
             visibility: "friends", groupId: nil, likedBy: ["a", "b"],
             createdAt: Date().addingTimeInterval(-3_600)),
        Post(id: "2", authorId: "other", authorName: "Omar Malik",
             text: "Hit my water goal 7 days in a row.", photoUrl: nil, attachmentType: "badge",
             visibility: "friends", groupId: nil, likedBy: [],
             createdAt: Date().addingTimeInterval(-86_400))
    ]
    static let members = [
        CommunityMember(id: "f1", name: "Omar Malik"),
        CommunityMember(id: "f2", name: "Maya Yusuf")
    ]
    static let friends = members.map { FriendEntry(member: $0, since: Date().addingTimeInterval(-90 * 86_400)) }
}
