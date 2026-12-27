//
//  AddFriendView.swift
//  ActiveHub
//
//  Feature 8: Figma frames AddFriend and FriendCode.
//

import SwiftUI
import UIKit

struct AddFriendView: View {
    @State var viewModel: FriendsViewModel
    @State private var copied = false
    @FocusState private var codeFocused: Bool

    var body: some View {
        CommunityScroll {
            ScreenHeading(title: "Add a friend", subtitle: "Find someone with their ActiveHub code.")

            SectionLabel("Friend code")
            HStack(spacing: 10) {
                TextField("Enter a code (e.g. AH-48291)", text: $viewModel.searchInput)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .focused($codeFocused)
                    .foregroundStyle(Theme.textPrimary)
                    .onSubmit { search() }
                    .accessibilityLabel("Friend code")
                Button {
                    search()
                } label: {
                    Group {
                        if viewModel.isSearching {
                            ProgressView().tint(Theme.textInverse)
                        } else {
                            Text("Search")
                        }
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textInverse)
                    .padding(.horizontal, 16)
                    .frame(minWidth: 84, minHeight: 44)
                    .background(Theme.brandAccent, in: .rect(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isSearching)
            }
            .padding(.leading, 14)
            .padding(6)
            .background(Theme.bgCard, in: .rect(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border))

            if let message = viewModel.searchMessage {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .accessibilityAddTraits(.updatesFrequently)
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
                        Text(viewModel.isSending ? "Sending..." : "Add")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textInverse)
                            .padding(.horizontal, 18)
                            .frame(minHeight: 44)
                            .background(Theme.brandAccent, in: .rect(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                    .disabled(viewModel.isSending)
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

    private func search() {
        codeFocused = false
        Task { await viewModel.search() }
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
                    copied = true
                } label: {
                    OutlineChip(title: copied ? "Copied" : "Copy code",
                                systemImage: copied ? "checkmark" : "doc.on.doc")
                }
                .buttonStyle(.plain)
                .disabled(viewModel.myCode.isEmpty)
                .sensoryFeedback(.success, trigger: copied)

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

#Preview("Add friend") {
    let viewModel = FriendsViewModel()
    viewModel.myCode = "AH-48291"
    viewModel.searchResult = CommunitySampleData.members[0]
    return NavigationStack {
        AddFriendView(viewModel: viewModel)
    }
    .tint(Theme.accent)
}
