import SwiftUI

/// "Users": search all member and coach accounts, filter them, and suspend or restore.
struct AdminUsersView: View {
    @Environment(AdminViewModel.self) private var admin
    @State private var search = ""
    @State private var filter: AdminUserFilter = .all
    @State private var userToRestore: AdminUser?
    @State private var successMessage: String?

    var body: some View {
        let list = admin.filteredUsers(search: search, filter: filter)

        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                AdminSearchField(prompt: "Search by name or email", text: $search)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(AdminUserFilter.allCases) { option in
                            AdminChip(title: option.rawValue, isSelected: filter == option) {
                                filter = option
                            }
                        }
                    }
                    .padding(.vertical, 1)
                }

                if let successMessage {
                    SuccessBanner(message: successMessage)
                }
                if let error = admin.errorMessage {
                    ErrorBanner(message: error)
                }

                if admin.isLoading && admin.users.isEmpty {
                    ProgressView("Loading accounts...")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                } else if list.isEmpty {
                    emptyState
                } else {
                    Text(search.isEmpty ? "Accounts" : (list.count == 1 ? "1 result found" : "\(list.count) results found"))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)

                    ForEach(list) { user in
                        userRow(user)
                    }
                }
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .navigationTitle(filter == .coaches ? "Coaches" : (filter == .members ? "Members" : "Users"))
        .refreshable { await admin.reload() }
        .alert("Restore this account?",
               isPresented: Binding(get: { userToRestore != nil }, set: { if !$0 { userToRestore = nil } })) {
            Button("Restore") {
                if let user = userToRestore {
                    Task {
                        if await admin.restore(user) {
                            successMessage = "\(user.displayName) can use ActiveHub again."
                        }
                    }
                }
                userToRestore = nil
            }
            Button("Cancel", role: .cancel) { userToRestore = nil }
        } message: {
            Text("The account will no longer be suspended.")
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(filter == .coaches ? "No coaches found" : "No accounts found")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            Text("There are no accounts matching this search or filter.")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private func userRow(_ user: AdminUser) -> some View {
        HStack(spacing: 10) {
            NavigationLink(value: AdminRoute.userDetail(user.id)) {
                HStack(spacing: 10) {
                    AdminAvatar(name: user.displayName)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(user.displayName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(1)
                        Text(user.subtitle)
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            VStack(alignment: .trailing, spacing: 6) {
                AdminStatusTag(text: user.statusTitle, style: user.statusStyle)
                if user.isSuspended {
                    Button("Restore") { userToRestore = user }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.successText)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .overlay(Capsule().stroke(Theme.successText, lineWidth: 1))
                } else {
                    NavigationLink(value: AdminRoute.suspendUser(userID: user.id)) {
                        Text("Suspend")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.dangerText)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .overlay(Capsule().stroke(Theme.dangerText, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(12)
        .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
    }
}

#Preview {
    NavigationStack {
        AdminUsersView()
            .adminDestinations()
    }
    .environment(AdminViewModel())
}
