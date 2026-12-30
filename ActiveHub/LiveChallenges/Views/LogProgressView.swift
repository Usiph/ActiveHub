import SwiftUI

// small sheet to log water or steps without leaving the challenge
struct LogProgressView: View {
    @State private var viewModel: LogProgressViewModel
    @Environment(\.dismiss) private var dismiss
    @FocusState private var customFocused: Bool
    @State private var savedCount = 0

    @ScaledMetric private var iconSize = 56.0

    init(metric: ChallengeMetric) {
        _viewModel = State(initialValue: LogProgressViewModel(metric: metric))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    todayCard
                    quickButtons
                    customField

                    if viewModel.metric == .sleep {
                        HStack(spacing: 6) {
                            Text("7.5 means 7 h 30 min")
                            SleepGuideButton()
                        }
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                    }

                    Text("This also updates your Wellness Goals for today, and every active \(viewModel.metric.title.lowercased()) challenge you're in. \(viewModel.capText)")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(Theme.screenPadding)
                .frame(maxWidth: 500)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.bgScreen)
            .navigationTitle(viewModel.metric.logAdds ? "Log \(viewModel.metric.title.lowercased())" : "Log last night's sleep")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .tint(Theme.brandPrimary)
            .task { await viewModel.load() }
            .sensoryFeedback(.success, trigger: savedCount)
            .alert("Something went wrong", isPresented: showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
        .presentationDetents([.medium, .large])
    }

    // MARK: - Today

    private var todayCard: some View {
        VStack(spacing: 8) {
            Image(systemName: viewModel.metric.icon)
                .font(.title)
                .foregroundStyle(Theme.brandPrimary)
                .frame(width: iconSize, height: iconSize)
                .background(Theme.brandTint, in: .circle)
                .symbolEffect(.bounce, value: savedCount)

            Text("Today")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
            Text(viewModel.metric.format(viewModel.today))
                .font(.largeTitle.bold())
                .foregroundStyle(Theme.textPrimary)
                .contentTransition(.numericText())

            if let amount = viewModel.savedAmount {
                Label(viewModel.metric.logAdds ? "\(viewModel.label(for: amount)) added" : "Saved \(viewModel.metric.format(amount))",
                      systemImage: "checkmark.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.successText)
                    .transition(.opacity)
            }

            if let counting = viewModel.countingText {
                Label(counting, systemImage: "hourglass")
                    .font(.footnote)
                    .foregroundStyle(Theme.brandOnTint)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Theme.brandTint, in: .rect(cornerRadius: 10))
            }
        }
        .frame(maxWidth: .infinity)
        .cardStyle()
        .accessibilityElement(children: .combine)
    }

    // MARK: - Quick add

    private var quickButtons: some View {
        HStack(spacing: 10) {
            ForEach(viewModel.quickAmounts, id: \.self) { amount in
                Button {
                    save(amount)
                } label: {
                    Text(viewModel.label(for: amount))
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Theme.brandTint, in: .rect(cornerRadius: 12))
                        .foregroundStyle(Theme.brandOnTint)
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isSaving || viewModel.isAtLimit)
                .accessibilityLabel("\(viewModel.addWord) \(viewModel.metric.format(amount))")
            }
        }
    }

    // MARK: - Other amount

    private var customField: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                TextField(viewModel.customPlaceholder, text: $viewModel.customText)
                    .keyboardType(viewModel.metric == .steps ? .numberPad : .decimalPad)
                    .focused($customFocused)
                    .padding(12)
                    .background(Theme.bgCard, in: .rect(cornerRadius: 12))

                Button(viewModel.addWord) {
                    if let amount = viewModel.customAmount { save(amount) }
                }
                .buttonStyle(.main)
                .frame(width: 90)
                .disabled(!viewModel.canAddCustom || viewModel.isAtLimit)
            }

            if let error = viewModel.customError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(Theme.dangerText)
            } else if viewModel.isAtLimit {
                Text("You reached today's limit.")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }

    private func save(_ amount: Double) {
        customFocused = false
        Task {
            if await viewModel.add(amount) {
                withAnimation(.snappy) { savedCount += 1 }
            }
        }
    }

    private var showError: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )
    }
}

#Preview("Water") {
    LogProgressView(metric: .water)
}

#Preview("Steps") {
    LogProgressView(metric: .steps)
        .preferredColorScheme(.dark)
}
