//
//  AchievementServices.swift
//  ActiveHub
//
//  Created by BP-36-215-01 on 14/12/2026.
//

import Foundation
import FirebaseFirestore

// Reads the member's points, streaks and badges from users/{uid}/achievements/summary.
// Screens never call Firestore directly.
enum AchievementService {

    private static var db: Firestore { Firestore.firestore() }

    // A member with no document yet starts at zero
    static func load(userID: String) async throws -> AchievementState {
        let snapshot = try await db.collection(Collections.users).document(userID)
            .collection(Collections.achievements).document("summary").getDocument()

        var state = AchievementState()
        guard let data = snapshot.data() else { return state }

        state.points = data["points"] as? Int ?? 0
        state.currentStreak = data["currentStreak"] as? Int ?? 0
        state.longestStreak = data["longestStreak"] as? Int ?? 0
        state.earnedBadgeIDs = data["earnedBadgeIDs"] as? [String] ?? []
        return state
    }
}
