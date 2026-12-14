//
//  AuthFlowView.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI

// The screens a signed-out person can open
enum AuthScreen: Hashable {
    case signUp
    case login
    case forgotPassword(email: String)   // carries the email typed on Log in
}

// Owns the NavigationStack of the signed-out part of the app:
// Welcome -> Sign up / Log in -> Forgot password
struct AuthFlowView: View {
    @State private var path: [AuthScreen] = []

    var body: some View {
        NavigationStack(path: $path) {
            WelcomeView(path: $path)
                .navigationDestination(for: AuthScreen.self) { screen in
                    switch screen {
                    case .signUp:
                        SignUpView(path: $path)
                    case .login:
                        LoginView(path: $path)
                    case .forgotPassword(let email):
                        ForgotPasswordView(path: $path, email: email)
                    }
                }
        }
        .tint(Theme.brandPrimary)
    }
}

#Preview {
    AuthFlowView()
        .environment(AuthViewModel())
}
