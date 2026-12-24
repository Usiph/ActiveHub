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
    private let tracker: AchievementTracker

    init(tracker: AchievementTracker = .shared) {
        self.tracker = tracker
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
