import SwiftUI

struct WellnessGoalsView: View {
    // kg or lb from Settings (Feature 1), so the weights change when it's switched
    @AppStorage("useMetric") private var useMetric = true
    @State private var viewModel = WellnessGoalsViewModel()
    // the workout suggestion being planned, opens Plan a workout
    @State private var planning: Recommendation?
    @Environment(AuthViewModel.self) private var auth
    @State private var showCustomWater = false

    // these get bigger when the user makes the text bigger
    @ScaledMetric private var ringSize = 130.0
    @ScaledMetric private var iconSize = 28.0

    // compact = iPhone, regular = iPad (full screen)
    @Environment(\.horizontalSizeClass) private var sizeClass

    // false while another screen is opened on top of this one
    @State private var isOnScreen = false

    // no NavigationStack here, the tab that opens this screen already has one
    var body: some View {
        let _ = useMetric
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                headerCard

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
        // banner that slides down when a goal is reached
        .overlay(alignment: .top) {
            if let celebration = viewModel.celebration {
                celebrationBanner(celebration)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .task(id: celebration.id) {
                        // hide it after 3 seconds
                        try? await Task.sleep(for: .seconds(3))
                        withAnimation { viewModel.celebration = nil }
                    }
            }
        }
        .animation(.spring(duration: 0.5), value: viewModel.celebration)
        // a small vibration when a goal is reached
        .sensoryFeedback(.success, trigger: viewModel.celebration?.id) { _, newID in
            newID != nil   // only when a banner shows, not when it hides
        }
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
        .sheet(item: $planning) { recommendation in
            PlanFromSuggestionView {
                withAnimation { viewModel.add(recommendation) }
            }
        }
        .sheet(isPresented: $showCustomWater) {
            CustomWaterView(wellness: viewModel)
        }
        // load the saved data from Firestore when the screen opens
        .task {
            viewModel.onProfileUpdate = { fields in
                if let weight = fields["weightKg"] as? Double { auth.appUser?.weightKg = weight }
                if let goal = fields["goalWeightKg"] as? Double { auth.appUser?.goalWeightKg = goal }
            }
            await viewModel.load()
        }
        .onAppear {
            isOnScreen = true
            // set up the water, check-in and weigh-in notifications from the saved times
            // this also runs when coming back from Goal reminders, so new times apply right away
            if let user = auth.appUser {
                Task { await WellnessReminders.refresh(for: user) }
            }
        }
        .onDisappear { isOnScreen = false }
        .alert("Something went wrong", isPresented: showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    // true while there is an error message to show
    private var showError: Binding<Bool> {
        Binding(
            // only show it while this screen is the one on top
            get: { viewModel.errorMessage != nil && isOnScreen },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )
    }

    // MARK: - Header (streak and encouragement)

    private var headerCard: some View {
        HStack(spacing: 12) {
            // streak flame
            VStack(spacing: 2) {
                Image(systemName: "flame.fill")
                    .font(.title2)
                    .foregroundStyle(viewModel.waterStreak > 0 ? Theme.brandPrimary : Theme.textSecondary)
                    .symbolEffect(.bounce, value: viewModel.waterStreak)
                Text(viewModel.streakText)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
            }
            .frame(minWidth: iconSize * 2)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Water streak: \(viewModel.streakText)")

            VStack(alignment: .leading, spacing: 2) {
                Text(viewModel.waterStreak > 0 ? "Water streak" : "Start a streak")
                    .font(.caption.weight(.bold))
                    .textCase(.uppercase)
                    .foregroundStyle(Theme.textSecondary)
                Text(viewModel.encouragement)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .contentTransition(.opacity)
                    .animation(.easeInOut, value: viewModel.encouragement)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Theme.brandTintSoft, in: .rect(cornerRadius: Theme.cornerRadius))
    }

    private func celebrationBanner(_ celebration: WellnessGoalsViewModel.Celebration) -> some View {
        HStack(spacing: 12) {
            Image(systemName: celebration.icon)
                .font(.title2)
                .foregroundStyle(Theme.textInverse)
                .symbolEffect(.bounce, value: celebration.id)
            VStack(alignment: .leading, spacing: 2) {
                Text(celebration.title)
                    .font(.headline)
                Text(celebration.message)
                    .font(.subheadline)
            }
            .foregroundStyle(Theme.textInverse)
            Spacer(minLength: 0)
            Image(systemName: "party.popper.fill")
                .font(.title2)
                .foregroundStyle(Theme.textInverse)
        }
        .padding(16)
        .background(Theme.brandAccent, in: .rect(cornerRadius: 16))
        .shadow(color: .black.opacity(0.15), radius: 10, y: 4)
        .padding(.horizontal, Theme.screenPadding)
        .padding(.top, 8)
        .frame(maxWidth: 600)
        .onTapGesture {
            withAnimation { viewModel.celebration = nil }
        }
        .accessibilityElement(children: .combine)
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
                ProgressPhotosView(wellness: viewModel)
            }
            Divider().padding(.leading, 52)
            linkRow("Check-in history", icon: "calendar") {
                CheckInHistoryView(wellness: viewModel)
            }
            Divider().padding(.leading, 52)
            // Feature 1 has one Reminders screen for the whole app, so we link to it
            linkRow("Goal reminders", icon: "bell") {
                RemindersView()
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
                    RecommendationsView(wellness: viewModel)
                }
                .font(.subheadline.weight(.semibold))
                .tint(Theme.brandPrimary)
            }
            .padding(.top, 6)

            if viewModel.topRecommendations.isEmpty {
                Text("No suggestions right now. Check again later!")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .cardStyle()
            } else {
                LazyVGrid(columns: gridColumns, spacing: 12) {
                    ForEach(viewModel.topRecommendations) { recommendation in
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
    .environment(AuthViewModel())
}

#Preview("Dark") {
    NavigationStack {
        WellnessGoalsView()
    }
    .environment(AuthViewModel())
    .preferredColorScheme(.dark)
}
