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

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Stronger together")
                    .font(.title2)
                    .foregroundStyle(Theme.textPrimary)
                Text("Friends’ progress, tips and wins.")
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
                CommunityFeedView(onBrowseGroups: { section = .groups })   // Feature 8
            case .groups:
                // Feature 8: Groups and events, still to build
                PlaceholderScreen(title: "Groups", owner: "Feature 8",
                                  systemImage: "person.3")
            case .challenges:
                // Feature 7: replace with your own code view
                PlaceholderScreen(title: "Challenges", owner: "Feature 7",
                                  systemImage: "trophy")
            case .friends:
                FriendsView()   // Feature 8
            }
        }
        .background(Theme.bgScreen)
        .navigationTitle("Community")
        .navigationBarTitleDisplayMode(.inline)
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
                        Text(item.rawValue)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(selected ? Theme.brandOnTint : Theme.textSecondary)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 36)
                            .background(selected ? Theme.brandTint : Theme.bgCard, in: .rect(cornerRadius: 10))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(selected ? Color.clear : Theme.border)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.vertical, 10)
        }
    }
}

#Preview {
    NavigationStack {
        CommunityContainerView()
    }
}
