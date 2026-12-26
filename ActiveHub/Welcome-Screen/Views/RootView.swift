//
//  RootView.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI

// Picks the first screen. It replaces the old ContentView body:
// signed out Welcome, then the set-up screens, then the tab bar of the user's role.
struct RootView: View {
    @Environment(AuthViewModel.self) private var auth
    @AppStorage("darkMode") private var darkMode = false

    var body: some View {
        Group {
            switch auth.route {
            case .loading:
                ProgressView("Loading...")
                    .tint(Theme.brandPrimary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Theme.bgScreen)
            case .signedOut:
                AuthFlowView()
            case .noProfile:
                MissingProfileView()
            case .suspended:
                AccountSuspendedView()
            case .consent:
                ConsentView()
            case .profileSetup:
                ProfileSetupView(user: auth.appUser)
            case .dailyTargets:
                DailyTargetsView()
            case .coachApplication:
                CoachApplicationView()
            case .coachPending:
                CoachPendingView()
            case .coachRejected:
                CoachRejectedView()
            case .main(let role):
                switch role {
                case .member: MemberTabView().moderationNotices()   // Feature 10: admin warnings
                case .coach: CoachTabView().moderationNotices()
                case .admin: AdminTabView()
                }
            }
        }
        .animation(.default, value: auth.route)
        .preferredColorScheme(darkMode ? .dark : nil)
        .onAppear { auth.startListening() }
    }
}

#Preview {
    RootView()
        .environment(AuthViewModel())
}
