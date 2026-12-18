import SwiftUI

// the live leaderboard: it updates by itself when anyone in the challenge logs water or steps
struct LeaderboardView: View {
    @State private var viewModel: LeaderboardViewModel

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

                NavigationLink {
                    ChallengeChatView(challenge: viewModel.challenge)
                } label: {
                    Label("Open group chat", systemImage: "bubble.left.and.bubble.right.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Theme.brandTint, in: .rect(cornerRadius: 12))
                        .foregroundStyle(Theme.brandOnTint)
                }
                .buttonStyle(.plain)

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
                }
                .accessibilityLabel("Open challenge chat")
                .tint(Theme.brandPrimary)
            }
        }
        .onAppear { viewModel.startListening() }
        .onDisappear { viewModel.stopListening() }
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
                if viewModel.challenge.status == .active {
                    LiveBadge()
                }
            }

            Text(viewModel.challenge.title)
                .font(.title2.bold())
                .foregroundStyle(Theme.textPrimary)

            Text("\(viewModel.challenge.startDate.formatted(.dateTime.day().month(.abbreviated))) – \(viewModel.challenge.endDate.formatted(.dateTime.day().month(.abbreviated))) · \(viewModel.challenge.timeText)")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)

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
                    Text(viewModel.challenge.metric.format(row.total))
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
                    Text(viewModel.challenge.metric.format(row.total))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .contentTransition(.numericText())
                }
                ProgressBar(value: row.share, height: 6)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .background(row.isMe ? Theme.brandTintSoft : Color.clear)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Rank \(row.rank), \(row.name), \(viewModel.challenge.metric.format(row.total))")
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
