import FirebaseAuth
import SwiftUI

/// The sheet where a suspended member writes their appeal.
struct AppealFormView: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(\.dismiss) private var dismiss
    let onSent: (SuspensionAppeal?) -> Void

    @State private var message = ""
    @State private var isSending = false
    @State private var errorMessage: String?

    private static let minimumLength = 20

    private var trimmed: String {
        message.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Tell the team why the suspension should be lifted. Be clear and respectful. You can only appeal once for this suspension.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Your appeal")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.textSecondary)
                        TextField("Explain what happened...", text: $message, axis: .vertical)
                            .lineLimit(5...10)
                            .padding(12)
                            .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
                            .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadius).stroke(Theme.border, lineWidth: 1))
                        Text(trimmed.count < Self.minimumLength
                             ? "At least \(Self.minimumLength) characters (\(trimmed.count) so far)."
                             : "Ready to send.")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }

                    Button {
                        Task { await send() }
                    } label: {
                        if isSending { ProgressView().tint(Theme.textInverse) } else { Text("Send appeal") }
                    }
                    .buttonStyle(.main)
                    .disabled(trimmed.count < Self.minimumLength || isSending)

                    if let errorMessage {
                        ErrorBanner(message: errorMessage)
                    }
                }
                .padding(Theme.screenPadding)
                .formWidth()
            }
            .background(Theme.bgScreen)
            .navigationTitle("Appeal suspension")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func send() async {
        guard let uid = auth.firebaseUser?.uid else { return }
        isSending = true
        defer { isSending = false }
        do {
            let appeal = try await MemberModerationService.submitAppeal(
                userID: uid,
                name: auth.appUser?.name ?? "",
                email: auth.firebaseUser?.email ?? auth.appUser?.email ?? "",
                message: trimmed)
            onSent(appeal)
            dismiss()
        } catch {
            errorMessage = "Couldn't send your appeal. Check your connection and try again."
        }
    }
}
