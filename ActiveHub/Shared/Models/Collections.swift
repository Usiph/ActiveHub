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

    // Collections where every document has a "userID" field. When a member deletes their
    // account, Feature 1 deletes the documents in these collections. Teammates: add yours here.
    static let ownedByUser: [String] = []
}
