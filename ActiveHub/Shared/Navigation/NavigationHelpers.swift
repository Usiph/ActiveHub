//
//  NavigationHelpers.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 03/12/2026.
//

import SwiftUI

extension View {
    func hidesTabBar() -> some View {
        toolbar(.hidden, for: .tabBar)
    }
}

// Stands in for a teammate's screen until it is merged. Replace the call with the real view.
struct PlaceholderScreen: View {
    let title: String
    let owner: String
    var systemImage = "hammer"
    
    var body: some View {
        ContentUnavailableView(title, systemImage: systemImage, description: Text(owner))
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        PlaceholderScreen(title: "Dashboard", owner: "Feature 2", systemImage: "square.grid.2x2")
    }
}
