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
    static let groups = "groups"                // groups/id
    static let groupEvents = "groupEvents"      // groupEvents/id, one event of a group
}

// The part of another member's users/uid document that the community needs.
// Built from the data dictionary, the same way AppUser is.
struct CommunityMember: Identifiable, Hashable {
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
struct FriendEntry: Identifiable, Hashable {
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
    var attachmentType: String?     // "workout", "badge", "milestone" or "coachTip". Features 3, 5 and 9 can fill these in
    var attachmentTitle: String?    // optional title for the attachment box, for example "7-day streak"
    var attachmentDetail: String?   // optional second line, for example "Leg day, 45 minutes"
    var attachmentValue: Double?    // with attachmentGoal and attachmentUnit the card shows a progress
    var attachmentGoal: Double?     // box, for example 5,240 of 7,500 steps · 70%
    var attachmentUnit: String?
    var visibility: String          // "friends", "group", "onlyMe" or "public" (public coach tips)
    var groupId: String?
    var groupName: String?          // saved with the post so the feed can show it without another read
    var likedBy: [String]
    var commentCount: Int?          // missing on posts made before comments were counted
    var createdAt: Date
}

// groups/{id}
struct CommunityGroup: Identifiable, Codable {
    @DocumentID var id: String?
    var name: String
    var interest: String
    var privacy: String             // "public" (anyone can join) or "private" (invite only)
    var about: String?
    var ownerId: String             // the member who created the group (the organizer)
    var ownerName: String
    var memberIds: [String]
    var bannedIds: [String]?        // members the organizer removed. They can't rejoin on their own
    var createdAt: Date

    var isPublic: Bool { privacy == "public" }
    var memberCount: Int { memberIds.count }

    func isMember(_ uid: String?) -> Bool {
        guard let uid else { return false }
        return memberIds.contains(uid)
    }

    func isOwner(_ uid: String?) -> Bool {
        guard let uid else { return false }
        return ownerId == uid
    }

    func isBanned(_ uid: String?) -> Bool {
        guard let uid else { return false }
        return bannedIds?.contains(uid) ?? false
    }
}

// groupEvents/{id}
struct GroupEvent: Identifiable, Codable {
    @DocumentID var id: String?
    var groupId: String
    var title: String
    var startsAt: Date
    var place: String?
    var createdBy: String
    var createdByName: String
    var attendeeIds: [String]
    var createdAt: Date

    var goingCount: Int { attendeeIds.count }

    func isGoing(_ uid: String?) -> Bool {
        guard let uid else { return false }
        return attendeeIds.contains(uid)
    }

    // "Sat, Nov 21 · 9:00 AM"
    var whenText: String {
        startsAt.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute())
            .replacingOccurrences(of: " at ", with: " · ")
    }

    // "Saturday · 9:00 AM" (for the You're going screen)
    var dayAndTime: String {
        "\(startsAt.formatted(.dateTime.weekday(.wide))) · \(startsAt.formatted(date: .omitted, time: .shortened))"
    }

    // "SATURDAY 9:00 AM" (for the Up next card)
    var upNextText: String {
        "\(startsAt.formatted(.dateTime.weekday(.wide))) \(startsAt.formatted(date: .omitted, time: .shortened))".uppercased()
    }
}

enum GroupInterest {
    static let all = ["Walking", "Strength", "Wellness", "Running", "Yoga", "Cycling"]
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
             visibility: "friends", groupId: nil, likedBy: ["a", "b"], commentCount: 8,
             createdAt: Date().addingTimeInterval(-3_600)),
        Post(id: "2", authorId: "other", authorName: "Omar Malik",
             text: "Hit my water goal 7 days in a row.", photoUrl: nil, attachmentType: "badge",
             visibility: "friends", groupId: nil, likedBy: [], commentCount: 0,
             createdAt: Date().addingTimeInterval(-86_400)),
        Post(id: "3", authorId: "maya", authorName: "Maya Yusuf",
             text: "A lovely 3 km loop by the park this morning", photoUrl: nil, attachmentType: nil,
             visibility: "group", groupId: "g1", groupName: "Weekend Walkers", likedBy: ["a"], commentCount: 4,
             createdAt: Date().addingTimeInterval(-7_200))
    ]
    static let members = [
        CommunityMember(id: "f1", name: "Omar Malik"),
        CommunityMember(id: "f2", name: "Maya Yusuf")
    ]
    static let friends = members.map { FriendEntry(member: $0, since: Date().addingTimeInterval(-90 * 86_400)) }
    static let group = CommunityGroup(id: "g1", name: "Weekend Walkers", interest: "Walking", privacy: "public",
                                      about: "Walk together every Saturday. All paces welcome!",
                                      ownerId: "maya", ownerName: "Maya Yusuf",
                                      memberIds: ["maya", "me", "other"], createdAt: Date().addingTimeInterval(-30 * 86_400))
}
