//
//  Theme.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 03/12/2026.
//

import SwiftUI

// The ActiveHub look. Everyone uses these values instead of their own colours or fonts,
// so every screen matches
enum Theme {
    // Colours
    static let accent = Color(red: 249 / 255, green: 115 / 255, blue: 22 / 255)
    static let accentLight = accent.opacity(0.12)
    static let cardBackground = Color(.secondarySystemBackground)
    static let success = Color.green
    static let warning = Color.yellow
    static let danger = Color.red

    // Fonts
    static let largeTitleFont = Font.largeTitle.bold()
    static let titleFont = Font.title2.bold()

    // Sizes
    static let cornerRadius: CGFloat = 12
    static let screenPadding: CGFloat = 16
}

// The ActiveHub logo. The image is the "Logo" asset.
struct LogoView: View {
    var size: CGFloat = 120

    var body: some View {
        Image("Logo")
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
    }
}

#Preview {
    VStack(spacing: 16) {
        LogoView()
        Text("Move. Fuel. Connect.")
            .font(Theme.titleFont)
            .foregroundStyle(Theme.accent)
        Button("Primary") {}
            .buttonStyle(.borderedProminent)
        Button("Secondary") {}
            .buttonStyle(.bordered)
        Text("A card")
            .padding()
            .background(Theme.cardBackground, in: .rect(cornerRadius: Theme.cornerRadius))
    }
    .tint(Theme.accent)
}

