//
//  Collections.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 03/12/2026.
//

import Foundation


enum Collections {
    static let users = "users"                          // users/{uid}: account, profile, targets, privacy, reminders
    static let coachApplications = "coachApplications"  // coachApplications/{uid}: coach sign-up form
    static let achievements = "achievements"            // users/{uid}/achievements: points, streak, badges
    static let foodEntries = "foodEntries"              // foodEntries/{id}: one food in a member's diary (Feature 4)
    static let savedFoods = "savedFoods"                // savedFoods/{id}: a member's "My foods" (Feature 4)
    static let foods = "foods"                          // foods/{id}: the food list the admin manages (Features 4 and 10)

    // Collections where every document has a "userID" field. When a member deletes their
    // account, Feature 1 deletes the documents in these collections. Teammates: add yours here.
    static let ownedByUser: [String] = [foodEntries, savedFoods]
}
