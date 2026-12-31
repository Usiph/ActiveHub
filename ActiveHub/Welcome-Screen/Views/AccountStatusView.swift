//
//  AccountStatusView.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI

// Small full-screen messages for accounts that cannot continue yet.

// Shared layout: an icon, a title, some content and a Log out button
private struct StatusScreen<Content: View>: View {
    @Environment(AuthViewModel.self) private var auth
    let title: String
    let systemImage: String
    let tint: Color
    let content: Content

    init(title: String, systemImage: String, tint: Color, @ViewBuilder content: () -> Content) {
        self.title = title
        self.systemImage = systemImage
        self.tint = tint
        self.content = content()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Image(systemName: systemImage)
                        .font(.system(size: 52))
                        .foregroundStyle(tint)
                        .padding(.top, 24)

                    content

                    Button("Log out") {
                        auth.signOut()
                    }
                    .buttonStyle(.outline)
                }
                .padding(Theme.screenPadding)
                .formWidth()
            }
            .background(Theme.bgScreen)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// Coach approval status: the coach waits here until an admin decides
struct CoachPendingView: View {
    var body: some View {
        StatusScreen(title: "Application status", systemImage: "hourglass", tint: Theme.brandPrimary) {
            Text("We are reviewing your application")
                .font(.title2.bold())
                .foregroundStyle(Theme.textPrimary)
                .multilineTextAlignment(.center)

            Text("An admin checks every certificate. This usually takes one to two days. Until then you can only log out.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)

            HStack {
                Text("Status")
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                Text("Pending")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.brandOnTint)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Theme.brandTint, in: Capsule())
            }
            .cardStyle()
        }
    }
}

// Coach application rejected: shows the admin's reason and lets the coach apply again
struct CoachRejectedView: View {
    @Environment(AuthViewModel.self) private var auth
    @State private var isLoading = false

    var body: some View {
        StatusScreen(title: "Application status", systemImage: "xmark.circle.fill", tint: Theme.dangerText) {
            ErrorBanner(message: "Your application was not approved")

            VStack(alignment: .leading, spacing: 6) {
                Text("Reason")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                Text(reason)
                    .foregroundStyle(Theme.textPrimary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()

            Button {
                Task { await applyAgain() }
            } label: {
                if isLoading {
                    ProgressView().tint(Theme.textInverse)
                } else {
                    Text("Apply again")
                }
            }
            .buttonStyle(.main)
            .disabled(isLoading)
        }
    }

    private var reason: String {
        let text = auth.appUser?.coachRejectionReason ?? ""
        return text.isEmpty ? "No reason was given." : text
    }

    // Opens the application again. The old details are filled in there.
    private func applyAgain() async {
        guard var user = auth.appUser else { return }
        isLoading = true
        defer { isLoading = false }
        user.coachStatus = .none
        try? await auth.save(user)
    }
}

// Account suspended: the admin has suspended this account
struct AccountSuspendedView: View {
    var body: some View {
        StatusScreen(title: "Account suspended", systemImage: "hand.raised.fill", tint: Theme.dangerText) {
            Text("Your account is suspended")
                .font(.title2.bold())
                .foregroundStyle(Theme.textPrimary)
                .multilineTextAlignment(.center)

            Text("You cannot use ActiveHub right now. If you think this is a mistake, you can appeal below.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)

            // Feature 10: the reason and end date the admin chose
            SuspensionDetailsCard()
        }
    }
}

// The person is signed in but has no user document (for example an admin account made in the console)
struct MissingProfileView: View {
    var body: some View {
        StatusScreen(title: "Account problem", systemImage: "exclamationmark.triangle.fill", tint: Theme.warning) {
            Text("This account is not set up")
                .font(.title2.bold())
                .foregroundStyle(Theme.textPrimary)

            Text("We could not find the details for this account. Log out and try again, or contact the team.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
    }
}

#Preview("Pending") {
    CoachPendingView().environment(AuthViewModel())
}

#Preview("Suspended") {
    AccountSuspendedView().environment(AuthViewModel())
}
