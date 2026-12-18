//
//  FormComponents.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI

// Small pieces used by the sign up, login, profile and settings forms.

// A labelled text box with the red error message under it
struct FormField: View {
    let title: String
    @Binding var text: String
    var prompt = ""
    var isSecure = false
    var keyboard: UIKeyboardType = .default
    var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)

            Group {
                if isSecure {
                    SecureField(prompt, text: $text)
                } else {
                    TextField(prompt, text: $text)
                        .keyboardType(keyboard)
                }
            }
            .textInputAutocapitalization(keyboard == .emailAddress ? .never : .sentences)
            .autocorrectionDisabled(keyboard == .emailAddress || isSecure)
            .padding(14)
            .background(Theme.bgCard, in: .rect(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(error == nil ? Theme.border : Theme.dangerText, lineWidth: 1)
            )

            if let error {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(Theme.dangerText)
            }
        }
    }
}

// Red box for a problem that is not about one field (for example "Wrong email or password")
struct ErrorBanner: View {
    let message: String

    var body: some View {
        Label(message, systemImage: "exclamationmark.circle.fill")
            .font(.subheadline)
            .foregroundStyle(Theme.dangerText)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(Theme.dangerBg, in: .rect(cornerRadius: 12))
    }
}

// Green box for a success message
struct SuccessBanner: View {
    let message: String

    var body: some View {
        Label(message, systemImage: "checkmark.circle.fill")
            .font(.subheadline)
            .foregroundStyle(Theme.successText)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(Theme.successBg, in: .rect(cornerRadius: 12))
    }
}

// The three-bar password strength hint
struct PasswordStrengthBar: View {
    let password: String

    var body: some View {
        let level = Validators.passwordStrength(password)
        let words = ["", "Weak", "Medium", "Strong"]

        if level > 0 {
            HStack(spacing: 6) {
                ForEach(1...3, id: \.self) { index in
                    Capsule()
                        .fill(index <= level ? Theme.brandPrimary : Theme.border)
                        .frame(height: 5)
                }
                Text(words[level])
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 56, alignment: .trailing)
            }
        }
    }
}

// A white row with a title, used as a link in lists on Profile and Settings
struct LinkRow: View {
    let title: String
    let systemImage: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .foregroundStyle(Theme.brandPrimary)
                .frame(width: 26)
            Text(title)
                .foregroundStyle(Theme.textPrimary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
        }
        .padding(14)
        .contentShape(Rectangle())
    }
}

// Keeps forms from stretching across a whole iPad screen
extension View {
    func formWidth() -> some View {
        frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
    }
}

#Preview {
    @Previewable @State var text = ""
    VStack(spacing: 16) {
        FormField(title: "Email", text: $text, prompt: "name@example.com", error: "Enter a valid email")
        PasswordStrengthBar(password: "abc12345")
        ErrorBanner(message: "Wrong email or password")
        SuccessBanner(message: "Reset link sent")
        LinkRow(title: "Settings", systemImage: "gearshape")
            .cardStyle()
    }
    .padding()
    .background(Theme.bgScreen)
}
