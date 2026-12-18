//
//  AppUser.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 03/12/2026.
//

import Foundation
import FirebaseFirestore


struct AppUser: Identifiable {
    let id: String                       // Firebase Auth uid
    var email: String
    var name: String
    var role: UserRole
    var accountStatus: AccountStatus
    var coachStatus: CoachStatus
    var coachRejectionReason: String     // written by the admin when an application is rejected
    var createdAt: Date

    // Set-up progress, so the app knows which screen comes next after login
    var consentAccepted: Bool
    var profileCompleted: Bool
    var targetsConfirmed: Bool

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
    var showInGroupLists: Bool

    // Reminder settings (times are minutes after midnight, weigh-in day is 1 = Sunday ... 7 = Saturday)
    var remindersAllowed: Bool
    var workoutReminders: Bool
    var workoutLeadMinutes: Int
    var waterReminders: Bool
    var waterIntervalHours: Int
    var waterStartMinutes: Int
    var dailyCheckInReminder: Bool
    var checkInMinutes: Int
    var weighInDay: Int

    // Build an AppUser from a Firestore document's data dictionary
    init?(id: String, document: [String: Any]) {
        // Only the name and the role are required. Documents made by hand in the console
        // (test accounts) may have no email or createdAt, so those get a fallback.
        guard let name = document["name"] as? String,
              let roleText = document["role"] as? String,
              let role = UserRole(rawValue: roleText) else {
            return nil
        }
        self.id = id
        self.email = document["email"] as? String ?? ""
        self.name = name
        self.role = role
        self.createdAt = (document["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        let statusText = document["status"] as? String ?? ""
        self.accountStatus = AccountStatus(rawValue: statusText) ?? .active
        // A coach's approval is read from coachStatus. If a document only has the team's
        // "status" field set to approved, pending or rejected, that is used instead.
        let coachText = document["coachStatus"] as? String ?? (role == .coach ? statusText : "")
        self.coachStatus = CoachStatus(rawValue: coachText) ?? .none
        self.coachRejectionReason = document["coachRejectionReason"] as? String ?? ""

        self.consentAccepted = document["consentAccepted"] as? Bool ?? false
        self.profileCompleted = document["profileCompleted"] as? Bool ?? false
        self.targetsConfirmed = document["targetsConfirmed"] as? Bool ?? false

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
        self.showInGroupLists = document["showInGroupLists"] as? Bool ?? true

        self.remindersAllowed = document["remindersAllowed"] as? Bool ?? false
        self.workoutReminders = document["workoutReminders"] as? Bool ?? false
        self.workoutLeadMinutes = document["workoutLeadMinutes"] as? Int ?? 30
        self.waterReminders = document["waterReminders"] as? Bool ?? false
        self.waterIntervalHours = document["waterIntervalHours"] as? Int ?? 2
        self.waterStartMinutes = document["waterStartMinutes"] as? Int ?? 480
        self.dailyCheckInReminder = document["dailyCheckInReminder"] as? Bool ?? false
        self.checkInMinutes = document["checkInMinutes"] as? Int ?? 1200
        self.weighInDay = document["weighInDay"] as? Int ?? 1
    }

    // Plain init, used for sign up and for previews
    init(id: String, email: String, name: String, role: UserRole) {
        self.id = id
        self.email = email
        self.name = name
        self.role = role
        self.accountStatus = .active
        self.coachStatus = .none
        self.coachRejectionReason = ""
        self.createdAt = Date()
        self.consentAccepted = false
        self.profileCompleted = false
        self.targetsConfirmed = false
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
        self.showInGroupLists = true
        self.remindersAllowed = false
        self.workoutReminders = false
        self.workoutLeadMinutes = 30
        self.waterReminders = false
        self.waterIntervalHours = 2
        self.waterStartMinutes = 480
        self.dailyCheckInReminder = false
        self.checkInMinutes = 1200
        self.weighInDay = 1
    }

    // The dictionary saved to Firestore with setData
    var document: [String: Any] {
        var data: [String: Any] = [
            "email": email,
            "name": name,
            "role": role.rawValue,
            "status": accountStatus.rawValue,
            "coachStatus": coachStatus.rawValue,
            "coachRejectionReason": coachRejectionReason,
            "createdAt": Timestamp(date: createdAt),
            "consentAccepted": consentAccepted,
            "profileCompleted": profileCompleted,
            "targetsConfirmed": targetsConfirmed,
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
            "showInGroupLists": showInGroupLists,
            "remindersAllowed": remindersAllowed,
            "workoutReminders": workoutReminders,
            "workoutLeadMinutes": workoutLeadMinutes,
            "waterReminders": waterReminders,
            "waterIntervalHours": waterIntervalHours,
            "waterStartMinutes": waterStartMinutes,
            "dailyCheckInReminder": dailyCheckInReminder,
            "checkInMinutes": checkInMinutes,
            "weighInDay": weighInDay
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
