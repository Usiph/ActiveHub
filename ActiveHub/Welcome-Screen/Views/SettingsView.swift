//
//  SettingsView.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI

// Settings: appearance, units, reminders, account security and support pages.
struct SettingsView: View {
    @Environment(AuthViewModel.self) private var auth

    // Saved on the phone. RootView reads darkMode, and other features read useMetric.
    @AppStorage("darkMode") private var darkMode = false
    @AppStorage("useMetric") private var useMetric = true

    @State private var showDeleteAlert = false
    @State private var deletePassword = ""
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(spacing: 0) {
                    if auth.appUser?.role == .member {
                        NavigationLink {
                            RemindersView().hidesTabBar()
                        } label: {
                            LinkRow(title: "Reminders", systemImage: "bell")
                        }
                        .buttonStyle(.plain)
                        Divider()
                    }

                    Toggle(isOn: $darkMode) {
                        Label {
                            Text("Dark mode").foregroundStyle(Theme.textPrimary)
                        } icon: {
                            Image(systemName: "moon").foregroundStyle(Theme.brandPrimary)
                        }
                    }
                    .tint(Theme.brandAccent)
                    .padding(14)
                }
                .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
                .shadow(color: .black.opacity(0.04), radius: 6, y: 2)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Units")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Picker("Units", selection: $useMetric) {
                        Text("Metric (kg, cm)").tag(true)
                        Text("Imperial (lb, in)").tag(false)
                    }
                    .pickerStyle(.segmented)
                    Text("Used by all features.")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }
                .cardStyle()

                VStack(spacing: 0) {
                    NavigationLink {
                        AccountSecurityView().hidesTabBar()
                    } label: {
                        LinkRow(title: "Account security", systemImage: "lock")
                    }
                    .buttonStyle(.plain)
                    Divider()
                    if auth.appUser?.role == .member {
                        NavigationLink {
                            PrivacySharingView().hidesTabBar()
                        } label: {
                            LinkRow(title: "Privacy and sharing", systemImage: "hand.raised")
                        }
                        .buttonStyle(.plain)
                        Divider()
                    }
                    NavigationLink {
                        HelpSupportView().hidesTabBar()
                    } label: {
                        LinkRow(title: "Help and support", systemImage: "questionmark.circle")
                    }
                    .buttonStyle(.plain)
                }
                .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
                .shadow(color: .black.opacity(0.04), radius: 6, y: 2)

                if let errorMessage {
                    ErrorBanner(message: errorMessage)
                }

                Button("Delete account") {
                    deletePassword = ""
                    showDeleteAlert = true
                }
                .font(.headline)
                .foregroundStyle(Theme.dangerText)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Theme.dangerBg, in: .rect(cornerRadius: 14))
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Delete your account?", isPresented: $showDeleteAlert) {
            SecureField("Your password", text: $deletePassword)
            Button("Delete", role: .destructive) {
                Task { await deleteAccount() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes your account and all your data. It cannot be undone. Enter your password to confirm.")
        }
    }

    private func deleteAccount() async {
        errorMessage = nil
        do {
            try await auth.deleteAccount(password: deletePassword)
            // Success: RootView returns to Welcome
        } catch {
            errorMessage = AuthViewModel.message(for: error)
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
    .environment(AuthViewModel())
}
