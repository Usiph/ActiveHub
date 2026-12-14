//
//  CreatePostView.swift
//  ActiveHub
//
//  Feature 8: compose and publish a community post.
//

import SwiftUI

struct CreatePostView: View {
    let viewModel: FeedViewModel
    let onDone: () -> Void

    @State private var text = ""
    @State private var visibility = "friends"
    @State private var isPosting = false

    private var canPost: Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed.count <= 500 && !isPosting
    }

    var body: some View {
        CommunityScroll {
            ScreenHeading(title: "Create post", subtitle: "Share an update with your community.")

            SectionLabel("Your post")
            ZStack(alignment: .topLeading) {
                TextEditor(text: $text)
                    .scrollContentBackground(.hidden)
                    .frame(height: 160)
                    .padding(8)
                    .foregroundStyle(Theme.textPrimary)
                if text.isEmpty {
                    Text("What would you like to share?")
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 16)
                        .allowsHitTesting(false)
                }
            }
            .background(Theme.bgCard, in: .rect(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border))

            Text("\(text.count)/500")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
                .frame(maxWidth: .infinity, alignment: .trailing)

            SectionLabel("Who can see this?")
            Picker("Who can see this?", selection: $visibility) {
                Text("Friends").tag("friends")
                Text("Only me").tag("onlyMe")
            }
            .pickerStyle(.segmented)

            ActionButton(title: isPosting ? "Posting..." : "Share post", isEnabled: canPost) {
                publish()
            }
        }
        .errorAlert(Binding(get: { viewModel.errorText }, set: { viewModel.errorText = $0 }))
    }

    private func publish() {
        guard canPost else { return }
        isPosting = true
        Task {
            let posted = await viewModel.createPost(text: text, visibility: visibility, attachmentType: nil)
            isPosting = false
            if posted {
                onDone()
            }
        }
    }
}

#Preview {
    NavigationStack {
        CreatePostView(viewModel: FeedViewModel()) {}
    }
    .tint(Theme.accent)
}
