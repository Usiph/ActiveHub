//
//  CommunityContainerView.swift
//  ActiveHub
//
//  Root of the Community tab. Owns the row of section buttons from the Figma design and shows
//  the chosen section. FOR Teammates: replace the placeholder of your section with your own view.
//

import SwiftUI

enum CommunitySection: String, CaseIterable, Identifiable {
    case feed = "Feed"
    case groups = "Groups"
    case challenges = "Challenges"
    case friends = "Friends"

    var id: String { rawValue }
}

struct CommunityContainerView: View {
    @State private var section: CommunitySection = .feed
    @State private var feedIsEmpty = false
    // one friends model for the Feed and Friends sections, so the pending-requests badge stays right
    @State private var friendsViewModel = FriendsViewModel()

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text(heading.title)
                    .font(.title2)
                    .foregroundStyle(Theme.textPrimary)
                Text(heading.subtitle)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Theme.screenPadding)
            .padding(.top, 8)
            .accessibilityElement(children: .combine)

            sectionButtons

            switch section {
            case .feed:
                CommunityFeedView(friendsViewModel: friendsViewModel,
                                  onBrowseGroups: { section = .groups },
                                  onEmptyChange: { feedIsEmpty = $0 })   // Feature 8
            case .groups:
                GroupsView()   // Feature 8
            case .challenges:
                // Feature 7: replace with your own code view
                PlaceholderScreen(title: "Challenges", owner: "Feature 7",
                                  systemImage: "trophy")
            case .friends:
                FriendsView(viewModel: friendsViewModel)   // Feature 8
            }
        }
        .background(Theme.bgScreen)
        .navigationTitle("Community")
        .navigationBarTitleDisplayMode(.inline)
        .task { await friendsViewModel.load() }
    }

    // the title under the top bar changes with the section, as in the Figma frames
    private var heading: (title: String, subtitle: String) {
        switch section {
        case .feed:
            return feedIsEmpty
                ? ("Your feed starts here", "Add friends or join a group to see updates")
                : ("Stronger together", "Friends’ progress, tips and wins.")
        case .groups:
            return ("Find your people", "Join a group that fits your interests")
        case .challenges:
            return ("Challenges", "Friendly goals keep the momentum going.")
        case .friends:
            return ("Your friends", "Your community, all in one place.")
        }
    }

    // pill buttons from Figma: the chosen one has the light orange background
    private var sectionButtons: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(CommunitySection.allCases) { item in
                    let selected = item == section
                    Button {
                        section = item
                    } label: {
                        HStack(spacing: 6) {
                            Text(item.rawValue)
                            // number of friend requests waiting for an answer
                            if item == .friends && !friendsViewModel.incoming.isEmpty {
                                Text("\(friendsViewModel.incoming.count)")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(Theme.textInverse)
                                    .frame(minWidth: 18, minHeight: 18)
                                    .background(Theme.brandAccent, in: .circle)
                                    .accessibilityHidden(true)
                            }
                        }
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(selected ? Theme.brandOnTint : Theme.textSecondary)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 44)
                            .background(selected ? Theme.brandTint : Theme.bgCard, in: .rect(cornerRadius: 10))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(selected ? Color.clear : Theme.border)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                    .accessibilityLabel(item == .friends && !friendsViewModel.incoming.isEmpty
                                        ? "Friends, \(friendsViewModel.incoming.count) pending requests" : item.rawValue)
                }
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.vertical, 6)
        }
    }
}

#Preview {
    NavigationStack {
        CommunityContainerView()
    }
}
