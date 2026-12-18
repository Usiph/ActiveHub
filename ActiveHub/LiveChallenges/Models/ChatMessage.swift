import Foundation
import FirebaseFirestore

// one message in a challenge chat, saved in challenges/{id}/messages
struct ChatMessage: Identifiable, Equatable {
    var id: String
    var senderID: String
    var senderName: String
    var text: String
    var sentAt: Date
}

// MARK: - Firestore

extension ChatMessage {
    var document: [String: Any] {
        [
            "senderID": senderID,
            "senderName": senderName,
            "text": text,
            "sentAt": Timestamp(date: sentAt)
        ]
    }

    init?(id: String, document: [String: Any]) {
        guard let sender = document["senderID"] as? String,
              let text = document["text"] as? String else {
            return nil
        }
        self.init(id: id,
                  senderID: sender,
                  senderName: document["senderName"] as? String ?? "Member",
                  text: text,
                  sentAt: (document["sentAt"] as? Timestamp)?.dateValue() ?? .now)
    }
}

// MARK: - Sample data

extension ChatMessage {
    static let samples: [ChatMessage] = [
        ChatMessage(id: "1", senderID: "a", senderName: "Ahmed",
                    text: "Let's go! Who's drinking the most today?", sentAt: .now.addingTimeInterval(-3_600)),
        ChatMessage(id: "2", senderID: "me", senderName: "Hussain",
                    text: "Already at 2 L", sentAt: .now.addingTimeInterval(-3_000)),
        ChatMessage(id: "3", senderID: "b", senderName: "Saud",
                    text: "Not fair, I just woke up", sentAt: .now.addingTimeInterval(-2_400)),
        ChatMessage(id: "4", senderID: "me", senderName: "Hussain",
                    text: "Catch up then!", sentAt: .now.addingTimeInterval(-600))
    ]
}
