import SwiftUI

struct EditChallengeView: View {
    @State private var viewModel: EditChallengeViewModel
    let onSaved: (Challenge) -> Void

    @Environment(\.dismiss) private var dismiss

    init(challenge: Challenge, onSaved: @escaping (Challenge) -> Void) {
        _viewModel = State(initialValue: EditChallengeViewModel(challenge: challenge))
        self.onSaved = onSaved
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Challenge name", text: $viewModel.title)
                        .textInputAutocapitalization(.words)
                    if viewModel.triedToSave, let error = viewModel.titleError {
                        errorText(error)
                    }
                }

                Section {
                    LabeledContent("Type") {
                        HStack(spacing: 6) {
                            Image(systemName: viewModel.original.metric.icon)
                                .foregroundStyle(Theme.brandPrimary)
                            Text(viewModel.original.metric.title)
                        }
                    }
                    LabeledContent("How to win", value: viewModel.original.mode.title)
                    if viewModel.original.mode != .mostTotal {
                        LabeledContent(viewModel.original.mode == .dailyGoal ? "Goal each day" : "Target",
                                       value: viewModel.original.metric.format(viewModel.original.target))
                    }
                    LabeledContent("Starts",
                                   value: viewModel.original.startDate.formatted(date: .abbreviated, time: .omitted))
                    DatePicker("Ends", selection: $viewModel.endDay,
                               in: viewModel.endRange, displayedComponents: .date)
                    LabeledContent("Length", value: viewModel.lengthText)
                } header: {
                    Text("When")
                } footer: {
                    Text("You can make it longer or shorter. The type, how to win and the start date can't change once it's made, so nobody's score is lost.")
                }

                Section {
                    LabeledContent("In the challenge", value: "\(viewModel.original.participantIDs.count) people")
                    NavigationLink {
                        SelectFriendsView(selected: viewModel.newFriends,
                                          locked: viewModel.currentMemberIDs) { picked in
                            viewModel.newFriends = picked
                        }
                    } label: {
                        LabeledContent("Add friends", value: viewModel.newFriendsText)
                    }
                    if let error = viewModel.membersError {
                        errorText(error)
                    }
                } header: {
                    Text("People")
                } footer: {
                    Text("New people start at 0 and their score counts from when they log.")
                }

                Section {
                    Button {
                        Task {
                            if let updated = await viewModel.save() {
                                onSaved(updated)
                                dismiss()
                            }
                        }
                    } label: {
                        if viewModel.isSaving {
                            ProgressView().frame(maxWidth: .infinity)
                        } else {
                            Text("Save changes")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .foregroundStyle(Theme.textInverse)
                    .listRowBackground(viewModel.hasChanges ? Theme.brandAccent : Theme.brandAccent.opacity(0.4))
                    .disabled(viewModel.isSaving || !viewModel.hasChanges)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.bgScreen)
            .navigationTitle("Edit Challenge")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .tint(Theme.brandPrimary)
            .alert("Something went wrong", isPresented: showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
    }

    private func errorText(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.circle")
            .font(.footnote)
            .foregroundStyle(Theme.dangerText)
    }

    private var showError: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )
    }
}

#Preview {
    EditChallengeView(challenge: Challenge.samples[0]) { _ in }
}
