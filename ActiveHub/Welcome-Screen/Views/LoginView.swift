//
//  LoginView.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI

// Log in: members, coaches and admins all log in here. The session stays active until Log out.
struct LoginView: View {
    @Environment(AuthViewModel.self) private var auth
    @Binding var path: [AuthScreen]

    @State private var email = ""
    @State private var password = ""
    @State private var emailError: String?
    @State private var passwordError: String?
    @State private var formError: String?
    @State private var isLoading = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Welcome back")
                    .font(.title.bold())
                    .foregroundStyle(Theme.textPrimary)

                FormField(title: "Email", text: $email, prompt: "name@example.com",
                          keyboard: .emailAddress, error: emailError)

                FormField(title: "Password", text: $password, prompt: "Your password",
                          isSecure: true, error: passwordError)

                Button("Forgot password?") {
                    path.append(.forgotPassword(email: email.trimmingCharacters(in: .whitespaces)))
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.brandPrimary)
                .frame(maxWidth: .infinity, alignment: .trailing)

                if let formError {
                    ErrorBanner(message: formError)
                }

                Button {
                    Task { await logIn() }
                } label: {
                    if isLoading {
                        ProgressView().tint(Theme.textInverse)
                    } else {
                        Text("Log in")
                    }
                }
                .buttonStyle(.main)
                .disabled(isLoading)

                HStack(spacing: 4) {
                    Text("New to ActiveHub?")
                        .foregroundStyle(Theme.textSecondary)
                    Button("Sign up") {
                        path = [.signUp]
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
        .navigationTitle("Log in")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func logIn() async {
        formError = nil
        emailError = email.trimmingCharacters(in: .whitespaces).isEmpty ? "Enter your email" : nil
        passwordError = password.isEmpty ? "Enter your password" : nil
        guard emailError == nil, passwordError == nil else { return }

        isLoading = true
        defer { isLoading = false }

        do {
            try await auth.signIn(email: email.trimmingCharacters(in: .whitespaces), password: password)
            // Success: RootView opens the home screen of the role. A suspended account
            // opens Account suspended.
        } catch {
            formError = AuthViewModel.message(for: error)
        }
    }
}

#Preview {
    NavigationStack {
        LoginView(path: .constant([.login]))
    }
    .environment(AuthViewModel())
}
