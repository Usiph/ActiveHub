//
//  PrivacySharingView.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI

// Privacy and sharing: change the choices made at Consent at any time.
// Turning a switch off stops sharing immediately, so every change is saved straight away.
struct PrivacySharingView: View {
    @Environment(AuthViewModel.self) private var auth

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Label("Changes apply at once.", systemImage: "info.circle")
                    .font(.footnote)
                    .foregroundStyle(Theme.brandOnTint)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.brandTint, in: .rect(cornerRadius: 12))

                VStack(spacing: 0) {
                    toggleRow("Share activity with friends",
                              detail: "Friends can see your posts and challenge scores.",
                              isOn: binding(\.shareWithFriends, "shareWithFriends"))
                    Divider()
                    toggleRow("Share progress with my coach",
                              detail: "An accepted coach can see your logged activity. When off, your coach sees Not shared.",
                              isOn: binding(\.shareWithCoach, "shareWithCoach"))
                    Divider()
                    toggleRow("Show me in group member lists",
                              detail: "Your name appears in the member lists of groups you join.",
                              isOn: binding(\.showInGroupLists, "showInGroupLists"))
                }
                .cardStyle()

                VStack(spacing: 0) {
                    NavigationLink {
                        // Feature 8: replace with BlockedUsersView()
                        PlaceholderScreen(title: "Blocked users", owner: "Feature 8", systemImage: "nosign")
                            .hidesTabBar()
                    } label: {
                        LinkRow(title: "Blocked users", systemImage: "nosign")
                    }
                    .buttonStyle(.plain)
                    Divider()
                    NavigationLink {
                        // Feature 9: replace with CoachNotesView()
                        PlaceholderScreen(title: "My coach", owner: "Feature 9", systemImage: "person.badge.shield.checkmark")
                            .hidesTabBar()
                    } label: {
                        LinkRow(title: "My coach", systemImage: "person.badge.shield.checkmark")
                    }
                    .buttonStyle(.plain)
                }
                .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
                .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .navigationTitle("Privacy and sharing")
        .navigationBarTitleDisplayMode(.inline)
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

    // A switch that changes the saved value and writes it to Firestore at once
    private func binding(_ keyPath: WritableKeyPath<AppUser, Bool>, _ field: String) -> Binding<Bool> {
        Binding(
            get: { auth.appUser?[keyPath: keyPath] ?? false },
            set: { newValue in
                guard var user = auth.appUser else { return }
                user[keyPath: keyPath] = newValue
                auth.appUser = user
                Task { try? await UserService.updateFields(id: user.id, [field: newValue]) }
            }
        )
    }
}

#Preview {
    NavigationStack {
        PrivacySharingView()
    }
    .environment(AuthViewModel())
}
