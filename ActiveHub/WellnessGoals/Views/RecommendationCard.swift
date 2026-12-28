import SwiftUI

// one suggestion card, used on the main screen and in Recommended For You
struct RecommendationCard: View {
    let recommendation: Recommendation
    let onAdd: () -> Void
    let onDismiss: () -> Void

    @ScaledMetric private var iconSize = 28.0

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                Image(systemName: recommendation.kind.icon)
                    .foregroundStyle(Theme.brandPrimary)
                    .frame(width: iconSize, height: iconSize)
                    .background(Theme.brandTint, in: .rect(cornerRadius: iconSize / 4))

                Text(recommendation.kind.label)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.top, 6)

                Spacer()

                // x button to hide the suggestion
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(width: 44, height: 44) // big enough to tap
                }
                .accessibilityLabel("Hide suggestion")
                .padding(.top, -10)
                .padding(.trailing, -12)
            }

            priorityBadge

            Text(recommendation.title)
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)

            Text(recommendation.detail)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)

            Spacer(minLength: 0)

            Button(action: onAdd) {
                // the water tip really adds a glass, the others are marked done
                Label(recommendation.isAdded ? (recommendation.id == "water" ? "Added" : "Done") : recommendation.buttonTitle,
                      systemImage: recommendation.isAdded ? "checkmark" : "plus")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Theme.brandTint, in: .rect(cornerRadius: 12))
                    .foregroundStyle(Theme.brandOnTint)
            }
            .buttonStyle(.plain)
            .disabled(recommendation.isAdded)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .cardStyle()
        // a red edge on the cards that matter most
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cornerRadius)
                .stroke(Theme.dangerText.opacity(0.5), lineWidth: 1.5)
                .opacity(recommendation.priority == .high ? 1 : 0)
        )
    }

    // small coloured label: High priority / Medium / Low
    private var priorityBadge: some View {
        Label(recommendation.priority.label, systemImage: recommendation.priority.icon)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .foregroundStyle(badgeText)
            .background(badgeBackground, in: .capsule)
            .accessibilityLabel("Priority: \(recommendation.priority.label)")
    }

    private var badgeText: Color {
        switch recommendation.priority {
        case .high:   return Theme.dangerText
        case .medium: return Theme.brandOnTint
        case .low:    return Theme.textSecondary
        }
    }

    private var badgeBackground: Color {
        switch recommendation.priority {
        case .high:   return Theme.dangerBg
        case .medium: return Theme.brandTint
        case .low:    return Theme.border.opacity(0.4)
        }
    }
}
