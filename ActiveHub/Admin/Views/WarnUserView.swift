import SwiftUI

/// "Warn user": write a warning message for a member.
struct WarnUserView: View {
    @Environment(AdminViewModel.self) private var admin
    @Environment(\.dismiss) private var dismiss
    let userID: String
    let userName: String
    let reportID: String?

    @State private var message = ""
    @State private var isSending = false
    @State private var isSent = false

    private var trimmedMessage: String {
        message.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        Group {
            if isSent {
                AdminResultView(tag: "Sent", tagStyle: .success,
                                title: "Warning sent to \(userName)",
                                message: "The member will see the warning the next time they open ActiveHub. It is also saved in their moderation history.",
                                buttonTitle: reportID == nil ? "Back to user" : "Back to report") {
                    dismiss()
                }
            } else {
                form
            }
        }
        .navigationTitle("Warn user")
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBar()
    }

    private var form: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(userName) · Member")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Text("The member will see this message the next time they open the app.")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Warning message")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                    TextField("Write a clear warning and explain what should change...",
                              text: $message, axis: .vertical)
                        .lineLimit(5...10)
                        .padding(12)
                        .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
                        .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadius).stroke(Theme.border, lineWidth: 1))
                    Text("Keep the message clear and respectful.")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }

                Button {
                    Task { await send() }
                } label: {
                    if isSending {
                        ProgressView().tint(Theme.textInverse)
                    } else {
                        Text("Send warning")
                    }
                }
                .buttonStyle(.main)
                .disabled(trimmedMessage.isEmpty || isSending)

                Button("Cancel") { dismiss() }
                    .buttonStyle(.outline)

                if let error = admin.errorMessage {
                    ErrorBanner(message: error)
                }
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
    }

    private func send() async {
        isSending = true
        defer { isSending = false }
        if await admin.warn(userID: userID, message: trimmedMessage, reportID: reportID) {
            isSent = true
        }
    }
}

#Preview {
    NavigationStack {
        WarnUserView(userID: "preview", userName: "user_83", reportID: nil)
    }
    .environment(AdminViewModel())
}
