
import Foundation
import FirebaseFirestore

// MARK: - Coach Invitation Status

enum CoachInvitationStatus: String, CaseIterable, Identifiable {
    case pending
    case accepted
    case declined

    var id: String {
        rawValue
    }

    var title: String {
        rawValue.capitalized
    }
}

// MARK: - Coach Invitation Model

struct CoachInvitation: Identifiable {

    var id: String

    // Coach and member information
    var coachID: String
    var coachName: String
    var memberID: String
    var memberName: String

    // Invitation information
    var message: String
    var status: CoachInvitationStatus
    var createdAt: Date

    init(id: String = UUID().uuidString,
         coachID: String,
         coachName: String,
         memberID: String,
         memberName: String,
         message: String,
         status: CoachInvitationStatus,
         createdAt: Date) {
        self.id = id
        self.coachID = coachID
        self.coachName = coachName
        self.memberID = memberID
        self.memberName = memberName
        self.message = message
        self.status = status
        self.createdAt = createdAt
    }
}

// MARK: - Firestore

extension CoachInvitation {

    var document: [String: Any] {
        [
            "coachID": coachID,
            "coachName": coachName,
            "memberID": memberID,
            "memberName": memberName,
            "message": message,
            "status": status.rawValue,
            "createdAt": Timestamp(date: createdAt)
        ]
    }

    init?(id: String, document: [String: Any]) {
        guard let coachID = document["coachID"] as? String,
              let coachName = document["coachName"] as? String,
              let memberID = document["memberID"] as? String,
              let memberName = document["memberName"] as? String,
              let message = document["message"] as? String,
              let statusText = document["status"] as? String,
              let status = CoachInvitationStatus(rawValue: statusText),
              let timestamp = document["createdAt"] as? Timestamp else {
            return nil
        }

        self.init(
            id: id,
            coachID: coachID,
            coachName: coachName,
            memberID: memberID,
            memberName: memberName,
            message: message,
            status: status,
            createdAt: timestamp.dateValue()
        )
    }
}
