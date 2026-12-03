//
//  CommunityContainerView.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 03/12/2026.
//

import SwiftUI

// Root of the Community tab. The Feature List gives Feed, Groups, Challenges and Friends the same
// row of section buttons at the top, so this one screen owns the Picker and shows the chosen section.
// FOR Teammates: replace the placeholder of your section with your own view.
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
        VStack {
            Picker("Section", selection: $section) {
                ForEach(CommunitySection.allCases) { item in
                    Text(item.rawValue).tag(item)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, Theme.screenPadding)

            switch section {
            case .feed:
                // Feature 8: replace with CommunityFeedView()
                PlaceholderScreen(title: "Community", owner: "Feature 8",
                                  systemImage: "bubble.left.and.bubble.right")
            case .groups:
                // Feature 8: replace with your own code view
                PlaceholderScreen(title: "Groups", owner: "Feature 8",
                                  systemImage: "person.3")
            case .challenges:
                // Feature 7: replace with your own code view
                PlaceholderScreen(title: "Challenges", owner: "Feature 7",
                                  systemImage: "trophy")
            case .friends:
                // Feature 8: replace with your own code view
                PlaceholderScreen(title: "Friends", owner: "Feature 8",
                                  systemImage: "person.2")
            }
        }
    }
}

#Preview {
    NavigationStack {
        CommunityContainerView()
    }
}
