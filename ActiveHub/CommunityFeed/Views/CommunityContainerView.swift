//
//  CommunityContainerView.swift
//  ActiveHub
//
//  Root of the Community tab. Owns section navigation and the selected section.
//

import SwiftUI

enum CommunitySection: String, CaseIterable, Identifiable {
    case feed = "Feed"
    case groups = "Groups"
    case challenges = "Challenges"
    case friends = "Friends"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .feed: "text.bubble"
        case .groups: "person.3"
        case .challenges: "flag"
        case .friends: "person.2"
        }
    }
}

struct CommunityContainerView: View {
    @State private var section: CommunitySection = .feed
    // Shared by Feed and Friends so the pending request badge stays current.
    @State private var friendsViewModel = FriendsViewModel()
    @State private var isScrolled = false

    var body: some View {
        VStack(spacing: 0) {
            sectionButtons
                .frame(height: isScrolled ? 0 : 52, alignment: .top)
                .clipped()
                .opacity(isScrolled ? 0 : 1)
                .allowsHitTesting(!isScrolled)
                .padding(.bottom, isScrolled ? 0 : 8)
                .animation(.easeInOut(duration: 0.2), value: isScrolled)

            Group {
                switch section {
                case .feed:
                    CommunityFeedView(friendsViewModel: friendsViewModel,
                                      onBrowseGroups: { section = .groups })
                case .groups:
                    GroupsView()
                case .challenges:
                    ChallengesView()
                case .friends:
                    FriendsView(viewModel: friendsViewModel)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Theme.bgScreen)
        .navigationTitle("Community")
        .navigationBarTitleDisplayMode(.inline)
        .onPreferenceChange(CommunityScrollOffsetKey.self) { offset in
            isScrolled = offset < -16
        }
        .task { await friendsViewModel.load() }
    }

    private var sectionButtons: some View {
        HStack(spacing: 4) {
            ForEach(CommunitySection.allCases) { item in
                let selected = item == section
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        section = item
                    }
                } label: {
                    HStack(spacing: 5) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: item.symbolName)
                                .font(.system(size: 14, weight: selected ? .semibold : .medium))
                                .frame(width: 17, height: 20)
                            if item == .friends && !friendsViewModel.incoming.isEmpty {
                                Text("\(friendsViewModel.incoming.count)")
                                    .font(.system(size: 8, weight: .bold))
                                    .foregroundStyle(Theme.textInverse)
                                    .frame(minWidth: 14, minHeight: 14)
                                    .background(Theme.brandAccent, in: .circle)
                                    .offset(x: 8, y: -7)
                                    .accessibilityHidden(true)
                            }
                        }
                        Text(item.rawValue)
                            .font(.caption.weight(selected ? .semibold : .medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .foregroundStyle(selected ? Theme.brandOnTint : Theme.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 42)
                    .background(selected ? Theme.brandTint : Color.clear, in: .capsule)
                    .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityLabel(item == .friends && !friendsViewModel.incoming.isEmpty
                                    ? "Friends, \(friendsViewModel.incoming.count) pending requests" : item.rawValue)
            }
        }
        .padding(5)
        .background(Theme.bgCard, in: .capsule)
        .overlay(Capsule().stroke(Theme.border.opacity(0.8), lineWidth: 1))
        .shadow(color: Theme.shadowTint.opacity(0.06), radius: 8, y: 3)
        .padding(.horizontal, Theme.screenPadding)
    }
}

#Preview {
    NavigationStack {
        CommunityContainerView()
    }
}
