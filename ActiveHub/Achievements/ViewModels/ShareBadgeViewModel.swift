//
//  ShareBadgeViewModel.swift
//  ActiveHub
//
//  Created by BP-36-215-01 on 24/12/2026.
//

import Foundation
import Observation

@Observable
final class ShareBadgeViewModel {
    var text: String
    var visibility = "friends"        // "friends" or "onlyMe", the same values the community feed uses
    var isPosting = false
    var errorMessage: String?

    static let maxLength = 500        // a post can have up to 500 characters

    init(badge: Badge) {
        text = "I just earned the \(badge.name) badge on ActiveHub! \(badge.requirement)"
    }

    private var trimmed: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var canPost: Bool {
        !trimmed.isEmpty && trimmed.count <= Self.maxLength && !isPosting
    }

    // true when the post was saved
    func post(userID: String, authorName: String) async -> Bool {
        guard !trimmed.isEmpty else {
            errorMessage = "A post can't be empty."
            return false
        }
        guard trimmed.count <= Self.maxLength else {
            errorMessage = "A post can have up to \(Self.maxLength) characters."
            return false
        }

        isPosting = true
        errorMessage = nil
        defer { isPosting = false }

        do {
            try await AchievementService.postBadge(userID: userID, authorName: authorName,
                                                   text: trimmed, visibility: visibility)
            return true
        } catch {
            errorMessage = "We could not post your badge. Check your connection and try again."
            return false
        }
    }
}
