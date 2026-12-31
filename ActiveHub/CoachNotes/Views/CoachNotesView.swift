//
//  CoachNotesView.swift
//  ActiveHub
//
//  Created by BP-36-201-17 on 23/12/2026.
//

import Foundation
import SwiftUI
import FirebaseAuth

struct CoachNotesView: View {
    @State private var viewModel = CoachNotesViewModel()

    @State private var selectedMemberID = ""
    @State private var selectedType: CoachNoteType = .note
    @State private var message = ""
    @State private var isPublicTip = false

    @State private var editingNote: CoachNote?
    @State private var showDeleteConfirmation = false
    @State private var noteToDelete: CoachNote?

    private var selectedMember: CommunityMember? {
        viewModel.clients.first { $0.id == selectedMemberID }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Coach Notes")
                        .font(.title.bold())
                        .foregroundStyle(Theme.textPrimary)

                    Text("Create and manage notes for your clients.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }

                VStack(alignment: .leading, spacing: 14) {
                    Text(editingNote == nil ? "Create a Note" : "Edit Note")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)

                    VStack(alignment: .leading, spacing: 7) {
                        Text("Client")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)

                        if viewModel.clients.isEmpty {
                            Text("You need an accepted client before creating a note.")
                                .font(.subheadline)
                                .foregroundStyle(Theme.textSecondary)
                                .padding()
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Theme.bgScreen, in: RoundedRectangle(cornerRadius: 10))
                        } else {
                            Picker("Select Client", selection: $selectedMemberID) {
                                Text("Select a client").tag("")

                                ForEach(viewModel.clients) { client in
                                    Text(client.name).tag(client.id)
                                }
                            }
                            .pickerStyle(.menu)
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Theme.bgScreen, in: RoundedRectangle(cornerRadius: 10))
                        }
                    }

                    VStack(alignment: .leading, spacing: 7) {
                        Text("Note Type")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)

                        Picker("Note Type", selection: $selectedType) {
                            ForEach(CoachNoteType.allCases) { type in
                                Text(type.title).tag(type)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    VStack(alignment: .leading, spacing: 7) {
                        Text("Message")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)

                        TextEditor(text: $message)
                            .frame(minHeight: 130)
                            .padding(8)
                            .scrollContentBackground(.hidden)
                            .background(Theme.bgScreen, in: RoundedRectangle(cornerRadius: 10))
                            .overlay {
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Theme.border, lineWidth: 1)
                            }
                    }

                    Toggle(isOn: $isPublicTip) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Public Tip")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.textPrimary)

                            Text("Mark this note as a tip that can be shared publicly.")
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                    .tint(Theme.brandPrimary)

                    Button {
                        Task {
                            await saveNote()
                        }
                    } label: {
                        HStack {
                            if viewModel.isSaving {
                                ProgressView().tint(Theme.textInverse)
                            } else {
                                Image(systemName: editingNote == nil ? "paperplane.fill" : "checkmark")
                            }

                            Text(viewModel.isSaving
                                 ? "Saving..."
                                 : (editingNote == nil ? "Save Note" : "Update Note"))
                        }
                        .font(.headline)
                        .foregroundStyle(Theme.textInverse)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Theme.brandPrimary, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(
                        viewModel.isSaving ||
                        message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                        (editingNote == nil && selectedMember == nil)
                    )

                    if editingNote != nil {
                        Button("Cancel Editing") {
                            clearForm()
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding()
                .background(Theme.bgCard, in: RoundedRectangle(cornerRadius: 14))

                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                }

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
                            .background(Theme.bgCard, in: RoundedRectangle(cornerRadius: 12))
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
                                        .background(Theme.bgScreen, in: Capsule())
                                }

                                Text(note.message)
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.textSecondary)

                                Text(note.createdAt.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption)
                                    .foregroundStyle(Theme.textSecondary)

                                if let reply = note.replyMessage {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Client Reply")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(Theme.textSecondary)

                                        Text(reply)
                                            .font(.subheadline)
                                            .foregroundStyle(Theme.textPrimary)
                                    }
                                }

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
                                        noteToDelete = note
                                        showDeleteConfirmation = true
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                            .font(.caption)
                                    }
                                }
                            }
                            .padding()
                            .background(Theme.bgCard, in: RoundedRectangle(cornerRadius: 12))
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
            await viewModel.loadClients()
        }
        .refreshable {
            await viewModel.loadClients()
        }
        .confirmationDialog(
            "Delete this note?",
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete Note", role: .destructive) {
                guard let note = noteToDelete else { return }

                Task {
                    await viewModel.delete(note)
                }
            }

            Button("Cancel", role: .cancel) {
                noteToDelete = nil
            }
        }
    }

    private func saveNote() async {
        let cleanMessage = message.trimmingCharacters(in: .whitespacesAndNewlines)

        if let editingNote {
            var updated = editingNote
            updated.type = selectedType
            updated.message = cleanMessage
            updated.isPublicTip = isPublicTip

            if await viewModel.editNote(updated) {
                clearForm()
            }
        } else if let member = selectedMember {
            let saved = await viewModel.addNote(
                memberID: member.id,
                memberName: member.name,
                type: selectedType,
                message: cleanMessage,
                isPublicTip: isPublicTip
            )

            if saved {
                clearForm()
            }
        }
    }

    private func startEditing(_ note: CoachNote) {
        editingNote = note
        selectedMemberID = note.memberID
        selectedType = note.type
        message = note.message
        isPublicTip = note.isPublicTip
    }

    private func clearForm() {
        selectedMemberID = ""
        message = ""
        selectedType = .note
        isPublicTip = false
        editingNote = nil
    }
}

#Preview {
    NavigationStack {
        CoachNotesView()
    }
}