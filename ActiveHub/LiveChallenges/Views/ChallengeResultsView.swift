import SwiftUI

// the final results when a challenge is over: the winner, everyone's place and a few totals
struct ChallengeResultsView: View {
    @State private var viewModel: LeaderboardViewModel
    @State private var celebrate = false

    @ScaledMetric private var trophySize = 64.0
    @ScaledMetric private var avatarSize = 36.0

    init(challenge: Challenge) {
        _viewModel = State(initialValue: LeaderboardViewModel(challenge: challenge))
    }

    // MARK: - Results

    private var rows: [LeaderboardViewModel.Row] { viewModel.rows }
    private var metric: ChallengeMetric { viewModel.challenge.metric }

    // more than one person with the best score
    private var winners: [LeaderboardViewModel.Row] {
        guard let best = rows.first?.total, best > 0 else { return [] }
        return rows.filter { $0.total == best }
    }

    private var iWon: Bool { winners.contains { $0.isMe } }

    private var headline: String {
        if winners.isEmpty { return "No one logged anything" }
        if winners.count > 1 { return "It's a tie!" }
        return iWon ? "You won!" : "\(winners[0].name) won!"
    }

    private var subtitle: String {
        if winners.isEmpty { return "Try again with a new challenge." }
        if winners.count > 1 { return winners.map(\.name).formatted(.list(type: .and)) + " finished level." }
        guard let me = viewModel.myRow else { return "" }
        if iWon { return "Great work, you beat everyone in \(viewModel.challenge.title)." }
        return "You finished \(ordinal(me.rank)) with \(metric.format(me.total))."
    }

    private var groupTotal: Double { rows.reduce(0) { $0 + $1.total } }

    private var days: Int {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: viewModel.challenge.startDate)
        let end = calendar.startOfDay(for: viewModel.challenge.endDate)
        return (calendar.dateComponents([.day], from: start, to: end).day ?? 0) + 1
    }

    private var shareText: String {
        var text = "\(viewModel.challenge.title) results on ActiveHub:\n"
        for row in rows.prefix(5) {
            text += "\(row.rank). \(row.name) – \(metric.format(row.total))\n"
        }
        return text
    }

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                winnerCard
                statsRow
                rankingList
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.bottom, 24)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bgScreen)
        .navigationTitle("Results")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(item: shareText) {
                    Image(systemName: "square.and.arrow.up")
                }
                .accessibilityLabel("Share results")
                .tint(Theme.brandPrimary)
            }
        }
        .onAppear {
            viewModel.startListening()
            celebrate = true
        }
        .onDisappear { viewModel.stopListening() }
        .sensoryFeedback(.success, trigger: celebrate) { _, new in new && iWon }
    }

    // MARK: - Winner

    private var winnerCard: some View {
        VStack(spacing: 10) {
            Image(systemName: winners.isEmpty ? "flag.checkered" : "trophy.fill")
                .font(.system(size: trophySize * 0.7))
                .foregroundStyle(winners.isEmpty ? Theme.textSecondary : Color(red: 0.95, green: 0.70, blue: 0.10))
                .symbolEffect(.bounce, value: celebrate)
                .frame(width: trophySize * 1.4, height: trophySize * 1.4)
                .background(Theme.brandTint, in: .circle)

            Text(headline)
                .font(.title.bold())
                .foregroundStyle(Theme.textPrimary)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)

            Text("\(viewModel.challenge.title) · \(viewModel.challenge.timeText)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.brandOnTint)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Theme.brandTint, in: .capsule)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .cardStyle()
        .accessibilityElement(children: .combine)
    }

    // MARK: - Totals

    private var statsRow: some View {
        HStack(spacing: 10) {
            statBox(title: "Together", value: metric.format(groupTotal))
            statBox(title: "Days", value: "\(days)")
            statBox(title: "People", value: "\(rows.count)")
        }
    }

    private func statBox(title: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(title)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .cardStyle()
        .accessibilityElement(children: .combine)
    }

    // MARK: - Final ranking

    private var rankingList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Final ranking")
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)

            VStack(spacing: 0) {
                ForEach(rows) { row in
                    HStack(spacing: 12) {
                        rankBadge(row.rank)
                        Text(String(row.name.prefix(1)).uppercased())
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(row.isMe ? Theme.textInverse : Theme.brandOnTint)
                            .frame(width: avatarSize, height: avatarSize)
                            .background(row.isMe ? Theme.brandAccent : Theme.brandTint, in: .circle)
                        Text(row.isMe ? "\(row.name) (you)" : row.name)
                            .font(.body.weight(row.isMe ? .bold : .regular))
                            .foregroundStyle(Theme.textPrimary)
                        Spacer()
                        Text(metric.format(row.total))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                    }
                    .padding(12)
                    .background(row.isMe ? Theme.brandTintSoft : Color.clear)
                    .accessibilityElement(children: .combine)

                    if row.id != rows.last?.id {
                        Divider().padding(.leading, 56)
                    }
                }
            }
            .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
        }
    }

    @ViewBuilder
    private func rankBadge(_ rank: Int) -> some View {
        if rank <= 3 {
            Image(systemName: rank == 1 ? "trophy.fill" : "medal.fill")
                .foregroundStyle(rank == 1 ? Color(red: 0.95, green: 0.70, blue: 0.10)
                                 : rank == 2 ? Color(red: 0.62, green: 0.64, blue: 0.68)
                                 : Color(red: 0.75, green: 0.47, blue: 0.25))
                .frame(width: 24)
                .accessibilityLabel("Rank \(rank)")
        } else {
            Text("\(rank)")
                .font(.headline)
                .foregroundStyle(Theme.textSecondary)
                .frame(width: 24)
        }
    }

    private func ordinal(_ number: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .ordinal
        return formatter.string(from: NSNumber(value: number)) ?? "\(number)"
    }
}

#Preview("Light") {
    NavigationStack {
        ChallengeResultsView(challenge: Challenge.samples[2])
    }
}

#Preview("Dark") {
    NavigationStack {
        ChallengeResultsView(challenge: Challenge.samples[2])
    }
    .preferredColorScheme(.dark)
}
