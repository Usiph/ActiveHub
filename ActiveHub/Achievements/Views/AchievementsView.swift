//
//  AchievementsView.swift
//  ActiveHub
//
//  Created by BP-36-215-01 on 14/12/2026.
//

import SwiftUI

struct AchievementsView: View {
    @State private var model: AchievementsViewModel

    private let columns = [GridItem(.adaptive(minimum: 150), spacing: 12)]

    // The view model is main actor-isolated, so it's created inside the
    // init body rather than as a default argument expression.
    init(model: AchievementsViewModel? = nil) {
        _model = State(initialValue: model ?? AchievementsViewModel())
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let message = model.errorMessage {
                    ErrorBanner(message: message)
                }

                levelCard

                HStack(spacing: 12) {
                    streakTile("Current streak", value: model.result.currentStreak, icon: "flame.fill")
                    streakTile("Best streak", value: model.result.longestStreak, icon: "trophy.fill")
                }

                if let next = model.result.nextBadge {
                    nextBadgeCard(next)
                }

                HStack {
                    Text("Badges")
                        .font(.title3.bold())
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Text("\(model.result.earnedCount) of \(Badge.all.count) earned")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }

                ForEach(BadgeCategory.allCases) { category in
                    categorySection(category)
                }
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .navigationTitle("Achievements")
        .navigationBarTitleDisplayMode(.inline)
        .task { model.start() }
        .refreshable { await model.refresh() }
    }

    // Badges

    // A heading, with how many of its badges are earned, and the grid of that group
    @ViewBuilder
    private func categorySection(_ category: BadgeCategory) -> some View {
        let badges = Badge.all.filter { $0.category == category }
        if !badges.isEmpty {
            let earned = badges.filter { model.result.isEarned($0) }.count
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(category.rawValue)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Text("\(earned) of \(badges.count)")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }
                .accessibilityElement(children: .combine)

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(badges) { badge in
                        badgeTile(badge)
                    }
                }
            }
        }
    }

    // Level

    // Tapping the card opens Points and levels
    private var levelCard: some View {
        NavigationLink {
            PointsAndLevelsView().hidesTabBar()
        } label: {
            VStack(spacing: 12) {
                Image(systemName: model.result.level.icon)
                    .font(.system(size: 34))
                    .foregroundStyle(Theme.brandPrimary)
                    .frame(width: 72, height: 72)
                    .background(Theme.brandTint, in: Circle())

                Text(model.result.level.rawValue)
                    .font(.title2.bold())
                    .foregroundStyle(Theme.textPrimary)

                if model.isFirstLoad {
                    ProgressView()
                } else {
                    Text("\(model.result.points) points")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }

                ProgressBar(value: model.result.levelProgress)

                if let next = model.result.nextLevel {
                    Text("\(model.result.pointsToNextLevel) points to \(next.rawValue)")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                } else {
                    Text("You reached the top level")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }

                HStack(spacing: 4) {
                    Text("How points work")
                    Image(systemName: "chevron.right")
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.brandOnTint)
            }
            .frame(maxWidth: .infinity)
            .cardStyle()
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens points and levels")
    }

    // Streaks

    private func streakTile(_ title: String, value: Int, icon: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .foregroundStyle(Theme.brandPrimary)
            Text("\(value)")
                .font(.title.bold())
                .foregroundStyle(Theme.textPrimary)
            Text(value == 1 ? "day" : "days")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
        }
        .cardStyle()
        .accessibilityElement(children: .combine)
    }

    // Badges

    // The locked badge the member is closest to
    private func nextBadgeCard(_ badge: Badge) -> some View {
        let progress = model.result.progress(for: badge)

        return NavigationLink {
            BadgeDetailsView(badge: badge).hidesTabBar()
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                Text("Next badge")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)

                HStack(spacing: 12) {
                    Image(systemName: badge.icon)
                        .foregroundStyle(Theme.brandPrimary)
                        .frame(width: 44, height: 44)
                        .background(Theme.brandTint, in: Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text(badge.name)
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        Text(progress.text)
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }

                ProgressBar(value: progress.fraction)
            }
            .cardStyle()
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    // Earned badges are coloured, locked ones are grey. Tapping opens Badge details.
    private func badgeTile(_ badge: Badge) -> some View {
        let earned = model.result.isEarned(badge)

        return NavigationLink {
            BadgeDetailsView(badge: badge).hidesTabBar()
        } label: {
            VStack(spacing: 8) {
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
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(badge.name). \(badge.requirement). \(earned ? "Earned" : "Locked")")
    }
}
