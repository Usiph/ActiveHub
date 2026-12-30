import SwiftUI

// the Challenges section of the Community tab
struct ChallengesView: View {
    @State private var viewModel = ChallengesViewModel()
    @State private var showCreate = false
    @State private var toRemove: Challenge?

    // compact = iPhone, regular = iPad
    @Environment(\.horizontalSizeClass) private var sizeClass
    @ScaledMetric private var iconSize = 44.0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Picker("Show", selection: $viewModel.filter) {
                    ForEach(Challenge.Status.allCases) { status in
                        Text("\(status.rawValue) (\(viewModel.count(for: status)))").tag(status)
                    }
                }
                .pickerStyle(.segmented)

                if viewModel.shownChallenges.isEmpty {
                    emptyState
                } else {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(viewModel.shownChallenges) { challenge in
                            NavigationLink {
                                // a finished challenge opens straight on its results
                                if challenge.status == .finished {
                                    ChallengeResultsView(challenge: challenge)
                                } else {
                                    LeaderboardView(challenge: challenge)
                                }
                            } label: {
                                challengeCard(challenge)
                            }
                            .buttonStyle(.plain)
                            // long press: delete (creator) or leave (others)
                            .contextMenu {
                                Button(role: .destructive) {
                                    toRemove = challenge
                                } label: {
                                    if viewModel.isCreator(of: challenge) {
                                        Label("Delete challenge", systemImage: "trash")
                                    } else {
                                        Label("Leave challenge", systemImage: "rectangle.portrait.and.arrow.right")
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.vertical, 8)
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bgScreen)
        .refreshable { await viewModel.load() }
        .overlay {
            if viewModel.isLoading && viewModel.challenges.isEmpty {
                ProgressView()
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                showCreate = true
            } label: {
                Label("New challenge", systemImage: "plus")
                    .font(.headline)
                    .frame(maxWidth: 500)
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.plain)
            .background(Theme.brandAccent, in: .rect(cornerRadius: 14))
            .foregroundStyle(Theme.textInverse)
            .padding(.horizontal, Theme.screenPadding)
            .padding(.bottom, 8)
            .frame(maxWidth: 600)
        }
        // reload after a new challenge is made
        .sheet(isPresented: $showCreate, onDismiss: {
            Task { await viewModel.load() }
        }) {
            CreateChallengeView()
        }
        .task { await viewModel.load() }
        // coming back from a chat: hide its dot (first time, load() above does it)
        .onAppear {
            guard !viewModel.challenges.isEmpty else { return }
            Task { await viewModel.refreshUnread() }
        }
        .confirmationDialog(removeTitle, isPresented: showRemove, titleVisibility: .visible, presenting: toRemove) { challenge in
            Button(viewModel.isCreator(of: challenge) ? "Delete challenge" : "Leave challenge", role: .destructive) {
                Task { await viewModel.remove(challenge) }
            }
            Button("Cancel", role: .cancel) { }
        } message: { challenge in
            Text(viewModel.isCreator(of: challenge)
                 ? "It will be removed for everyone, with all scores and chat messages. You can't undo this."
                 : "Your score will be removed from the leaderboard. You can't undo this.")
        }
        .alert("Something went wrong", isPresented: showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    // 1 column on iPhone, 2 on iPad
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 12), count: sizeClass == .regular ? 2 : 1)
    }

    private func challengeCard(_ challenge: Challenge) -> some View {
        HStack(spacing: 14) {
            Image(systemName: challenge.metric.icon)
                .font(.title3)
                .foregroundStyle(Theme.brandPrimary)
                .frame(width: iconSize, height: iconSize)
                .background(Theme.brandTint, in: .rect(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                Text(challenge.title)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(2)
                Label("\(challenge.participantIDs.count) people · \(challenge.metric.title)",
                      systemImage: "person.2.fill")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                Text(challenge.modeText)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                Text(challenge.timeText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(challenge.status == .active ? Theme.brandOnTint : Theme.textSecondary)
            }

            Spacer(minLength: 0)

            if viewModel.unreadChats.contains(challenge.id) {
                UnreadDot()
                    .accessibilityLabel("New messages")
            }
            if challenge.status == .active {
                LiveBadge()
            }
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "trophy")
                .font(.system(size: 40))
                .foregroundStyle(Theme.brandPrimary)
            Text(viewModel.emptyText)
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .cardStyle()
    }

    private var removeTitle: String {
        guard let challenge = toRemove else { return "" }
        return viewModel.isCreator(of: challenge) ? "Delete this challenge?" : "Leave this challenge?"
    }

    private var showRemove: Binding<Bool> {
        Binding(
            get: { toRemove != nil },
            set: { if !$0 { toRemove = nil } }
        )
    }

    private var showError: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )
    }
}

// small red "LIVE" tag with a pulsing dot
struct LiveBadge: View {
    @State private var pulse = false

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(Theme.dangerText)
                .frame(width: 7, height: 7)
                .opacity(pulse ? 0.3 : 1)
                .animation(.easeInOut(duration: 0.8).repeatForever(), value: pulse)
            Text("LIVE")
                .font(.caption2.weight(.heavy))
                .foregroundStyle(Theme.dangerText)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(Theme.dangerBg, in: .capsule)
        .onAppear { pulse = true }
        .accessibilityLabel("Live")
    }
}

#Preview("Light") {
    NavigationStack {
        ChallengesView()
    }
}

#Preview("Dark") {
    NavigationStack {
        ChallengesView()
    }
    .preferredColorScheme(.dark)
}

// small red dot when the chat has messages I haven't read yet
struct UnreadDot: View {
    var body: some View {
        Circle()
            .fill(.red)
            .frame(width: 10, height: 10)
            .overlay(Circle().stroke(Theme.bgScreen, lineWidth: 1.5))
    }
}
