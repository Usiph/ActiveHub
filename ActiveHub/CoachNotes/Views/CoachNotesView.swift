//
//  CoachNotesView.swift
//  ActiveHub
//
//  Created by BP-36-201-17 on 23/12/2026.
//

import SwiftUI
import FirebaseAuth

struct CoachNotesView: View {
    @State private var viewModel = CoachNotesViewModel()

    @State private var selectedType: CoachNoteType = .note
    @State private var memberName = ""
    @State private var memberID = ""
    @State private var message = ""
    @State private var isPublicTip = false

    @State private var editingNote: CoachNote?
    @State private var isEditing = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                // MARK: - Header
                VStack(alignment: .leading, spacing: 6) {
                    Text("Coach Notes")
                        .font(.title.bold())
                        .foregroundStyle(Theme.textPrimary)

                    Text("Share guidance and feedback with your clients.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }

                // MARK: - Note Form
                VStack(alignment: .leading, spacing: 14) {
                    Text(isEditing ? "Edit Note" : "New Note")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)

                    if !isEditing {
                        TextField("Client name", text: $memberName)
                            .textFieldStyle(.roundedBorder)

                        TextField("Client ID", text: $memberID)
                            .textFieldStyle(.roundedBorder)
                    }

                    Picker("Note Type", selection: $selectedType) {
                        ForEach(CoachNoteType.allCases) { type in
                            Text(type.title).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)

                    Text("Message")
                        .font(.subheadline.bold())
                        .foregroundStyle(Theme.textPrimary)

                    TextEditor(text: $message)
                        .frame(minHeight: 120)
                        .padding(6)
                        .background(Theme.bgScreen)
                        .clipShape(RoundedRectangle(cornerRadius: 10))

                    Toggle("Share as a public tip", isOn: $isPublicTip)
                        .tint(Theme.brandPrimary)

                    Button {
                        Task {
                            if isEditing, var note = editingNote {
                                note.type = selectedType
                                note.message = message.trimmingCharacters(in: .whitespacesAndNewlines)
                                note.isPublicTip = isPublicTip

                                let saved = await viewModel.editNote(note)

                                if saved {
                                    clearForm()
                                }
                            } else {
                                let saved = await viewModel.addNote(
                                    memberID: memberID.trimmingCharacters(in: .whitespacesAndNewlines),
                                    memberName: memberName.trimmingCharacters(in: .whitespacesAndNewlines),
                                    type: selectedType,
                                    message: message.trimmingCharacters(in: .whitespacesAndNewlines),
                                    isPublicTip: isPublicTip
                                )

                                if saved {
                                    clearForm()
                                }
                            }
                        }
                    } label: {
                        HStack {
                            if viewModel.isSaving {
                                ProgressView()
                                    .tint(Theme.textInverse)
                            } else {
                                Label(
                                    isEditing ? "Update Note" : "Save Note",
                                    systemImage: isEditing ? "checkmark" : "paperplane.fill"
                                )
                            }
                        }
                        .font(.headline)
                        .foregroundStyle(Theme.textInverse)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            Theme.brandPrimary,
                            in: RoundedRectangle(cornerRadius: 12)
                        )
                    }
                    .disabled(
                        viewModel.isSaving ||
                        message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                        (!isEditing && (
                            memberName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                            memberID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ))
                    )

                    if isEditing {
                        Button("Cancel Editing") {
                            clearForm()
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding()
                .background(
                    Theme.bgCard,
                    in: RoundedRectangle(cornerRadius: 14)
                )

                // MARK: - Error
                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.red.opacity(0.08),
                                    in: RoundedRectangle(cornerRadius: 10))
                }

                // MARK: - Created Notes
                VStack(alignment: .leading, spacing: 12) {
                    Text("Created Notes")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)

                    if viewModel.isLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding()

                    } else if viewModel.notes.isEmpty {
                        Text("No notes created yet.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                            .background(
                                Theme.bgCard,
                                in: RoundedRectangle(cornerRadius: 12)
                            )

                    } else {
                        ForEach(viewModel.notes) { note in
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text(note.memberName)
                                        .font(.headline)
                                        .foregroundStyle(Theme.textPrimary)

                                    Spacer()

                                    Text(note.type.title)
                                        .font(.caption.bold())
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(
                                            Theme.bgScreen,
                                            in: Capsule()
                                        )
                                }

                                Text(note.message)
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.textSecondary)

                                Text(note.createdAt.formatted(
                                    date: .abbreviated,
                                    time: .shortened
                                ))
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)

                                HStack {
                                    if note.isPublicTip {
                                        Label("Public Tip", systemImage: "globe")
                                            .font(.caption)
                                            .foregroundStyle(Theme.textSecondary)
                                    }

                                    Spacer()

                                    Button {
                                        startEditing(note)
                                    } label: {
                                        Label("Edit", systemImage: "pencil")
                                            .font(.caption)
                                    }

                                    Button(role: .destructive) {
                                        viewModel.delete(note)
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                            .font(.caption)
                                    }
                                }
                            }
                            .padding()
                            .background(
                                Theme.bgCard,
                                in: RoundedRectangle(cornerRadius: 12)
                            )
                        }
                    }
                }
            }
            .padding(Theme.screenPadding)
            .frame(maxWidth: 700)
        }
        .background(Theme.bgScreen)
        .navigationTitle("Coach Notes")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if let coachID = Auth.auth().currentUser?.uid {
                await viewModel.loadNotes(for: coachID)
            } else {
                viewModel.errorMessage = "You must be signed in to load notes."
            }
        }
    }

    // MARK: - Helpers

    private func startEditing(_ note: CoachNote) {
        editingNote = note
        selectedType = note.type
        message = note.message
        isPublicTip = note.isPublicTip
        isEditing = true
    }

    private func clearForm() {
        memberName = ""
        memberID = ""
        message = ""
        selectedType = .note
        isPublicTip = false
        editingNote = nil
        isEditing = false
    }
}

#Preview {
    NavigationStack {
        CoachNotesView()
    }
}
