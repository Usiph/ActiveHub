//
//  GroupDetailView.swift
//  ActiveHub
//
//  Feature 8: one group (Figma: GroupDetails, GroupMembersEvents, ReportGroup).
//  The person who created the group is the organizer. The organizer can remove members and
//  delete any post in the group. Group events are not part of this version.
//

import SwiftUI

struct GroupDetailView: View {
    @State private var viewModel: GroupDetailViewModel
    // used only to write a post from inside this group
    @State private var composer = FeedViewModel()
    @State private var tab = GroupTab.posts
    @State private var showCreatePost = false
    @State private var showReport = false
    @State private var showAddMembers = false
    @State private var showCreateEvent = false
    @State private var showMembersEvents = false
    @State private var joinedEvent: GroupEvent?
    @State private var showJoined = false
    @State private var confirmDeleteGroup = false
    @State private var confirmLeave = false
    @State private var memberToRemove: CommunityMember?
    @Environment(\.dismiss) private var dismiss

    enum GroupTab: String, CaseIterable, Identifiable {
        case posts = "Posts"
        case members = "Members"
        case events = "Events"
        var id: String { rawValue }
    }

    init(groupId: String) {
        _viewModel = State(initialValue: GroupDetailViewModel(groupId: groupId))
    }

    var body: some View {
        CommunityScroll {
            if let group = viewModel.group {
                header(group)
                actions(group)
                if viewModel.isMember, let next = viewModel.nextEvent {
                    UpNextCard(event: next, isGoing: next.isGoing(viewModel.myId)) {
                        toggleGoing(next)
                    }
                }
                if viewModel.isMember {
                    Picker("Show", selection: $tab) {
                        ForEach(GroupTab.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    switch tab {
                    case .posts: postsTab(group)
                    case .members: membersTab(group)
                    case .events: eventsTab(group)
                    }
                    footer(group)
                } else {
                    lockedCard(group)
                }
            } else if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.top, 40)
            } else {
                Text("This group isn’t available.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .cardStyle()
            }
        }
        .refreshable { await viewModel.load() }
        .navigationDestination(isPresented: $showCreatePost) {
            CreatePostView(viewModel: composer, presetGroup: viewModel.group) { showCreatePost = false }
        }
        .navigationDestination(isPresented: $showReport) {
            ReportPostView(targetType: "group", targetId: viewModel.groupId) { showReport = false }
        }
        .navigationDestination(isPresented: $showAddMembers) {
            AddGroupMembersView(viewModel: viewModel) { showAddMembers = false }
        }
        .navigationDestination(isPresented: $showCreateEvent) {
            CreateGroupEventView(viewModel: viewModel) {
                showCreateEvent = false
                tab = .events
            }
        }
        .navigationDestination(isPresented: $showMembersEvents) {
            GroupMembersEventsView(viewModel: viewModel)
        }
        .navigationDestination(isPresented: $showJoined) {
            if let joinedEvent {
                EventJoinedView(event: joinedEvent) { showJoined = false }
            }
        }
        .confirmationDialog("Delete this group?", isPresented: $confirmDeleteGroup, titleVisibility: .visible) {
            Button("Delete group", role: .destructive) {
                Task {
                    if await viewModel.deleteGroup() { dismiss() }
                }
            }
        } message: {
            Text("The group, its posts and its events will be removed for everyone. This can’t be undone.")
        }
        .confirmationDialog("Leave this group?", isPresented: $confirmLeave, titleVisibility: .visible) {
            Button("Leave group", role: .destructive) {
                Task {
                    if await viewModel.leave() { dismiss() }
                }
            }
        } message: {
            Text("You will stop seeing its posts in your feed.")
        }
        .confirmationDialog("Remove this member?",
                            isPresented: Binding(get: { memberToRemove != nil },
                                                 set: { if !$0 { memberToRemove = nil } }),
                            titleVisibility: .visible,
                            presenting: memberToRemove) { member in
            Button("Remove \(member.name.firstWord)", role: .destructive) {
                Task { await viewModel.remove(member) }
            }
        } message: { member in
            Text("\(member.name) will be removed from the group and won’t be able to join again on their own.")
        }
        .errorAlert($viewModel.errorText)
        .task { await viewModel.load() }
        .onAppear {
            if viewModel.hasLoaded { Task { await viewModel.load() } }
        }
    }

    // MARK: - Header and actions

    private func header(_ group: CommunityGroup) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ScreenHeading(title: group.name,
                          subtitle: "\(group.memberCount) \(group.memberCount == 1 ? "member" : "members") · \(group.isPublic ? "Public" : "Private") · \(group.interest)")
            if let about = group.about {
                Text(about)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
            }
            if viewModel.isMember {
                Button {
                    showMembersEvents = true
                } label: {
                    HStack {
                        Text("\(group.memberCount) members  ·  \(viewModel.events.count) upcoming \(viewModel.events.count == 1 ? "event" : "events")")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.brandOnTint)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(Theme.brandOnTint)
                    }
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .background(Theme.brandTint, in: .rect(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens members and upcoming events")
            }
        }
    }

    @ViewBuilder
    private func actions(_ group: CommunityGroup) -> some View {
        if viewModel.isMember {
            ActionButton(title: "+  Post to \(group.name)") { showCreatePost = true }
        } else if viewModel.isBanned {
            Text("You can’t join this group.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .cardStyle()
        } else if group.isPublic {
            ActionButton(title: "Join group") { Task { await viewModel.join() } }
        } else {
            Text("This group is invite only. Ask the organizer to add you.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .cardStyle()
        }
    }

    private func lockedCard(_ group: CommunityGroup) -> some View {
        VStack(spacing: 8) {
            Image(systemName: "lock")
                .font(.title2)
                .foregroundStyle(Theme.brandAccent)
                .accessibilityHidden(true)
            Text("Posts and members are for group members.")
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .cardStyle()
    }

    // MARK: - Posts

    @ViewBuilder
    private func postsTab(_ group: CommunityGroup) -> some View {
        if viewModel.posts.isEmpty {
            Text("No posts in this group yet. Be the first to share something.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()
        } else {
            LazyVStack(spacing: 14) {
                ForEach(viewModel.posts) { post in
                    PostCard(post: post,
                             myId: viewModel.myId,
                             canModerate: viewModel.isOwner,
                             showsGroup: false,
                             onLike: { Task { await viewModel.toggleLike(post) } },
                             onDelete: { Task { await viewModel.deletePost(post) } })
                }
            }
        }
    }

    // MARK: - Events

    @ViewBuilder
    private func eventsTab(_ group: CommunityGroup) -> some View {
        ActionButton(title: "+  Add event", style: .soft) { showCreateEvent = true }

        if viewModel.events.isEmpty {
            Text("No upcoming events. Plan a walk, a workout or a meet-up.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()
        }
        ForEach(viewModel.events) { event in
            EventRow(event: event, myId: viewModel.myId, canDelete: viewModel.canDelete(event),
                     onToggle: { toggleGoing(event) },
                     onDelete: { Task { await viewModel.deleteEvent(event) } })
        }
    }

    // Join shows the "You're going!" screen. Tapping again cancels.
    private func toggleGoing(_ event: GroupEvent) {
        let going = !event.isGoing(viewModel.myId)
        Task {
            let updated = await viewModel.setGoing(event, going: going)
            if going, let updated {
                joinedEvent = updated
                showJoined = true
            }
        }
    }

    // MARK: - Members

    @ViewBuilder
    private func membersTab(_ group: CommunityGroup) -> some View {
        SectionLabel("Members  ·  \(group.memberCount)")

        if viewModel.isOwner {
            Button {
                showAddMembers = true
            } label: {
                ActionLabel(title: "Add friends to the group", style: .soft)
            }
            .buttonStyle(.plain)
        }

        ForEach(viewModel.members) { member in
            memberRow(member, group: group)
        }
    }

    private func memberRow(_ member: CommunityMember, group: CommunityGroup) -> some View {
        let isOrganizer = member.id == group.ownerId
        let isMe = member.id == viewModel.myId
        return HStack(spacing: 12) {
            CommunityAvatar(name: member.name, size: 42)
            VStack(alignment: .leading, spacing: 2) {
                Text(isMe ? "\(member.name) (You)" : member.name)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                if isOrganizer {
                    Text("Organizer")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            Spacer()
            // only the organizer can remove people, and not themselves
            if viewModel.isOwner && !isOrganizer {
                Menu {
                    Button("Remove from group", systemImage: "person.fill.xmark", role: .destructive) {
                        memberToRemove = member
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .foregroundStyle(Theme.textSecondary)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Options for \(member.name)")
            }
        }
        .cardStyle()
    }

    // MARK: - Footer

    private func footer(_ group: CommunityGroup) -> some View {
        VStack(spacing: 10) {
            if viewModel.isOwner {
                ActionButton(title: "Delete group", style: .plain) { confirmDeleteGroup = true }
            } else {
                ActionButton(title: "Leave group", style: .plain) { confirmLeave = true }
                Button("Report group") { showReport = true }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.dangerText)
                    .frame(minHeight: 44)
            }
            Text("Only members with sharing enabled appear in member lists.")
                .font(.caption)
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.textSecondary)
        }
    }
}

// MARK: - Add friends to a group (organizer)

struct AddGroupMembersView: View {
    let viewModel: GroupDetailViewModel
    let onDone: () -> Void

    @State private var friends: [CommunityMember] = []
    @State private var selected: Set<String> = []
    @State private var isLoading = true
    @State private var isAdding = false

    var body: some View {
        CommunityScroll {
            ScreenHeading(title: "Add friends", subtitle: "Choose friends to add to \(viewModel.group?.name ?? "the group")")

            if isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.top, 24)
            } else if friends.isEmpty {
                Text("All your friends are already in this group, or you have no friends yet.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .cardStyle()
            }

            ForEach(friends) { friend in
                let isSelected = selected.contains(friend.id)
                Button {
                    if isSelected { selected.remove(friend.id) } else { selected.insert(friend.id) }
                } label: {
                    HStack(spacing: 12) {
                        CommunityAvatar(name: friend.name, size: 42)
                        Text(friend.name)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                        Spacer()
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundStyle(isSelected ? Theme.brandAccent : Theme.border)
                    }
                    .cardStyle()
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }

            ActionButton(title: isAdding ? "Adding..." : "Add to group",
                         isEnabled: !selected.isEmpty && !isAdding) {
                isAdding = true
                Task {
                    await viewModel.add(friends.filter { selected.contains($0.id) })
                    isAdding = false
                    onDone()
                }
            }
        }
        .task {
            friends = await viewModel.friendsToAdd()
            isLoading = false
        }
    }
}

#Preview {
    NavigationStack {
        GroupDetailView(groupId: "g1")
    }
    .tint(Theme.accent)
}
