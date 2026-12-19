import SwiftUI

/// Bottom sheet: choose why the coach application is rejected.
struct RejectCoachSheet: View {
    @Environment(AdminViewModel.self) private var admin
    @Environment(\.dismiss) private var dismiss
    let request: CoachRequest
    let onRejected: () -> Void

    @State private var reason: CoachRejectionReason = .unreadableCertificate
    @State private var isWorking = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Reject \(request.name)")
                    .font(.title3.bold())
                    .foregroundStyle(Theme.textPrimary)
                Text("The coach sees this reason and can update the application and apply again.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Reason")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                AdminChoiceGrid(options: CoachRejectionReason.allCases, selection: $reason) { $0.title }
                Text(reason.message)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }

            Button {
                Task { await reject() }
            } label: {
                if isWorking {
                    ProgressView().tint(Theme.textInverse)
                } else {
                    Text("Reject application")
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
    }

    private func reject() async {
        isWorking = true
        defer { isWorking = false }
        if await admin.reject(request, reason: reason) {
            onRejected()
            dismiss()
        }
    }
}
