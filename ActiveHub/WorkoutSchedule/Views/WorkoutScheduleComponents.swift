import Combine
import SwiftUI

// MARK: - Buttons

/// Full-width orange button ("Start workout", "Save to schedule").
struct WSPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(WSTheme.textInverse)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(
                WSTheme.brandPrimary.opacity(configuration.isPressed ? 0.8 : 1),
                in: RoundedRectangle(cornerRadius: WSTheme.cornerRadius, style: .continuous)
            )
            .opacity(isEnabled ? 1 : 0.45)
    }
}

/// Full-width white button with a border ("+ Add planned workout", "Delete workout").
struct WSSecondaryButtonStyle: ButtonStyle {
    var textColor: Color = WSTheme.textPrimary

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(textColor)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(
                WSTheme.card.opacity(configuration.isPressed ? 0.7 : 1),
                in: RoundedRectangle(cornerRadius: WSTheme.cornerRadius, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: WSTheme.cornerRadius, style: .continuous)
                    .stroke(WSTheme.border, lineWidth: 1)
            )
    }
}

// MARK: - Chips

/// Small label showing a workout type ("Strength", "Cardio").
struct WSTypeChip: View {
    let type: WorkoutType
    var filled = false

    var body: some View {
        Text(type.rawValue)
            .font(.caption.weight(.medium))
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .foregroundStyle(filled ? WSTheme.textInverse : WSTheme.onTint)
            .background(filled ? WSTheme.brandPrimary : WSTheme.tint, in: Capsule())
    }
}

/// Selectable chip used for type choice and library filters.
struct WSFilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .foregroundStyle(isSelected ? WSTheme.textInverse : WSTheme.textPrimary)
                .background(isSelected ? WSTheme.brandPrimary : WSTheme.card, in: Capsule())
                .overlay(Capsule().stroke(isSelected ? Color.clear : WSTheme.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Headers and labels

/// Back chevron in a rounded square, then the screen title.
struct WSBackHeader<Trailing: View>: View {
    let title: String
    let trailing: () -> Trailing
    @Environment(\.dismiss) private var dismiss

    init(title: String, @ViewBuilder trailing: @escaping () -> Trailing) {
        self.title = title
        self.trailing = trailing
    }

    var body: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(WSTheme.brandPrimary)
                    .frame(width: 40, height: 40)
                    .background(WSTheme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .accessibilityLabel("Back")

            Text(title)
                .font(.title2.weight(.semibold))
                .foregroundStyle(WSTheme.textPrimary)
                .lineLimit(1)

            Spacer(minLength: 8)
            trailing()
        }
    }
}

extension WSBackHeader where Trailing == EmptyView {
    init(title: String) {
        self.init(title: title) { EmptyView() }
    }
}

/// Small uppercase field label ("DAY", "TIME").
struct WSSectionLabel: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(WSTheme.textSecondary)
    }
}

// MARK: - Card

extension View {
    /// White rounded card with a light border.
    func wsCard(padding: CGFloat = 16) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(WSTheme.card, in: RoundedRectangle(cornerRadius: WSTheme.cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: WSTheme.cornerRadius, style: .continuous)
                    .stroke(WSTheme.border, lineWidth: 1)
            )
    }
}
