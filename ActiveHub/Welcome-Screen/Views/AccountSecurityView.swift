//
//  AccountSecurityView.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI

// Account security: change the email or the password. The current password is always required.
struct AccountSecurityView: View {
    @Environment(AuthViewModel.self) private var auth

    @State private var currentPassword = ""
    @State private var newEmail = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""

    @State private var currentError: String?
    @State private var emailError: String?
    @State private var passwordError: String?
    @State private var confirmError: String?
    @State private var formError: String?
    @State private var successMessage: String?
    @State private var isLoading = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Signed in as \(auth.appUser?.email ?? "")")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)

                FormField(title: "Current password", text: $currentPassword, prompt: "Required to save changes",
                          isSecure: true, error: currentError)

                FormField(title: "New email", text: $newEmail, prompt: "Leave empty to keep your email",
                          keyboard: .emailAddress, error: emailError)

                VStack(alignment: .leading, spacing: 8) {
                    FormField(title: "New password", text: $newPassword, prompt: "Leave empty to keep your password",
                              isSecure: true, error: passwordError)
                    PasswordStrengthBar(password: newPassword)
                }

                FormField(title: "Confirm new password", text: $confirmPassword, prompt: "Type it again",
                          isSecure: true, error: confirmError)

                if let formError {
                    ErrorBanner(message: formError)
                }
                if let successMessage {
                    SuccessBanner(message: successMessage)
                }

                Button {
                    Task { await save() }
                } label: {
                    if isLoading {
                        ProgressView().tint(Theme.textInverse)
                    } else {
                        Text("Save changes")
                    }
                }
                .buttonStyle(.main)
                .disabled(isLoading)
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.bgScreen)
        .navigationTitle("Account security")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func save() async {
        formError = nil
        successMessage = nil

        let changingEmail = !newEmail.trimmingCharacters(in: .whitespaces).isEmpty
        let changingPassword = !newPassword.isEmpty

        currentError = currentPassword.isEmpty ? "Enter your current password" : nil
        emailError = changingEmail ? Validators.email(newEmail) : nil
        passwordError = changingPassword ? Validators.password(newPassword) : nil
        confirmError = changingPassword ? Validators.passwordsMatch(newPassword, confirmPassword) : nil

        guard changingEmail || changingPassword else {
            formError = "Enter a new email or a new password"
            return
        }
        guard currentError == nil, emailError == nil, passwordError == nil, confirmError == nil else { return }

        isLoading = true
        defer { isLoading = false }

        do {
            var messages: [String] = []
            if changingPassword {
                try await auth.changePassword(current: currentPassword, new: newPassword)
                messages.append("Your password was changed.")
            }
            if changingEmail {
                try await auth.changeEmail(current: currentPassword,
                                           newEmail: newEmail.trimmingCharacters(in: .whitespaces))
                messages.append("We sent a link to your new email. Your email changes after you open it.")
            }
            successMessage = messages.joined(separator: " ")
            currentPassword = ""
            newEmail = ""
            newPassword = ""
            confirmPassword = ""
        } catch {
            let message = AuthViewModel.message(for: error)
            if message == "Wrong email or password" {
                currentError = "That is not your current password"
            } else if message.contains("already registered") {
                emailError = "This email is already in use"
            } else {
                formError = message
            }
        }
    }
}

#Preview {
    NavigationStack {
        AccountSecurityView()
    }
    .environment(AuthViewModel())
}
