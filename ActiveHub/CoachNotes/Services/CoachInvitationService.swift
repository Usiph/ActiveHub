
import Foundation
import FirebaseCore
import FirebaseFirestore

// MARK: - Coach Invitation Service

final class CoachInvitationService {

    private let db = Firestore.firestore()

    private let collection = "coachInvitations"

    // MARK: - Collection Reference

    private var invitationsCollection: CollectionReference {
        db.collection(collection)
    }

    // MARK: - Send Invitation

    func sendInvitation(_ invitation: CoachInvitation) async throws {
        let document = invitationsCollection.document(invitation.id)
        try await document.setData(invitation.document)
    }

    // MARK: - Get Coach Invitations

    func getCoachInvitations(for coachID: String) async throws -> [CoachInvitation] {
        let snapshot = try await invitationsCollection
            .whereField("coachID", isEqualTo: coachID)
            .getDocuments()

        return snapshot.documents.compactMap { document in
            CoachInvitation(
                id: document.documentID,
                document: document.data()
            )
        }
    }

    // MARK: - Get Member Invitations

    func getMemberInvitations(for memberID: String) async throws -> [CoachInvitation] {
        let snapshot = try await invitationsCollection
            .whereField("memberID", isEqualTo: memberID)
            .getDocuments()

        return snapshot.documents.compactMap { document in
            CoachInvitation(
                id: document.documentID,
                document: document.data()
            )
        }
    }

    // MARK: - Update Invitation Status

    func updateStatus(_ invitation: CoachInvitation,
                      status: CoachInvitationStatus) async throws {
        let document = invitationsCollection.document(invitation.id)

        try await document.updateData([
            "status": status.rawValue
        ])
    }

}
