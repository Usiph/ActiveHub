//
//  AchievementsViewModel.swift
//  ActiveHub
//
//  Created by BP-36-215-01 on 14/12/2026.
//

import Foundation
import Observation

@MainActor
@Observable
final class AchievementsViewModel {
    private let tracker: AchievementTracker

    // `.shared` is main actor-isolated, so it's resolved inside the
    // (main actor) init body rather than as a default argument expression.
    init(tracker: AchievementTracker? = nil) {
        self.tracker = tracker ?? .shared
    }

    var result: AchievementResult { tracker.result }

    // true only while the very first numbers are loading
    var isFirstLoad: Bool { tracker.isLoading && !tracker.hasLoaded }

    var errorMessage: String? { tracker.errorMessage }

    func start() {
        tracker.start()
    }

    func refresh() async {
        tracker.start()
        await tracker.refresh()
    }
}
