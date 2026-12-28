//
//  ReportPostView.swift
//  ActiveHub
//
//  Feature 8: Figma frames ReportPost and ReportSubmitted.
//  The admin screens (Feature 10) read the reports saved here.
//

import SwiftUI

struct ReportPostView: View {
    let targetType: String
    let targetId: String
    let onDone: () -> Void

    @State private var reason = "Spam"
    @State private var details = ""
    @State private var isSending = false
    @State private var showSubmitted = false
    @State private var errorText: String?

    // Figma: ReportGroup has its own wording
    private var isGroup: Bool { targetType == "group" }

    private let reasons: [(title: String, detail: String)] = [
        ("Spam", "Unwanted or repetitive content"),
        ("Inappropriate", "Not suitable for this community"),
        ("Harassment", "Targeting or harmful behavior"),
        ("Other", "Something else")
    ]

    var body: some View {
        CommunityScroll {
            ScreenHeading(title: isGroup ? "Report this group" : "Report post",
                          subtitle: isGroup ? "Help keep this group welcoming and safe."
                                            : "Help keep the community supportive.")

            SectionLabel(isGroup ? "Why are you reporting this group?" : "Why are you reporting this post?")
            ForEach(reasons, id: \.title) { item in
                reasonRow(item.title, detail: item.detail)
            }

            SectionLabel("Additional details (optional)")
            ZStack(alignment: .topLeading) {
                TextEditor(text: $details)
                    .scrollContentBackground(.hidden)
                    .frame(height: 116)
                    .padding(8)
                    .foregroundStyle(Theme.textPrimary)
                if details.isEmpty {
                    Text("Tell us a little more...")
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 16)
                        .allowsHitTesting(false)
                }
            }
            .background(Theme.bgCard, in: .rect(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border))

            ActionButton(title: isSending ? "Sending..." : "Submit report", isEnabled: !isSending) {
                submit()
            }

            Text("Your report is shared with the moderation team.")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
        .navigationDestination(isPresented: $showSubmitted) {
            ReportSubmittedView(returnLabel: isGroup ? "Back to group" : "Back to feed", onDone: onDone)
        }
        .errorAlert($errorText)
    }

    private func reasonRow(_ title: String, detail: String) -> some View {
        let selected = reason == title
        return Button {
            reason = title
        } label: {
            HStack(spacing: 12) {
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .font(.title3)
                    .foregroundStyle(selected ? Theme.brandAccent : Theme.border)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer()
            }
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(Theme.bgCard, in: .rect(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(selected ? Theme.brandAccent : Theme.border))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func submit() {
        isSending = true
        Task {
            do {
                try await CommunityService.shared.report(targetType: targetType, targetId: targetId,
                                                         reason: reason, details: details)
                showSubmitted = true
            } catch {
                errorText = error.localizedDescription
            }
            isSending = false
        }
    }
}

struct ReportSubmittedView: View {
    var returnLabel = "Back to feed"
    let onDone: () -> Void

    var body: some View {
        CommunityScroll {
            ScreenHeading(title: "Report submitted",
                          subtitle: "Thanks for helping keep ActiveHub supportive")

            VStack(spacing: 12) {
                Image(systemName: "checkmark")
                    .font(.title.bold())
                    .foregroundStyle(Theme.brandAccent)
                    .accessibilityHidden(true)
                Text("We’ve received your report")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text("Our moderation team will review it. Your report is private.")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)
            .cardStyle()

            ActionButton(title: returnLabel, action: onDone)
        }
        .navigationBarBackButtonHidden()
    }
}

#Preview {
    NavigationStack {
        ReportPostView(targetType: "post", targetId: "1") {}
    }
    .tint(Theme.accent)
}
