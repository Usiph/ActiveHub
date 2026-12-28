import SwiftUI

// explains how the suggestions are picked (opens as a sheet)
struct WhyRecommendationsView: View {
    // kg or lb from Settings (Feature 1), so the weights change when it's switched
    @AppStorage("useMetric") private var useMetric = true
    let viewModel: RecommendationsViewModel

    @Environment(\.dismiss) private var dismiss
    @ScaledMetric private var iconSize = 28.0

    var body: some View {
        let _ = useMetric
        NavigationStack {
            List {
                Section {
                    Text("ActiveHub uses simple rules on your own data from today and the last 2 weeks. Your data is not shared with anyone.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }

                Section("What we look at") {
                    ForEach(viewModel.dataRows) { row in
                        HStack(spacing: 12) {
                            icon(row.icon)
                            Text(row.title)
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                            Text(row.value)
                                .foregroundStyle(Theme.textSecondary)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                }

                Section {
                    ForEach(viewModel.allRecommendations) { recommendation in
                        HStack(alignment: .top, spacing: 12) {
                            icon(recommendation.kind.icon)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(recommendation.title)
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                Text(recommendation.reason)
                                    .font(.footnote)
                                    .foregroundStyle(Theme.textSecondary)
                                Text(recommendation.priority.label)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(recommendation.priority == .high
                                                     ? Theme.dangerText : Theme.textSecondary)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                } header: {
                    Text("Why you got these")
                } footer: {
                    Text("High priority means you are far from that goal today, so it is shown first.")
                }
            }
            .scrollContentBackground(.hidden)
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
