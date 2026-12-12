
import Foundation
import Observation
import FirebaseAuth

@Observable
final class CoachNotesViewModel {

    private let service = CoachNotesService()

    // MARK: - Data

    var notes: [CoachNote] = []
    var isLoading = false
    var errorMessage: String?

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

    func loadNotes(for memberID: String) async {
        isLoading = true
        errorMessage = nil

        do {
            notes = try await service.getNotes(for: memberID)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    // MARK: - Actions

    func addNote(memberID: String,
                 memberName: String,
                 type: CoachNoteType,
                 message: String,
                 isPublicTip: Bool) {

        let note = CoachNote(
            coachID: Auth.auth().currentUser?.uid ?? "demo-user",
            memberID: memberID,
            memberName: memberName,
            type: type,
            message: message,
            isPublicTip: isPublicTip,
            isRead: false,
            createdAt: Date()
        )

        Task {
            do {
                try await service.addNote(note)
                notes.append(note)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    func markAsRead(_ note: CoachNote) {
        guard let index = notes.firstIndex(where: { $0.id == note.id }) else {
            return
        }

        var updatedNote = note
        updatedNote.isRead = true
        notes[index] = updatedNote

        Task {
            do {
                try await service.updateNote(updatedNote)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    func addReply(_ reply: String, to note: CoachNote) {
        guard let index = notes.firstIndex(where: { $0.id == note.id }) else {
            return
        }

        var updatedNote = note
        updatedNote.replyMessage = reply
        updatedNote.repliedAt = Date()
        notes[index] = updatedNote

        Task {
            do {
                try await service.updateNote(updatedNote)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    func delete(_ note: CoachNote) {
        Task {
            do {
                try await service.deleteNote(note)
                notes.removeAll { $0.id == note.id }
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
