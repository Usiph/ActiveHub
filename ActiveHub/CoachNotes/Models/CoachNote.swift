
import Foundation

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

    var id: UUID = UUID()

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
}
