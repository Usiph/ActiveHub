//
//  CommentsView.swift
//  ActiveHub
//
//  Feature 8: Figma frames Comments and DeleteComment.
//

import SwiftUI

struct CommentsView: View {
    let post: Post
    @State private var viewModel: CommentsViewModel
    @State private var commentToDelete: Comment?

    init(post: Post) {
        self.post = post
        _viewModel = State(initialValue: CommentsViewModel(postId: post.id ?? ""))
    }

    // used by previews
    init(post: Post, viewModel: CommentsViewModel) {
        self.post = post
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        CommunityScroll {
            ScreenHeading(title: "Comments", subtitle: "\(post.authorName.firstWord)’s post")

            postPreview

            SectionLabel("\(viewModel.comments.count) comments")

            if viewModel.comments.isEmpty {
                Text("No comments yet. Be the first to comment.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .cardStyle()
            }

            ForEach(viewModel.comments) { comment in
                commentRow(comment)
            }

            Text("Comments can be up to 200 characters.")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
        .safeAreaInset(edge: .bottom) { inputBar }
        // deleting your own comment asks first
        .confirmationDialog("Delete your comment?",
                            isPresented: Binding(get: { commentToDelete != nil },
                                                 set: { if !$0 { commentToDelete = nil } }),
                            titleVisibility: .visible) {
            Button("Delete comment", role: .destructive) {
                guard let comment = commentToDelete else { return }
                Task { await viewModel.delete(comment) }
            }
        } message: {
            Text("This can’t be undone.")
        }
        .errorAlert($viewModel.errorText)
        .task { await viewModel.load() }
    }

    private var postPreview: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(post.authorName) · \(post.createdAt.shortAgo)")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            if !post.text.isEmpty {
                Text(post.text)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
            }
            if let urlText = post.photoUrl, let url = URL(string: urlText) {
                PostPhotoView(url: url, accessibilityLabel: "Photo shared by \(post.authorName)")
            }
            Label("\(post.likedBy.count)", systemImage: "heart.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.brandPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private func commentRow(_ comment: Comment) -> some View {
        HStack(alignment: .top, spacing: 12) {
            CommunityAvatar(name: comment.authorName, size: 36)

            VStack(alignment: .leading, spacing: 4) {
                let name = comment.authorId == viewModel.myId ? "You" : comment.authorName
                Text("\(name)  ·  \(comment.createdAt.shortAgo)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(comment.text)
                    .font(.footnote)
                    .foregroundStyle(Theme.textPrimary)
            }
            Spacer()

            // only your own comments have options
            if comment.authorId == viewModel.myId {
                Menu {
                    Button("Delete comment", systemImage: "trash", role: .destructive) {
                        commentToDelete = comment
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .foregroundStyle(Theme.textSecondary)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Your comment options")
            }
        }
        .cardStyle()
    }

    private var inputBar: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let error = viewModel.errorText {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(Theme.dangerText)
            }
            if viewModel.input.count > 160 {
                Text("\(viewModel.input.count)/200")
                    .font(.caption)
                    .foregroundStyle(viewModel.input.count > 200 ? Theme.dangerText : Theme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            HStack(spacing: 10) {
                TextField("Write a comment...", text: $viewModel.input)
                    .foregroundStyle(Theme.textPrimary)
                    .submitLabel(.send)
                    .onSubmit {
                        if viewModel.canSend { Task { await viewModel.send() } }
                    }
                Button {
                    Task { await viewModel.send() }
                } label: {
                    Text("Send")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.brandOnTint)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 42)
                        .background(Theme.brandTintSoft, in: .rect(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .disabled(!viewModel.canSend)
                .opacity(viewModel.canSend ? 1 : 0.5)
            }
            .padding(.leading, 14)
            .padding(8)
            .background(Theme.bgCard, in: .rect(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.border))
        }
        .padding(.horizontal, Theme.screenPadding)
        .padding(.vertical, 8)
        .background(Theme.bgScreen)
    }
}

#Preview {
    let post = CommunitySampleData.posts[0]
    let viewModel = CommentsViewModel(postId: "1")
    viewModel.comments = [
        Comment(id: "c1", authorId: "x", authorName: "Omar Malik", text: "Love this! Keep it up", createdAt: Date().addingTimeInterval(-7_200)),
        Comment(id: "c2", authorId: "y", authorName: "Maya Yusuf", text: "That’s a great milestone!", createdAt: Date().addingTimeInterval(-3_600))
    ]
    return NavigationStack {
        CommentsView(post: post, viewModel: viewModel)
    }
    .tint(Theme.accent)
}
