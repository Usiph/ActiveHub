import SwiftUI

/// Bottom sheet: pick a reason and how long, then suspend.
struct SuspendUserSheet: View {
    @Environment(AdminViewModel.self) private var admin
    @Environment(\.dismiss) private var dismiss
    let user: AdminUser
    let onSuspended: () -> Void

    @State private var reason: ModerationReason = .spam
    @State private var duration: SuspensionDuration = .sevenDays
    @State private var confirm = false
    @State private var isWorking = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Suspend \(user.displayName)")
                    .font(.title3.bold())
                    .foregroundStyle(Theme.textPrimary)
                Text("Pick a reason and how long. The member sees this message the next time they open the app.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Reason")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                AdminChoiceGrid(options: ModerationReason.allCases, selection: $reason) { $0.title }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Duration · \(duration.title)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                AdminChoiceGrid(options: SuspensionDuration.allCases, selection: $duration) { $0.title }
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
        }
        .padding(Theme.screenPadding)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .alert(confirmTitle, isPresented: $confirm) {
            Button("Confirm suspension", role: .destructive) {
                Task { await suspend() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Reason: \(reason.title). The member will see this reason when they open ActiveHub.")
        }
    }

    private var confirmTitle: String {
        duration == .permanent
            ? "Suspend \(user.displayName) permanently?"
            : "Suspend \(user.displayName) for \(duration.title)?"
    }

    private func suspend() async {
        isWorking = true
        defer { isWorking = false }
        if await admin.suspend(user, reason: reason, duration: duration) {
            onSuspended()
            dismiss()
        }
    }
}
