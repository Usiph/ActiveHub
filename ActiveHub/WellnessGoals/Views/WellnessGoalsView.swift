import SwiftUI

struct WellnessGoalsView: View {
    @State private var viewModel = WellnessGoalsViewModel()
    @State private var showCustomWater = false

    // these get bigger when the user makes the text bigger
    @ScaledMetric private var ringSize = 130.0
    @ScaledMetric private var iconSize = 28.0

    // compact = iPhone, regular = iPad (full screen)
    @Environment(\.horizontalSizeClass) private var sizeClass

    // no NavigationStack here, the tab that opens this screen already has one
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Your wellness today")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)

                if sizeClass == .regular {
                    iPadLayout
                } else {
                    iPhoneLayout
                }

                recommendationsSection
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.bottom, 24)
            // stop the cards from getting too wide on big screens
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bgScreen)
        .navigationTitle("Wellness Goals")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink("Set goals") {
                    SetGoalsView(wellness: viewModel)
                }
                .tint(Theme.brandPrimary)
            }
        }
        .sheet(isPresented: $showCustomWater) {
            CustomWaterView(wellness: viewModel)
        }
        // load the saved data from Firestore when the screen opens
        .task {
            await viewModel.load()
        }
        .alert("Something went wrong", isPresented: showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    // true while there is an error message to show
    private var showError: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )
    }

    // MARK: - Layouts

    // iPhone: everything in one column
    private var iPhoneLayout: some View {
        VStack(spacing: 14) {
            waterCard
            weightCard
            sleepAndSteps
            actionButtons
            linksList
        }
    }

    // iPad: two columns side by side
    private var iPadLayout: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(spacing: 14) {
                waterCard
                weightCard
            }
            VStack(spacing: 14) {
                sleepAndSteps
                actionButtons
                linksList
            }
        }
    }

    // MARK: - Water card

    private var waterCard: some View {
        VStack(spacing: 16) {
            HStack {
                sectionLabel("Water", icon: "drop.fill", color: Theme.brandPrimary)
                Spacer()
                Text(viewModel.waterPercentText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
            }

            waterRing

            HStack(spacing: 10) {
                quickAddButton("+1 glass") { viewModel.addGlass() }
                quickAddButton("+500 ml") { viewModel.addHalfLitre() }
                quickAddButton("Custom") {
                    showCustomWater = true
                }
            }
        }
        .cardStyle()
    }

    private var waterRing: some View {
        ZStack {
            Circle()
                .stroke(Theme.brandTint, lineWidth: 12)
            Circle()
                .trim(from: 0, to: viewModel.waterProgress)
                .stroke(Theme.brandPrimary, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.4), value: viewModel.waterProgress)
            VStack(spacing: 2) {
                Text(viewModel.waterText)
                    .font(.title.bold())
                    .foregroundStyle(Theme.textPrimary)
                Text(viewModel.waterGoalText)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .frame(width: ringSize, height: ringSize)
    }

    private func quickAddButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Theme.brandTint, in: .rect(cornerRadius: 12))
                .foregroundStyle(Theme.brandOnTint)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Weight card

    private var weightCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionLabel("Weight", icon: "scalemass", color: Theme.textSecondary)

            HStack(alignment: .firstTextBaseline) {
                Text(viewModel.weightText)
                    .font(.title2.bold())
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Text(viewModel.weightGoalText)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }

            ProgressBar(value: viewModel.weightProgress)
        }
        .cardStyle()
    }

    // MARK: - Sleep and steps

    private var sleepAndSteps: some View {
        HStack(spacing: 12) {
            smallStatCard(title: "Sleep", icon: "moon.fill",
                          value: viewModel.sleepText, progress: viewModel.sleepProgress)
            smallStatCard(title: "Steps", icon: "figure.walk",
                          value: viewModel.stepsText, progress: viewModel.stepsProgress)
        }
    }

    private func smallStatCard(title: String, icon: String, value: String, progress: Double) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionLabel(title, icon: icon, color: Theme.textSecondary)
            Text(value)
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            ProgressBar(value: progress, height: 6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    // MARK: - Buttons

    private var actionButtons: some View {
        HStack(spacing: 12) {
            NavigationLink {
                DailyCheckInView(wellness: viewModel)
            } label: {
                Label("Daily check-in", systemImage: "checkmark.circle")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Theme.brandAccent, in: .rect(cornerRadius: 14))
                    .foregroundStyle(Theme.textInverse)
            }

            NavigationLink {
                AddWeightEntryView(wellness: viewModel)
            } label: {
                Label("Weigh in", systemImage: "plus")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Theme.bgCard, in: .rect(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Theme.border, lineWidth: 1)
                    )
                    .foregroundStyle(Theme.brandPrimary)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Links

    private var linksList: some View {
        VStack(spacing: 0) {
            linkRow("Weight history", icon: "chart.line.uptrend.xyaxis") {
                WeightHistoryView(wellness: viewModel)
            }
            Divider().padding(.leading, 52)
            linkRow("Progress photos", icon: "photo.on.rectangle") {
                Text("Progress photos") // temporary, will change later
            }
            Divider().padding(.leading, 52)
            linkRow("Goal reminders", icon: "bell") {
                Text("Goal reminders") // temporary, will change later
            }
        }
        .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
    }

    private func linkRow<Destination: View>(_ title: String, icon: String,
                                            @ViewBuilder destination: () -> Destination) -> some View {
        NavigationLink(destination: destination()) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.subheadline)
                    .foregroundStyle(Theme.brandPrimary)
                    .frame(width: iconSize, height: iconSize)
                    .background(Theme.brandTint, in: .rect(cornerRadius: iconSize / 4))
                Text(title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.brandPrimary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 14)
        }
    }

    // MARK: - Recommended for you

    // 1 column on iPhone, 3 columns on iPad
    private var gridColumns: [GridItem] {
        let count = sizeClass == .regular ? 3 : 1
        return Array(repeating: GridItem(.flexible(), spacing: 12), count: count)
    }

    private var recommendationsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Recommended for you")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                NavigationLink("See all") {
                    Text("Recommended for you") // temporary, will change later
                }
                .font(.subheadline.weight(.semibold))
                .tint(Theme.brandPrimary)
            }
            .padding(.top, 6)

            if viewModel.recommendations.isEmpty {
                Text("No suggestions right now. Check again later!")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .cardStyle()
            } else {
                LazyVGrid(columns: gridColumns, spacing: 12) {
                    ForEach(viewModel.recommendations) { recommendation in
                        recommendationCard(recommendation)
                    }
                }
            }
        }
    }

    private func recommendationCard(_ recommendation: Recommendation) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                Image(systemName: icon(for: recommendation.kind))
                    .foregroundStyle(Theme.brandPrimary)
                    .frame(width: iconSize, height: iconSize)
                    .background(Theme.brandTint, in: .rect(cornerRadius: iconSize / 4))

                Text(label(for: recommendation.kind))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.top, 6)

                Spacer()

                // x button to hide the suggestion
                Button {
                    withAnimation { viewModel.dismiss(recommendation) }
                } label: {
                    Image(systemName: "xmark")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(width: 44, height: 44) // big enough to tap
                }
                .accessibilityLabel("Dismiss suggestion")
                .padding(.top, -10)
                .padding(.trailing, -12)
            }

            Text(recommendation.title)
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)

            Text(recommendation.detail)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)

            Spacer(minLength: 0)

            Button {
                withAnimation { viewModel.add(recommendation) }
            } label: {
                Label(recommendation.isAdded ? "Added" : buttonTitle(for: recommendation.kind),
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
    }

    private func icon(for kind: Recommendation.Kind) -> String {
        switch kind {
        case .workout: return "dumbbell.fill"
        case .meal:    return "fork.knife"
        case .tip:     return "lightbulb.fill"
        }
    }

    private func label(for kind: Recommendation.Kind) -> String {
        switch kind {
        case .workout: return "WORKOUT"
        case .meal:    return "MEAL"
        case .tip:     return "TIP"
        }
    }

    private func buttonTitle(for kind: Recommendation.Kind) -> String {
        switch kind {
        case .workout: return "Add to plan"
        case .meal:    return "Add to log"
        case .tip:     return "+1 glass"
        }
    }

    // MARK: - Helpers

    private func sectionLabel(_ title: String, icon: String, color: Color) -> some View {
        Label(title, systemImage: icon)
            .font(.caption.weight(.bold))
            .textCase(.uppercase)
            .foregroundStyle(color)
    }
}

#Preview("Light") {
    NavigationStack {
        WellnessGoalsView()
    }
}

#Preview("Dark") {
    NavigationStack {
        WellnessGoalsView()
    }
    .preferredColorScheme(.dark)
}
