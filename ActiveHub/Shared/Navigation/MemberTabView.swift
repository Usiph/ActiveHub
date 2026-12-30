//
//  MemberTabView.swift
//  ActiveHub
//
//  Created by BP-36-201-03 on 29/11/2026.
//

import Foundation
import SwiftUI

// Member tab bar
struct MemberTabView: View {
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") {
                NavigationStack {
                    // replace with DashboardView()
                    PlaceholderScreen(title: "Dashboard", owner: "Feature 2 ",
                                      systemImage: "square.grid.2x2")
                }
            }

            Tab("Log", systemImage: "plus.circle") {
                NavigationStack {
                    // Feature 2: replace with LogHubView()
                    // temporary list so we can open the screens that are ready
                    List {
                        NavigationLink {
                            NutritionDiaryView()   // Feature 4
                        } label: {
                            Label("Nutrition", systemImage: "fork.knife")
                        }

                        NavigationLink {
                            WellnessGoalsView()   // Feature 6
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
                // Feature 3 (Saeed): Weekly Schedule and Logger.
                // WeeklyScheduleView has its own NavigationStack, so it is not wrapped in one here.
                WeeklyScheduleView()
            }

            Tab("Profile", systemImage: "person.crop.circle") {
                NavigationStack {
                    ProfileView()
                }
            }
        }
        .tint(Theme.accent)
    }
}

#Preview {
    MemberTabView()
}
