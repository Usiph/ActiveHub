//
//  ForgotPasswordView.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI

// Forgot password: enter the email and receive a reset link.
// The same message is shown whether or not the email has an account.
struct ForgotPasswordView: View {
    @Environment(AuthViewModel.self) private var auth
    @Binding var path: [AuthScreen]

    @State private var email = ""
    @State private var emailError: String?
    @State private var isSent = false
    @State private var isLoading = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Reset your password")
                    .font(.title.bold())
                    .foregroundStyle(Theme.textPrimary)

                Text("Enter the email of your account. If it exists, we will send you a link to choose a new password.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)

                FormField(title: "Email", text: $email, prompt: "name@example.com",
                          keyboard: .emailAddress, error: emailError)

                if isSent {
                    SuccessBanner(message: "If an account exists for this email, a reset link is on its way.")
                }

                Button {
                    Task { await send() }
                } label: {
                    if isLoading {
                        ProgressView().tint(Theme.textInverse)
                    } else {
                        Text("Send reset link")
                    }
                }
                .buttonStyle(.main)
                .disabled(isLoading)

                Button("Back to log in") {
                    path = [.login]
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.brandPrimary)
                .frame(maxWidth: .infinity)
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.bgScreen)
        .navigationTitle("Forgot password")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func send() async {
        emailError = Validators.email(email)
        guard emailError == nil else { return }

        isLoading = true
        defer { isLoading = false }

        // Whatever Firebase answers, show the same message, so nobody can find out which emails exist
        try? await auth.sendPasswordReset(email: email.trimmingCharacters(in: .whitespaces))
        isSent = true
    }
}

#Preview {
    NavigationStack {
        ForgotPasswordView(path: .constant([.login, .forgotPassword]))
    }
    .environment(AuthViewModel())
}
