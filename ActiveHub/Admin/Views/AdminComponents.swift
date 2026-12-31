import SwiftUI

// Small pieces shared by the admin screens. They use the team Theme so they match Feature 1.

/// Red full-width button for actions like Suspend or Remove post.
struct AdminDangerButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Theme.textInverse)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Theme.dangerText.opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.4),
                        in: .rect(cornerRadius: 14))
    }
}

extension ButtonStyle where Self == AdminDangerButtonStyle {
    static var adminDanger: AdminDangerButtonStyle { AdminDangerButtonStyle() }
}

/// Selectable capsule used for filters and choices.
struct AdminChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .foregroundStyle(isSelected ? Theme.textInverse : Theme.textPrimary)
                .background(isSelected ? Theme.brandAccent : Theme.bgCard, in: Capsule())
                .overlay(Capsule().stroke(isSelected ? Color.clear : Theme.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Coloured status label ("Active", "Suspended", "Pending").
struct AdminStatusTag: View {
    enum Style { case success, danger, warning, neutral }

    let text: String
    let style: Style

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .foregroundStyle(foreground)
            .background(background, in: Capsule())
    }

    private var foreground: Color {
        switch style {
        case .success: return Theme.successText
        case .danger: return Theme.dangerText
        case .warning: return Theme.brandOnTint
        case .neutral: return Theme.textSecondary
        }
    }

    private var background: Color {
        switch style {
        case .success: return Theme.successBg
        case .danger: return Theme.dangerBg
        case .warning: return Theme.brandTint
        case .neutral: return Theme.bgScreen
        }
    }
}

extension AdminUser {
    var statusStyle: AdminStatusTag.Style {
        if isSuspended { return .danger }
        if warningCount > 0 { return .warning }
        return .success
    }
}

/// Round avatar with the first letter of the name.
struct AdminAvatar: View {
    let name: String

    var body: some View {
        Text(String(name.prefix(1)).uppercased())
            .font(.headline)
            .foregroundStyle(Theme.brandOnTint)
            .frame(width: 40, height: 40)
            .background(Theme.brandTint, in: Circle())
            .accessibilityHidden(true)
    }
}

/// A number with a label under it ("2 Open reports").
struct AdminStatTile: View {
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.title2.bold())
                .foregroundStyle(Theme.brandPrimary)
            Text(label)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
    }
}

/// A row with a title, a smaller line and a chevron. Put it inside a NavigationLink.
struct AdminLinkRow: View {
    let title: String
    let subtitle: String

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
        }
        .padding(14)
        .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
        .contentShape(Rectangle())
    }
}

/// The "done" screen after an action: a tag, a title, a short message and one button.
struct AdminResultView: View {
    let tag: String
    let tagStyle: AdminStatusTag.Style
    let title: String
    let message: String
    let buttonTitle: String
    let action: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                AdminStatusTag(text: tag.uppercased(), style: tagStyle)
                Text(title)
                    .font(.title3.bold())
                    .foregroundStyle(Theme.textPrimary)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                Button(buttonTitle, action: action)
                    .buttonStyle(.main)
                    .padding(.top, 8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .navigationBarBackButtonHidden()
    }
}

/// A grid of choice chips for the suspend and reject sheets.
struct AdminChoiceGrid<Option: Identifiable & Hashable>: View {
    let options: [Option]
    @Binding var selection: Option
    let title: (Option) -> String

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 8)], alignment: .leading, spacing: 8) {
            ForEach(options) { option in
                AdminChip(title: title(option), isSelected: option == selection) {
                    selection = option
                }
            }
        }
    }
}

/// Search box used on Users and Library.
struct AdminSearchField: View {
    let prompt: String
    @Binding var text: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Theme.textSecondary)
            TextField(prompt, text: $text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Theme.textSecondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(12)
        .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
        .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadius).stroke(Theme.border, lineWidth: 1))
    }
}
