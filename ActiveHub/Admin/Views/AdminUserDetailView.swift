import SwiftUI

/// "User details": one account, its moderation history, and Warn / Suspend / Restore.
struct AdminUserDetailView: View {
    @Environment(AdminViewModel.self) private var admin
    @Environment(\.dismiss) private var dismiss
    let userID: String

    @State private var history: [ModerationEntry] = []
    @State private var confirmRestore = false
    @State private var restoredName: String?

    var body: some View {
        Group {
            if let restoredName {
                AdminResultView(tag: "Account restored", tagStyle: .success,
                                title: "\(restoredName) restored",
                                message: "\(restoredName) can use ActiveHub again. The account is no longer suspended.",
                                buttonTitle: "Back to users") { dismiss() }
            } else if let user = admin.user(withID: userID) {
                content(for: user)
            } else {
                ContentUnavailableView("User not found", systemImage: "person.slash")
            }
        }
        .navigationTitle("User details")
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBar()
        .task(id: historyKey) {
            history = await admin.history(forUserID: userID)
        }
    }

    /// Changes after a warning, suspension or restore, so the history is read again.
    private var historyKey: String {
        guard let user = admin.user(withID: userID) else { return "" }
        return "\(user.warningCount)-\(user.suspensionCount)-\(user.accountStatus.rawValue)"
    }

    private func content(for user: AdminUser) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 10) {
                        AdminAvatar(name: user.displayName)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(user.displayName)
                                .font(.headline)
                                .foregroundStyle(Theme.textPrimary)
                            Text(user.subtitle)
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Spacer()
                        AdminStatusTag(text: user.statusTitle, style: user.statusStyle)
                    }
                    if !user.email.isEmpty {
                        Text(user.email)
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    if user.isSuspended {
                        Text("Suspended · \(user.suspensionReason ?? "No reason") · \(user.suspensionText)")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.dangerText)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()

                VStack(alignment: .leading, spacing: 10) {
                    Text("Moderation history")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    HStack {
                        countItem(admin.reportCount(forUserID: user.id), "Reports")
                        countItem(user.warningCount, "Warnings")
                        countItem(user.suspensionCount, "Suspensions")
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()

                VStack(alignment: .leading, spacing: 8) {
                    Text("History")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    if history.isEmpty {
                        Text("No moderation actions yet.")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    } else {
                        ForEach(history) { entry in
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(entry.kind.title) · \(AdminFormat.day(entry.createdAt))")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                if !entry.detail.isEmpty {
                                    Text(entry.detail)
                                        .font(.caption)
                                        .foregroundStyle(Theme.textSecondary)
                                }
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()

                NavigationLink(value: AdminRoute.warnUser(userID: user.id, name: user.displayName, reportID: nil)) {
                    Text("Warn user")
                }
                .buttonStyle(.main)

                if user.isSuspended {
                    Button("Restore account") { confirmRestore = true }
                        .buttonStyle(.outline)
                } else {
                    NavigationLink(value: AdminRoute.suspendUser(userID: user.id)) {
                        Text("Suspend user")
                    }
                    .buttonStyle(.adminDanger)
                }
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .alert("Restore \(user.displayName)?", isPresented: $confirmRestore) {
            Button("Restore") {
                Task {
                    if await admin.restore(user) {
                        restoredName = user.displayName
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The account will no longer be suspended.")
        }
    }

    private func countItem(_ value: Int, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(value)")
                .font(.title3.bold())
                .foregroundStyle(Theme.brandPrimary)
            Text(label)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
