//
//  Validators.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import Foundation

// The checks from the Feature List, written once so every screen uses the same rules.
// Each function returns nil when the value is fine, or the message shown in red under the field.
enum Validators {

    static func email(_ text: String) -> String? {
        let value = text.trimmingCharacters(in: .whitespaces)
        if value.isEmpty { return "Enter your email" }
        
        let parts = value.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2, !parts[0].isEmpty,
              parts[1].contains("."), !parts[1].hasPrefix("."), !parts[1].hasSuffix("."),
              !value.contains(" ") else {
            return "Enter a valid email like name@example.com"
        }
        return nil
    }

    // At least 8 characters with a letter and a number
    static func password(_ text: String) -> String? {
        if text.count < 8 { return "Use at least 8 characters" }
        if !text.contains(where: { $0.isLetter }) { return "Add at least one letter" }
        if !text.contains(where: { $0.isNumber }) { return "Add at least one number" }
        return nil
    }

    static func passwordsMatch(_ first: String, _ second: String) -> String? {
        first == second ? nil : "The passwords do not match"
    }

    // 0 = empty, 1 = weak, 2 = medium, 3 = strong (the strength hint under the password field)
    static func passwordStrength(_ text: String) -> Int {
        if text.isEmpty { return 0 }
        var score = 0
        if text.count >= 8 { score += 1 }
        if text.contains(where: { $0.isLetter }) && text.contains(where: { $0.isNumber }) { score += 1 }
        if text.count >= 12 || text.contains(where: { !$0.isLetter && !$0.isNumber }) { score += 1 }
        return max(score, 1)
    }

    // Display name, 2 to 30 characters
    static func name(_ text: String) -> String? {
        let count = text.trimmingCharacters(in: .whitespaces).count
        return (2...30).contains(count) ? nil : "Name must be 2 to 30 characters"
    }

    // Both a first and a last name (coach application)
    static func fullName(_ text: String) -> String? {
        let words = text.split(separator: " ").filter { !$0.isEmpty }
        return words.count >= 2 ? nil : "Enter your first and last name"
    }

    // Between 13 and 100 years old
    static func dateOfBirth(_ date: Date) -> String? {
        let age = Calendar.current.dateComponents([.year], from: date, to: Date()).year ?? 0
        return (13...100).contains(age) ? nil : "Age must be between 13 and 100 years"
    }

    // Reads a number from text, accepting a comma as the decimal mark
    static func number(_ text: String) -> Double? {
        Double(text.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces))
    }

    static func height(_ text: String) -> String? {
        guard let value = number(text) else { return "Enter your height in cm" }
        return (100...250).contains(value) ? nil : "Height must be between 100 and 250 cm"
    }

    static func weight(_ text: String) -> String? {
        guard let value = number(text) else { return "Enter a weight in kg" }
        return (30...300).contains(value) ? nil : "Weight must be between 30 and 300 kg"
    }

    // Imperial versions. The limits are the same ones as above, written in lb and ft/in.
    static func heightImperial(feet: String, inches: String) -> String? {
        guard let ft = number(feet), ft >= 0 else { return "Enter your height in feet and inches" }
        let inch = inches.trimmingCharacters(in: .whitespaces).isEmpty ? 0 : (number(inches) ?? -1)
        guard inch >= 0, inch < 12 else { return "Inches must be between 0 and 11" }
        let cm = Units.cm(feet: ft, inches: inch)
        return (100...250).contains(cm) ? nil : "Height must be between 3 ft 3 in and 8 ft 2 in"
    }

    static func weightPounds(_ text: String) -> String? {
        guard let value = number(text) else { return "Enter a weight in lb" }
        let kg = value / Units.poundsPerKg
        return (30...300).contains(kg) ? nil : "Weight must be between 66 and 661 lb"
    }

    static func years(_ text: String) -> String? {
        guard let value = Int(text.trimmingCharacters(in: .whitespaces)) else { return "Enter a whole number" }
        return (0...60).contains(value) ? nil : "Years must be between 0 and 60"
    }

    // Calories 1,200 to 5,000 and the macros must add up to the calories
    // (4 kcal per gram of protein and carbs, 9 per gram of fat, a small rounding gap is allowed)
    static func targets(calories: Int, protein: Int, carbs: Int, fat: Int) -> String? {
        if !(1200...5000).contains(calories) { return "Calories must be between 1,200 and 5,000" }
        let macroCalories = protein * 4 + carbs * 4 + fat * 9
        if abs(macroCalories - calories) > 25 {
            return "Protein, carbs and fat add up to \(macroCalories) kcal, not \(calories)"
        }
        return nil
    }
}
