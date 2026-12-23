
import SwiftUI

struct AddClientView: View {

    @Environment(\.dismiss) private var dismiss

    @State private var userCode = ""
    @State private var message = ""
    @State private var isSearching = false
    @State private var memberFound = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                // MARK: - Header

                VStack(alignment: .leading, spacing: 6) {
                    Text("Add a Client")
                        .font(.title.bold())
                        .foregroundStyle(Theme.textPrimary)

                    Text("Search for a member using their User Code.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }

                // MARK: - Member Search

                VStack(alignment: .leading, spacing: 8) {
                    Text("Member User Code")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)

                    HStack {
                        TextField("Enter User Code", text: $userCode)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()

                        Button {
                            // Firebase search will be added later.
                            isSearching = true
                        } label: {
                            if isSearching {
                                ProgressView()
                            } else {
                                Image(systemName: "magnifyingglass")
                            }
                        }
                        .disabled(userCode.isEmpty)
                    }
                    .padding()
                    .background(Theme.bgCard, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Theme.border, lineWidth: 1)
                    )
                }

                // MARK: - Member Result

                if memberFound {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Member Found", systemImage: "checkmark.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.successText)

                        Text("Member Name")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)

                        Text("Ready to send an invitation.")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.bgCard, in: RoundedRectangle(cornerRadius: 12))
                }

                // MARK: - Invitation Message

                VStack(alignment: .leading, spacing: 8) {
                    Text("Invitation Message (Optional)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)

                    TextField("Write a short message...", text: $message, axis: .vertical)
                        .lineLimit(3...5)
                        .padding()
                        .background(Theme.bgCard, in: RoundedRectangle(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Theme.border, lineWidth: 1)
                        )
                }

                // MARK: - Send Invitation

                Button {
                    // Firebase invitation will be added later.
                } label: {
                    Label("Send Invitation", systemImage: "paperplane.fill")
                        .font(.headline)
                        .foregroundStyle(Theme.textInverse)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Theme.brandPrimary, in: RoundedRectangle(cornerRadius: 12))
                }
                .disabled(!memberFound)

                // MARK: - Pending Invitations

                VStack(alignment: .leading, spacing: 10) {
                    Text("Pending Invitations")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)

                    Text("No pending invitations.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(Theme.bgCard, in: RoundedRectangle(cornerRadius: 12))
                }
            }
            .padding(Theme.screenPadding)
            .frame(maxWidth: 700)
        }
        .background(Theme.bgScreen)
        .navigationTitle("Add Client")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        AddClientView()
    }
}
