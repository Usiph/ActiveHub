import Foundation
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore

// Firestore names for Feature 7
// challenges/{id}                  -> the challenge (title, metric, dates, who is in it)
// challenges/{id}/scores/{uid}     -> each person's score, one number per day
// challenges/{id}/messages/{auto}  -> the challenge chat
enum ChallengeCollections {
    static let challenges = "challenges"
    static let scores = "scores"
    static let messages = "messages"
}

// talks to Firestore for the challenges, so the view models don't need to know how it's saved
final class ChallengeService {

    private var db: Firestore { Firestore.firestore() }

    // false in Xcode previews, so they keep the sample data
    var isAvailable: Bool {
        let isPreview = ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
        return FirebaseApp.app() != nil && !isPreview && Auth.auth().currentUser != nil
    }

    var currentUserID: String {
        Auth.auth().currentUser?.uid ?? "me"
    }

    private var challengesRef: CollectionReference {
        db.collection(ChallengeCollections.challenges)
    }

    private func scoresRef(_ challengeID: String) -> CollectionReference {
        challengesRef.document(challengeID).collection(ChallengeCollections.scores)
    }

    // MARK: - Challenges

    // every challenge I'm in
    func loadMyChallenges() async throws -> [Challenge] {
        let snapshot = try await challengesRef
            .whereField("participantIDs", arrayContains: currentUserID)
            .getDocuments()
        return snapshot.documents.compactMap { Challenge(id: $0.documentID, document: $0.data()) }
    }

    // saves the challenge and gives everyone a score of 0, so they all show on the leaderboard
    // myToday: what I already logged today, so it counts straight away if the challenge starts today
    func createChallenge(_ challenge: Challenge, names: [String: String],
                         myToday: (dayID: String, value: Double)? = nil) async throws {
        let document = challengesRef.document()
        try await document.setData(challenge.document)

        let batch = db.batch()
        for uid in challenge.participantIDs {
            var days: [String: Double] = [:]
            if uid == currentUserID, let myToday, challenge.includes(dayID: myToday.dayID) {
                days[myToday.dayID] = myToday.value
            }
            batch.setData(["name": names[uid] ?? "Member",
                           "days": days,
                           "updatedAt": Timestamp(date: .now)],
                          forDocument: scoresRef(document.documentID).document(uid))
        }
        try await batch.commit()
    }

    // MARK: - Live leaderboard

    // calls onChange every time anyone's score changes, until the listener is removed
    func listenToScores(challengeID: String,
                        onChange: @escaping ([ChallengeScore]) -> Void) -> ListenerRegistration {
        scoresRef(challengeID).addSnapshotListener { snapshot, _ in
            let scores = snapshot?.documents.compactMap {
                ChallengeScore(id: $0.documentID, document: $0.data())
            } ?? []
            onChange(scores)
        }
    }

    // called by Feature 6 when today's water or steps change:
    // updates today's number in every active challenge I'm in
    func updateMyScores(dayID: String, water: Double, steps: Int) async {
        guard isAvailable, let challenges = try? await loadMyChallenges() else { return }

        for challenge in challenges where challenge.status == .active && challenge.includes(dayID: dayID) {
            let value = challenge.metric == .water ? water : Double(steps)
            try? await scoresRef(challenge.id).document(currentUserID).setData([
                "days": [dayID: value],
                "updatedAt": Timestamp(date: .now)
            ], merge: true)
        }
    }

    // MARK: - Chat

    private func messagesRef(_ challengeID: String) -> CollectionReference {
        challengesRef.document(challengeID).collection(ChallengeCollections.messages)
    }

    // the last 100 messages, oldest first, and again every time someone sends one
    func listenToMessages(challengeID: String,
                          onChange: @escaping ([ChatMessage]) -> Void) -> ListenerRegistration {
        messagesRef(challengeID)
            .order(by: "sentAt", descending: false)
            .limit(toLast: 100)
            .addSnapshotListener { snapshot, _ in
                let messages = snapshot?.documents.compactMap {
                    ChatMessage(id: $0.documentID, document: $0.data())
                } ?? []
                onChange(messages)
            }
    }

    func sendMessage(_ text: String, name: String, challengeID: String) async throws {
        let document = messagesRef(challengeID).document()
        let message = ChatMessage(id: document.documentID, senderID: currentUserID,
                                  senderName: name, text: text, sentAt: .now)
        try await document.setData(message.document)
    }

    // MARK: - People

    // members who chose to show up in group lists (privacy setting from Feature 1)
    func loadMembers() async throws -> [AppUser] {
        let snapshot = try await db.collection(Collections.users)
            .whereField("role", isEqualTo: UserRole.member.rawValue)
            .whereField("showInGroupLists", isEqualTo: true)
            .getDocuments()
        return snapshot.documents
            .compactMap { AppUser(id: $0.documentID, document: $0.data()) }
            // leave out me, and test accounts with no name
            .filter { $0.id != currentUserID && !$0.name.trimmingCharacters(in: .whitespaces).isEmpty }
            .sorted { $0.name < $1.name }
    }

    func myName() async -> String {
        (try? await UserService.loadUser(id: currentUserID))?.name ?? "Me"
    }
}
