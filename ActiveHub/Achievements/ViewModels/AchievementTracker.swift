//
//  AchievementTracker.swift
//  ActiveHub
//
//  Created by BP-36-215-01 on 24/12/2026.
//

import Foundation
import Observation
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore

@MainActor
@Observable
final class AchievementTracker {

    // One tracker for the whole app, so every screen shows the same numbers
    static let shared = AchievementTracker()

    // The latest answer
    private(set) var result = AchievementResult()
    private(set) var isLoading = false
    private(set) var hasLoaded = false
    private(set) var errorMessage: String?

    private var userID: String?
    private var listeners: [ListenerRegistration] = []
    private var pendingWork: Task<Void, Never>?
    private var isCalculating = false
    private var needsAnotherRound = false

    // previewResult is only for Xcode previews
    init(previewResult: AchievementResult? = nil) {
        if let previewResult {
            result = previewResult
            hasLoaded = true
        }
    }

    static var sample: AchievementTracker {
        AchievementTracker(previewResult: .sample)
    }

    // Start and stop

    // Safe to call many times. It starts once for each signed-in member.
    func start() {
        guard FirebaseApp.app() != nil,
              let uid = Auth.auth().currentUser?.uid,
              uid != userID else { return }

        stop()
        userID = uid

        let db = Firestore.firestore()
        let user = db.collection(Collections.users).document(uid)
        // Feature 3, Feature 6, Feature 4 (foodEntries), Feature 8 (friends and groups) logs.
        // Any change runs the calculation again.
        let sources: [Query] = [
            user.collection("workoutSessions"),
            user.collection("wellnessDays"),
            user.collection("weights"),
            db.collection(Collections.foodEntries).whereField("userID", isEqualTo: uid),
            db.collection(Collections.friendships).whereField("userIds", arrayContains: uid),
            db.collection(Collections.groups).whereField("memberIds", arrayContains: uid)
        ]
        for source in sources {
            listeners.append(source.addSnapshotListener { [weak self] _, _ in
                Task { @MainActor in self?.scheduleCalculation() }
            })
        }
        let singles: [DocumentReference] = [
            user,
            user.collection("wellness").document("goals"),
            user.collection("challengeStats").document("summary")
        ]
        for source in singles {
            listeners.append(source.addSnapshotListener { [weak self] _, _ in
                Task { @MainActor in self?.scheduleCalculation() }
            })
        }

        scheduleCalculation()
    }

    // Called when the member logs out
    func stop() {
        for listener in listeners { listener.remove() }
        listeners = []
        pendingWork?.cancel()
        pendingWork = nil
        userID = nil
        result = AchievementResult()
        hasLoaded = false
        isLoading = false
        errorMessage = nil
    }

    // For pull to refresh
    func refresh() async {
        pendingWork?.cancel()
        await calculate()
    }

    // Calculating

    // Several logs can change together (the first snapshots of all sources arrive at once),
    // so wait a moment and calculate only once
    private func scheduleCalculation() {
        pendingWork?.cancel()
        pendingWork = Task {
            try? await Task.sleep(for: .milliseconds(800))
            if Task.isCancelled { return }
            await calculate()
        }
    }

    private func calculate() async {
        if isCalculating {
            needsAnotherRound = true
            return
        }
        isCalculating = true
        repeat {
            needsAnotherRound = false
            await calculateOnce()
        } while needsAnotherRound
        isCalculating = false
    }

    private func calculateOnce() async {
        guard let uid = userID else { return }
        isLoading = true
        defer { isLoading = false }

        let saved: SavedAchievements
        let newResult: AchievementResult
        do {
            saved = try await AchievementService.loadSaved(userID: uid)
            let activity = try await AchievementService.loadActivity(userID: uid)
            newResult = AchievementCalculator.calculate(activity: activity, savedDates: saved.earned)
        } catch {
            // Keep what is on screen. A bad connection must not show zero points.
            errorMessage = "We could not update your achievements. Pull down to try again."
            return
        }

        // The member may have logged out while we were reading
        guard uid == userID else { return }
        result = newResult
        hasLoaded = true
        errorMessage = nil

        guard AchievementService.hasChanged(newResult, from: saved) else { return }

        do {
            try await AchievementService.save(newResult, userID: uid)
        } catch {
            // The numbers are on screen. Without a saved copy we do not create notifications,
            // so nothing is announced twice.
            return
        }

        let newBadges = Badge.all.filter { newResult.earned[$0.id] != nil && saved.earned[$0.id] == nil }
        let newLevel: Level? = newResult.level.minPoints > saved.level.minPoints ? newResult.level : nil
        if !newBadges.isEmpty || newLevel != nil {
            await AchievementService.notify(userID: uid, newBadges: newBadges, newLevel: newLevel)
        }
    }
}
