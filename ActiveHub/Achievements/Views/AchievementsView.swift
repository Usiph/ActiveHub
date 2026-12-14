//
//  AchievementsView.swift
//  ActiveHub
//
//  Created by BP-36-215-01 on 14/12/2026.
//

import SwiftUI

// Achievements: the member's level and points, then every badge (earned or locked).
// No NavigationStack here, the Profile tab already has one.
struct AchievementsView: View {
    @Environment(AuthViewModel.self) private var auth
    @State private var model = AchievementsViewModel()

    private let columns = [GridItem(.adaptive(minimum: 150), spacing: 12)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let message = model.errorMessage {
                    ErrorBanner(message: message)
                }

                levelCard

                HStack {
                    Text("Badges")
                        .font(.title3.bold())
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Text("\(model.earnedCount) of \(Badge.all.count) earned")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(Badge.all) { badge in
                        badgeTile(badge)
                    }
                }
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .navigationTitle("Achievements")
        .navigationBarTitleDisplayMode(.inline)
        .task { await reload() }
        .refreshable { await reload() }
    }

    private func reload() async {
        guard let id = auth.appUser?.id else { return }
        await model.load(userID: id)
    }

    // Level name, points and the progress to the next level
    private var levelCard: some View {
        VStack(spacing: 12) {
            Image(systemName: icon(for: model.level))
                .font(.system(size: 34))
                .foregroundStyle(Theme.brandPrimary)
                .frame(width: 72, height: 72)
                .background(Theme.brandTint, in: Circle())

            Text(model.level.rawValue)
                .font(.title2.bold())
                .foregroundStyle(Theme.textPrimary)

            Text("\(model.state.points) points")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)

            ProgressBar(value: model.progress)

            if let next = model.nextLevel {
                Text("\(model.pointsToNext) points to \(next.rawValue)")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            } else {
                Text("You reached the top level")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity)
        .cardStyle()
        .accessibilityElement(children: .combine)
    }

    // One badge. Locked badges are greyed with a lock and still show how to earn them.
    private func badgeTile(_ badge: Badge) -> some View {
        let earned = model.isEarned(badge)

        return VStack(spacing: 8) {
            Image(systemName: earned ? badge.icon : "lock.fill")
                .font(.title2)
                .foregroundStyle(earned ? Theme.brandPrimary : Theme.textSecondary)
                .frame(width: 52, height: 52)
                .background(earned ? Theme.brandTint : Theme.border.opacity(0.4), in: Circle())

            Text(badge.name)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
                .multilineTextAlignment(.center)

            Text(badge.requirement)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)

            Text(earned ? "Earned" : "+\(badge.points) points")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(earned ? Theme.successText : Theme.brandOnTint)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .cardStyle()
        .opacity(earned ? 1 : 0.75)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(badge.name). \(badge.requirement). \(earned ? "Earned" : "Locked")")
    }

    private func icon(for level: Level) -> String {
        switch level {
        case .starter: return "leaf.fill"
        case .mover: return "figure.walk"
        case .active: return "figure.run"
        case .champion: return "trophy.fill"
        }
    }
}

#Preview {
    NavigationStack {
        AchievementsView()
    }
    .environment(AuthViewModel())
}
