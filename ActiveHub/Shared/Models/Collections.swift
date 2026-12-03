//
//  Collections.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 03/12/2026.
//

import Foundation

// Firestore collection names for Feature 1 and Feature 5 (Ahmed). Teammates you need to add your own
// names for their features in their own files.
enum Collections {
    static let users = "users"                          // users/uid: account, profile, targets, privacy
    static let coachApplications = "coachApplications"  // coachApplications/uid: coach sign-up form
    static let achievements = "achievements"            // users/uid/achievements: points, streak, badges
}
