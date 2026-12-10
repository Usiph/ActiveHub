//
//  AdminTabView.swift
//  ActiveHub
//
//  Created by BP-36-201-03 on 29/11/2026.
//

import Foundation
import SwiftUI

// Admin tab bar. Overview, Reports, Users and Library belong to the admin features.
struct AdminTabView: View {
    var body: some View {
        TabView {
            Tab("Overview", systemImage: "chart.bar") {
                NavigationStack {
                    PlaceholderScreen(title: "Overview", owner: "Admin features",
                                      systemImage: "chart.bar")
                }
            }

            Tab("Reports", systemImage: "flag") {
                NavigationStack {
                    PlaceholderScreen(title: "Reports", owner: "Admin features",
                                      systemImage: "flag")
                }
            }

            Tab("Users", systemImage: "person.3") {
                NavigationStack {
                    PlaceholderScreen(title: "Users", owner: "Admin features",
                                      systemImage: "person.3")
                }
            }

            Tab("Library", systemImage: "books.vertical") {
                NavigationStack {
                    PlaceholderScreen(title: "Library", owner: "Admin features",
                                      systemImage: "books.vertical")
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
    AdminTabView()
        .environment(AuthViewModel())
}
