
import Foundation
import FirebaseFirestore

// MARK: - Coach Note Type

enum CoachNoteType: String, CaseIterable, Identifiable {
    case tip
    case note
    case warning

    var id: String {
        rawValue
    }

    var title: String {
        rawValue.capitalized
    }
}

// MARK: - Coach Note Model

struct CoachNote: Identifiable {

    var id: String

    // Coach and member information
    var coachID: String
    var memberID: String
    var memberName: String

    // Note content
    var type: CoachNoteType
    var message: String
    var isPublicTip: Bool

    // Read status
    var isRead: Bool
    var createdAt: Date

    // Member reply
    var replyMessage: String?
    var repliedAt: Date?

    init(id: String = UUID().uuidString,
         coachID: String,
         memberID: String,
         memberName: String,
         type: CoachNoteType,
         message: String,
         isPublicTip: Bool,
         isRead: Bool,
         createdAt: Date,
         replyMessage: String? = nil,
         repliedAt: Date? = nil) {

        self.id = id
        self.coachID = coachID
        self.memberID = memberID
        self.memberName = memberName
        self.type = type
        self.message = message
        self.isPublicTip = isPublicTip
        self.isRead = isRead
        self.createdAt = createdAt
        self.replyMessage = replyMessage
        self.repliedAt = repliedAt
    }
}

// MARK: - Firestore

extension CoachNote {

    // The dictionary saved to Firestore
    var document: [String: Any] {
        var data: [String: Any] = [
            "coachID": coachID,
            "memberID": memberID,
            "memberName": memberName,
            "type": type.rawValue,
            "message": message,
            "isPublicTip": isPublicTip,
            "isRead": isRead,
            "createdAt": Timestamp(date: createdAt)
        ]

        if let replyMessage {
            data["replyMessage"] = replyMessage
        }

        if let repliedAt {
            data["repliedAt"] = Timestamp(date: repliedAt)
        }

        return data
    }

    // Build a coach note from a Firestore document
    init?(id: String, document: [String: Any]) {
        guard let coachID = document["coachID"] as? String,
              let memberID = document["memberID"] as? String,
              let memberName = document["memberName"] as? String,
              let typeString = document["type"] as? String,
              let type = CoachNoteType(rawValue: typeString),
              let message = document["message"] as? String,
              let isPublicTip = document["isPublicTip"] as? Bool,
              let isRead = document["isRead"] as? Bool,
              let timestamp = document["createdAt"] as? Timestamp else {
            return nil
        }

        self.init(
            id: id,
            coachID: coachID,
            memberID: memberID,
            memberName: memberName,
            type: type,
            message: message,
            isPublicTip: isPublicTip,
            isRead: isRead,
            createdAt: timestamp.dateValue(),
            replyMessage: document["replyMessage"] as? String,
            repliedAt: (document["repliedAt"] as? Timestamp)?.dateValue()
        )
    }
}
