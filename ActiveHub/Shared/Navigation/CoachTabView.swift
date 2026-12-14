//
//  CoachTabView.swift
//  ActiveHub
//
//  Created by BP-36-201-03 on 29/11/2026.
//

import Foundation
import SwiftUI

// Coach tab bar. Clients and Plans belong to the coach features and stay placeholders for now.
struct CoachTabView: View {
    var body: some View {
        TabView {
            Tab("Clients", systemImage: "person.2") {
                NavigationStack {
                    PlaceholderScreen(title: "Clients", owner: "Coach features",
                                      systemImage: "person.2")
                }
            }

            Tab("Plans", systemImage: "list.clipboard") {
                NavigationStack {
                    PlaceholderScreen(title: "Plans", owner: "Coach features",
                                      systemImage: "list.clipboard")
                }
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
    CoachTabView()
        .environment(AuthViewModel())
}
