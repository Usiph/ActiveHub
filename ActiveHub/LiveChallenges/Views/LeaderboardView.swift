import SwiftUI

// the live leaderboard: it updates by itself when anyone in the challenge logs water or steps
struct LeaderboardView: View {
    @State private var viewModel: LeaderboardViewModel
    @State private var showLog = false
    @State private var showEdit = false
    @State private var confirmLeave = false
    @State private var confirmDelete = false
    @State private var remindersOn = true

    @Environment(\.dismiss) private var dismiss
    @ScaledMetric private var avatarSize = 40.0

    init(challenge: Challenge) {
        _viewModel = State(initialValue: LeaderboardViewModel(challenge: challenge))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerCard

                if viewModel.rows.count >= 2 {
                    podium
                }

                actionButtons

                VStack(spacing: 0) {
                    ForEach(viewModel.rows) { row in
                        rankRow(row)
                        if row.id != viewModel.rows.last?.id {
                            Divider().padding(.leading, 60)
                        }
                    }
                }
                .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))

                Label("Scores come from each person's Wellness Goals and update live.",
                      systemImage: "info.circle")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.bottom, 24)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
            // rows slide to their new place when the ranking changes
            .animation(.spring(duration: 0.5), value: viewModel.rows)
        }
        .background(Theme.bgScreen)
        .navigationTitle("Live Leaderboard")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    ChallengeChatView(challenge: viewModel.challenge)
                } label: {
                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .overlay(alignment: .topTrailing) {
                            if viewModel.hasUnreadChat {
                                UnreadDot().offset(x: 4, y: -3)
                            }
                        }
                }
                .accessibilityLabel(viewModel.hasUnreadChat ? "Open challenge chat, new messages" : "Open challenge chat")
                .tint(Theme.brandPrimary)
            }
            ToolbarItem(placement: .topBarTrailing) {
                moreMenu
            }
        }
        // "You passed Ahmed!" banner at the top
        .overlay(alignment: .top) {
            if let message = viewModel.passedMessage {
                Label(message, systemImage: "arrow.up.circle.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.textInverse)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Theme.brandAccent, in: .capsule)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .task {
                        try? await Task.sleep(for: .seconds(3))
                        withAnimation { viewModel.passedMessage = nil }
                    }
            }
        }
        .animation(.snappy, value: viewModel.passedMessage)
        .sensoryFeedback(.success, trigger: viewModel.passedMessage) { _, new in new != nil }
        .sheet(isPresented: $showLog) {
            LogProgressView(metric: viewModel.challenge.metric)
        }
        .sheet(isPresented: $showEdit) {
            EditChallengeView(challenge: viewModel.challenge) { updated in
                viewModel.challenge = updated
            }
        }
        .confirmationDialog("Leave this challenge?", isPresented: $confirmLeave, titleVisibility: .visible) {
            Button("Leave challenge", role: .destructive) {
                Task {
                    if await viewModel.leave() { dismiss() }
                }
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Your score will be removed from the leaderboard. You can't undo this.")
        }
        .confirmationDialog("Delete this challenge?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete challenge", role: .destructive) {
                Task {
                    if await viewModel.delete() { dismiss() }
                }
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("It will be removed for everyone, with all scores and chat messages. You can't undo this.")
        }
        .alert("Something went wrong", isPresented: showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .onAppear {
            viewModel.startListening()
            remindersOn = !ChallengeReminders.isMuted(viewModel.challenge)
        }
        .onDisappear { viewModel.stopListening() }
        // every minute: today's scores unlock a bit more, so the ranking can change by itself
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                viewModel.now = .now
            }
        }
    }

    // MARK: - Actions

    @ViewBuilder
    private var actionButtons: some View {
        VStack(spacing: 10) {
            if viewModel.isOver {
                NavigationLink {
                    ChallengeResultsView(challenge: viewModel.challenge)
                } label: {
                    Label("See final results", systemImage: "trophy.fill")
                }
                .buttonStyle(.main)
            } else if viewModel.canLog {
                Button {
                    showLog = true
                } label: {
                    Label("Log \(viewModel.challenge.metric.title.lowercased())",
                          systemImage: logIcon)
                }
                .buttonStyle(.main)
            }

            NavigationLink {
                ChallengeChatView(challenge: viewModel.challenge)
            } label: {
                HStack(spacing: 8) {
                    Label("Open group chat", systemImage: "bubble.left.and.bubble.right.fill")
                    if viewModel.hasUnreadChat {
                        Text("New")
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(.red, in: .capsule)
                            .foregroundStyle(.white)
                    }
                }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Theme.brandTint, in: .rect(cornerRadius: 12))
                    .foregroundStyle(Theme.brandOnTint)
            }
            .buttonStyle(.plain)
        }
    }

    private func toggleReminders() async {
        let turnOn = !remindersOn
        if await ChallengeReminders.setReminders(on: turnOn, for: viewModel.challenge) {
            remindersOn = turnOn
        } else {
            viewModel.errorMessage = "Notifications are off for ActiveHub. Turn them on in Settings > Notifications."
        }
    }

    private var logIcon: String {
        switch viewModel.challenge.metric {
        case .water: return "plus.circle.fill"
        case .steps: return "figure.walk.motion"
        case .sleep: return "moon.zzz.fill"
        }
    }

    // edit for the creator, leave for everyone else
    private var moreMenu: some View {
        Menu {
            if viewModel.isCreator {
                if !viewModel.isOver {
                    Button {
                        showEdit = true
                    } label: {
                        Label("Edit challenge", systemImage: "pencil")
                    }
                }
                Button(role: .destructive) {
                    confirmDelete = true
                } label: {
                    Label("Delete challenge", systemImage: "trash")
                }
            } else {
                Button(role: .destructive) {
                    confirmLeave = true
                } label: {
                    Label("Leave challenge", systemImage: "rectangle.portrait.and.arrow.right")
                }
            }
            // everyone can turn this challenge's reminders on or off
            if !viewModel.isOver {
                Divider()
                Button {
                    Task { await toggleReminders() }
                } label: {
                    Label(remindersOn ? "Turn off reminders" : "Turn on reminders",
                          systemImage: remindersOn ? "bell.slash" : "bell")
                }
            }
        } label: {
            Image(systemName: "ellipsis.circle")
        }
        .accessibilityLabel("More options")
        .tint(Theme.brandPrimary)
        .disabled(viewModel.isLeaving || viewModel.isDeleting)
    }

    private var showError: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )
    }

    // MARK: - Header

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(viewModel.challenge.metric.title, systemImage: viewModel.challenge.metric.icon)
                    .font(.caption.weight(.bold))
                    .textCase(.uppercase)
                    .foregroundStyle(Theme.brandPrimary)
                Spacer()
                if viewModel.challenge.status == .active && !viewModel.isOver {
                    LiveBadge()
                }
            }

            Text(viewModel.challenge.title)
                .font(.title2.bold())
                .foregroundStyle(Theme.textPrimary)

            Text("\(viewModel.challenge.startDate.formatted(.dateTime.day().month(.abbreviated))) – \(viewModel.challenge.endDate.formatted(.dateTime.day().month(.abbreviated))) · \(viewModel.challenge.modeText)")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)

            // live countdown, refreshed every minute
            if !viewModel.isOver {
                TimelineView(.periodic(from: .now, by: 60)) { context in
                    Label(viewModel.challenge.countdownText(now: context.date), systemImage: "timer")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(Theme.brandPrimary)
                        .contentTransition(.numericText())
                }
                .accessibilityLabel("Time left: \(viewModel.challenge.countdownText())")
            } else {
                Label(viewModel.challenge.timeText, systemImage: "flag.checkered")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
            }

            // where I stand, changes as scores come in
            Text(viewModel.myStatusText)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.brandOnTint)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.brandTint, in: .rect(cornerRadius: 10))
                .contentTransition(.opacity)
        }
        .cardStyle()
    }

    // MARK: - Top 3

    private var podium: some View {
        HStack(alignment: .bottom, spacing: 10) {
            ForEach(podiumOrder) { row in
                VStack(spacing: 6) {
                    Image(systemName: row.rank == 1 ? "trophy.fill" : "medal.fill")
                        .font(.title)
                        .foregroundStyle(medalColor(row.rank))
                        .symbolEffect(.bounce, value: row.rank)
                    Text(row.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                    Text(viewModel.valueText(for: row))
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                        .contentTransition(.numericText())
                    RoundedRectangle(cornerRadius: 8)
                        .fill(row.rank == 1 ? Theme.brandAccent : Theme.brandTint)
                        .frame(height: row.rank == 1 ? 70 : row.rank == 2 ? 50 : 35)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .cardStyle()
        .accessibilityElement(children: .combine)
    }

    // 2nd, 1st, 3rd so the winner stands in the middle
    private var podiumOrder: [LeaderboardViewModel.Row] {
        let top = Array(viewModel.rows.prefix(3))
        guard top.count >= 2 else { return top }
        var order = [top[1], top[0]]
        if top.count == 3 { order.append(top[2]) }
        return order
    }

    // gold, silver and bronze
    private func medalColor(_ rank: Int) -> Color {
        switch rank {
        case 1: return Color(red: 0.95, green: 0.70, blue: 0.10)
        case 2: return Color(red: 0.62, green: 0.64, blue: 0.68)
        default: return Color(red: 0.75, green: 0.47, blue: 0.25)
        }
    }

    // MARK: - Rows

    private func rankRow(_ row: LeaderboardViewModel.Row) -> some View {
        HStack(spacing: 12) {
            Text("\(row.rank)")
                .font(.headline)
                .foregroundStyle(row.rank == 1 ? Theme.brandPrimary : Theme.textSecondary)
                .frame(width: 24)

            Text(String(row.name.prefix(1)).uppercased())
                .font(.headline)
                .foregroundStyle(row.isMe ? Theme.textInverse : Theme.brandOnTint)
                .frame(width: avatarSize, height: avatarSize)
                .background(row.isMe ? Theme.brandAccent : Theme.brandTint, in: .circle)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(row.isMe ? "\(row.name) (you)" : row.name)
                        .font(.body.weight(row.isMe ? .bold : .regular))
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Text(viewModel.valueText(for: row))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(row.reached ? Theme.successText : Theme.textPrimary)
                        .contentTransition(.numericText())
                }
                if let detail = viewModel.detailText(for: row) {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                ProgressBar(value: row.share, height: 6)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .background(row.isMe ? Theme.brandTintSoft : Color.clear)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Rank \(row.rank), \(row.name), \(viewModel.valueText(for: row))")
    }
}

#Preview("Light") {
    NavigationStack {
        LeaderboardView(challenge: Challenge.samples[0])
    }
}

#Preview("Dark") {
    NavigationStack {
        LeaderboardView(challenge: Challenge.samples[0])
    }
    .preferredColorScheme(.dark)
}
