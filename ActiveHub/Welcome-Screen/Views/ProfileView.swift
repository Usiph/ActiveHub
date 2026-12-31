//
//  ProfileView.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI

// Profile: the user's summary and links to the account pages.
// Coaches and admins see the same layout without the member statistics.
// No NavigationStack here, the Profile tab already has one.
struct ProfileView: View {
    @Environment(AuthViewModel.self) private var auth
    @State private var achievements = AchievementsViewModel()

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let user = auth.appUser {
                    header(user)

                    if user.role == .member {
                        statTiles
                    }

                    linksCard(user)
                }

                Button("Log out") {
                    auth.signOut()
                }
                .buttonStyle(.outline)
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            // Feature 5: keeps the level, points and streak up to date
            if auth.appUser?.role == .member {
                achievements.start()
            }
        }
    }

    // Photo, name, role and join date
    private func header(_ user: AppUser) -> some View {
        VStack(spacing: 8) {
            Group {
                if let text = user.photoURL, let url = URL(string: text) {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        ProgressView()
                    }
                } else {
                    Image(systemName: "person.crop.circle.fill")
                        .resizable()
                        .foregroundStyle(Theme.brandTint)
                        .background(Theme.bgCard)
                }
            }
            .frame(width: 96, height: 96)
            .clipShape(Circle())
            .overlay(Circle().stroke(Theme.border, lineWidth: 1))

            Text(user.name.isEmpty ? "ActiveHub user" : user.name)
                .font(.title2.bold())
                .foregroundStyle(Theme.textPrimary)

            Text(user.role.title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.brandOnTint)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Theme.brandTint, in: Capsule())

            // Feature 5: the level and points show on the profile
            if user.role == .member {
                Label("\(achievements.result.level.rawValue) · \(achievements.result.points) points",
                      systemImage: achievements.result.level.icon)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
            }

            Text("Joined \(user.createdAt.formatted(.dateTime.month(.wide).year()))")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .cardStyle()
    }

    // Streak, workouts and badges. Tapping a tile opens Achievements (Feature 5).
    private var statTiles: some View {
        HStack(spacing: 12) {
            statTile("Streak", value: "\(achievements.result.currentStreak)", icon: "flame.fill")
            statTile("Workouts", value: "\(achievements.result.workoutCount)", icon: "figure.run")
            statTile("Badges", value: "\(achievements.result.earnedCount)", icon: "rosette")
        }
    }

    private func statTile(_ title: String, value: String, icon: String) -> some View {
        NavigationLink {
            AchievementsView().hidesTabBar()
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .foregroundStyle(Theme.brandPrimary)
                Text(value)
                    .font(.title2.bold())
                    .foregroundStyle(Theme.textPrimary)
                Text(title)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            .cardStyle()
        }
        .buttonStyle(.plain)
    }

    private func linksCard(_ user: AppUser) -> some View {
        VStack(spacing: 0) {
            if user.role == .member {
                link("Edit profile", "pencil") { EditProfileView() }
                Divider()
                link("Coach invitations", "person.badge.plus") { MemberCoachInvitationsView() }
                Divider()
                link("Daily targets", "target") { DailyTargetsView(isSetup: false) }
                Divider()
                link("Privacy and sharing", "hand.raised") { PrivacySharingView() }
                Divider()
            }
            link("Settings", "gearshape") { SettingsView() }
            Divider()
            link("Help and support", "questionmark.circle") { HelpSupportView() }
        }
        .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
        .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
    }

    // A row that opens another screen. Those screens hide the tab bar.
    private func link<Destination: View>(_ title: String, _ icon: String,
                                         @ViewBuilder destination: () -> Destination) -> some View {
        NavigationLink {
            destination().hidesTabBar()
        } label: {
            LinkRow(title: title, systemImage: icon)
        }
        .buttonStyle(.plain)
    }
}
