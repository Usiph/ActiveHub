//
//  FriendFlowViews.swift
//  ActiveHub
//
//  Feature 8: the friend screens of the Figma design: FriendProfile, FriendOptions,
//  ConfirmFriendAction, the four result screens (accepted, declined, removed, blocked),
//  FriendCode and "View community feed".
//

import SwiftUI
import UIKit

// MARK: - Result screen

// What a result screen says. Hashable so a screen can open it with navigationDestination(item:).
struct FriendOutcome: Hashable {
    let title: String
    let message: String
    var doneTitle = "Back to friends"

    static func accepted(_ name: String) -> FriendOutcome {
        FriendOutcome(title: "Request accepted",
                      message: "You and \(name.firstWord) can now see each other’s shared updates.")
    }
    static func declined(_ name: String) -> FriendOutcome {
        FriendOutcome(title: "Request declined", message: "\(name.firstWord)’s request has been declined.")
    }
    static func removed(_ name: String) -> FriendOutcome {
        FriendOutcome(title: "Friend removed", message: "\(name.firstWord) was removed from your friends.")
    }
    static func blocked(_ name: String) -> FriendOutcome {
        FriendOutcome(title: "Member blocked", message: "\(name.firstWord) is blocked and the friendship has ended.")
    }
}

// Figma: FriendRequestAccepted, FriendRequestDeclined, FriendRemoved, FriendBlocked
struct FriendOutcomeView: View {
    let outcome: FriendOutcome
    let onDone: () -> Void

    var body: some View {
        CommunityScroll {
            ScreenHeading(title: outcome.title, subtitle: outcome.message)

            VStack(spacing: 12) {
                Image(systemName: "checkmark")
                    .font(.title.bold())
                    .foregroundStyle(Theme.brandAccent)
                    .frame(width: 72, height: 72)
                    .background(Theme.brandTintSoft, in: .circle)
                    .accessibilityHidden(true)
                Text(outcome.title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(outcome.message)
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .cardStyle()
            .accessibilityElement(children: .combine)

            ActionButton(title: outcome.doneTitle, action: onDone)
        }
        .navigationBarBackButtonHidden()
        .sensoryFeedback(.success, trigger: outcome)
    }
}

// MARK: - Friend profile

// Figma: FriendProfile
struct FriendProfileView: View {
    let friend: FriendEntry
    let viewModel: FriendsViewModel
    // goes back to the screen the friend was opened from
    let onDone: () -> Void

    var body: some View {
        CommunityScroll {
            ScreenHeading(title: friend.member.name,
                          subtitle: "Friend since \(friend.since.formatted(.dateTime.month(.wide).year()))")

            VStack(spacing: 10) {
                CommunityAvatar(name: friend.member.name, size: 72)
                    .accessibilityHidden(true)
                Text("Connected on ActiveHub")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text("Cheer each other on and share your progress in the community feed.")
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Theme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .cardStyle()

            NavigationLink {
                FriendFeedView(member: friend.member)
            } label: {
                ActionLabel(title: "View community feed")
            }
            .buttonStyle(.plain)

            NavigationLink {
                FriendOptionsView(friend: friend, viewModel: viewModel, showsProfileLink: false, onDone: onDone)
            } label: {
                ActionLabel(title: "Manage friendship", style: .soft)
            }
            .buttonStyle(.plain)
        }
    }
}

// The posts a friend shared with their friends
struct FriendFeedView: View {
    @State private var viewModel: FriendFeedViewModel

    init(member: CommunityMember) {
        _viewModel = State(initialValue: FriendFeedViewModel(member: member))
    }

    var body: some View {
        CommunityScroll {
            ScreenHeading(title: "\(viewModel.member.name.firstWord)’s feed",
                          subtitle: "Updates shared with friends")

            if viewModel.isLoading && !viewModel.hasLoaded {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.top, 24)
            } else if !viewModel.member.sharesWithFriends {
                Text("\(viewModel.member.name.firstWord) isn’t sharing updates with friends right now.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .cardStyle()
            } else if viewModel.posts.isEmpty {
                Text("No posts yet. When \(viewModel.member.name.firstWord) shares something with friends, it shows up here.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .cardStyle()
            }

            LazyVStack(spacing: 14) {
                ForEach(viewModel.posts) { post in
                    PostCard(post: post, myId: viewModel.myId,
                             onLike: { Task { await viewModel.toggleLike(post) } },
                             onDelete: {})
                }
            }
        }
        .refreshable { await viewModel.load() }
        .errorAlert($viewModel.errorText)
        .task { await viewModel.load() }
    }
}

// MARK: - Friend options (Figma: FriendOptions, ConfirmFriendAction)

struct FriendOptionsView: View {
    let friend: FriendEntry
    let viewModel: FriendsViewModel
    // false when this screen was opened from the profile, which already is the profile
    var showsProfileLink = true
    // back to the friends list
    let onDone: () -> Void

    @State private var showManage = false
    @State private var outcome: FriendOutcome?

    var body: some View {
        CommunityScroll {
            ScreenHeading(title: friend.member.name,
                          subtitle: "Friend since \(friend.since.formatted(.dateTime.month(.wide).year()))")

            SectionLabel("Friend options")

            if showsProfileLink {
                NavigationLink {
                    FriendProfileView(friend: friend, viewModel: viewModel, onDone: onDone)
                } label: {
                    ActionLabel(title: "View profile", style: .soft)
                }
                .buttonStyle(.plain)
            }

            Button {
                showManage = true
            } label: {
                ActionLabel(title: "Remove friend", style: .plain)
            }
            .buttonStyle(.plain)

            Button {
                showManage = true
            } label: {
                Text("Block \(friend.member.name.firstWord)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.dangerText)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Theme.bgCard, in: .rect(cornerRadius: 12))
            }
            .buttonStyle(.plain)
        }
        .sheet(isPresented: $showManage) {
            ManageFriendshipSheet(name: friend.member.name,
                                  onRemove: {
                                      Task {
                                          if await viewModel.remove(friend.member) {
                                              outcome = .removed(friend.member.name)
                                          }
                                      }
                                  },
                                  onBlock: {
                                      Task {
                                          if await viewModel.block(friend.member) {
                                              outcome = .blocked(friend.member.name)
                                          }
                                      }
                                  })
        }
        .navigationDestination(item: $outcome) { outcome in
            FriendOutcomeView(outcome: outcome, onDone: onDone)
        }
    }
}

// "Manage friendship: Choose what you'd like to do"
struct ManageFriendshipSheet: View {
    let name: String
    let onRemove: () -> Void
    let onBlock: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Manage friendship")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text("Choose what you’d like to do")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            Text("Removing ends your friendship. Blocking also hides both profiles and removes the friendship.")
                .font(.footnote)
                .foregroundStyle(Theme.brandOnTint)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(Theme.brandTint, in: .rect(cornerRadius: 14))

            ActionButton(title: "Remove friend") {
                dismiss()
                onRemove()
            }
            ActionButton(title: "Block and remove", style: .danger) {
                dismiss()
                onBlock()
            }
            ActionButton(title: "Cancel", style: .plain) { dismiss() }
        }
        .padding(20)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.bgScreen)
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }
}

// MARK: - Friend code (Figma: FriendCode)

struct FriendCodeSheet: View {
    let code: String

    @Environment(\.dismiss) private var dismiss
    @State private var copied = false

    var body: some View {
        VStack(spacing: 14) {
            Text("Your ActiveHub friend code")
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)

            Text(code.isEmpty ? "..." : code)
                .font(.largeTitle.monospaced().bold())
                .foregroundStyle(Theme.brandPrimary)
                .minimumScaleFactor(0.6)
                .accessibilityLabel("Friend code \(code.map(String.init).joined(separator: " "))")

            Text("Ask a friend to enter this code in Add a friend.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.textSecondary)

            HStack(spacing: 10) {
                Button {
                    UIPasteboard.general.string = code
                    copied = true
                } label: {
                    OutlineChip(title: copied ? "Copied" : "Copy code",
                                systemImage: copied ? "checkmark" : "doc.on.doc")
                }
                .buttonStyle(.plain)
                .disabled(code.isEmpty)
                .sensoryFeedback(.success, trigger: copied)

                if !code.isEmpty {
                    ShareLink(item: "Add me on ActiveHub with my friend code \(code)") {
                        OutlineChip(title: "Share", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(.plain)
                }
            }

            ActionButton(title: "Done") { dismiss() }
        }
        .padding(20)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.bgScreen)
        .presentationDetents([.height(340), .medium])
        .presentationDragIndicator(.visible)
    }
}

#Preview("Profile") {
    NavigationStack {
        FriendProfileView(friend: CommunitySampleData.friends[0], viewModel: FriendsViewModel(), onDone: {})
    }
    .tint(Theme.accent)
}

#Preview("Options") {
    NavigationStack {
        FriendOptionsView(friend: CommunitySampleData.friends[0], viewModel: FriendsViewModel(), onDone: {})
    }
    .tint(Theme.accent)
}

#Preview("Accepted") {
    NavigationStack {
        FriendOutcomeView(outcome: .accepted("Jordan Smith"), onDone: {})
    }
    .tint(Theme.accent)
}

#Preview("Code") {
    FriendCodeSheet(code: "AH-48291")
}
