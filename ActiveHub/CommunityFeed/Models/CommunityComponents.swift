//
//  CommunityComponents.swift
//  ActiveHub
//
//  Feature 8: small pieces used by the community screens, taken from the Figma frames.
//

import SwiftUI

// Round avatar with the first letters of the name
struct CommunityAvatar: View {
    let name: String
    var size: CGFloat = 42

    private var initials: String {
        name.split(separator: " ").prefix(2).compactMap { $0.first }.map(String.init).joined().uppercased()
    }

    var body: some View {
        Text(initials)
            .font(.system(size: size * 0.3 + 2, weight: .semibold))
            .foregroundStyle(Theme.brandPrimary)
            .frame(width: size, height: size)
            .background(Theme.brandTint, in: .circle)
            .accessibilityHidden(true)
    }
}

// Consistent page title used by pushed Community screens.
struct ScreenHeading: View {
    let title: String

    init(title: String, subtitle: String) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.title2.weight(.bold))
            .foregroundStyle(Theme.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

// Small grey capital label, for example "FRIENDS TODAY"
struct SectionLabel: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text.uppercased())
            .font(.caption.weight(.semibold))
            .foregroundStyle(Theme.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

// Full width button look from Figma: orange main, soft orange, red, or plain white
enum ActionStyle { case primary, soft, danger, plain }

struct ActionLabel: View {
    let title: String
    var style: ActionStyle = .primary

    private var background: Color {
        switch style {
        case .primary: return Theme.brandAccent
        case .soft: return Theme.brandTintSoft
        case .danger: return Theme.dangerText
        case .plain: return Theme.bgCard
        }
    }

    private var foreground: Color {
        switch style {
        case .primary, .danger: return Theme.textInverse
        case .soft: return Theme.brandOnTint
        case .plain: return Theme.textSecondary
        }
    }

    var body: some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(background, in: .rect(cornerRadius: 12))
            .foregroundStyle(foreground)
    }
}

struct ActionButton: View {
    let title: String
    var style: ActionStyle = .primary
    var isEnabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ActionLabel(title: title, style: style)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.5)
    }
}

// Outlined rounded label used for Like and Comment under a post
struct OutlineChip: View {
    let title: String
    var systemImage: String?

    var body: some View {
        HStack(spacing: 6) {
            if let systemImage { Image(systemName: systemImage) }
            Text(title)
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(Theme.textPrimary)
        .padding(.horizontal, 14)
        .frame(minHeight: 36)
        .background(Theme.bgCard, in: .rect(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.brandPrimary, lineWidth: 1))
    }
}

// The screens inside the Community tab all scroll the same way
struct CommunityScroll<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            GeometryReader { geometry in
                Color.clear.preference(
                    key: CommunityScrollOffsetKey.self,
                    value: geometry.frame(in: .named("CommunityScroll")).minY
                )
            }
            .frame(height: 0)

            VStack(alignment: .leading, spacing: 14) {
                content
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.bottom, 24)
            // stop the cards from getting too wide on big screens
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .coordinateSpace(name: "CommunityScroll")
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.bgScreen)
    }
}

struct CommunityScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

// Error pop-up used by the screens
extension View {
    func errorAlert(_ text: Binding<String?>) -> some View {
        alert("Something went wrong",
              isPresented: Binding(get: { text.wrappedValue != nil },
                                   set: { if !$0 { text.wrappedValue = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(text.wrappedValue ?? "")
        }
    }
}
