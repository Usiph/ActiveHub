//
//  AdminTabView.swift
//  ActiveHub
//
//  Created by BP-36-201-03 on 29/11/2026.
//

import Foundation
import SwiftUI

// Admin tab bar. Overview, Reports, Users and Library belong to the admin features (Feature 10).
struct AdminTabView: View {
    // Shared by every admin tab, so a change on one tab shows on the others
    @State private var admin = AdminViewModel()

    var body: some View {
        TabView {
            Tab("Overview", systemImage: "chart.bar") {
                NavigationStack {
                    AdminOverviewView()
                        .adminDestinations()
                }
            }

            Tab("Reports", systemImage: "flag") {
                NavigationStack {
                    AdminReportsView()
                        .adminDestinations()
                }
            }

            Tab("Users", systemImage: "person.3") {
                NavigationStack {
                    AdminUsersView()
                        .adminDestinations()
                }
            }

            Tab("Library", systemImage: "books.vertical") {
                NavigationStack {
                    AdminLibraryView()
                        .adminDestinations()
                }
            }

            Tab("Profile", systemImage: "person.crop.circle") {
                NavigationStack {
                    ProfileView()
                }
            }
        }
        .tint(Theme.accent)
        .environment(admin)
        .task { await admin.loadIfNeeded() }
    }
}

#Preview {
    AdminTabView()
        .environment(AuthViewModel())
}
