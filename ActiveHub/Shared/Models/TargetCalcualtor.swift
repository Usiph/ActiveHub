//
//  TargetCalcualtor.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 03/12/2026.
//
import Foundation

// Daily calorie and macro targets
// weight, goal and activity level.
struct DailyTargets {
    var calories: Int
    var protein: Int
    var carbs: Int
    var fat: Int
}

enum TargetCalculator {
    // The design collects no gender field, so the gender constant of the formula
    // (+5 men, -161 women) is replaced by its average, -78.
    static func calculate(age: Int, heightCm: Double, weightKg: Double, goal: FitnessGoal, activity: ActivityLevel) ->DailyTargets {
        let bmr = 10 * weightKg + 6.25 * heightCm - 5 * Double(age) - 78
        let maintenance = bmr * activity.multiplier

        var adjustment = 0.0
        var proteinPerKg = 1.6
        switch goal {
        case .lose:
            adjustment = -500
            proteinPerKg = 1.8
        case .maintain:
            adjustment = 0
            proteinPerKg = 1.6
        case .build:
            adjustment = 300
            proteinPerKg = 2.0
        }

        let calories = min(5000, max(1200, Int((maintenance + adjustment).rounded())))
        let protein = Int((weightKg * proteinPerKg).rounded())
        let fat = Int((Double(calories) * 0.25 / 9).rounded())
        let carbs = max(0, Int((Double(calories - protein * 4 - fat * 9) / 4).rounded()))

        return DailyTargets(calories: calories, protein: protein, carbs: carbs, fat: fat)
    }
}

