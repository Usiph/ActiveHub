import SwiftUI

// the picture that is shared when a challenge ends: made with ImageRenderer, never shown on screen
struct ResultsShareCard: View {
    let challenge: Challenge
    let headline: String
    let rows: [LeaderboardViewModel.Row]
    let valueText: (LeaderboardViewModel.Row) -> String

    private let gold = Color(red: 0.95, green: 0.70, blue: 0.10)
    private let silver = Color(red: 0.62, green: 0.64, blue: 0.68)
    private let bronze = Color(red: 0.75, green: 0.47, blue: 0.25)

    var body: some View {
        VStack(spacing: 0) {
            // orange header with the app name and the result
            VStack(spacing: 8) {
                HStack {
                    Text("ActiveHub")
                        .font(.headline.weight(.heavy))
                    Spacer()
                    Label(challenge.metric.title, systemImage: challenge.metric.icon)
                        .font(.caption.weight(.bold))
                }
                Image(systemName: "trophy.fill")
                    .font(.system(size: 54))
                    .foregroundStyle(gold)
                    .padding(.top, 8)
                Text(headline)
                    .font(.title.bold())
                Text(challenge.title)
                    .font(.headline)
                    .opacity(0.9)
            }
            .foregroundStyle(.white)
            .padding(20)
            .frame(maxWidth: .infinity)
            .background(LinearGradient(colors: [Color(red: 0.98, green: 0.55, blue: 0.13),
                                                Color(red: 0.91, green: 0.36, blue: 0.05)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing))

            // the top 5
            VStack(spacing: 0) {
                ForEach(rows) { row in
                    HStack(spacing: 12) {
                        Group {
                            if row.rank <= 3 {
                                Image(systemName: row.rank == 1 ? "trophy.fill" : "medal.fill")
                                    .foregroundStyle(row.rank == 1 ? gold : row.rank == 2 ? silver : bronze)
                            } else {
                                Text("\(row.rank)")
                                    .font(.headline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .frame(width: 24)

                        Text(row.name)
                            .font(.body.weight(row.rank == 1 ? .bold : .regular))
                        Spacer()
                        Text(valueText(row))
                            .font(.subheadline.weight(.semibold))
                    }
                    .foregroundStyle(.black)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    if row.id != rows.last?.id {
                        Divider().padding(.leading, 56)
                    }
                }
            }
            .padding(.vertical, 6)
            .background(.white)

            // dates and how it was won
            Text("\(challenge.startDate.formatted(.dateTime.day().month(.abbreviated))) – \(challenge.endDate.formatted(.dateTime.day().month(.abbreviated))) · \(challenge.modeText)")
                .font(.caption)
                .foregroundStyle(.gray)
                .padding(12)
                .frame(maxWidth: .infinity)
                .background(Color(white: 0.96))
        }
        .frame(width: 360)
        .clipShape(.rect(cornerRadius: 24))
    }
}

#Preview {
    ResultsShareCard(challenge: Challenge.samples[2], headline: "Hussain won!",
                     rows: [
                        .init(id: "me", rank: 1, name: "Hussain", total: 52_000, daysHit: 0, daysLogged: 7, reached: false, share: 1, isMe: true),
                        .init(id: "b", rank: 2, name: "Saud", total: 41_500, daysHit: 0, daysLogged: 7, reached: false, share: 0.8, isMe: false),
                        .init(id: "c", rank: 3, name: "Saeed", total: 30_200, daysHit: 0, daysLogged: 7, reached: false, share: 0.6, isMe: false)
                     ],
                     valueText: { "\(Int($0.total).formatted()) steps" })
    .padding()
}
