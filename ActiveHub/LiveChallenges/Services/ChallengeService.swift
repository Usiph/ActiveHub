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

    // the creator can rename it, change the end date and add more people
    // newMembers: uid -> name for the people added now, they start at 0
    func updateChallenge(_ challenge: Challenge, newMembers: [String: String]) async throws {
        let batch = db.batch()
        batch.updateData([
            "title": challenge.title,
            "endDate": Timestamp(date: challenge.endDate),
            "participantIDs": challenge.participantIDs
        ], forDocument: challengesRef.document(challenge.id))

        for (uid, name) in newMembers {
            batch.setData(["name": name,
                           "days": [String: Double](),
                           "updatedAt": Timestamp(date: .now)],
                          forDocument: scoresRef(challenge.id).document(uid))
        }
        try await batch.commit()
    }

    // takes me out of the challenge and removes my score from the leaderboard
    func leaveChallenge(_ challenge: Challenge) async throws {
        let batch = db.batch()
        batch.updateData(["participantIDs": FieldValue.arrayRemove([currentUserID])],
                         forDocument: challengesRef.document(challenge.id))
        batch.deleteDocument(scoresRef(challenge.id).document(currentUserID))
        try await batch.commit()
    }

    // only the creator can delete: removes the scores and the chat first, then the challenge
    // Firestore doesn't delete the sub collections by itself, so we do it here
    func deleteChallenge(_ challenge: Challenge) async throws {
        let challengeRef = challengesRef.document(challenge.id)
        var refs: [DocumentReference] = []
        refs += try await scoresRef(challenge.id).getDocuments().documents.map(\.reference)
        refs += try await messagesRef(challenge.id).getDocuments().documents.map(\.reference)

        // a batch can hold 500 writes at most
        for start in stride(from: 0, to: refs.count, by: 450) {
            let batch = db.batch()
            for ref in refs[start..<min(start + 450, refs.count)] {
                batch.deleteDocument(ref)
            }
            try await batch.commit()
        }
        try await challengeRef.delete()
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

    // called by Feature 6 when today's water, steps or sleep change:
    // updates today's number in every active challenge I'm in
    // the raw number is saved; the daily cap is applied when the scores are counted
    func updateMyScores(dayID: String, water: Double, steps: Int, sleep: Double) async {
        guard isAvailable, let challenges = try? await loadMyChallenges() else { return }

        for challenge in challenges where challenge.status == .active && challenge.includes(dayID: dayID) {
            let value = challenge.metric.value(water: water, steps: steps, sleep: sleep)
            let myScore = scoresRef(challenge.id).document(currentUserID)
            try? await myScore.setData([
                "days": [dayID: value],
                "updatedAt": Timestamp(date: .now)
            ], merge: true)

            if challenge.mode == .firstToTarget {
                await checkIfReachedTarget(challenge, scoreRef: myScore)
            }
        }
    }

    // "First to" challenges: the first person over the target wins and the challenge ends
    private func checkIfReachedTarget(_ challenge: Challenge, scoreRef: DocumentReference) async {
        guard challenge.target > 0,
              let data = try? await scoreRef.getDocument().data(),
              let score = ChallengeScore(id: currentUserID, document: data),
              score.reachedAt == nil,
              score.total(in: challenge) >= challenge.target else { return }

        try? await scoreRef.setData(["reachedAt": Timestamp(date: .now)], merge: true)

        // a transaction, so if two people reach it at the same moment only the first one ends it
        let challengeRef = challengesRef.document(challenge.id)
        _ = try? await db.runTransaction { (transaction, _) -> Any? in
            guard let snapshot = try? transaction.getDocument(challengeRef),
                  snapshot.data()?["finishedAt"] == nil else { return nil }
            transaction.updateData(["finishedAt": Timestamp(date: .now),
                                    "winnerID": self.currentUserID], forDocument: challengeRef)
            return nil
        }
    }

    // MARK: - Stats for Achievements (Feature 5)

    // Feature 5 reads users/uid/challengeStats/summary (fields "joined" and "wins")
    // for the Team player and Challenge winner badges, so this keeps it up to date
    // the numbers never go down, so leaving or deleting a challenge doesn't take a badge away
    func saveMyStats(challenges: [Challenge]) async {
        guard isAvailable else { return }
        let statsRef = db.collection(Collections.users).document(currentUserID)
            .collection("challengeStats").document("summary")

        var wins = 0
        for challenge in challenges where challenge.status == .finished {
            if challenge.mode == .firstToTarget, challenge.finishedAt != nil {
                // the transaction already saved who got there first
                if (try? await challengesRef.document(challenge.id).getDocument().data()?["winnerID"] as? String) == currentUserID {
                    wins += 1
                }
                continue
            }
            // the other modes: work out the winner the same way as the results screen
            guard let documents = try? await scoresRef(challenge.id).getDocuments().documents else { continue }
            let board = LeaderboardViewModel(challenge: challenge)
            board.scores = documents.compactMap { ChallengeScore(id: $0.documentID, document: $0.data()) }
            if board.winners.contains(where: { $0.isMe }) { wins += 1 }
        }

        let saved = try? await statsRef.getDocument().data()
        let oldJoined = (saved?["joined"] as? NSNumber)?.intValue ?? 0
        let oldWins = (saved?["wins"] as? NSNumber)?.intValue ?? 0
        do {
            try await statsRef.setData([
                "joined": max(oldJoined, challenges.count),
                "wins": max(oldWins, wins),
                "updatedAt": Timestamp(date: .now)
            ], merge: true)
        } catch {
            print("Challenge stats error:", error.localizedDescription)
        }
    }

    // MARK: - Log from the challenge

    // adds water (litres) or steps, or sets sleep (hours), for today in Wellness Goals (Feature 6),
    // then updates my score in every active challenge. Returns today's new total.
    func logToday(metric: ChallengeMetric, amount: Double) async throws -> Double {
        let wellness = WellnessService()
        var day: DailyWellness
        if let today = try await wellness.loadToday() {
            day = today
        } else {
            // nothing saved today yet: start at 0 and keep the last weight, same as Feature 6
            let lastDay = try await wellness.loadLatestDay()
            let profileWeight = try? await wellness.loadProfile()?.weightKg
            let weight = lastDay?.currentWeightKg ?? profileWeight ?? 0
            day = DailyWellness(waterLitres: 0, sleepHours: 0, steps: 0,
                                currentWeightKg: weight,
                                startWeightKg: lastDay?.startWeightKg ?? weight)
        }

        // water and steps are added, sleep is set (it's one number for the night)
        switch metric {
        case .water: day.waterLitres = min(day.waterLitres + amount, 8)
        case .steps: day.steps = min(day.steps + Int(amount), 100_000)
        case .sleep: day.sleepHours = min(max(amount, 0), 16)
        }

        try await wellness.saveToday(day)
        await updateMyScores(dayID: wellness.dayID(for: .now),
                             water: day.waterLitres, steps: day.steps, sleep: day.sleepHours)
        return metric.value(water: day.waterLitres, steps: day.steps, sleep: day.sleepHours)
    }

    // what I logged today, to show on the log sheet
    func todayValue(metric: ChallengeMetric) async -> Double {
        guard let today = try? await WellnessService().loadToday() else { return 0 }
        return metric.value(water: today.waterLitres, steps: today.steps, sleep: today.sleepHours)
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

    // only the newest message, for the unread dot on the leaderboard
    func listenToLatestMessage(challengeID: String,
                               onChange: @escaping (ChatMessage?) -> Void) -> ListenerRegistration {
        messagesRef(challengeID)
            .order(by: "sentAt", descending: true)
            .limit(to: 1)
            .addSnapshotListener { snapshot, _ in
                let latest = snapshot?.documents.first.flatMap {
                    ChatMessage(id: $0.documentID, document: $0.data())
                }
                onChange(latest)
            }
    }

    // the newest message once, for the unread dot on the challenges list
    func latestMessage(challengeID: String) async -> ChatMessage? {
        guard let document = try? await messagesRef(challengeID)
            .order(by: "sentAt", descending: true)
            .limit(to: 1)
            .getDocuments().documents.first else { return nil }
        return ChatMessage(id: document.documentID, document: document.data())
    }

    func sendMessage(_ text: String, name: String, challengeID: String) async throws {
        let document = messagesRef(challengeID).document()
        let message = ChatMessage(id: document.documentID, senderID: currentUserID,
                                  senderName: name, text: text, sentAt: .now)
        try await document.setData(message.document)
    }

    // MARK: - People

    // my accepted friends from Community Friends (Feature 8)
    func loadFriends() async throws -> [AppUser] {
        try await CommunityService.shared.fetchFriends()
            .filter { !$0.name.trimmingCharacters(in: .whitespaces).isEmpty }
            .map { AppUser(id: $0.id, email: "", name: $0.name, role: .member) }
    }

    func myName() async -> String {
        (try? await UserService.loadUser(id: currentUserID))?.name ?? "Me"
    }
}
