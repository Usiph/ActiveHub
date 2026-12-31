import SwiftUI

// a number field that updates its value with every key
// TextField(value:format:) only updates when the keyboard closes, so tapping Save
// straight after typing could still save the old number
struct LiveNumberField: View {
    let placeholder: String
    @Binding var value: Double
    // whole numbers (steps, ml) drop commas like "6,000"; decimals read "," as "."
    let wholeNumber: Bool

    @State private var text = ""

    init(_ placeholder: String = "0", value: Binding<Double>) {
        self.placeholder = placeholder
        _value = value
        wholeNumber = false
    }

    init(_ placeholder: String = "0", value: Binding<Int>) {
        self.placeholder = placeholder
        // kept inside Int's range, so a very long number can't crash the app
        _value = Binding(get: { Double(value.wrappedValue) },
                         set: { value.wrappedValue = Int(min(max($0, -1_000_000_000), 1_000_000_000)) })
        wholeNumber = true
    }

    var body: some View {
        TextField(placeholder, text: $text)
            .onAppear {
                text = wholeNumber ? String(Int(value)) : value.formatted(.number.grouping(.never))
            }
            .onChange(of: text) { _, newText in
                let cleaned = newText.trimmingCharacters(in: .whitespaces)
                    .replacingOccurrences(of: ",", with: wholeNumber ? "" : ".")
                // empty or not a number counts as 0, so the field shows its error on Save
                // "inf" or "nan" from a hardware keyboard also count as 0
                let number = Double(cleaned) ?? 0
                value = number.isFinite ? number : 0
            }
    }
}
