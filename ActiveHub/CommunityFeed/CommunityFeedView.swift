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
    @State private var showCreate = false
    @State private var showFindFriends = false
    var onBrowseGroups: () -> Void

    init(viewModel: FeedViewModel = FeedViewModel(), onBrowseGroups: @escaping () -> Void = {}) {
        _viewModel = State(initialValue: viewModel)
        self.onBrowseGroups = onBrowseGroups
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
                        .frame(minHeight: 38)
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
                        PostCard(post: post, viewModel: viewModel)
                    }
                }
            }
        }
        .refreshable { await viewModel.load() }
        .navigationDestination(isPresented: $showCreate) {
            CreatePostView(viewModel: viewModel) { showCreate = false }
        }
        .navigationDestination(isPresented: $showFindFriends) {
            AddFriendView(viewModel: FriendsViewModel())
        }
        .errorAlert($viewModel.errorText)
        .task { await viewModel.load() }
    }

    // MARK: - Friends today

    private var friendsToday: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel("Friends today")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(viewModel.storyFriends) { friend in
                        VStack(spacing: 6) {
                            CommunityAvatar(name: friend.name, size: 46)
                            Text(friend.name.firstWord)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(Theme.textSecondary)
                                .lineLimit(1)
                        }
                        .accessibilityElement(children: .combine)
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

// MARK: - One post

struct PostCard: View {
    let post: Post
    let viewModel: FeedViewModel

    @State private var showReport = false
    @State private var confirmDelete = false

    private var isMine: Bool { post.authorId == viewModel.myId }
    private var isLiked: Bool { post.likedBy.contains(viewModel.myId ?? "") }

    private var badgeText: String {
        if post.attachmentType == "coachTip" { return "COACH TIP" }
        return isMine ? "YOU" : "FRIEND"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header

            Text(post.text)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.textPrimary)

            if let type = post.attachmentType, type != "coachTip" {
                attachmentBox(type)
            }

            if let urlText = post.photoUrl, let url = URL(string: urlText) {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFit()
                } placeholder: {
                    ProgressView()
                }
                .clipShape(.rect(cornerRadius: Theme.cornerRadius))
            }

            HStack {
                Label("\(post.likedBy.count)", systemImage: "heart.fill")
                    .foregroundStyle(Theme.brandPrimary)
                Spacer()
                NavigationLink {
                    CommentsView(post: post)
                } label: {
                    Text("Comments")
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .font(.caption.weight(.semibold))

            HStack(spacing: 10) {
                Button {
                    Task { await viewModel.toggleLike(post) }
                } label: {
                    OutlineChip(title: isLiked ? "Liked" : "Like",
                                systemImage: isLiked ? "heart.fill" : "heart")
                }
                NavigationLink {
                    CommentsView(post: post)
                } label: {
                    OutlineChip(title: "Comment", systemImage: "bubble.right")
                }
                Spacer()
                Menu {
                    if isMine {
                        Button("Delete post", systemImage: "trash", role: .destructive) {
                            confirmDelete = true
                        }
                    } else {
                        Button("Report post", systemImage: "flag") { showReport = true }
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .foregroundStyle(Theme.textPrimary)
                        .frame(width: 44, height: 36)
                        .background(Theme.bgCard, in: .rect(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.brandPrimary, lineWidth: 1))
                }
                .accessibilityLabel("More options")
            }
            .buttonStyle(.plain)
        }
        .cardStyle()
        .navigationDestination(isPresented: $showReport) {
            if let id = post.id {
                ReportPostView(targetType: "post", targetId: id) { showReport = false }
            }
        }
        .confirmationDialog("Delete this post?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete post", role: .destructive) {
                Task { await viewModel.delete(post) }
            }
        } message: {
            Text("This can’t be undone.")
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            CommunityAvatar(name: post.authorName, size: 38)

            VStack(alignment: .leading, spacing: 2) {
                Text(post.authorName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(post.createdAt.shortAgo)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()

            Text(badgeText)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Theme.brandOnTint)
                .padding(.horizontal, 10)
                .frame(minHeight: 24)
                .background(Theme.brandTint, in: .capsule)
        }
    }

    // box under the text for a shared workout, badge or milestone (filled by features 3 and 5)
    private func attachmentBox(_ type: String) -> some View {
        let icon: String
        let title: String
        switch type {
        case "workout": icon = "figure.run"; title = "Finished workout"
        case "badge": icon = "rosette"; title = "New badge"
        default: icon = "sparkles"; title = "Milestone"
        }
        return HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(Theme.brandPrimary)
                .frame(width: 42, height: 42)
                .background(Theme.brandTint, in: .circle)
            Text(title)
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
            Spacer()
        }
        .padding(12)
        .background(Theme.bgScreen, in: .rect(cornerRadius: 12))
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
