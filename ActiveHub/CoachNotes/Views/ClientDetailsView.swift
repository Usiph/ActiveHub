//
//  ClientDetailsView.swift
//  ActiveHub
//
//  Created by BP-36-201-17 on 23/12/2026.
//



import SwiftUI
import FirebaseAuth

struct ClientDetailsView: View {
    let memberID: String
    let memberName: String

    @State private var viewModel = CoachNotesViewModel()

    private var clientNotes: [CoachNote] {
        viewModel.notes(for: memberID)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(Theme.brandPrimary)

                    Text(memberName)
                        .font(.title.bold())
                        .foregroundStyle(Theme.textPrimary)

                    Text("Client Details")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Client Information")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)

                    infoRow(title: "Name", value: memberName)
                    infoRow(title: "Member ID", value: memberID)
                }
                .padding()
                .background(
                    Theme.bgCard,
                    in: RoundedRectangle(cornerRadius: 12)
                )

                NavigationLink {
                    WriteNoteView(
                        memberID: memberID,
                        memberName: memberName
                    )
                } label: {
                    Label("Write a Note", systemImage: "square.and.pencil")
                        .font(.headline)
                        .foregroundStyle(Theme.textInverse)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            Theme.brandPrimary,
                            in: RoundedRectangle(cornerRadius: 12)
                        )
                }

                HStack(spacing: 12) {
                    summaryCard(
                        title: "Total Notes",
                        value: "\(clientNotes.count)",
                        icon: "note.text"
                    )

                    summaryCard(
                        title: "Unread Notes",
                        value: "\(clientNotes.filter { !$0.isRead }.count)",
                        icon: "envelope"
                    )
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Coach Notes")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)

                    if viewModel.isLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding()
                    } else if clientNotes.isEmpty {
                        Text("No notes have been written for this client yet.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                            .background(
                                Theme.bgCard,
                                in: RoundedRectangle(cornerRadius: 12)
                            )
                    } else {
                        ForEach(clientNotes) { note in
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Text(note.type.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(Theme.brandPrimary)

                                    Spacer()

                                    if !note.isRead {
                                        Text("Unread")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(.orange)
                                    }
                                }

                                Text(note.message)
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.textPrimary)

                                Text(note.createdAt.formatted(
                                    date: .abbreviated,
                                    time: .shortened
                                ))
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)

                                if let reply = note.replyMessage {
                                    Divider()

                                    Text("Client Reply")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(Theme.textSecondary)

                                    Text(reply)
                                        .font(.subheadline)
                                        .foregroundStyle(Theme.textPrimary)
                                }
                            }
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                Theme.bgCard,
                                in: RoundedRectangle(cornerRadius: 12)
                            )
                        }
                    }
                }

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
        .navigationTitle("Client Details")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if let coachID = Auth.auth().currentUser?.uid {
                await viewModel.loadNotes(for: coachID)
            }
        }
    }

    private func infoRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(Theme.textSecondary)

            Spacer()

            Text(value)
                .foregroundStyle(Theme.textPrimary)
        }
        .font(.subheadline)
    }

    private func summaryCard(
        title: String,
        value: String,
        icon: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Theme.brandPrimary)

            Text(value)
                .font(.title.bold())
                .foregroundStyle(Theme.textPrimary)

            Text(title)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(
            Theme.bgCard,
            in: RoundedRectangle(cornerRadius: 12)
        )
    }
}

#Preview {
    NavigationStack {
        ClientDetailsView(
            memberID: "demo-member",
            memberName: "Ahmed"
        )
    }
}
