import Foundation
import FirebaseAuth
import FirebaseFirestore

final class CoachInvitationService {
    private let db = Firestore.firestore()

    private var invitations: CollectionReference {
        db.collection("coachInvitations")
    }

    private var relationships: CollectionReference {
        db.collection("coachClients")
    }

    func findMember(byUserCode code: String) async throws -> CommunityMember? {
        let cleanCode = code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()

        guard !cleanCode.isEmpty else { return nil }

        let snapshot = try await db.collection(Collections.users)
            .whereField("userCode", isEqualTo: cleanCode)
            .whereField("role", isEqualTo: UserRole.member.rawValue)
            .limit(to: 1)
            .getDocuments()

        guard let document = snapshot.documents.first else { return nil }

        return CommunityMember(
            id: document.documentID,
            document: document.data()
        )
    }

    func sendInvitation(to member: CommunityMember, message: String) async throws {
        guard let coachID = Auth.auth().currentUser?.uid else {
            throw NSError(
                domain: "CoachInvitation",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "You must be signed in."]
            )
        }

        guard coachID != member.id else {
            throw NSError(
                domain: "CoachInvitation",
                code: 2,
                userInfo: [NSLocalizedDescriptionKey: "You cannot invite yourself."]
            )
        }

        let existing = try await invitations
            .whereField("coachID", isEqualTo: coachID)
            .whereField("memberID", isEqualTo: member.id)
            .whereField("status", isEqualTo: CoachInvitationStatus.pending.rawValue)
            .getDocuments()

        guard existing.isEmpty else {
            throw NSError(
                domain: "CoachInvitation",
                code: 3,
                userInfo: [NSLocalizedDescriptionKey: "An invitation is already pending."]
            )
        }

        let relationshipID = "\(coachID)_\(member.id)"
        let relationship = try await relationships.document(relationshipID).getDocument()

        guard !relationship.exists else {
            throw NSError(
                domain: "CoachInvitation",
                code: 4,
                userInfo: [NSLocalizedDescriptionKey: "This member is already your client."]
            )
        }

        let coach = try await UserService.loadUser(id: coachID)
        let coachName = coach?.name.isEmpty == false ? coach!.name : "Your Coach"

        let invitation = CoachInvitation(
            coachID: coachID,
            coachName: coachName,
            memberID: member.id,
            memberName: member.name,
            message: message.trimmingCharacters(in: .whitespacesAndNewlines),
            status: .pending,
            createdAt: Date()
        )

        try await invitations.document(invitation.id).setData(invitation.document)
    }

    func getCoachInvitations(for coachID: String) async throws -> [CoachInvitation] {
        let snapshot = try await invitations
            .whereField("coachID", isEqualTo: coachID)
            .getDocuments()

        return snapshot.documents.compactMap {
            CoachInvitation(id: $0.documentID, document: $0.data())
        }
        .sorted { $0.createdAt > $1.createdAt }
    }

    func getMemberInvitations(for memberID: String) async throws -> [CoachInvitation] {
        let snapshot = try await invitations
            .whereField("memberID", isEqualTo: memberID)
            .getDocuments()

        return snapshot.documents.compactMap {
            CoachInvitation(id: $0.documentID, document: $0.data())
        }
        .sorted { $0.createdAt > $1.createdAt }
    }

    func updateStatus(
        _ invitation: CoachInvitation,
        status: CoachInvitationStatus
    ) async throws {
        let invitationRef = invitations.document(invitation.id)

        if status == .accepted {
            let relationshipID = "\(invitation.coachID)_\(invitation.memberID)"
            let relationshipRef = relationships.document(relationshipID)

            let batch = db.batch()

            batch.setData([
                "coachID": invitation.coachID,
                "coachName": invitation.coachName,
                "memberID": invitation.memberID,
                "memberName": invitation.memberName,
                "createdAt": Timestamp(date: Date())
            ], forDocument: relationshipRef)

            batch.updateData([
                "status": status.rawValue
            ], forDocument: invitationRef)

            try await batch.commit()
        } else {
            try await invitationRef.updateData([
                "status": status.rawValue
            ])
        }
    }

    func getClients(forCoach coachID: String) async throws -> [CommunityMember] {
        let snapshot = try await relationships
            .whereField("coachID", isEqualTo: coachID)
            .getDocuments()

        let memberIDs = snapshot.documents.compactMap {
            $0.data()["memberID"] as? String
        }

        return try await CommunityService.shared.fetchMembers(ids: memberIDs)
            .sorted {
                $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
    }
}