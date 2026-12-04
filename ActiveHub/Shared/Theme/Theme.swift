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

    // Figma colours (Theme page in Figma)
    // each one is a Color Set in Assets > Colors with a light and a dark version
    static let brandPrimary  = Color("BrandPrimary")   // icons, outlines, links
    static let brandAccent   = Color("BrandAccent")    // main buttons
    static let brandOnTint   = Color("BrandOnTint")    // orange text on the light orange bg
    static let brandTint     = Color("BrandTint")      // chips, soft backgrounds
    static let brandTintSoft = Color("BrandTintSoft")
    static let bgScreen      = Color("BgScreen")
    static let bgCard        = Color("BgCard")
    static let textPrimary   = Color("TextPrimary")
    static let textSecondary = Color("TextSecondary")
    static let textInverse   = Color("TextInverse")    // text on orange
    static let border        = Color("BorderDefault")
    static let successText   = Color("StateSuccessText")
    static let successBg     = Color("StateSuccessBg")
    static let dangerText    = Color("StateDangerText")
    static let dangerBg      = Color("StateDangerBg")
    static let info          = Color("StateInfo")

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

