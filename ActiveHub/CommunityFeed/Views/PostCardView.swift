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
    var onAuthorTap: (() -> Void)? = nil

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

            if !post.text.isEmpty {
                Text(post.text)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let type = post.attachmentType, !isCoachTip {
                attachmentBox(type)
            }

            if let urlText = post.photoUrl, let url = URL(string: urlText) {
                PostPhotoView(url: url, accessibilityLabel: "Photo shared by \(post.authorName)")
            }

            HStack(spacing: 12) {
                Label("\(post.likedBy.count) \(post.likedBy.count == 1 ? "like" : "likes")", systemImage: "heart.fill")
                    .foregroundStyle(isLiked ? Theme.brandAccent : Theme.brandPrimary)
                    .contentTransition(.numericText())
                Spacer()
                NavigationLink {
                    CommentsView(post: post)
                } label: {
                    Text(commentCount == 1 ? "1 comment" : "\(commentCount) comments")
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            .font(.caption.weight(.semibold))

            Divider()
                .overlay(Theme.border.opacity(0.6))

            HStack(spacing: 8) {
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.7)) {
                        onLike()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: isLiked ? "heart.fill" : "heart")
                            .foregroundStyle(isLiked ? Theme.brandAccent : Theme.textPrimary)
                            .symbolEffect(.bounce, value: isLiked)
                        Text(isLiked ? "Liked" : "Like")
                            .lineLimit(1)
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isLiked ? Theme.brandOnTint : Theme.textPrimary)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 40)
                    .background(isLiked ? Theme.brandTint : Theme.bgScreen, in: .rect(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isLiked ? Theme.brandPrimary.opacity(0.6) : Theme.border.opacity(0.7), lineWidth: 1)
                    )
                }
                .sensoryFeedback(.impact(flexibility: .soft), trigger: isLiked)
                .accessibilityLabel(isLiked ? "Unlike post" : "Like post")

                NavigationLink {
                    CommentsView(post: post)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "bubble.right")
                        Text("Comment")
                            .lineLimit(1)
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 40)
                    .background(Theme.bgScreen, in: .rect(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Theme.border.opacity(0.7), lineWidth: 1)
                    )
                }

                Spacer(minLength: 4)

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
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(width: 44, height: 40)
                        .background(Theme.bgScreen, in: .rect(cornerRadius: 12))
                }
                .accessibilityLabel("More options")
            }
            .buttonStyle(.plain)
        }
        .cardStyle()
        .overlay {
            if isCoachTip {
                RoundedRectangle(cornerRadius: Theme.cornerRadius)
                    .stroke(Theme.brandPrimary.opacity(0.35), lineWidth: 1)
                    .allowsHitTesting(false)
            }
        }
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
            if let onAuthorTap {
                Button(action: onAuthorTap) {
                    authorIdentity
                }
                .buttonStyle(.plain)
                .accessibilityLabel("View \(post.authorName)’s profile")
                .accessibilityHint("Opens this community member’s profile")
            } else {
                authorIdentity
            }

            Spacer(minLength: 8)

            Text(badgeText)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Theme.brandOnTint)
                .padding(.horizontal, 10)
                .frame(minHeight: 24)
                .background(isCoachTip ? Theme.brandTintSoft : Theme.brandTint, in: .capsule)
                .fixedSize()
        }
    }

    private var authorIdentity: some View {
        HStack(spacing: 12) {
            CommunityAvatar(name: post.authorName, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(post.authorName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .contentShape(.rect)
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

    private func attachmentStyle(_ type: String) -> (icon: String, title: String) {
        switch type {
        case "workout": return ("figure.run", "Finished workout")
        case "badge": return ("rosette", "New badge")
        default: return ("sparkles", "Shared update")
        }
    }

    // Box under the text for a shared workout or badge.
    // With a value and a goal it shows progress: 5,240 of 7,500 steps · 70%.
    @ViewBuilder
    private func attachmentBox(_ type: String) -> some View {
        if let value = post.attachmentValue, let goal = post.attachmentGoal, goal > 0 {
            progressBox(type, value: value, goal: goal)
        } else {
            simpleBox(type)
        }
    }

    private func progressBox(_ type: String, value: Double, goal: Double) -> some View {
        let percent = Int(min(100, max(0, value / goal * 100)).rounded())
        let unit = post.attachmentUnit.map { " \($0)" } ?? ""
        return VStack(spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: "arrow.up.right")
                    .foregroundStyle(Theme.brandPrimary)
                    .frame(width: 42, height: 42)
                    .background(Theme.brandTint, in: .circle)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    Text(Int(value).formatted())
                        .font(.title3.bold())
                        .foregroundStyle(Theme.textPrimary)
                    Text("of \(Int(goal).formatted())\(unit)")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer()
                Text("\(percent)%")
                    .font(.headline)
                    .foregroundStyle(Theme.brandOnTint)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.border)
                    Capsule().fill(Theme.brandPrimary)
                        .frame(width: geo.size.width * Double(percent) / 100)
                }
            }
            .frame(height: 6)
        }
        .padding(12)
        .background(Theme.bgScreen, in: .rect(cornerRadius: 12))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(post.attachmentTitle ?? attachmentStyle(type).title)
        .accessibilityValue("\(Int(value)) of \(Int(goal))\(unit), \(percent) percent")
    }

    private func simpleBox(_ type: String) -> some View {
        let style = attachmentStyle(type)
        let icon = style.icon
        let defaultTitle = style.title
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

// Shared async photo view used by post cards, the confirmation screen, and comments
struct PostPhotoView: View {
    let url: URL
    var accessibilityLabel: String

    @State private var showFullScreen = false

    var body: some View {
        AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                Button {
                    showFullScreen = true
                } label: {
                    image
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: 420)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens photo full screen")
            case .failure:
                Label("Photo unavailable", systemImage: "photo")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 120)
            default:
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 180)
            }
        }
        .frame(maxWidth: .infinity)
        .background(Theme.bgScreen)
        .clipShape(.rect(cornerRadius: Theme.cornerRadius))
        .accessibilityLabel(accessibilityLabel)
        .fullScreenCover(isPresented: $showFullScreen) {
            FullScreenPhotoView(url: url, accessibilityLabel: accessibilityLabel)
        }
    }
}

private struct FullScreenPhotoView: View {
    let url: URL
    let accessibilityLabel: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()

            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                case .failure:
                    Label("Photo unavailable", systemImage: "photo")
                        .foregroundStyle(.white.opacity(0.8))
                default:
                    ProgressView()
                        .tint(.white)
                }
            }
            .accessibilityLabel(accessibilityLabel)

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title)
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, .black.opacity(0.6))
                    .frame(width: 48, height: 48)
            }
            .padding()
            .accessibilityLabel("Close photo")
        }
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
