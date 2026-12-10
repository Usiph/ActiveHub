//
//  FriendsView.swift
//  ActiveHub
//
//  Feature 8: the Friends section of the Community tab.
//  Add a friend by user code, answer requests, remove or block a friend.
//

import SwiftUI
import UIKit

// no NavigationStack and no Picker here, the Community tab and CommunityContainerView already have them
struct FriendsView: View {
    private enum PendingAction { case remove, block }

    @State private var viewModel: FriendsViewModel
    @State private var target: CommunityMember?
    @State private var pendingAction: PendingAction?

    init(viewModel: FriendsViewModel = FriendsViewModel()) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        List {
            myCodeSection
            addFriendSection

            if !viewModel.incoming.isEmpty {
                Section("Friend requests") {
                    ForEach(viewModel.incoming) { request in
                        HStack {
                            Text(request.member.name)
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                            smallButton("Accept", filled: true) {
                                Task { await viewModel.accept(request) }
                            }
                            smallButton("Decline", filled: false) {
                                Task { await viewModel.remove(request.member) }
                            }
                        }
                        .listRowBackground(Theme.bgCard)
                    }
                }
            }

            if !viewModel.outgoing.isEmpty {
                Section("Sent requests") {
                    ForEach(viewModel.outgoing) { request in
                        HStack {
                            Text(request.member.name)
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                            smallButton("Cancel", filled: false) {
                                Task { await viewModel.remove(request.member) }
                            }
                        }
                        .listRowBackground(Theme.bgCard)
                    }
                }
            }

            Section("Friends") {
                if viewModel.friends.isEmpty {
                    Text("No friends yet. Add someone with their user code.")
                        .foregroundStyle(Theme.textSecondary)
                        .listRowBackground(Theme.bgCard)
                }
                ForEach(viewModel.friends) { friend in
                    Text(friend.name)
                        .foregroundStyle(Theme.textPrimary)
                        .listRowBackground(Theme.bgCard)
                        .swipeActions {
                            Button("Block") {
                                target = friend
                                pendingAction = .block
                            }
                            .tint(Theme.dangerText)

                            Button("Remove") {
                                target = friend
                                pendingAction = .remove
                            }
                            .tint(Theme.brandPrimary)
                        }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.bgScreen)
        .refreshable { await viewModel.load() }
        .navigationTitle("Friends")
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        // removing or blocking always asks first
        .confirmationDialog(
            pendingAction == .block ? "Block this member?" : "Remove this friend?",
            isPresented: Binding(get: { pendingAction != nil },
                                 set: { if !$0 { pendingAction = nil } }),
            titleVisibility: .visible
        ) {
            Button(pendingAction == .block ? "Block" : "Remove", role: .destructive) {
                // copy the values first, the dialog resets them when it closes
                guard let member = target, let chosen = pendingAction else { return }
                Task {
                    switch chosen {
                    case .block: await viewModel.block(member)
                    case .remove: await viewModel.remove(member)
                    }
                }
            }
        } message: {
            Text(pendingAction == .block
                 ? "You will no longer see each other's posts."
                 : "You will no longer be friends.")
        }
    }

    // MARK: - Sections

    // friends type this code to add me
    private var myCodeSection: some View {
        Section("Your user code") {
            HStack {
                Text(viewModel.myCode.isEmpty ? "..." : viewModel.myCode)
                    .font(.title3.monospaced().bold())
                    .foregroundStyle(Theme.brandOnTint)
                Spacer()
                Button {
                    UIPasteboard.general.string = viewModel.myCode
                } label: {
                    Image(systemName: "doc.on.doc")
                        .frame(width: 44, height: 44)
                }
                .disabled(viewModel.myCode.isEmpty)
                .accessibilityLabel("Copy my code")
                if !viewModel.myCode.isEmpty {
                    ShareLink(item: "Add me on ActiveHub with the code \(viewModel.myCode)") {
                        Image(systemName: "square.and.arrow.up")
                            .frame(width: 44, height: 44)
                    }
                }
            }
            .buttonStyle(.borderless)
            .tint(Theme.brandPrimary)
            .listRowBackground(Theme.bgCard)
        }
    }

    private var addFriendSection: some View {
        Section {
            HStack {
                TextField("Friend's user code", text: $viewModel.codeInput)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                smallButton("Add", filled: true) {
                    Task { await viewModel.sendRequest() }
                }
            }
            .listRowBackground(Theme.bgCard)

            if let message = viewModel.message {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .listRowBackground(Theme.bgCard)
            }
        } header: {
            Text("Add a friend")
        }
    }

    // MARK: - Helpers

    // main buttons are orange with light text, secondary ones use the soft orange background
    private func smallButton(_ title: String, filled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(filled ? Theme.brandAccent : Theme.brandTint, in: .capsule)
                .foregroundStyle(filled ? Theme.textInverse : Theme.brandOnTint)
        }
        .buttonStyle(.borderless)
    }
}

#Preview {
    let viewModel = FriendsViewModel()
    viewModel.myCode = "K7M2QX"
    viewModel.friends = CommunitySampleData.friends
    return NavigationStack {
        FriendsView(viewModel: viewModel)
    }
    .tint(Theme.accent)
}