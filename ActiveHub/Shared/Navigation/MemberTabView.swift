//
//  MemberTabView.swift
//  ActiveHub
//
//  Created by BP-36-201-03 on 29/11/2026.
//

import Foundation
import SwiftUI

struct MemberTabView: View {
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") {
                NavigationStack {
                    PlaceholderScreen(
                        title: "Dashboard",
                        owner: "Feature 2",
                        systemImage: "square.grid.2x2"
                    )
                }
            }

            Tab("Log", systemImage: "plus.circle") {
                NavigationStack {
                    List {
                        NavigationLink {
                            NutritionDiaryView()
                        } label: {
                            Label("Nutrition", systemImage: "fork.knife")
                        }

                        NavigationLink {
                            WellnessGoalsView()
                        } label: {
                            Label("Wellness Goals", systemImage: "drop.fill")
                        }
                    }
                    .navigationTitle("Log Hub")
                    .navigationBarTitleDisplayMode(.inline)
                }
            }

            Tab("Community", systemImage: "person.2") {
                NavigationStack {
                    CommunityContainerView()
                }
            }

            Tab("Plan", systemImage: "calendar") {
                WeeklyScheduleView()
            }

            Tab("Coach", systemImage: "person.badge.plus") {
                NavigationStack {
                    MemberCoachInvitationsView()
                }
            }

            Tab("Profile", systemImage: "person.crop.circle") {
                NavigationStack {
                    ProfileView()
                }
            }
        }
        .activeHubStyle()
    }
}

private struct MemberCoachInvitationsView: View {
    @State private var viewModel = CoachNotesViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Coach Invitations")
                        .font(.title.bold())
                        .foregroundStyle(Theme.textPrimary)

                    Text("Review requests from coaches who want to work with you.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }

                if viewModel.isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding()
                } else if viewModel.invitations.filter({ $0.status == .pending }).isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "envelope.open")
                            .font(.system(size: 34))
                            .foregroundStyle(Theme.textSecondary)

                        Text("No pending invitations")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)

                        Text("New coach invitations will appear here.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 32)
                    .background(Theme.bgCard, in: RoundedRectangle(cornerRadius: 12))
                } else {
                    ForEach(viewModel.invitations.filter { $0.status == .pending }) { invitation in
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Image(systemName: "person.crop.circle.fill")
                                    .font(.title)
                                    .foregroundStyle(Theme.brandPrimary)

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(invitation.coachName)
                                        .font(.headline)
                                        .foregroundStyle(Theme.textPrimary)

                                    Text("Coach invitation")
                                        .font(.caption)
                                        .foregroundStyle(Theme.textSecondary)
                                }

                                Spacer()
                            }

                            if !invitation.message.isEmpty {
                                Text(invitation.message)
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.textPrimary)
                            }

                            Text(invitation.createdAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)

                            HStack {
                                Button {
                                    Task {
                                        _ = await viewModel.respondToInvitation(invitation, accept: false)
                                    }
                                } label: {
                                    Text("Decline")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(Theme.textPrimary)
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                        .background(Theme.bgScreen, in: RoundedRectangle(cornerRadius: 10))
                                }
                                .disabled(viewModel.isSaving)

                                Button {
                                    Task {
                                        _ = await viewModel.respondToInvitation(invitation, accept: true)
                                    }
                                } label: {
                                    Text("Accept")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(Theme.textInverse)
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                        .background(Theme.brandPrimary, in: RoundedRectangle(cornerRadius: 10))
                                }
                                .disabled(viewModel.isSaving)
                            }
                        }
                        .padding()
                        .background(Theme.bgCard, in: RoundedRectangle(cornerRadius: 12))
                    }
                }

                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
            .padding(Theme.screenPadding)
            .frame(maxWidth: 700)
        }
        .background(Theme.bgScreen)
        .navigationTitle("Coach Invitations")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.loadMemberInvitations()
        }
        .refreshable {
            await viewModel.loadMemberInvitations()
        }
    }
}

#Preview {
    MemberTabView()
}