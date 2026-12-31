import SwiftUI

/// "Suspend user": the same layout as Warn user. Pick a reason and how long, then suspend.
struct SuspendUserView: View {
    @Environment(AdminViewModel.self) private var admin
    @Environment(\.dismiss) private var dismiss
    let userID: String

    @State private var reason: ModerationReason = .spam
    @State private var duration: SuspensionDuration = .sevenDays
    @State private var confirm = false
    @State private var isWorking = false
    @State private var suspendedUser: AdminUser?

    var body: some View {
        Group {
            if let suspendedUser {
                AdminResultView(tag: "Suspended", tagStyle: .danger,
                                title: "\(suspendedUser.displayName) suspended",
                                message: "\(endText) · \(reason.title). They will see the reason and end date the next time they open ActiveHub. You can restore the account at any time from User details.",
                                buttonTitle: "Back to user") {
                    dismiss()
                }
            } else if let user = admin.user(withID: userID) {
                form(for: user)
            } else {
                ContentUnavailableView("User not found", systemImage: "person.slash")
            }
        }
        .navigationTitle("Suspend user")
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBar()
    }

    /// "Until 4 Jan 2027" or "Permanent"
    private var endText: String {
        duration.endDate(from: Date()).map { "Until \(AdminFormat.dayAndTime($0))" } ?? "Permanent"
    }

    private func form(for user: AdminUser) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(user.displayName) · \(user.role.title)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Text("The member can't use ActiveHub until the suspension ends. They will see the reason and the end date.")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Reason")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                    AdminChoiceGrid(options: ModerationReason.allCases, selection: $reason) { $0.title }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Duration")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                    AdminChoiceGrid(options: SuspensionDuration.allCases, selection: $duration) { $0.title }
                    Text(duration == .permanent
                         ? "Permanent: only an admin can restore the account."
                         : "\(endText). The account becomes active again by itself after this date.")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }

                Button {
                    confirm = true
                } label: {
                    if isWorking {
                        ProgressView().tint(Theme.textInverse)
                    } else {
                        Text("Suspend account")
                    }
                }
                .buttonStyle(.adminDanger)
                .disabled(isWorking)

                Button("Cancel") { dismiss() }
                    .buttonStyle(.outline)
                    .disabled(isWorking)

                if let error = admin.errorMessage {
                    ErrorBanner(message: error)
                }
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .alert(duration == .permanent
               ? "Suspend \(user.displayName) permanently?"
               : "Suspend \(user.displayName) for \(duration.title)?",
               isPresented: $confirm) {
            Button("Confirm suspension", role: .destructive) {
                Task { await suspend(user) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Reason: \(reason.title). \(endText).")
        }
    }

    private func suspend(_ user: AdminUser) async {
        isWorking = true
        defer { isWorking = false }
        if await admin.suspend(user, reason: reason, duration: duration) {
            suspendedUser = user
        }
    }
}

#Preview {
    NavigationStack {
        SuspendUserView(userID: "preview")
    }
    .environment(AdminViewModel())
}
