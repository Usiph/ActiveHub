import SwiftUI

struct RecommendationsView: View {
    // kg or lb from Settings (Feature 1), so the weights change when it's switched
    @AppStorage("useMetric") private var useMetric = true
    @State private var viewModel: RecommendationsViewModel
    // the workout suggestion being planned, opens Plan a workout
    @State private var planning: Recommendation?

    // compact = iPhone, regular = iPad
    @Environment(\.horizontalSizeClass) private var sizeClass

    init(wellness: WellnessGoalsViewModel) {
        _viewModel = State(initialValue: RecommendationsViewModel(wellness: wellness))
    }

    var body: some View {
        let _ = useMetric
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Picked for you from today's data")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)

                filterPicker

                if viewModel.shownRecommendations.isEmpty {
                    emptyState
                } else {
                    LazyVGrid(columns: gridColumns, spacing: 12) {
                        ForEach(viewModel.shownRecommendations) { recommendation in
                            RecommendationCard(recommendation: recommendation) {
                                // workouts open the plan screen (Feature 3), the rest are added straight away
                                if recommendation.kind == .workout {
                                    planning = recommendation
                                } else {
                                    withAnimation { viewModel.add(recommendation) }
                                }
                            } onDismiss: {
                                withAnimation { viewModel.dismiss(recommendation) }
                            }
                        }
                    }
                }

                if viewModel.hasHidden {
                    Button("Show hidden suggestions") {
                        withAnimation { viewModel.showHidden() }
                    }
                    .font(.subheadline.weight(.semibold))
                    .tint(Theme.brandPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
                }
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.bottom, 24)
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bgScreen)
        .navigationTitle("Recommended For You")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Why these?") {
                    viewModel.showWhy = true
                }
                .tint(Theme.brandPrimary)
            }
        }
        .sheet(item: $planning) { recommendation in
            PlanFromSuggestionView {
                withAnimation { viewModel.add(recommendation) }
            }
        }
        .sheet(isPresented: $viewModel.showWhy) {
            WhyRecommendationsView(viewModel: viewModel)
        }
    }

    // 1 column on iPhone, 3 columns on iPad
    private var gridColumns: [GridItem] {
        let count = sizeClass == .regular ? 3 : 1
        return Array(repeating: GridItem(.flexible(), spacing: 12), count: count)
    }

    private var filterPicker: some View {
        Picker("Type", selection: $viewModel.filter) {
            Text("All").tag(Recommendation.Kind?.none)
            ForEach(Recommendation.Kind.allCases) { kind in
                Text(kind.pluralTitle).tag(Optional(kind))
            }
        }
        .pickerStyle(.segmented)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "checkmark.seal")
                .font(.largeTitle)
                .foregroundStyle(Theme.brandPrimary)
            Text("No suggestions here")
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
            Text("Try another type, or check again later.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .cardStyle()
    }
}

#Preview("Light") {
    NavigationStack {
        RecommendationsView(wellness: WellnessGoalsViewModel())
    }
}

#Preview("Dark") {
    NavigationStack {
        RecommendationsView(wellness: WellnessGoalsViewModel())
    }
    .preferredColorScheme(.dark)
}
