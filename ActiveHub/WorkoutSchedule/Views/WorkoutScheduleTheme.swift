import Combine
import SwiftUI

/// Workout Schedule colours, taken from the team's shared Theme (Shared/Theme/Theme.swift),
/// so this feature matches every other screen and supports dark mode through the colour assets.
enum WSTheme {
    static let brandPrimary = Theme.brandPrimary
    static let brandAccent = Theme.brandAccent
    static let onTint = Theme.brandOnTint
    static let tint = Theme.brandTint
    static let tintSoft = Theme.brandTintSoft
    static let screenBackground = Theme.bgScreen
    static let card = Theme.bgCard
    static let textPrimary = Theme.textPrimary
    static let textSecondary = Theme.textSecondary
    static let textInverse = Theme.textInverse
    static let border = Theme.border
    static let danger = Theme.danger
    static let dangerText = Theme.dangerText
    static let successText = Theme.successText

    static let cornerRadius = Theme.cornerRadius
}
