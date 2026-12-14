//
//  FriendsView.swift
//  ActiveHub
//
//  Feature 8: the Friends section of the Community tab (Figma: Friends).
//

import SwiftUI

// no NavigationStack here, the tab that opens CommunityContainerView already has one
struct FriendsView: View {
    @State private var viewModel: FriendsViewModel

    init(viewModel: FriendsViewModel = FriendsViewModel()) {
        _viewModel = State(initialValue: viewModel)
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
            if viewModel.friends.isEmpty {
                Text("No friends yet. Add someone with their friend code.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .cardStyle()
            }
            ForEach(viewModel.friends) { friend in
                NavigationLink {
                    FriendOptionsView(friend: friend, viewModel: viewModel)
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
        .errorAlert($viewModel.errorText)
        .task { await viewModel.load() }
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
            Spacer()
            Button {
                Task { await viewModel.accept(request) }
            } label: {
                Text("Accept")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textInverse)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 36)
                    .background(Theme.brandAccent, in: .rect(cornerRadius: 14))
            }
            Button {
                Task { await viewModel.remove(request.member) }
            } label: {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .frame(width: 44, height: 36)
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
            Text(friend.member.name)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
        }
        .cardStyle()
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
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.brandOnTint)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 36)
                    .background(Theme.brandTint, in: .rect(cornerRadius: 14))
            }
            .buttonStyle(.plain)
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
