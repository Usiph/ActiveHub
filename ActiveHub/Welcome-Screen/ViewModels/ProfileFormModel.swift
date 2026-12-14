//
//  ProfileFormModel.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI
import Observation

// The profile fields used by both Profile setup and Edit profile, with their checks.
// The texts are in the unit the person chose (useMetric). The saved values are always kg and cm.
@Observable
class ProfileFormModel {
    var name = ""
    var dateOfBirth = Calendar.current.date(byAdding: .year, value: -25, to: Date()) ?? Date()
    var useMetric = true
    var heightText = ""          // cm
    var feetText = ""            // ft (imperial)
    var inchesText = ""          // in (imperial)
    var weightText = ""          // kg or lb
    var goalWeightText = ""      // kg or lb
    var goal: FitnessGoal = .maintain
    var activityLevel: ActivityLevel = .moderate
    var selectedImage: UIImage?          // a new photo the person picked, not uploaded yet

    var nameError: String?
    var dobError: String?
    var heightError: String?
    var weightError: String?
    var goalWeightError: String?

    // Fill the form with what is already saved, shown in the unit the person prefers
    init(user: AppUser? = nil, useMetric: Bool = Units.savedUsesMetric) {
        self.useMetric = useMetric
        guard let user else { return }
        name = user.name
        if let dob = user.dateOfBirth { dateOfBirth = dob }
        if user.heightCm > 0 { show(heightCm: user.heightCm) }
        if user.weightKg > 0 { weightText = display(kg: user.weightKg) }
        if user.goalWeightKg > 0 { goalWeightText = display(kg: user.goalWeightKg) }
        goal = user.goal
        activityLevel = user.activityLevel
    }

    // Units

    private func display(kg: Double) -> String {
        useMetric ? Units.plain((kg * 10).rounded() / 10)
                  : Units.plain((Units.pounds(fromKg: kg) * 10).rounded() / 10)
    }

    private func show(heightCm: Double) {
        if useMetric {
            heightText = Units.plain(heightCm.rounded())
        } else {
            let parts = Units.feetAndInches(fromCm: heightCm)
            feetText = String(parts.feet)
            inchesText = String(parts.inches)
        }
    }

    // The values read from the form, always in kg and cm. nil while a field is empty or not a number.
    var heightCm: Double? {
        if useMetric { return Validators.number(heightText) }
        guard let feet = Validators.number(feetText) else { return nil }
        let inches = inchesText.trimmingCharacters(in: .whitespaces).isEmpty ? 0 : (Validators.number(inchesText) ?? 0)
        return Units.cm(feet: feet, inches: inches)
    }

    var weightKg: Double? { kg(from: weightText) }
    var goalWeightKg: Double? { kg(from: goalWeightText) }

    private func kg(from text: String) -> Double? {
        guard let value = Validators.number(text) else { return nil }
        return useMetric ? value : Units.kg(fromPounds: value)
    }

    // Switch between kg/cm and lb/ft-in and convert what is already typed
    func setUnits(metric: Bool) {
        guard metric != useMetric else { return }
        let height = heightCm
        let weight = weightKg
        let goalWeight = goalWeightKg
        useMetric = metric
        if let height { show(heightCm: height) }
        if let weight { weightText = display(kg: weight) }
        if let goalWeight { goalWeightText = display(kg: goalWeight) }
        heightError = nil
        weightError = nil
        goalWeightError = nil
    }

    //  Checking and saving

    // Checks every field. Returns true when all are fine. includesDOB is false on Edit profile.
    func validate(includesDOB: Bool) -> Bool {
        nameError = Validators.name(name)
        dobError = includesDOB ? Validators.dateOfBirth(dateOfBirth) : nil
        if useMetric {
            heightError = Validators.height(heightText)
            weightError = Validators.weight(weightText)
            goalWeightError = Validators.weight(goalWeightText)
        } else {
            heightError = Validators.heightImperial(feet: feetText, inches: inchesText)
            weightError = Validators.weightPounds(weightText)
            goalWeightError = Validators.weightPounds(goalWeightText)
        }
        return nameError == nil && dobError == nil && heightError == nil
            && weightError == nil && goalWeightError == nil
    }

    // Copies the checked values into a user (call after validate).
    // In lb and ft-in the values are rounded, so an untouched field keeps its exact saved value.
    func apply(to user: inout AppUser, includesDOB: Bool) {
        user.name = name.trimmingCharacters(in: .whitespaces)
        if includesDOB { user.dateOfBirth = dateOfBirth }
        if let height = heightCm, changed(height, from: user.heightCm, tolerance: 1.3) {
            user.heightCm = height
        }
        if let weight = weightKg, changed(weight, from: user.weightKg, tolerance: 0.1) {
            user.weightKg = weight
        }
        if let goalWeight = goalWeightKg, changed(goalWeight, from: user.goalWeightKg, tolerance: 0.1) {
            user.goalWeightKg = goalWeight
        }
        user.goal = goal
        user.activityLevel = activityLevel
    }

    private func changed(_ new: Double, from saved: Double, tolerance: Double) -> Bool {
        useMetric ? new != saved : abs(new - saved) > tolerance
    }

    // True when height or weight differ from what is saved (Edit profile uses it to offer new targets)
    func bodyChanged(from user: AppUser) -> Bool {
        var copy = user
        apply(to: &copy, includesDOB: false)
        return copy.heightCm != user.heightCm || copy.weightKg != user.weightKg
    }

    // The targets worked out from the form values
    func calculatedTargets(for user: AppUser) -> DailyTargets {
        var copy = user
        apply(to: &copy, includesDOB: true)
        return TargetCalculator.calculate(age: copy.age, heightCm: copy.heightCm, weightKg: copy.weightKg,
                                          goal: copy.goal, activity: copy.activityLevel)
    }
}
