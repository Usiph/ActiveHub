//
//  CommunityFeedView.swift
//  ActiveHub
//
//  Feature 8: the Feed section of the Community tab (Figma: CommunityFeed, EmptyCommunityFeed).
//

import SwiftUI

// no NavigationStack here, the tab that opens CommunityContainerView already has one
struct CommunityFeedView: View {
    @State private var viewModel: FeedViewModel
    @State private var friendsViewModel: FriendsViewModel
    @State private var showCreate = false
    @State private var showFindFriends = false
    @State private var selectedFriend: FriendEntry?
    var onBrowseGroups: () -> Void
    // lets the Community header switch to "Your feed starts here" while the feed is empty
    var onEmptyChange: (Bool) -> Void

    init(viewModel: FeedViewModel = FeedViewModel(),
         friendsViewModel: FriendsViewModel = FriendsViewModel(),
         onBrowseGroups: @escaping () -> Void = {},
         onEmptyChange: @escaping (Bool) -> Void = { _ in }) {
        _viewModel = State(initialValue: viewModel)
        _friendsViewModel = State(initialValue: friendsViewModel)
        self.onBrowseGroups = onBrowseGroups
        self.onEmptyChange = onEmptyChange
    }

    var body: some View {
        CommunityScroll {
            if !viewModel.storyFriends.isEmpty {
                friendsToday
            }

            HStack {
                Spacer()
                Button {
                    showCreate = true
                } label: {
                    Label("Post", systemImage: "plus")
                        .font(.footnote.weight(.semibold))
                        .padding(.horizontal, 18)
                        .frame(minHeight: 44)
                        .background(Theme.brandAccent, in: .rect(cornerRadius: 18))
                        .foregroundStyle(Theme.textInverse)
                }
                .buttonStyle(.plain)
            }

            if viewModel.isLoading && viewModel.posts.isEmpty {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.top, 40)
            } else if viewModel.posts.isEmpty {
                emptyState
            } else {
                LazyVStack(spacing: 14) {
                    ForEach(viewModel.posts) { post in
                        PostCard(post: post,
                                 myId: viewModel.myId,
                                 canModerate: viewModel.canModerate(post),
                                 onLike: { Task { await viewModel.toggleLike(post) } },
                                 onDelete: { Task { await viewModel.delete(post) } })
                    }
                }
            }
        }
        .refreshable { await viewModel.load() }
        .navigationDestination(isPresented: $showCreate) {
            CreatePostView(viewModel: viewModel) { showCreate = false }
        }
        .navigationDestination(isPresented: $showFindFriends) {
            AddFriendView(viewModel: friendsViewModel)
        }
        .navigationDestination(item: $selectedFriend) { friend in
            FriendProfileView(friend: friend, viewModel: friendsViewModel) {
                selectedFriend = nil
                Task { await viewModel.load() }
            }
        }
        .errorAlert($viewModel.errorText)
        .task { await viewModel.load() }
        // coming back from a comment, a new post or a group: show the newest numbers and posts
        .onAppear {
            if viewModel.hasLoaded { Task { await viewModel.load() } }
        }
        .onChange(of: viewModel.hasLoaded && viewModel.posts.isEmpty, initial: true) { _, isEmpty in
            onEmptyChange(isEmpty)
        }
    }

    // MARK: - Friends today

    private var friendsToday: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel("Friends today")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(viewModel.storyFriends) { friend in
                        Button {
                            selectedFriend = viewModel.entry(for: friend)
                        } label: {
                            VStack(spacing: 6) {
                                CommunityAvatar(name: friend.name, size: 46)
                                Text(friend.name.firstWord)
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(Theme.textSecondary)
                                    .lineLimit(1)
                            }
                            .frame(minWidth: 52, minHeight: 64)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(friend.name)
                        .accessibilityHint("Opens their profile")
                    }
                }
            }
        }
    }

    // MARK: - Empty state

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "scope")
                .font(.title)
                .foregroundStyle(Theme.brandAccent)
                .frame(width: 72, height: 72)
                .background(Theme.brandTintSoft, in: .circle)
                .accessibilityHidden(true)

            Text("No posts yet")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)

            Text("Add friends or join a group to see updates from your community.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.textSecondary)

            HStack(spacing: 12) {
                ActionButton(title: "Find friends") { showFindFriends = true }
                ActionButton(title: "Browse groups", style: .soft, action: onBrowseGroups)
            }
        }
        .cardStyle()
    }
}

#Preview {
    let viewModel = FeedViewModel()
    viewModel.posts = CommunitySampleData.posts
    viewModel.storyFriends = CommunitySampleData.members
    return NavigationStack {
        CommunityFeedView(viewModel: viewModel)
    }
    .tint(Theme.accent)
}

#Preview("Empty") {
    NavigationStack {
        CommunityFeedView()
    }
    .tint(Theme.accent)
}
