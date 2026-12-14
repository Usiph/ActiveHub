//
//  AddFriendView.swift
//  ActiveHub
//
//  Feature 8: Figma frames AddFriend, FriendOptions and ConfirmFriendAction.
//

import SwiftUI
import UIKit

// MARK: - Add a friend

struct AddFriendView: View {
    @State var viewModel: FriendsViewModel

    var body: some View {
        CommunityScroll {
            ScreenHeading(title: "Add a friend", subtitle: "Find someone with their ActiveHub code.")

            SectionLabel("Friend code")
            HStack(spacing: 10) {
                TextField("Enter a code (e.g. AH-48291)", text: $viewModel.searchInput)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .foregroundStyle(Theme.textPrimary)
                    .onSubmit { Task { await viewModel.search() } }
                Button {
                    Task { await viewModel.search() }
                } label: {
                    Text("Search")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textInverse)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 40)
                        .background(Theme.brandAccent, in: .rect(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
            .padding(.leading, 14)
            .padding(9)
            .background(Theme.bgCard, in: .rect(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border))

            if let message = viewModel.searchMessage {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }

            if let result = viewModel.searchResult {
                SectionLabel("Search result")
                HStack(spacing: 12) {
                    CommunityAvatar(name: result.name, size: 46)
                    Text(result.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Button {
                        Task { await viewModel.sendRequestToResult() }
                    } label: {
                        Text("Add")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textInverse)
                            .padding(.horizontal, 18)
                            .frame(minHeight: 40)
                            .background(Theme.brandAccent, in: .rect(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
                .cardStyle()
            }

            yourCode

            Text("Only people with your code can send you a request.")
                .font(.caption)
                .foregroundStyle(Theme.brandOnTint)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(Theme.brandTint, in: .rect(cornerRadius: 14))
        }
        .task { await viewModel.load() }
    }

    private var yourCode: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel("Your friend code")
            Text(viewModel.myCode.isEmpty ? "..." : viewModel.myCode)
                .font(.title.monospaced().bold())
                .foregroundStyle(Theme.textPrimary)
            Text("Share it so friends can find you.")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)

            HStack(spacing: 10) {
                Button {
                    UIPasteboard.general.string = viewModel.myCode
                } label: {
                    OutlineChip(title: "Copy code", systemImage: "doc.on.doc")
                }
                .buttonStyle(.plain)
                .disabled(viewModel.myCode.isEmpty)

                if !viewModel.myCode.isEmpty {
                    ShareLink(item: "Add me on ActiveHub with my friend code \(viewModel.myCode)") {
                        OutlineChip(title: "Share", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

// MARK: - Friend options (remove or block, always with a confirmation)

struct FriendOptionsView: View {
    let friend: FriendEntry
    let viewModel: FriendsViewModel

    @Environment(\.dismiss) private var dismiss
    @State private var confirmRemove = false
    @State private var confirmBlock = false

    var body: some View {
        CommunityScroll {
            ScreenHeading(title: friend.member.name,
                          subtitle: "Friend since \(friend.since.formatted(.dateTime.month(.wide).year()))")

            SectionLabel("Friend options")

            Button {
                confirmRemove = true
            } label: {
                ActionLabel(title: "Remove friend", style: .plain)
            }
            .buttonStyle(.plain)

            Button {
                confirmBlock = true
            } label: {
                Text("Block \(friend.member.name.firstWord)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.dangerText)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Theme.bgCard, in: .rect(cornerRadius: 12))
            }
            .buttonStyle(.plain)
        }
        .confirmationDialog("Remove \(friend.member.name.firstWord)?", isPresented: $confirmRemove,
                            titleVisibility: .visible) {
            Button("Remove friend", role: .destructive) {
                Task {
                    await viewModel.remove(friend.member)
                    dismiss()
                }
            }
        } message: {
            Text("Removing ends your friendship.")
        }
        .confirmationDialog("Block \(friend.member.name.firstWord)?", isPresented: $confirmBlock,
                            titleVisibility: .visible) {
            Button("Block and remove", role: .destructive) {
                Task {
                    await viewModel.block(friend.member)
                    dismiss()
                }
            }
        } message: {
            Text("Blocking also hides both profiles and removes the friendship.")
        }
    }
}

#Preview("Add friend") {
    let viewModel = FriendsViewModel()
    viewModel.myCode = "AH-48291"
    viewModel.searchResult = CommunitySampleData.members[0]
    return NavigationStack {
        AddFriendView(viewModel: viewModel)
    }
    .tint(Theme.accent)
}

#Preview("Friend options") {
    NavigationStack {
        FriendOptionsView(friend: CommunitySampleData.friends[0], viewModel: FriendsViewModel())
    }
    .tint(Theme.accent)
}
