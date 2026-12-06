
import Foundation
import Observation

@Observable
final class CoachNotesViewModel {

    // MARK: - Data (fake data for now, Firebase later)

    var notes: [CoachNote] = [
        CoachNote(
            coachID: "coach1",
            memberID: "member1",
            memberName: "Ahmed",
            type: .tip,
            message: "Try to increase your water intake throughout the day.",
            isPublicTip: true,
            isRead: false,
            createdAt: Date()
        ),
        CoachNote(
            coachID: "coach1",
            memberID: "member2",
            memberName: "Ali",
            type: .note,
            message: "Good progress with your workouts this week.",
            isPublicTip: false,
            isRead: true,
            createdAt: Date()
        ),
        CoachNote(
            coachID: "coach1",
            memberID: "member3",
            memberName: "Omar",
            type: .warning,
            message: "You have missed several scheduled workouts.",
            isPublicTip: false,
            isRead: false,
            createdAt: Date()
        )
    ]

    // MARK: - Clients

    var clients: [String] {
        Array(Set(notes.map { $0.memberID }))
    }

    var totalClients: Int {
        clients.count
    }

    var unreadNotes: Int {
        notes.filter { !$0.isRead }.count
    }

    // MARK: - Notes

    func notes(for memberID: String) -> [CoachNote] {
        notes
            .filter { $0.memberID == memberID }
            .sorted { $0.createdAt > $1.createdAt }
    }

    // MARK: - Actions

    func addNote(memberID: String,
                 memberName: String,
                 type: CoachNoteType,
                 message: String,
                 isPublicTip: Bool) {

        let note = CoachNote(
            coachID: "coach1",
            memberID: memberID,
            memberName: memberName,
            type: type,
            message: message,
            isPublicTip: isPublicTip,
            isRead: false,
            createdAt: Date()
        )

        notes.append(note)
    }

    func markAsRead(_ note: CoachNote) {
        if let index = notes.firstIndex(where: { $0.id == note.id }) {
            notes[index].isRead = true
        }
    }

    func addReply(_ reply: String, to note: CoachNote) {
        if let index = notes.firstIndex(where: { $0.id == note.id }) {
            notes[index].replyMessage = reply
            notes[index].repliedAt = Date()
        }
    }

    func delete(_ note: CoachNote) {
        notes.removeAll { $0.id == note.id }
    }
}
