//
//  ConsentView.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI

// Consent explains what is tracked and asks for permission before tracking starts.
// Sharing choices are off by default and can be changed later in Privacy and sharing.
struct ConsentView: View {
    @Environment(AuthViewModel.self) private var auth

    @State private var shareWithFriends = false
    @State private var shareWithCoach = false
    @State private var remindersAllowed = false
    @State private var isLoading = false
    @State private var showDeclineDialog = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Your data, your choice")
                        .font(.title.bold())
                        .foregroundStyle(Theme.textPrimary)

                    Text("ActiveHub only tracks what you log yourself. Nothing is shared with anyone unless you allow it below.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)

                    // What is stored
                    VStack(alignment: .leading, spacing: 12) {
                        Text("What we store")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        trackedRow("figure.run", "Workouts and exercise")
                        trackedRow("fork.knife", "Meals, calories and macros")
                        trackedRow("drop.fill", "Water you drink")
                        trackedRow("scalemass.fill", "Weight and progress")
                        trackedRow("person.crop.circle", "Your profile and daily targets")
                    }
                    .cardStyle()

                    VStack(spacing: 0) {
                        toggleRow("Share activity with friends",
                                  detail: "Friends can see your posts and challenge scores.",
                                  isOn: $shareWithFriends)
                        Divider()
                        toggleRow("Share progress with my coach",
                                  detail: "A coach you accept can see your logged activity.",
                                  isOn: $shareWithCoach)
                        Divider()
                        toggleRow("Reminder notifications",
                                  detail: "Allow reminders. You choose the times later in Settings.",
                                  isOn: $remindersAllowed)
                    }
                    .cardStyle()

                    if let errorMessage {
                        ErrorBanner(message: errorMessage)
                    }

                    Button {
                        Task { await accept() }
                    } label: {
                        if isLoading {
                            ProgressView().tint(Theme.textInverse)
                        } else {
                            Text("Accept and continue")
                        }
                    }
                    .buttonStyle(.main)
                    .disabled(isLoading)

                    Button("Decline") {
                        showDeclineDialog = true
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity)
                }
                .padding(Theme.screenPadding)
                .formWidth()
            }
            .background(Theme.bgScreen)
            .navigationTitle("Privacy and consent")
            .navigationBarTitleDisplayMode(.inline)
            .confirmationDialog("Not ready to accept?", isPresented: $showDeclineDialog, titleVisibility: .visible) {
                Button("Log out for now") {
                    auth.signOut()   // the account stays, and this page is shown again at the next log in
                }
                Button("Delete my account", role: .destructive) {
                    Task { await decline() }
                }
                Button("Go back", role: .cancel) {}
            } message: {
                Text("ActiveHub cannot track anything without your consent. You can log out and decide later, or delete your account now.")
            }
        }
    }

    private func trackedRow(_ icon: String, _ text: String) -> some View {
        Label {
            Text(text).foregroundStyle(Theme.textPrimary)
        } icon: {
            Image(systemName: icon).foregroundStyle(Theme.brandPrimary)
        }
        .font(.subheadline)
    }

    private func toggleRow(_ title: String, detail: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .tint(Theme.brandAccent)
        .padding(.vertical, 10)
    }

    private func accept() async {
        guard var user = auth.appUser else { return }
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }

        user.consentAccepted = true
        user.shareWithFriends = shareWithFriends
        user.shareWithCoach = shareWithCoach
        user.remindersAllowed = remindersAllowed
        do {
            try await auth.save(user)   // RootView then opens Profile setup
        } catch {
            errorMessage = "We could not save your choices. Try again"
        }
    }

    private func decline() async {
        do {
            try await auth.declineAndDelete()   // RootView returns to Welcome
        } catch {
            // Deleting right after sign up can need a fresh login, so just log out instead
            auth.signOut()
        }
    }
}

#Preview {
    ConsentView()
        .environment(AuthViewModel())
}
