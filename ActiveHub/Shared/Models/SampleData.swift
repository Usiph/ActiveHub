//
//  SampleData.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 03/12/2026.
//
import Foundation

// Sample values for #Preview
enum SampleData {
    static let member = AppUser(id: "preview-member", email: "sara@example.com", name: "Sara Ahmed", role: .member)
    static let coach = AppUser(id: "preview-coach", email: "coach@example.com", name: "Coach Omar", role: .coach)
    static let admin = AppUser(id: "preview-admin", email: "admin@example.com", name: "Admin", role: .admin)

    // Feature 5 preview a member with some points and two badges
    static let achievements = AchievementState(points: 140, currentStreak: 5, longestStreak: 9,
                                               earnedBadgeIDs: ["firstWorkout", "goalSetter"])
}


