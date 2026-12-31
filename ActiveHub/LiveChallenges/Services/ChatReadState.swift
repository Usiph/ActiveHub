import Foundation

// when I last opened each challenge chat, kept on the phone (UserDefaults)
// a message from someone else after that time means the chat has something new
enum ChatReadState {

    private static let key = "chatLastRead"

    static func lastRead(_ challengeID: String) -> Date? {
        let saved = UserDefaults.standard.dictionary(forKey: key) as? [String: Double] ?? [:]
        return saved[challengeID].map { Date(timeIntervalSince1970: $0) }
    }

    static func markRead(_ challengeID: String, at date: Date = .now) {
        var saved = UserDefaults.standard.dictionary(forKey: key) as? [String: Double] ?? [:]
        saved[challengeID] = date.timeIntervalSince1970
        UserDefaults.standard.set(saved, forKey: key)
    }

    // new if someone else sent it after I last opened the chat (never opened counts as new)
    static func isUnread(_ message: ChatMessage?, challengeID: String, myID: String) -> Bool {
        guard let message, message.senderID != myID else { return false }
        guard let read = lastRead(challengeID) else { return true }
        return message.sentAt > read
    }
}
