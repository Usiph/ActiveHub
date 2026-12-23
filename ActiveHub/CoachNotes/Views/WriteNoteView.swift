//
//  WriteNoteView.swift
//  ActiveHub
//
//  Created by BP-36-201-17 on 23/12/2026.
//


import SwiftUI

struct WriteNoteView: View {
    let memberID: String
    let memberName: String

    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = CoachNotesViewModel()

    @State private var selectedType: CoachNoteType = .note
    @State private var message = ""
    @State private var isPublicTip = false

    private var canSave: Bool {
        !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Write a Note")
                        .font(.title.bold())
                        .foregroundStyle(Theme.textPrimary)

                    Text("Create a note for \(memberName).")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Client")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)

                    HStack(spacing: 12) {
                        Image(systemName: "person.crop.circle.fill")
                            .font(.title2)
                            .foregroundStyle(Theme.brandPrimary)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(memberName)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.textPrimary)

                            Text("Member ID: \(memberID)")
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)
                        }

                        Spacer()
                    }
                    .padding()
                    .background(Theme.bgCard, in: RoundedRectangle(cornerRadius: 12))
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Note Type")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)

                    Picker("Note Type", selection: $selectedType) {
                        ForEach(CoachNoteType.allCases) { type in
                            Text(type.title).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Message")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)

                    TextEditor(text: $message)
                        .frame(minHeight: 180)
                        .padding(8)
                        .scrollContentBackground(.hidden)
                        .background(
                            Theme.bgCard,
                            in: RoundedRectangle(cornerRadius: 12)
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Theme.border, lineWidth: 1)
                        }
                }

                Toggle(isOn: $isPublicTip) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Public Tip")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)

                        Text("Mark this note as a tip that can be shared publicly.")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                .tint(Theme.brandPrimary)
                .padding()
                .background(Theme.bgCard, in: RoundedRectangle(cornerRadius: 12))

                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }

                Button {
                    Task {
                        let saved = await viewModel.addNote(
                            memberID: memberID,
                            memberName: memberName,
                            type: selectedType,
                            message: message.trimmingCharacters(
                                in: .whitespacesAndNewlines
                            ),
                            isPublicTip: isPublicTip
                        )

                        if saved {
                            dismiss()
                        }
                    }
                } label: {
                    HStack {
                        if viewModel.isSaving {
                            ProgressView()
                                .tint(Theme.textInverse)
                        } else {
                            Image(systemName: "paperplane.fill")
                        }

                        Text(viewModel.isSaving ? "Saving..." : "Save Note")
                    }
                    .font(.headline)
                    .foregroundStyle(Theme.textInverse)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        canSave && !viewModel.isSaving
                            ? Theme.brandPrimary
                            : Theme.textSecondary,
                        in: RoundedRectangle(cornerRadius: 12)
                    )
                }
                .disabled(!canSave || viewModel.isSaving)
            }
            .padding(Theme.screenPadding)
            .frame(maxWidth: 700)
        }
        .background(Theme.bgScreen)
        .navigationTitle("Write Note")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        WriteNoteView(
            memberID: "demo-member",
            memberName: "Ahmed"
        )
    }
}
