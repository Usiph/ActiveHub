//
//  WelcomeView.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI

// Welcome: the first screen. Shows the app identity and sends new and returning users on.
struct WelcomeView: View {
    @Binding var path: [AuthScreen]

    var body: some View {
        VStack(spacing: 14) {
            Spacer()

            LogoView(size: 140)

            Text("ActiveHub")
                .font(.largeTitle.bold())
                .foregroundStyle(Theme.textPrimary)

            Text("Move. Fuel. Connect.")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.brandPrimary)

            Text("Track your workouts and meals, join challenges and stay motivated with friends and coaches.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)

            Spacer()

            Button("Get started") {
                path.append(.signUp)
            }
            .buttonStyle(.main)

            Button("I already have an account") {
                path.append(.login)
            }
            .buttonStyle(.outline)
        }
        .padding(Theme.screenPadding)
        .formWidth()
        .background(Theme.bgScreen)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        WelcomeView(path: .constant([]))
    }
}
