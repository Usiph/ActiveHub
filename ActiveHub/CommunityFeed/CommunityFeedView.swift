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
    @State private var createStartsWithPhoto = false
    @State private var showFindFriends = false
    @State private var selectedFriend: FriendEntry?
    @State private var skeletonPulse = false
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
            composeCard

            if !viewModel.storyFriends.isEmpty {
                friendsToday
            }

            if viewModel.isLoading && viewModel.posts.isEmpty {
                loadingSkeleton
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
                            .transition(.opacity.combined(with: .scale(scale: 0.98)))
                    }
                }
                .animation(.spring(response: 0.35, dampingFraction: 0.85), value: viewModel.posts.map(\.id))

                caughtUpFooter
            }
        }
        .refreshable { await viewModel.load() }
        .navigationDestination(isPresented: $showCreate) {
            CreatePostView(viewModel: viewModel, startWithPhoto: createStartsWithPhoto) {
                showCreate = false
                createStartsWithPhoto = false
            }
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

    // MARK: - Compose card

    private var composeCard: some View {
        HStack(spacing: 12) {
            Button {
                createStartsWithPhoto = false
                showCreate = true
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "square.and.pencil")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.brandPrimary)
                        .frame(width: 40, height: 40)
                        .background(Theme.brandTint, in: .circle)
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Share an update")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                        Text("Post a win, milestone, or photo")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 4)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Create a post")
            .accessibilityHint("Opens the post composer")

            Button {
                createStartsWithPhoto = true
                showCreate = true
            } label: {
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.brandOnTint)
                    .frame(width: 44, height: 44)
                    .background(Theme.brandTintSoft, in: .rect(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Share a photo")
            .accessibilityHint("Opens the post composer and photo library")
        }
        .padding(12)
        .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cornerRadius)
                .stroke(Theme.border.opacity(0.6), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
    }

    // MARK: - Friends today

    private var friendsToday: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionLabel("Friends today")
                Text("\(viewModel.storyFriends.count)")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Theme.brandOnTint)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Theme.brandTint, in: .capsule)
                    .accessibilityHidden(true)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(viewModel.storyFriends) { friend in
                        Button {
                            selectedFriend = viewModel.entry(for: friend)
                        } label: {
                            VStack(spacing: 6) {
                                CommunityAvatar(name: friend.name, size: 50)
                                    .padding(3)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Theme.brandPrimary.opacity(0.55), lineWidth: 1.5)
                                    )
                                Text(friend.name.firstWord)
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(Theme.textPrimary)
                                    .lineLimit(1)
                            }
                            .frame(minWidth: 60, minHeight: 74)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(friend.name)
                        .accessibilityHint("Opens their profile")
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .padding(14)
        .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
        .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
    }

    // MARK: - Loading skeleton

    private var loadingSkeleton: some View {
        VStack(spacing: 14) {
            ForEach(0..<2, id: \.self) { _ in
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        Circle()
                            .fill(Theme.border.opacity(0.5))
                            .frame(width: 40, height: 40)
                        VStack(alignment: .leading, spacing: 6) {
                            Capsule()
                                .fill(Theme.border.opacity(0.5))
                                .frame(width: 120, height: 12)
                            Capsule()
                                .fill(Theme.border.opacity(0.35))
                                .frame(width: 72, height: 10)
                        }
                        Spacer()
                    }
                    Capsule()
                        .fill(Theme.border.opacity(0.4))
                        .frame(maxWidth: .infinity)
                        .frame(height: 12)
                    Capsule()
                        .fill(Theme.border.opacity(0.3))
                        .frame(width: 210, height: 12)
                }
                .cardStyle()
            }
        }
        .opacity(skeletonPulse ? 0.55 : 1)
        .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: skeletonPulse)
        .onAppear { skeletonPulse = true }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Loading community feed")
    }

    // MARK: - Empty & footer states

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "person.2.wave.2")
                .font(.title2.weight(.semibold))
                .foregroundStyle(Theme.brandAccent)
                .frame(width: 72, height: 72)
                .background(Theme.brandTintSoft, in: .circle)
                .accessibilityHidden(true)

            Text("No posts yet")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)

            Text("Add friends, join a group, or share your first update to get the feed going.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.textSecondary)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    ActionButton(title: "Find friends") { showFindFriends = true }
                    ActionButton(title: "Browse groups", style: .soft, action: onBrowseGroups)
                }
                VStack(spacing: 10) {
                    ActionButton(title: "Find friends") { showFindFriends = true }
                    ActionButton(title: "Browse groups", style: .soft, action: onBrowseGroups)
                }
            }
        }
        .padding(.vertical, 8)
        .cardStyle()
    }

    private var caughtUpFooter: some View {
        HStack(spacing: 6) {
            Image(systemName: "checkmark.circle")
                .font(.caption)
            Text("You’re all caught up")
                .font(.caption.weight(.medium))
        }
        .foregroundStyle(Theme.textSecondary)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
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
