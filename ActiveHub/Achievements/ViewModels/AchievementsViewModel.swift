//
//  AchievementsViewModel.swift
//  ActiveHub
//
//  Created by BP-36-215-01 on 14/12/2026.
//

import Foundation
import Observation

@Observable
final class AchievementsViewModel {
    var state = AchievementState()
    var isLoading = false
    var errorMessage: String?

    var level: Level { state.level }

    // The next level up, or nil at the top
    var nextLevel: Level? {
        Level.allCases.first { $0.minPoints > state.points }
    }

    // 0...1 of the way from this level to the next
    var progress: Double {
        guard let next = nextLevel else { return 1 }
        let span = Double(next.minPoints - level.minPoints)
        return Double(state.points - level.minPoints) / span
    }

    var pointsToNext: Int {
        guard let next = nextLevel else { return 0 }
        return next.minPoints - state.points
    }

    var earnedCount: Int {
        Badge.all.filter { isEarned($0) }.count
    }

    func isEarned(_ badge: Badge) -> Bool {
        state.earnedBadgeIDs.contains(badge.id)
    }

    func load(userID: String) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            state = try await AchievementService.load(userID: userID)
        } catch {
            errorMessage = "We could not load your achievements. Pull down to try again."
        }
    }
}
