import Foundation
import Observation
import FirebaseFirestore

@Observable
final class ChallengeChatViewModel {

    // messages from the same day go under one date heading
    struct DayGroup: Identifiable {
        let day: Date
        let messages: [ChatMessage]
        var id: Date { day }
    }

    private let service = ChallengeService()
    private var listener: ListenerRegistration?
    private var myName = "Me"

    let challenge: Challenge
    var messages: [ChatMessage] = ChatMessage.samples
    var draft = ""
    var isSending = false
    var errorMessage: String?

    static let maxLength = 500

    init(challenge: Challenge) {
        self.challenge = challenge
        // samples are for previews only
        if service.isAvailable { messages = [] }
    }

    var myID: String { service.currentUserID }

    // you can still read a finished challenge's chat, but not write
    var canChat: Bool { challenge.status != .finished }

    var trimmedDraft: String {
        draft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var canSend: Bool {
        canChat && !isSending && !trimmedDraft.isEmpty && trimmedDraft.count <= Self.maxLength
    }

    // shows how many letters are left once you get close to the limit
    var countText: String? {
        draft.count > Self.maxLength - 50 ? "\(Self.maxLength - draft.count)" : nil
    }

    var groups: [DayGroup] {
        let calendar = Calendar.current
        let byDay = Dictionary(grouping: messages) { calendar.startOfDay(for: $0.sentAt) }
        return byDay.keys.sorted().map { DayGroup(day: $0, messages: byDay[$0] ?? []) }
    }

    func dayTitle(_ day: Date) -> String {
        if Calendar.current.isDateInToday(day) { return "Today" }
        if Calendar.current.isDateInYesterday(day) { return "Yesterday" }
        return day.formatted(.dateTime.weekday(.wide).day().month(.abbreviated))
    }

    // show the name only above the first message in a row from the same person
    func showsName(_ message: ChatMessage, in group: [ChatMessage]) -> Bool {
        guard message.senderID != myID,
              let index = group.firstIndex(of: message) else { return false }
        return index == 0 || group[index - 1].senderID != message.senderID
    }

    // MARK: - Live updates

    func startListening() {
        guard service.isAvailable, listener == nil else { return }
        Task { myName = await service.myName() }
        ChatReadState.markRead(challenge.id)
        listener = service.listenToMessages(challengeID: challenge.id) { [weak self] messages in
            guard let self else { return }
            self.messages = messages
            // the chat is open, so whatever just came in is already seen
            ChatReadState.markRead(self.challenge.id)
        }
    }

    func stopListening() {
        listener?.remove()
        listener = nil
        ChatReadState.markRead(challenge.id)
    }

    // MARK: - Send

    func send() async {
        guard canSend else { return }
        let text = trimmedDraft
        draft = ""

        // in previews there is no Firebase, so just add it to the list
        guard service.isAvailable else {
            messages.append(ChatMessage(id: UUID().uuidString, senderID: myID,
                                        senderName: myName, text: text, sentAt: .now))
            return
        }

        isSending = true
        defer { isSending = false }
        // the name loads when the chat opens; if I send very fast it may not be there yet
        if myName == "Me" {
            myName = await service.myName()
        }
        do {
            try await service.sendMessage(text, name: myName, challengeID: challenge.id)
        } catch {
            draft = text   // give the text back so it isn't lost
            errorMessage = "Couldn't send your message. Check your connection."
        }
    }
}
