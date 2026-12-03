//
//  AppUser.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 03/12/2026.
//

import Foundation
import FirebaseFirestore

// One user document: users/uid in Firestore
struct AppUser: Identifiable {
    let id: String // Firebase Auth uid
    var email: String
    var name: String
    var role: UserRole
    var accountStatus: AccountStatus
    var coachStatus: CoachStatus
    var createdAt: Date

    // Profile (members)
    var dateOfBirth: Date?
    var heightCm: Double
    var weightKg: Double
    var goalWeightKg: Double
    var goal: FitnessGoal
    var activityLevel: ActivityLevel
    var photoURL: String?

    // Daily targets
    var calorieTarget: Int
    var proteinTarget: Int
    var carbsTarget: Int
    var fatTarget: Int

    // Privacy choices (all off by default)
    var shareWithFriends: Bool
    var shareWithCoach: Bool
    var remindersAllowed: Bool

    // Build an AppUser from a Firestore documents data dictionary
    init?(id: String, document: [String: Any]) {
        guard let email = document["email"] as? String,
              let name = document["name"] as? String,
              let roleText = document["role"] as? String,
              let role = UserRole(rawValue: roleText),
              let timestamp = document["createdAt"] as? Timestamp else {
            return nil
        }
        self.id = id
        self.email = email
        self.name = name
        self.role = role
        self.createdAt = timestamp.dateValue()
        self.accountStatus = AccountStatus(rawValue: document["accountStatus"] as? String ?? "") ?? .active
        self.coachStatus = CoachStatus(rawValue: document["coachStatus"] as? String ?? "") ?? .none

        self.dateOfBirth = (document["dateOfBirth"] as? Timestamp)?.dateValue()
        self.heightCm = document["heightCm"] as? Double ?? 0
        self.weightKg = document["weightKg"] as? Double ?? 0
        self.goalWeightKg = document["goalWeightKg"] as? Double ?? 0
        self.goal = FitnessGoal(rawValue: document["goal"] as? String ?? "") ?? .maintain
        self.activityLevel = ActivityLevel(rawValue: document["activityLevel"] as? String ?? "") ?? .moderate
        self.photoURL = document["photoURL"] as? String

        self.calorieTarget = document["calorieTarget"] as? Int ?? 0
        self.proteinTarget = document["proteinTarget"] as? Int ?? 0
        self.carbsTarget = document["carbsTarget"] as? Int ?? 0
        self.fatTarget = document["fatTarget"] as? Int ?? 0

        self.shareWithFriends = document["shareWithFriends"] as? Bool ?? false
        self.shareWithCoach = document["shareWithCoach"] as? Bool ?? false
        self.remindersAllowed = document["remindersAllowed"] as? Bool ?? false
    }

    // Plain init, used for sign up and for previews
    init(id: String, email: String, name: String, role: UserRole) {
        self.id = id
        self.email = email
        self.name = name
        self.role = role
        self.accountStatus = .active
        self.coachStatus = .none
        self.createdAt = Date()
        self.dateOfBirth = nil
        self.heightCm = 0
        self.weightKg = 0
        self.goalWeightKg = 0
        self.goal = .maintain
        self.activityLevel = .moderate
        self.photoURL = nil
        self.calorieTarget = 0
        self.proteinTarget = 0
        self.carbsTarget = 0
        self.fatTarget = 0
        self.shareWithFriends = false
        self.shareWithCoach = false
        self.remindersAllowed = false
    }

    // The dictionary saved to Firestore with setData
    var document: [String: Any] {
        var data: [String: Any] = [
            "email": email,
            "name": name,
            "role": role.rawValue,
            "accountStatus": accountStatus.rawValue,
            "coachStatus": coachStatus.rawValue,
            "createdAt": Timestamp(date: createdAt),
            "heightCm": heightCm,
            "weightKg": weightKg,
            "goalWeightKg": goalWeightKg,
            "goal": goal.rawValue,
            "activityLevel": activityLevel.rawValue,
            "calorieTarget": calorieTarget,
            "proteinTarget": proteinTarget,
            "carbsTarget": carbsTarget,
            "fatTarget": fatTarget,
            "shareWithFriends": shareWithFriends,
            "shareWithCoach": shareWithCoach,
            "remindersAllowed": remindersAllowed
        ]
        if let dateOfBirth { data["dateOfBirth"] = Timestamp(date: dateOfBirth) }
        if let photoURL { data["photoURL"] = photoURL }
        return data
    }

    // Age in whole years, worked out from the date of birth
    var age: Int {
        guard let dateOfBirth else { return 0 }
        return Calendar.current.dateComponents([.year], from: dateOfBirth, to: Date()).year ?? 0
    }
}

