import SwiftUI

/// One appeal: why the member was suspended, what they wrote, and Approve or Deny.
struct AppealReviewView: View {
    @Environment(AdminViewModel.self) private var admin
    @Environment(\.dismiss) private var dismiss
    let appealID: String

    @State private var note = ""
    @State private var decision: Bool?       // true = approve, false = deny, waiting for the alert
    @State private var isWorking = false
    @State private var finished: Bool?       // the decision that was saved

    var body: some View {
        Group {
            if let finished, let appeal = admin.appeal(withID: appealID) {
                AdminResultView(tag: finished ? "Approved" : "Denied",
                                tagStyle: finished ? .success : .danger,
                                title: finished ? "\(appeal.displayName) can use ActiveHub again"
                                                : "The suspension stays",
                                message: finished
                                    ? "The account is active again. The member will see that their appeal was approved the next time they open the app."
                                    : "The member will see your decision on their Account suspended screen. They cannot appeal this suspension again.",
                                buttonTitle: "Back to appeals") {
                    dismiss()
                }
            } else if let appeal = admin.appeal(withID: appealID) {
                content(appeal)
            } else {
                ContentUnavailableView("Appeal not found", systemImage: "hand.raised.slash")
            }
        }
        .navigationTitle("Review appeal")
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBar()
    }

    private func content(_ appeal: SuspensionAppeal) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    AdminStatusTag(text: appeal.status.title.uppercased(), style: tagStyle(appeal.status))
                    Text(appeal.displayName)
                        .font(.title3.bold())
                        .foregroundStyle(Theme.textPrimary)
                    if !appeal.email.isEmpty {
                        Text(appeal.email)
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    if admin.user(withID: appeal.userID) != nil {
                        NavigationLink(value: AdminRoute.userDetail(appeal.userID)) {
                            Text("View account and history")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.brandPrimary)
                        }
                        .padding(.top, 4)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()

                VStack(alignment: .leading, spacing: 6) {
                    sectionTitle("Suspension")
                    detailRow("Reason", appeal.suspensionReason)
                    detailRow("Length", appeal.suspensionText)
                    if let start = appeal.suspendedAt {
                        detailRow("Since", AdminFormat.day(start))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()

                VStack(alignment: .leading, spacing: 8) {
                    sectionTitle("Their appeal")
                    Text(appeal.message)
                        .font(.body)
                        .foregroundStyle(Theme.textPrimary)
                    Text("Sent \(AdminFormat.day(appeal.createdAt))")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()

                if appeal.status == .pending {
                    decisionForm(appeal)
                } else {
                    VStack(alignment: .leading, spacing: 6) {
                        sectionTitle("Decision")
                        Text("\(appeal.status.title) on \(AdminFormat.day(appeal.decidedAt ?? appeal.createdAt))")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                        if let note = appeal.decisionNote {
                            Text("Note: \(note)")
                                .font(.subheadline)
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .cardStyle()
                }

                if let error = admin.errorMessage {
                    ErrorBanner(message: error)
                }
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .alert(decision == true ? "Approve and lift the suspension?" : "Deny this appeal?",
               isPresented: Binding(get: { decision != nil }, set: { if !$0 { decision = nil } })) {
            Button(decision == true ? "Approve" : "Deny", role: decision == true ? nil : ButtonRole.destructive) {
                let approve = decision == true
                Task { await decide(appeal, approve: approve) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(decision == true
                 ? "\(appeal.displayName)'s account will be active again straight away."
                 : "\(appeal.displayName) stays suspended (\(appeal.suspensionText.lowercased())).")
        }
    }

    private func decisionForm(_ appeal: SuspensionAppeal) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Note to the member (optional)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                TextField("Explain your decision...", text: $note, axis: .vertical)
                    .lineLimit(3...6)
                    .padding(12)
                    .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
                    .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadius).stroke(Theme.border, lineWidth: 1))
            }

            Button {
                decision = true
            } label: {
                if isWorking { ProgressView().tint(Theme.textInverse) } else { Text("Approve and lift suspension") }
            }
            .buttonStyle(.main)
            .disabled(isWorking)

            Button("Deny appeal") { decision = false }
                .buttonStyle(.adminDanger)
                .disabled(isWorking)
        }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Theme.textSecondary)
    }

    private func detailRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .frame(width: 70, alignment: .leading)
            Text(value)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.textPrimary)
        }
    }

    private func tagStyle(_ status: AppealStatus) -> AdminStatusTag.Style {
        switch status {
        case .pending: return .warning
        case .approved: return .success
        case .denied: return .danger
        }
    }

    private func decide(_ appeal: SuspensionAppeal, approve: Bool) async {
        isWorking = true
        defer { isWorking = false }
        if await admin.decide(appeal, approve: approve, note: note) {
            finished = approve
        }
    }
}

#Preview {
    NavigationStack {
        AppealReviewView(appealID: "preview")
    }
    .environment(AdminViewModel())
}
