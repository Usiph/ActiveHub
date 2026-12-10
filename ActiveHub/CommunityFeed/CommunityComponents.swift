import SwiftUI

struct CommunityScroll<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                content
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.vertical, 16)
        }
        .background(Theme.bgScreen)
    }
}

struct ScreenHeading: View {
    let title: String
    let subtitle: String?

    init(title: String, subtitle: String? = nil) {
        self.title = title
        self.subtitle = subtitle
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
            if let subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }
}

struct SectionLabel: View {
    let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.headline.weight(.semibold))
            .foregroundStyle(Theme.textPrimary)
    }
}

struct CommunityAvatar: View {
    let name: String
    let size: CGFloat

    var body: some View {
        Text(name.firstWord.prefix(1).uppercased())
            .font(.system(size: size * 0.38, weight: .bold))
            .foregroundStyle(Theme.brandOnTint)
            .frame(width: size, height: size)
            .background(Theme.brandTint, in: .circle)
            .accessibilityLabel(name)
    }
}

struct ActionButton: View {
    enum Style {
        case filled
        case soft
    }

    let title: String
    let style: Style
    let action: () -> Void

    init(title: String, style: Style = .filled, action: @escaping () -> Void) {
        self.title = title
        self.style = style
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(style == .filled ? Theme.textInverse : Theme.brandOnTint)
                .frame(maxWidth: .infinity, minHeight: 42)
                .background(style == .filled ? Theme.brandAccent : Theme.brandTintSoft, in: .capsule)
        }
        .buttonStyle(.plain)
    }
}

struct OutlineChip: View {
    let title: String
    let systemImage: String

    var body: some View {
        Label(title, systemImage: systemImage)
            .font(.caption.weight(.semibold))
            .foregroundStyle(Theme.brandOnTint)
            .padding(.horizontal, 12)
            .frame(minHeight: 36)
            .background(Theme.bgCard, in: .capsule)
            .overlay(Capsule().stroke(Theme.brandPrimary))
    }
}

struct CreatePostView: View {
    @State private var text = ""
    @State private var visibility = "friends"
    @State private var isSaving = false

    let viewModel: FeedViewModel
    let onDone: () -> Void

    var body: some View {
        Form {
            Section("Post") {
                TextEditor(text: $text)
                    .frame(minHeight: 140)
                Picker("Who can see it", selection: $visibility) {
                    Text("Friends").tag("friends")
                    Text("Only me").tag("onlyMe")
                }
            }
            Section {
                Button(isSaving ? "Posting…" : "Post") {
                    isSaving = true
                    Task {
                        let saved = await viewModel.createPost(
                            text: text,
                            visibility: visibility,
                            attachmentType: nil
                        )
                        isSaving = false
                        if saved { onDone() }
                    }
                }
                .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSaving)
            }
        }
        .navigationTitle("Create post")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ReportPostView: View {
    let targetType: String
    let targetId: String
    let onDone: () -> Void

    @State private var reason = ""
    @State private var details = ""
    @State private var isSaving = false

    var body: some View {
        Form {
            Section("Report") {
                TextField("Reason", text: $reason)
                TextField("Details (optional)", text: $details, axis: .vertical)
                    .lineLimit(3...6)
            }
            Section {
                Button(isSaving ? "Sending…" : "Submit report") {
                    isSaving = true
                    Task {
                        do {
                            try await CommunityService.shared.report(
                                targetType: targetType,
                                targetId: targetId,
                                reason: reason,
                                details: details
                            )
                            onDone()
                        } catch {
                            isSaving = false
                        }
                    }
                }
                .disabled(reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSaving)
            }
        }
        .navigationTitle("Report post")
        .navigationBarTitleDisplayMode(.inline)
    }
}
