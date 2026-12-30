import SwiftUI

/// Bottom sheet for removing a reported post or comment, with the option to warn
/// the author in the same step. The author is always told their content was removed.
struct RemoveContentSheet: View {
    @Environment(AdminViewModel.self) private var admin
    @Environment(\.dismiss) private var dismiss
    let report: PostReport
    /// Called after it was removed; true when the author was warned too.
    let onRemoved: (Bool) -> Void

    @State private var alsoWarn = true
    @State private var message: String
    @State private var isWorking = false

    init(report: PostReport, onRemoved: @escaping (Bool) -> Void) {
        self.report = report
        self.onRemoved = onRemoved
        _message = State(initialValue: "Your \(report.contentType.lowercased) was removed for \(report.reason.title.lowercased()). Please follow the community guidelines, or your account may be suspended.")
    }

    private var trimmedMessage: String {
        message.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Remove this \(report.contentType.lowercased)?")
                        .font(.title3.bold())
                        .foregroundStyle(Theme.textPrimary)
                    Text("It will be deleted from the community. \(report.authorName) will be told it was removed, and the members who reported it will see the decision.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }

                Text("\"\(report.postText)\"")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(Theme.bgScreen, in: .rect(cornerRadius: Theme.cornerRadius))

                VStack(alignment: .leading, spacing: 10) {
                    Toggle("Also warn \(report.authorName)", isOn: $alsoWarn)
                        .font(.subheadline.weight(.semibold))
                        .tint(Theme.brandAccent)

                    if alsoWarn {
                        TextField("Warning message", text: $message, axis: .vertical)
                            .lineLimit(3...6)
                            .padding(12)
                            .background(Theme.bgScreen, in: .rect(cornerRadius: Theme.cornerRadius))
                        Text("The warning is added to their moderation history and shown the next time they open the app.")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                .cardStyle()

                if let error = admin.errorMessage {
                    ErrorBanner(message: error)
                }

                Button {
                    Task { await remove() }
                } label: {
                    if isWorking {
                        ProgressView().tint(Theme.textInverse)
                    } else {
                        Text(alsoWarn ? "Remove and warn" : "Remove \(report.contentType.lowercased)")
                    }
                }
                .buttonStyle(.adminDanger)
                .disabled(isWorking || (alsoWarn && trimmedMessage.isEmpty))

                Button("Cancel") { dismiss() }
                    .buttonStyle(.outline)
                    .disabled(isWorking)
            }
            .padding(Theme.screenPadding)
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private func remove() async {
        isWorking = true
        defer { isWorking = false }
        let warning = alsoWarn ? trimmedMessage : nil
        if await admin.removeContent(report, warningMessage: warning) {
            onRemoved(alsoWarn)
            dismiss()
        }
    }
}
