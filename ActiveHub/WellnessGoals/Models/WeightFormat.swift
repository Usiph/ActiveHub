import Foundation

// weights in Feature 6 follow the kg / lb choice from Settings (Feature 1, "useMetric")
// everything is still SAVED in kg, this only changes what the person sees and types
// it uses Ahmed's Units helpers so the numbers match the profile screens
enum WeightFormat {

    static var metric: Bool { Units.savedUsesMetric }
    static var unit: String { metric ? "kg" : "lb" }

    // kg -> the number in the chosen unit, one decimal
    static func display(_ kg: Double) -> Double {
        let value = metric ? kg : Units.pounds(fromKg: kg)
        return (value * 10).rounded() / 10
    }

    // the number typed in the chosen unit -> kg for saving
    static func toKg(_ value: Double) -> Double {
        metric ? value : Units.kg(fromPounds: value)
    }

    // "70.5 kg" or "155.4 lb"
    static func text(_ kg: Double) -> String {
        Units.weightText(kg: kg, metric: metric)
    }

    // "70 kg" without decimals, for goals
    static func whole(_ kg: Double) -> String {
        "\(Int(display(kg).rounded())) \(unit)"
    }

    // "+1.2 kg" or "-2.6 lb"
    static func change(_ kgChange: Double) -> String {
        let value = metric ? kgChange : kgChange * Units.poundsPerKg
        return String(format: "%+.1f %@", value, unit)
    }

    // the same change without the unit, for small labels like "+1.2"
    static func changeNumber(_ kgChange: Double) -> String {
        let value = metric ? kgChange : kgChange * Units.poundsPerKg
        return String(format: "%+.1f", value)
    }

    // 30 to 300 kg is allowed; the message uses the chosen unit
    static let allowedKg: ClosedRange<Double> = 30...300

    static var rangeText: String {
        metric ? "between 30 and 300 kg" : "between \(Int(display(30).rounded())) and \(Int(display(300).rounded())) lb"
    }
}
