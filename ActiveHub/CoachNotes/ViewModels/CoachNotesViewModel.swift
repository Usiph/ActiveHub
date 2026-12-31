import Foundation
import Observation
import FirebaseAuth

@Observable
final class CoachNotesViewModel {
    private let notesService = CoachNotesService()
    private let invitationService = CoachInvitationService()

    var notes: [CoachNote] = []
    var clients: [CommunityMember] = []
    var invitations: [CoachInvitation] = []

    var isLoading = false
    var isSaving = false
    var errorMessage: String?

    var totalClients: Int {
        clients.count
    }

    var unreadNotes: Int {
        notes.filter { !$0.isRead }.count
    }

    var attentionCount: Int {
        notes.filter { $0.type == .warning && !$0.isRead }.count
    }

    func notes(for memberID: String) -> [CoachNote] {
        notes.filter { $0.memberID == memberID }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func loadNotes(for coachID: String) async {
        do {
            notes = try await notesService.getNotes(forCoach: coachID)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadClients() async {
        guard let coachID = Auth.auth().currentUser?.uid else {
            errorMessage = "You must be signed in."
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            clients = try await invitationService.getClients(forCoach: coachID)
            invitations = try await invitationService.getCoachInvitations(for: coachID)
            await loadNotes(for: coachID)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func searchMember(by code: String) async -> CommunityMember? {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        do {
            return try await invitationService.findMember(byUserCode: code)
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    func sendInvitation(to member: CommunityMember, message: String) async -> Bool {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        do {
            try await invitationService.sendInvitation(to: member, message: message)
            await loadClients()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func loadMemberInvitations() async {
        guard let memberID = Auth.auth().currentUser?.uid else { return }

        isLoading = true
        errorMessage = nil

        do {
            invitations = try await invitationService.getMemberInvitations(for: memberID)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func respondToInvitation(
        _ invitation: CoachInvitation,
        accept: Bool
    ) async -> Bool {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        do {
            try await invitationService.updateStatus(
                invitation,
                status: accept ? .accepted : .declined
            )

            invitations.removeAll { $0.id == invitation.id }
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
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

        let cleanMessage = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanMessage.isEmpty else {
            errorMessage = "Enter a message before saving."
            return false
        }

        let note = CoachNote(
            coachID: coachID,
            memberID: memberID,
            memberName: memberName,
            type: type,
            message: cleanMessage,
            isPublicTip: isPublicTip,
            isRead: false,
            createdAt: Date()
        )

        isSaving = true
        errorMessage = nil

        do {
            try await notesService.addNote(note)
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
            try await notesService.updateNote(updatedNote)
            notes[index] = updatedNote
            isSaving = false
            return true
        } catch {
            errorMessage = error.localizedDescription
            isSaving = false
            return false
        }
    }

    func markAsRead(_ note: CoachNote) async {
        guard let index = notes.firstIndex(where: { $0.id == note.id }) else { return }

        var updated = note
        updated.isRead = true

        do {
            try await notesService.updateNote(updated)
            notes[index] = updated
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func addReply(_ reply: String, to note: CoachNote) async {
        guard !reply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              let index = notes.firstIndex(where: { $0.id == note.id }) else {
            return
        }

        var updated = note
        updated.replyMessage = reply.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.repliedAt = Date()
        updated.isRead = true

        do {
            try await notesService.updateNote(updated)
            notes[index] = updated
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func delete(_ note: CoachNote) async {
        do {
            try await notesService.deleteNote(note)
            notes.removeAll { $0.id == note.id }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}