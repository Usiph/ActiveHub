//
//  FriendsView.swift
//  ActiveHub
//
//  Feature 8: the Friends section of the Community tab (Figma: Friends, FriendRequestAccepted,
//  FriendRequestDeclined).
//

import SwiftUI

// no NavigationStack here, the tab that opens CommunityContainerView already has one
struct FriendsView: View {
    @State private var viewModel: FriendsViewModel
    @State private var selectedFriend: FriendEntry?
    @State private var outcome: FriendOutcome?
    @State private var searchText = ""

    init(viewModel: FriendsViewModel = FriendsViewModel()) {
        _viewModel = State(initialValue: viewModel)
    }

    // with a long friends list a search box appears
    private var shownFriends: [FriendEntry] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return viewModel.friends }
        return viewModel.friends.filter { $0.member.name.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        CommunityScroll {
            if !viewModel.incoming.isEmpty {
                SectionLabel("Pending requests  ·  \(viewModel.incoming.count)")
                ForEach(viewModel.incoming) { request in
                    requestRow(request)
                }
            }

            SectionLabel("Friends  ·  \(viewModel.friends.count)")

            if viewModel.friends.count > 6 {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(Theme.textSecondary)
                        .accessibilityHidden(true)
                    TextField("Search friends", text: $searchText)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .foregroundStyle(Theme.textPrimary)
                }
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .background(Theme.bgCard, in: .rect(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border))
            }

            if viewModel.isLoading && viewModel.friends.isEmpty && viewModel.incoming.isEmpty {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.top, 16)
            } else if viewModel.friends.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "person.2")
                        .font(.title)
                        .foregroundStyle(Theme.brandAccent)
                        .accessibilityHidden(true)
                    Text("No friends yet")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Text("Add someone with their friend code and cheer each other on.")
                        .font(.subheadline)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .cardStyle()
            } else if shownFriends.isEmpty {
                Text("No friends match your search.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .cardStyle()
            }

            ForEach(shownFriends) { friend in
                Button {
                    selectedFriend = friend
                } label: {
                    friendRow(friend)
                }
                .buttonStyle(.plain)
            }

            if !viewModel.outgoing.isEmpty {
                SectionLabel("Sent requests  ·  \(viewModel.outgoing.count)")
                ForEach(viewModel.outgoing) { request in
                    sentRow(request)
                }
            }

            NavigationLink {
                AddFriendView(viewModel: viewModel)
            } label: {
                ActionLabel(title: "+  Add a friend")
            }
            .buttonStyle(.plain)
        }
        .refreshable { await viewModel.load() }
        .navigationDestination(item: $selectedFriend) { friend in
            FriendOptionsView(friend: friend, viewModel: viewModel) {
                selectedFriend = nil
            }
        }
        .navigationDestination(item: $outcome) { outcome in
            FriendOutcomeView(outcome: outcome) { self.outcome = nil }
        }
        .errorAlert($viewModel.errorText)
        .task { await viewModel.load() }
        .onAppear {
            // coming back from a profile or a result screen: show the newest list
            if !viewModel.friends.isEmpty || !viewModel.incoming.isEmpty { Task { await viewModel.load() } }
        }
    }

    // MARK: - Rows

    private func requestRow(_ request: FriendRequest) -> some View {
        HStack(spacing: 12) {
            CommunityAvatar(name: request.member.name, size: 42)
            VStack(alignment: .leading, spacing: 2) {
                Text(request.member.name)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text("Wants to connect")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 4)
            Button {
                Task {
                    if await viewModel.accept(request) {
                        outcome = .accepted(request.member.name)
                    }
                }
            } label: {
                Text("Accept")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textInverse)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .background(Theme.brandAccent, in: .rect(cornerRadius: 14))
            }
            Button {
                Task {
                    if await viewModel.remove(request.member) {
                        outcome = .declined(request.member.name)
                    }
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .frame(width: 44, height: 44)
                    .background(Theme.bgCard, in: .rect(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.brandPrimary))
            }
            .accessibilityLabel("Decline request from \(request.member.name)")
        }
        .buttonStyle(.plain)
        .cardStyle()
    }

    private func friendRow(_ friend: FriendEntry) -> some View {
        HStack(spacing: 12) {
            CommunityAvatar(name: friend.member.name, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(friend.member.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text("Friend since \(friend.since.formatted(.dateTime.month(.wide).year()))")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
        }
        .cardStyle()
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens friend options")
    }

    private func sentRow(_ request: FriendRequest) -> some View {
        HStack(spacing: 12) {
            CommunityAvatar(name: request.member.name, size: 42)
            VStack(alignment: .leading, spacing: 2) {
                Text(request.member.name)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text("Request sent")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            Button {
                Task { await viewModel.remove(request.member) }
            } label: {
                Text("Cancel")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.brandOnTint)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .background(Theme.brandTint, in: .rect(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Cancel request to \(request.member.name)")
        }
        .cardStyle()
    }
}

#Preview {
    let viewModel = FriendsViewModel()
    viewModel.friends = CommunitySampleData.friends
    return NavigationStack {
        FriendsView(viewModel: viewModel)
    }
    .tint(Theme.accent)
}
