import SwiftUI

// explains how the suggestions are picked (opens as a sheet)
struct WhyRecommendationsView: View {
    // kg or lb from Settings (Feature 1), so the weights change when it's switched
    @AppStorage("useMetric") private var useMetric = true
    let viewModel: RecommendationsViewModel

    @Environment(\.dismiss) private var dismiss
    @ScaledMetric private var iconSize = 28.0

    @ScaledMetric private var headerIcon = 52.0

    var body: some View {
        let _ = useMetric
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    dataGrid
                    reasons
                    priorityNote
                }
                .padding(Theme.screenPadding)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.bgScreen)
            .navigationTitle("Why These Suggestions?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .tint(Theme.brandPrimary)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    // MARK: - Parts

    private var header: some View {
        HStack(spacing: 14) {
            Image(systemName: "sparkles")
                .font(.title2)
                .foregroundStyle(Theme.brandPrimary)
                .frame(width: headerIcon, height: headerIcon)
                .background(Theme.brandTint, in: .circle)
            VStack(alignment: .leading, spacing: 4) {
                Text("How suggestions are picked")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text("Simple rules on your own data from today and the last 2 weeks. It isn't shared with anyone.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }

    // today's numbers the rules look at, as small cards
    private var dataGrid: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("What we look at")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(viewModel.dataRows) { row in
                    VStack(alignment: .leading, spacing: 8) {
                        icon(row.icon)
                        Text(row.value)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                        Text(row.title)
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    // each suggestion with the number that caused it
    private var reasons: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Why you got these")
            ForEach(viewModel.allRecommendations) { recommendation in
                HStack(alignment: .top, spacing: 12) {
                    icon(recommendation.kind.icon)
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(recommendation.title)
                                .font(.body.weight(.semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Spacer(minLength: 8)
                            priorityChip(recommendation.priority)
                        }
                        Text(recommendation.reason)
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
                .accessibilityElement(children: .combine)
            }
        }
    }

    private var priorityNote: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "arrow.up.circle.fill")
                .foregroundStyle(Theme.brandPrimary)
                .frame(width: 32, height: 32)
                .background(Theme.brandTint, in: .circle)
            Text("High priority means you are far from that goal today, so it is shown first.")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
    }

    // MARK: - Helpers

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(Theme.textSecondary)
    }

    // same colours as the priority on the suggestion cards
    private func priorityChip(_ priority: Recommendation.Priority) -> some View {
        let colors: (text: Color, background: Color) = switch priority {
        case .high:   (Theme.dangerText, Theme.dangerBg)
        case .medium: (Theme.brandOnTint, Theme.brandTint)
        case .low:    (Theme.textSecondary, Theme.bgScreen)
        }
        return Text(priority.label)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(colors.text)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(colors.background, in: .capsule)
            .fixedSize()
    }

    private func icon(_ name: String) -> some View {
        Image(systemName: name)
            .font(.subheadline)
            .foregroundStyle(Theme.brandPrimary)
            .frame(width: iconSize, height: iconSize)
            .background(Theme.brandTint, in: .rect(cornerRadius: iconSize / 4))
    }
}

#Preview {
    Text("Behind the sheet")
        .sheet(isPresented: .constant(true)) {
            WhyRecommendationsView(viewModel: RecommendationsViewModel(wellness: WellnessGoalsViewModel()))
        }
}
