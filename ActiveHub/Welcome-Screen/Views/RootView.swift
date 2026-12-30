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
    @State private var splashDone = false   // the splash stays at least 2.5 seconds so the animation can play

    var body: some View {
        Group {
            if !splashDone {
                SplashView()
            } else {
                switch auth.route {
                case .loading:
                    SplashView()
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
        }
        .animation(.default, value: auth.route)
        .preferredColorScheme(darkMode ? .dark : nil)
        .onAppear { auth.startListening() }
        .task {
            try? await Task.sleep(for: .seconds(2.5))
            splashDone = true
        }
    }
}
