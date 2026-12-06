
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

    // Unique identifier
    let id: String

    // Coach and member information
    var coachID: String
    var memberID: String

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

    // MARK: - Initialize from Firestore

    init?(id: String, document: [String: Any]) {

        guard let coachID = document["coachID"] as? String,
              let memberID = document["memberID"] as? String,
              let message = document["message"] as? String,
              let typeText = document["type"] as? String,
              let type = CoachNoteType(rawValue: typeText),
              let timestamp = document["createdAt"] as? Timestamp else {
            return nil
        }

        self.id = id
        self.coachID = coachID
        self.memberID = memberID
        self.type = type
        self.message = message
        self.createdAt = timestamp.dateValue()

        self.isPublicTip = document["isPublicTip"] as? Bool ?? false
        self.isRead = document["isRead"] as? Bool ?? false

        self.replyMessage = document["replyMessage"] as? String
        self.repliedAt = (document["repliedAt"] as? Timestamp)?.dateValue()
    }

    // MARK: - Convert to Firestore Document

    var document: [String: Any] {

        var data: [String: Any] = [
            "coachID": coachID,
            "memberID": memberID,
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
}
