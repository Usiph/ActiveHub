
import Foundation
import Observation
import FirebaseAuth

@Observable
final class CoachNotesViewModel {
    private let service = CoachNotesService()

    var notes: [CoachNote] = []
    var isLoading = false
    var isSaving = false
    var errorMessage: String?

    var clients: [String] {
        Array(Set(notes.map { $0.memberID }))
    }

    var totalClients: Int {
        clients.count
    }

    var unreadNotes: Int {
        notes.filter { !$0.isRead }.count
    }

    func notes(for memberID: String) -> [CoachNote] {
        notes.filter { $0.memberID == memberID }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func loadNotes(for coachID: String) async {
        isLoading = true
        errorMessage = nil

        do {
            notes = try await service.getNotes(forCoach: coachID)
                .sorted { $0.createdAt > $1.createdAt }
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    @discardableResult
    func addNote(
        memberID: String,
        memberName: String,
        type: CoachNoteType,
        message: String,
        isPublicTip: Bool
    ) async -> Bool {
        guard let coachID = Auth.auth().currentUser?.uid else {
            errorMessage = "You must be signed in to create a note."
            return false
        }

        let note = CoachNote(
            coachID: coachID,
            memberID: memberID,
            memberName: memberName,
            type: type,
            message: message,
            isPublicTip: isPublicTip,
            isRead: false,
            createdAt: Date()
        )

        isSaving = true
        errorMessage = nil

        do {
            try await service.addNote(note)
            notes.insert(note, at: 0)
            isSaving = false
            return true
        } catch {
            errorMessage = error.localizedDescription
            isSaving = false
            return false
        }
    }

    func editNote(_ updatedNote: CoachNote) async -> Bool {
        guard let index = notes.firstIndex(where: { $0.id == updatedNote.id }) else {
            return false
        }

        isSaving = true
        errorMessage = nil

        do {
            try await service.updateNote(updatedNote)
            notes[index] = updatedNote
            isSaving = false
            return true
        } catch {
            errorMessage = error.localizedDescription
            isSaving = false
            return false
        }
    }

    func markAsRead(_ note: CoachNote) {
        guard let index = notes.firstIndex(where: { $0.id == note.id }) else {
            return
        }

        var updatedNote = note
        updatedNote.isRead = true

        Task {
            do {
                try await service.updateNote(updatedNote)
                notes[index] = updatedNote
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

        Task {
            do {
                try await service.updateNote(updatedNote)
                notes[index] = updatedNote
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
