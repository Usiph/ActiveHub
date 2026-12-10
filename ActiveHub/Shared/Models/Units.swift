//
//  Units.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import Foundation

// Conversions between metric and imperial. Everything is SAVED in kg and cm,
// the units only change what the person sees and types. The choice is saved on the phone
// as @AppStorage use metric and is changed in Settings or on the profile form.
enum Units {
    static let poundsPerKg = 2.2046226218
    static let cmPerInch = 2.54

    static var savedUsesMetric: Bool {
        UserDefaults.standard.object(forKey: "useMetric") as? Bool ?? true
    }

    static func pounds(fromKg kg: Double) -> Double { kg * poundsPerKg }

    // Rounded to one decimal so 154.3 lb comes back as 70 kg and not 69.99
    static func kg(fromPounds pounds: Double) -> Double {
        (pounds / poundsPerKg * 10).rounded() / 10
    }

    static func cm(feet: Double, inches: Double) -> Double {
        (feet * 12 + inches) * cmPerInch
    }

    // 170 cm -> 5 ft 7 in (nearest inch)
    static func feetAndInches(fromCm cm: Double) -> (feet: Int, inches: Int) {
        let totalInches = Int((cm / cmPerInch).rounded())
        return (totalInches / 12, totalInches % 12)
    }

    // 70.0 shows as "70", 70.5 stays "70.5"
    static func plain(_ value: Double) -> String {
        value == value.rounded() ? String(Int(value)) : String(value)
    }

    // A weight in the unit the person chose, for showing in text
    static func weightText(kg: Double, metric: Bool) -> String {
        metric ? "\(plain((kg * 10).rounded() / 10)) kg"
               : "\(plain((pounds(fromKg: kg) * 10).rounded() / 10)) lb"
    }

    static func heightText(cm: Double, metric: Bool) -> String {
        if metric { return "\(plain(cm.rounded())) cm" }
        let parts = feetAndInches(fromCm: cm)
        return "\(parts.feet) ft \(parts.inches) in"
    }
}
