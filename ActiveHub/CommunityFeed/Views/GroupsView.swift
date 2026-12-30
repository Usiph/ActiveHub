//
//  GroupsView.swift
//  ActiveHub
//
//  Feature 8: the Groups section of the Community tab (Figma: Groups, CreateGroup).
//

import SwiftUI

// no NavigationStack here, the tab that opens CommunityContainerView already has one
struct GroupsView: View {
    @State private var viewModel: GroupsViewModel
    @State private var searchText = ""

    init(viewModel: GroupsViewModel = GroupsViewModel()) {
        _viewModel = State(initialValue: viewModel)
    }

    // the interest chip and the search box work together
    private var shownGroups: [CommunityGroup] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return viewModel.visibleDiscover }
        return viewModel.visibleDiscover.filter {
            $0.name.localizedCaseInsensitiveContains(query) || ($0.about ?? "").localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        CommunityScroll {
            if !viewModel.myGroups.isEmpty {
                SectionLabel("My groups  ·  \(viewModel.myGroups.count)")
                ForEach(viewModel.myGroups) { group in
                    NavigationLink {
                        GroupDetailView(groupId: group.id ?? "")
                    } label: {
                        myGroupRow(group)
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(Theme.textSecondary)
                    .accessibilityHidden(true)
                TextField("Search groups", text: $searchText)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .foregroundStyle(Theme.textPrimary)
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Theme.textSecondary)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Clear search")
                }
            }
            .padding(.leading, 14)
            .frame(minHeight: 44)
            .background(Theme.bgCard, in: .rect(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border))

            SectionLabel("Popular interests")
            interestChips

            if !viewModel.hasLoaded && viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.top, 24)
            } else if shownGroups.isEmpty {
                Text(!searchText.isEmpty
                     ? "No groups match “\(searchText.trimmingCharacters(in: .whitespaces))”."
                     : viewModel.selectedInterest == "All"
                        ? "No public groups to join yet. Create the first one!"
                        : "No \(viewModel.selectedInterest) groups to join yet.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .cardStyle()
            }

            ForEach(shownGroups) { group in
                discoverCard(group)
            }

            NavigationLink {
                CreateGroupView(viewModel: viewModel)
            } label: {
                ActionLabel(title: "+  Create a group")
            }
            .buttonStyle(.plain)
        }
        .refreshable { await viewModel.load() }
        .errorAlert($viewModel.errorText)
        .task { await viewModel.load() }
        .onAppear {
            if viewModel.hasLoaded { Task { await viewModel.load() } }
        }
    }

    // MARK: - Parts

    private var interestChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(viewModel.interests, id: \.self) { interest in
                    let selected = viewModel.selectedInterest == interest
                    Button {
                        viewModel.selectedInterest = interest
                    } label: {
                        Text(interest)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(selected ? Theme.brandOnTint : Theme.textSecondary)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 44)
                            .background(selected ? Theme.brandTint : Theme.bgCard, in: .capsule)
                            .overlay(Capsule().stroke(selected ? Color.clear : Theme.border))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
    }

    private func myGroupRow(_ group: CommunityGroup) -> some View {
        HStack(spacing: 12) {
            CommunityAvatar(name: group.name, size: 42)
            VStack(alignment: .leading, spacing: 2) {
                Text(group.name)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text("\(group.interest) · \(group.memberCount) members\(group.isOwner(viewModel.myId) ? " · Organizer" : "")")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
        .cardStyle()
        .accessibilityElement(children: .combine)
    }

    private func discoverCard(_ group: CommunityGroup) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            NavigationLink {
                GroupDetailView(groupId: group.id ?? "")
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(group.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Text("\(group.interest) · \(group.memberCount) \(group.memberCount == 1 ? "member" : "members")")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                    if let about = group.about {
                        Text(about)
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                            .multilineTextAlignment(.leading)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)

            ActionButton(title: "Join group", style: .soft) {
                Task { await viewModel.join(group) }
            }
        }
        .cardStyle()
    }
}

// MARK: - Create a group

struct CreateGroupView: View {
    let viewModel: GroupsViewModel

    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var interest: String?
    @State private var privacy = "public"
    @State private var about = ""
    @State private var isCreating = false

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var canCreate: Bool {
        trimmedName.count >= 3 && trimmedName.count <= 40 && interest != nil && about.count <= 150 && !isCreating
    }

    var body: some View {
        CommunityScroll {
            ScreenHeading(title: "Create a group", subtitle: "Bring people together around an interest")

            SectionLabel("Group name")
            TextField("e.g. Weekend Walkers", text: $name)
                .padding(.horizontal, 14)
                .frame(minHeight: 48)
                .foregroundStyle(Theme.textPrimary)
                .background(Theme.bgCard, in: .rect(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border))

            SectionLabel("Interest")
            Menu {
                ForEach(GroupInterest.all, id: \.self) { item in
                    Button(item) { interest = item }
                }
            } label: {
                HStack {
                    Text(interest ?? "Choose an interest")
                        .foregroundStyle(interest == nil ? Theme.textSecondary : Theme.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(.horizontal, 14)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(Theme.bgCard, in: .rect(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border))
            }
            .accessibilityLabel("Interest")
            .accessibilityValue(interest ?? "None chosen")

            SectionLabel("Privacy")
            privacyRow("public", title: "Public", detail: "Anyone can join")
            privacyRow("private", title: "Private", detail: "Invite only")

            SectionLabel("About the group (optional)")
            TextField("What is this group about?", text: $about, axis: .vertical)
                .lineLimit(2...4)
                .padding(14)
                .foregroundStyle(Theme.textPrimary)
                .background(Theme.bgCard, in: .rect(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border))
            Text("\(about.count)/150")
                .font(.caption)
                .foregroundStyle(about.count > 150 ? Theme.dangerText : Theme.textSecondary)
                .frame(maxWidth: .infinity, alignment: .trailing)

            Text("You will be the organizer. You can remove members and delete posts in your group.")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)

            ActionButton(title: isCreating ? "Creating..." : "Create group", isEnabled: canCreate) {
                create()
            }
        }
        .errorAlert(Binding(get: { viewModel.errorText }, set: { viewModel.errorText = $0 }))
    }

    private func privacyRow(_ value: String, title: String, detail: String) -> some View {
        let selected = privacy == value
        return Button {
            privacy = value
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

    private func create() {
        guard let interest else { return }
        isCreating = true
        Task {
            let group = await viewModel.create(name: name, interest: interest, privacy: privacy, about: about)
            isCreating = false
            if group != nil { dismiss() }
        }
    }
}

#Preview {
    let viewModel = GroupsViewModel()
    viewModel.myGroups = [CommunitySampleData.group]
    viewModel.discover = [CommunitySampleData.group]
    viewModel.hasLoaded = true
    return NavigationStack {
        GroupsView(viewModel: viewModel)
    }
    .tint(Theme.accent)
}
