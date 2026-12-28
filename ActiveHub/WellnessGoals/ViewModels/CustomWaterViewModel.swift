import Foundation
import Observation

@Observable
final class CustomWaterViewModel {

    var amountMl = 350

    // error only shows after the user taps Add
    var triedToAdd = false

    // rule from the Feature List: one drink is 50 - 2000 ml
    var amountError: String? {
        (50...2_000).contains(amountMl) ? nil : "Enter an amount between 50 and 2,000 ml"
    }

    // gives back the amount in litres, or nil if it is not allowed
    func litresToAdd() -> Double? {
        triedToAdd = true
        guard amountError == nil else { return nil }
        return Double(amountMl) / 1000
    }
}
