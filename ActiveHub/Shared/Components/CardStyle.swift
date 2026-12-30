import SwiftUI

// A card: a frosted-glass surface.
// Light mode: white with a soft indigo shadow.
// Dark mode: a lighter slate surface with a sheen across the top-left, and an edge that catches the light.
struct CardStyle: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    private var isDark: Bool { colorScheme == .dark }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
    }

    // light falling on the glass from the top-left
    private var sheen: LinearGradient {
        LinearGradient(colors: [Color.white.opacity(isDark ? 0.08 : 0), .clear],
                       startPoint: .topLeading, endPoint: .center)
    }

    private var edge: LinearGradient {
        if isDark {
            return LinearGradient(colors: [Color.white.opacity(0.20), Color.white.opacity(0.05)],
                                  startPoint: .topLeading, endPoint: .bottomTrailing)
        }
        return LinearGradient(colors: [Theme.border, Theme.border], startPoint: .top, endPoint: .bottom)
    }

    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity)
            .background {
                ZStack {
                    shape.fill(Theme.bgCard)
                    shape.fill(sheen)
                }
            }
            .overlay(shape.strokeBorder(edge, lineWidth: 1))
            .shadow(color: Theme.shadowTint.opacity(isDark ? 0 : 0.05), radius: 1, y: 1)
            .shadow(color: Theme.shadowTint.opacity(isDark ? 0 : 0.09), radius: 16, y: 7)
    }
}

extension View {
    func cardStyle() -> some View {
        modifier(CardStyle())
    }
}
