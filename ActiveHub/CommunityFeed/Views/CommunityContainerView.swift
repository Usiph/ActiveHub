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

    var body: some View {
        VStack(spacing: 0) {
            Text(section.rawValue)
                .font(.title2.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Theme.screenPadding)
                .padding(.top, 12)
                .padding(.bottom, 10)
                .accessibilityAddTraits(.isHeader)

            sectionButtons
                .padding(.bottom, 8)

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
                    VStack(spacing: 4) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: item.symbolName)
                                .font(.system(size: 18, weight: selected ? .semibold : .regular))
                                .frame(width: 28, height: 22)
                            if item == .friends && !friendsViewModel.incoming.isEmpty {
                                Text("\(friendsViewModel.incoming.count)")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(Theme.textInverse)
                                    .frame(minWidth: 15, minHeight: 15)
                                    .background(Theme.brandAccent, in: .circle)
                                    .offset(x: 7, y: -5)
                                    .accessibilityHidden(true)
                            }
                        }
                        Text(item.rawValue)
                            .font(.caption2.weight(selected ? .semibold : .medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .foregroundStyle(selected ? Theme.textInverse : Theme.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(selected ? Theme.brandAccent : Color.clear, in: .rect(cornerRadius: 13))
                    .contentShape(.rect(cornerRadius: 13))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityLabel(item == .friends && !friendsViewModel.incoming.isEmpty
                                    ? "Friends, \(friendsViewModel.incoming.count) pending requests" : item.rawValue)
            }
        }
        .padding(4)
        .background(Theme.bgCard, in: .rect(cornerRadius: 17))
        .overlay(RoundedRectangle(cornerRadius: 17).stroke(Theme.border, lineWidth: 1))
        .padding(.horizontal, Theme.screenPadding)
    }
}

#Preview {
    NavigationStack {
        CommunityContainerView()
    }
}
