//
//  CoachTabView.swift
//  ActiveHub
//
//  Created by BP-36-201-03 on 29/11/2026.
//

import SwiftUI

struct CoachTabView: View {
    var body: some View {
        TabView {
            Tab("Clients", systemImage: "person.2") {
                NavigationStack {
                    CoachClientsView()
                }
            }

            Tab("Notes", systemImage: "note.text") {
                NavigationStack {
                    CoachNotesView()
                }
            }
        }
        .tint(Theme.accent)
    }
}

#Preview {
    CoachTabView()
}
