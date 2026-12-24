//
//  PostCardView.swift
//  ActiveHub
//
//  Feature 8: one post as shown in the feed and in a group (Figma: CommunityFeed, DeletePost).
//  Posts that were shared to a group say which group they are from.
//

import SwiftUI

struct PostCard: View {
    let post: Post
    let myId: String?
    // true when I am the organizer of the group this post is in
    var canModerate = false
    // the group screen already says which group it is, so it hides the group label
    var showsGroup = true
    let onLike: () -> Void
    let onDelete: () -> Void

    @State private var showReport = false
    @State private var confirmDelete = false

    private var isMine: Bool { post.authorId == myId }
    private var isLiked: Bool { post.likedBy.contains(myId ?? "") }
    private var isCoachTip: Bool { post.attachmentType == "coachTip" }
    private var commentCount: Int { max(0, post.commentCount ?? 0) }

    private var badgeText: String {
        if isCoachTip { return "COACH TIP" }
        if isMine { return "YOU" }
        return post.groupId != nil ? "MEMBER" : "FRIEND"
    }

    private var subtitle: String {
        isCoachTip ? "Coach · \(post.createdAt.shortAgo)" : post.createdAt.shortAgo
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header

            if showsGroup, let groupId = post.groupId {
                groupLabel(groupId)
            }

            Text(post.text)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.textPrimary)

            if let type = post.attachmentType, !isCoachTip {
                attachmentBox(type)
            }

            if let urlText = post.photoUrl, let url = URL(string: urlText) {
                photo(url)
            }

            HStack {
                Label("\(post.likedBy.count)", systemImage: "heart.fill")
                    .foregroundStyle(Theme.brandPrimary)
                Spacer()
                NavigationLink {
                    CommentsView(post: post)
                } label: {
                    Text(commentCount == 1 ? "1 comment" : "\(commentCount) comments")
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .font(.caption.weight(.semibold))

            HStack(spacing: 10) {
                Button(action: onLike) {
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
                        if canModerate {
                            Button("Remove from group", systemImage: "trash", role: .destructive) {
                                confirmDelete = true
                            }
                        }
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
        .confirmationDialog(isMine ? "Delete your post?" : "Remove this post?",
                            isPresented: $confirmDelete, titleVisibility: .visible) {
            Button(isMine ? "Delete post" : "Remove post", role: .destructive, action: onDelete)
        } message: {
            if isMine {
                Text("This removes it from the community feed.")
            } else {
                Text("This removes it from \(post.groupName ?? "the group") for everyone. This can’t be undone.")
            }
        }
    }

    // MARK: - Parts

    private var header: some View {
        HStack(spacing: 12) {
            CommunityAvatar(name: post.authorName, size: 38)

            VStack(alignment: .leading, spacing: 2) {
                Text(post.authorName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(subtitle)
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

    // "Posted in Weekend Walkers", opens the group
    private func groupLabel(_ groupId: String) -> some View {
        NavigationLink {
            GroupDetailView(groupId: groupId)
        } label: {
            Label("Posted in \(post.groupName ?? "a group")", systemImage: "person.3.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.brandOnTint)
                .padding(.horizontal, 10)
                .frame(minHeight: 28)
                .background(Theme.brandTintSoft, in: .capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Posted in the group \(post.groupName ?? "")")
        .accessibilityHint("Opens the group")
    }

    private func photo(_ url: URL) -> some View {
        AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image.resizable().scaledToFit()
            case .failure:
                Label("Photo unavailable", systemImage: "photo")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 80)
            default:
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 120)
            }
        }
        .frame(maxWidth: .infinity)
        .clipShape(.rect(cornerRadius: Theme.cornerRadius))
        .accessibilityLabel("Photo shared by \(post.authorName)")
    }

    // box under the text for a shared workout, badge or milestone (filled by features 3 and 5)
    private func attachmentBox(_ type: String) -> some View {
        let icon: String
        let defaultTitle: String
        switch type {
        case "workout": icon = "figure.run"; defaultTitle = "Finished workout"
        case "badge": icon = "rosette"; defaultTitle = "New badge"
        default: icon = "sparkles"; defaultTitle = "Milestone"
        }
        return HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(Theme.brandPrimary)
                .frame(width: 42, height: 42)
                .background(Theme.brandTint, in: .circle)
            VStack(alignment: .leading, spacing: 2) {
                Text(post.attachmentTitle ?? defaultTitle)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                if let detail = post.attachmentDetail {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            Spacer()
        }
        .padding(12)
        .background(Theme.bgScreen, in: .rect(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        ScrollView {
            VStack(spacing: 14) {
                ForEach(CommunitySampleData.posts) { post in
                    PostCard(post: post, myId: "me", canModerate: post.groupId != nil,
                             onLike: {}, onDelete: {})
                }
            }
            .padding()
        }
        .background(Theme.bgScreen)
    }
    .tint(Theme.accent)
}
