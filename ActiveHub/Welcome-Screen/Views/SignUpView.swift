//
//  SignUpView.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI

// Sign up: email, password, confirmation and the role (Member or Coach).
// Every field is checked when the user taps Sign up, and the error shows under the field.
struct SignUpView: View {
    @Environment(AuthViewModel.self) private var auth
    @Binding var path: [AuthScreen]

    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var role: UserRole = .member

    @State private var emailError: String?
    @State private var passwordError: String?
    @State private var confirmError: String?
    @State private var formError: String?
    @State private var isLoading = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Create your account")
                    .font(.title.bold())
                    .foregroundStyle(Theme.textPrimary)

                FormField(title: "Email", text: $email, prompt: "name@example.com",
                          keyboard: .emailAddress, error: emailError)

                VStack(alignment: .leading, spacing: 8) {
                    FormField(title: "Password", text: $password, prompt: "At least 8 characters",
                              isSecure: true, error: passwordError)
                    PasswordStrengthBar(password: password)
                }

                FormField(title: "Confirm password", text: $confirmPassword, prompt: "Type it again",
                          isSecure: true, error: confirmError)

                VStack(alignment: .leading, spacing: 6) {
                    Text("I am a")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)

                    // Admin accounts cannot be created here, so only two choices
                    Picker("Role", selection: $role) {
                        Text("Member").tag(UserRole.member)
                        Text("Coach").tag(UserRole.coach)
                    }
                    .pickerStyle(.segmented)
                }

                if let formError {
                    ErrorBanner(message: formError)
                }

                Button {
                    Task { await signUp() }
                } label: {
                    if isLoading {
                        ProgressView().tint(Theme.textInverse)
                    } else {
                        Text("Sign up")
                    }
                }
                .buttonStyle(.main)
                .disabled(isLoading)

                HStack(spacing: 4) {
                    Text("Already have an account?")
                        .foregroundStyle(Theme.textSecondary)
                    Button("Log in") {
                        path = [.login]   // replaces this screen instead of stacking
                    }
                    .foregroundStyle(Theme.brandPrimary)
                    .fontWeight(.semibold)
                }
                .font(.subheadline)
                .frame(maxWidth: .infinity)
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.bgScreen)
        .navigationTitle("Sign up")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func signUp() async {
        formError = nil
        emailError = Validators.email(email)
        passwordError = Validators.password(password)
        confirmError = Validators.passwordsMatch(password, confirmPassword)
        guard emailError == nil, passwordError == nil, confirmError == nil else { return }

        isLoading = true
        defer { isLoading = false }

        do {
            let cleanEmail = email.trimmingCharacters(in: .whitespaces)
            try await auth.signUp(email: cleanEmail, password: password, role: role)
            // Success: RootView opens Consent (member) or Coach application (coach)
        } catch {
            let message = AuthViewModel.message(for: error)
            if message.contains("already registered") {
                emailError = message
            } else {
                formError = message
            }
        }
    }
}

#Preview {
    NavigationStack {
        SignUpView(path: .constant([.signUp]))
    }
    .environment(AuthViewModel())
}
