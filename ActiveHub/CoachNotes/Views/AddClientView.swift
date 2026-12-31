import Foundation
import SwiftUI

struct AddClientView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel = CoachNotesViewModel()
    @State private var userCode = ""
    @State private var message = ""
    @State private var foundMember: CommunityMember?
    @State private var hasSearched = false
    @State private var showSent = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Add a Client")
                        .font(.title.bold())
                        .foregroundStyle(Theme.textPrimary)

                    Text("Find a member using their ActiveHub User Code.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Member User Code")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)

                    HStack {
                        TextField("Example: AH-48291", text: $userCode)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()

                        Button {
                            Task {
                                foundMember = await viewModel.searchMember(by: userCode)
                                hasSearched = true
                            }
                        } label: {
                            if viewModel.isSaving {
                                ProgressView()
                            } else {
                                Image(systemName: "magnifyingglass")
                            }
                        }
                        .disabled(userCode.trimmingCharacters(in: .whitespaces).isEmpty || viewModel.isSaving)
                    }
                    .padding()
                    .background(Theme.bgCard, in: RoundedRectangle(cornerRadius: 12))
                    .overlay {
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Theme.border, lineWidth: 1)
                    }
                }

                if hasSearched {
                    if let member = foundMember {
                        VStack(alignment: .leading, spacing: 10) {
                            Label("Member Found", systemImage: "checkmark.circle.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.successText)

                            Text(member.name)
                                .font(.headline)
                                .foregroundStyle(Theme.textPrimary)

                            Text("User Code: \(member.userCode ?? userCode.uppercased())")
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.bgCard, in: RoundedRectangle(cornerRadius: 12))
                    } else {
                        Label("No member found with that User Code.", systemImage: "exclamationmark.circle")
                            .font(.subheadline)
                            .foregroundStyle(.orange)
                            .padding()
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Invitation Message (Optional)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)

                    TextField("Write a short message...", text: $message, axis: .vertical)
                        .lineLimit(3...5)
                        .padding()
                        .background(Theme.bgCard, in: RoundedRectangle(cornerRadius: 12))
                        .overlay {
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Theme.border, lineWidth: 1)
                        }
                }

                Button {
                    guard let member = foundMember else { return }

                    Task {
                        let sent = await viewModel.sendInvitation(to: member, message: message)
                        if sent {
                            showSent = true
                        }
                    }
                } label: {
                    HStack {
                        if viewModel.isSaving {
                            ProgressView().tint(Theme.textInverse)
                        } else {
                            Image(systemName: "paperplane.fill")
                        }

                        Text(viewModel.isSaving ? "Sending..." : "Send Invitation")
                    }
                    .font(.headline)
                    .foregroundStyle(Theme.textInverse)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Theme.brandPrimary, in: RoundedRectangle(cornerRadius: 12))
                }
                .disabled(foundMember == nil || viewModel.isSaving)

                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
            .padding(Theme.screenPadding)
            .frame(maxWidth: 700)
        }
        .background(Theme.bgScreen)
        .navigationTitle("Add Client")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Invitation Sent", isPresented: $showSent) {
            Button("Done") {
                dismiss()
            }
        } message: {
            Text("Your invitation has been sent to \(foundMember?.name ?? "the member").")
        }
    }
}

#Preview {
    NavigationStack {
        AddClientView()
    }
}