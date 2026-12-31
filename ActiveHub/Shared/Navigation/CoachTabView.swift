//
//  CoachTabView.swift
//  ActiveHub
//
//  Created by BP-36-201-03 on 29/11/2026.
//

import Foundation
import SwiftUI

struct CoachTabView: View {
    var body: some View {
        TabView {
            Tab("Clients", systemImage: "person.2") {
                NavigationStack {
                    CoachClientsView()
                }
            }

            Tab("Plans", systemImage: "list.clipboard") {
                NavigationStack {
                    PlaceholderScreen(
                        title: "Plans",
                        owner: "Coach features",
                        systemImage: "list.clipboard"
                    )
                }
            }

            Tab("Notes", systemImage: "note.text") {
                NavigationStack {
                    CoachNotesView()
                }
            }

            Tab("Profile", systemImage: "person.crop.circle") {
                NavigationStack {
                    ProfileView()
                }
            }
        }
        .activeHubStyle()
        .tint(Theme.accent)
    }
}

#Preview {
    CoachTabView()
        .environment(AuthViewModel())
}