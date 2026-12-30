//
//  Theme.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 03/12/2026.
//

import SwiftUI

// The ActiveHub look. Everyone uses these values instead of their own colours or fonts,
// so every screen matches.
//
// The idea: calm frosted-glass surfaces with orange reserved for actions and highlights.
//  - Cards use a clean surface, subtle sheen and a quiet edge.
//  - Light mode: cream-peach screen, white cards. Dark mode: deep slate-indigo screen, lighter slate cards.
//  - White text sits on solid orange.
// Every colour is a Color Set in Assets > Colors with a light and a dark version.
enum Theme {
    // MARK: Colours

    // Brand orange
    static let brandPrimary  = Color("BrandPrimary")   // icons, outlines, links
    static let brandAccent   = Color("BrandAccent")    // solid fills: main buttons, plus buttons, bars (white text on it)
    static let brandOnTint   = Color("BrandOnTint")    // orange text on the light orange background
    static let brandTint     = Color("BrandTint")      // chips, soft backgrounds, progress track
    static let brandTintSoft = Color("BrandTintSoft")  // the lightest orange background

    // Surfaces and text
    static let bgScreen      = Color("BgScreen")       // behind everything
    static let bgCard        = Color("BgCard")         // cards and rows
    static let textPrimary   = Color("TextPrimary")
    static let textSecondary = Color("TextSecondary")
    static let textInverse   = Color("TextInverse")    // text on orange (white)
    static let border        = Color("BorderDefault")  // hairlines around cards

    // States
    static let successText   = Color("StateSuccessText")
    static let successBg     = Color("StateSuccessBg")
    static let dangerText    = Color("StateDangerText")
    static let dangerBg      = Color("StateDangerBg")
    static let info          = Color("StateInfo")

    // Older names. They still work and now point to the new colours.
    static let accent = brandPrimary
    static let accentLight = brandAccent.opacity(0.14)
    static let cardBackground = bgCard
    static let success = Color("StateSuccess")
    static let warning = Color("StateWarning")
    static let danger = Color("StateDanger")

    // MARK: Glow and gradients

    // Main buttons: orange, a touch lighter at the top and deeper at the bottom
    static var brandGradient: LinearGradient {
        LinearGradient(colors: [brandAccent.mix(with: .yellow, by: 0.10), brandAccent.mix(with: .red, by: 0.10)],
                       startPoint: .top, endPoint: .bottom)
    }

    // Progress bars: orange running into amber
    static var brandGradientHorizontal: LinearGradient {
        LinearGradient(colors: [brandAccent, brandAccent.mix(with: .yellow, by: 0.25)],
                       startPoint: .leading, endPoint: .trailing)
    }

    // The darker orange under a main button (its "lip")
    static var brandLip: Color {
        brandAccent.mix(with: .black, by: 0.30)
    }

    // The soft shadow under cards in light mode: indigo, not grey
    static let shadowTint = Color(red: 0.14, green: 0.12, blue: 0.32)

    // MARK: Fonts
    // The app uses the rounded system font (see activeHubStyle below)

    static let largeTitleFont = Font.system(.largeTitle, design: .rounded, weight: .heavy)
    static let titleFont = Font.system(.title2, design: .rounded, weight: .bold)

    // MARK: Sizes

    static let cornerRadius: CGFloat = 22      // cards
    static let buttonRadius: CGFloat = 18      // buttons
    static let screenPadding: CGFloat = 16
}

extension View {
    // The ActiveHub look for a whole screen tree: orange tint and rounded type.
    // Used once on each tab bar, so every screen inside gets it.
    func activeHubStyle() -> some View {
        self
            .tint(Theme.brandPrimary)
            .fontDesign(.rounded)
    }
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

// MARK: - Preview of the whole look (check it in light and dark)

private struct ThemeGallery: View {
    private let swatches: [(String, Color)] = [
        ("Accent", Theme.brandAccent), ("Primary", Theme.brandPrimary), ("Tint", Theme.brandTint),
        ("Screen", Theme.bgScreen), ("Card", Theme.bgCard), ("Border", Theme.border), ("Ink", Theme.textPrimary)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Move. Fuel. Connect.")
                    .font(Theme.largeTitleFont)
                    .foregroundStyle(Theme.textPrimary)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(swatches, id: \.0) { item in
                            VStack(spacing: 6) {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(item.1)
                                    .frame(width: 58, height: 58)
                                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.border))
                                Text(item.0)
                                    .font(.caption)
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Today’s calories")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        Spacer()
                        Text("67%")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Theme.brandOnTint)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Theme.brandTint, in: .capsule)
                    }
                    Text("1,480 of 2,200 kcal")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                    ProgressBar(value: 0.67)
                }
                .cardStyle()

                Button("Log a workout") {}.buttonStyle(.main)
                Button("See all meals") {}.buttonStyle(.outline)
                Button("Disabled") {}.buttonStyle(.main).disabled(true)
            }
            .padding(Theme.screenPadding)
        }
        .background(Theme.bgScreen)
        .activeHubStyle()
    }
}

#Preview("Light") {
    ThemeGallery()
}

#Preview("Dark") {
    ThemeGallery()
        .preferredColorScheme(.dark)
}
