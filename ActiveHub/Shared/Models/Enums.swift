    //
//  Enums.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 03/12/2026.
//

import Foundation

// Small choices shared by several features. Each one is saved in Firestore as its rawValue text.

enum FitnessGoal: String, CaseIterable, Identifiable {
    case lose
    case maintain
    case build

    var id: String { rawValue }

    var title: String {
        switch self {
        case .lose: return "Lose weight"
        case .maintain: return "Maintain"
        case .build: return "Build muscle"
        }
    }
}

enum ActivityLevel: String, CaseIterable, Identifiable {
    case sedentary
    case light
    case moderate
    case veryActive

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sedentary: return "Sedentary"
        case .light: return "Light"
        case .moderate: return "Moderate"
        case .veryActive: return "Very active"
        }
    }

    // Activity multiplier used with the Mifflin-St Jeor formula
    var multiplier: Double {
        switch self {
        case .sedentary: return 1.2
        case .light: return 1.375
        case .moderate: return 1.55
        case .veryActive: return 1.725
        }
    }
}

// Where a coach is in the approval process. The admin changes this value.
enum CoachStatus: String {
    case none
    case pending
    case approved
    case rejected
}

enum AccountStatus: String {
    case active
    case suspended
}

// Main coaching specialty shown on the coach profile
enum Specialty: String, CaseIterable, Identifiable {
    case strength
    case weightLoss
    case cardio
    case yogaMobility
    case general

    var id: String { rawValue }

    var title: String {
        switch self {
        case .strength: return "Strength"
        case .weightLoss: return "Weight loss"
        case .cardio: return "Cardio"
        case .yogaMobility: return "Yoga and mobility"
        case .general: return "General fitness"
        }
    }
}
