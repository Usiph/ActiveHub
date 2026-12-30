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
    let showsFriendshipManagement: Bool
    // goes back to the screen the friend was opened from
    let onDone: () -> Void

    @State private var profile: FriendFeedViewModel

    init(friend: FriendEntry, viewModel: FriendsViewModel,
         showsFriendshipManagement: Bool = true, onDone: @escaping () -> Void) {
        self.friend = friend
        self.viewModel = viewModel
        self.showsFriendshipManagement = showsFriendshipManagement
        self.onDone = onDone
        _profile = State(initialValue: FriendFeedViewModel(member: friend.member))
    }

    var body: some View {
        CommunityScroll {
            profileHeader

            if showsFriendshipManagement {
                NavigationLink {
                    FriendOptionsView(friend: friend, viewModel: viewModel, showsProfileLink: false, onDone: onDone)
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "ellipsis")
                        Text("Manage friendship")
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.horizontal, 16)
                    .frame(minHeight: 50)
                    .background(Theme.bgCard, in: .rect(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.border))
                }
                .buttonStyle(.plain)
            }

            if profile.isLoading && !profile.hasLoaded {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 32)
            } else if !profile.member.sharesWithFriends {
                privateProfileState
            } else {
                badgesSection
                postsSection
            }
        }
        .refreshable { await profile.load() }
        .errorAlert($profile.errorText)
        .task { await profile.load() }
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var profileHeader: some View {
        VStack(spacing: 12) {
            Group {
                if let photoURL = profile.member.photoURL, let url = URL(string: photoURL) {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        CommunityAvatar(name: profile.member.name, size: 88)
                    }
                } else {
                    CommunityAvatar(name: profile.member.name, size: 88)
                }
            }
            .frame(width: 88, height: 88)
            .clipShape(Circle())
            .overlay(Circle().stroke(Theme.border, lineWidth: 1))
            .accessibilityHidden(true)

            Text(profile.member.name)
                .font(.title2.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
                .multilineTextAlignment(.center)

            if showsFriendshipManagement {
                Label("Friends since \(friend.since.formatted(.dateTime.month(.wide).year()))", systemImage: "person.2.fill")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Theme.textSecondary)
            } else {
                Label("Community member", systemImage: "person.fill")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .cardStyle()
    }

    private var badgesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Badges")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Text("\(profile.earnedBadges.count) earned")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Theme.textSecondary)
            }

            if profile.earnedBadges.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "rosette")
                        .font(.title3)
                        .foregroundStyle(Theme.brandPrimary)
                    Text("No badges earned yet")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(Theme.bgCard, in: .rect(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.border))
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 10) {
                        ForEach(profile.earnedBadges) { badge in
                            VStack(spacing: 8) {
                                Image(systemName: badge.icon)
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(Theme.brandOnTint)
                                    .frame(width: 48, height: 48)
                                    .background(Theme.brandTint, in: Circle())
                                Text(badge.name)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                    .multilineTextAlignment(.center)
                                    .lineLimit(2)
                                    .frame(width: 88)
                            }
                            .padding(.vertical, 12)
                            .frame(width: 112)
                            .background(Theme.bgCard, in: .rect(cornerRadius: 16))
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.border))
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
    }

    private var postsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Posts")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Text("\(profile.posts.count)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Theme.bgCard, in: Capsule())
            }

            if profile.posts.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "text.bubble")
                        .font(.title2)
                        .foregroundStyle(Theme.brandPrimary)
                        .frame(width: 48, height: 48)
                        .background(Theme.brandTint, in: Circle())
                    Text("No posts yet")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 22)
                .cardStyle()
            } else {
                LazyVStack(spacing: 14) {
                    ForEach(profile.posts) { post in
                        PostCard(post: post, myId: profile.myId,
                                 onLike: { Task { await profile.toggleLike(post) } },
                                 onDelete: {})
                    }
                }
            }
        }
    }

    private var privateProfileState: some View {
        VStack(spacing: 12) {
            Image(systemName: "lock.fill")
                .font(.title2)
                .foregroundStyle(Theme.brandPrimary)
                .frame(width: 52, height: 52)
                .background(Theme.brandTint, in: Circle())
            Text("Shared activity is turned off")
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
            Text("This friend’s privacy settings don’t allow posts or badges to appear here.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .cardStyle()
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
