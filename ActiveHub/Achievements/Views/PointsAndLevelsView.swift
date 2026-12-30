//
//  PointsAndLevelsView.swift
//  ActiveHub
//
//  Created by BP-36-215-01 on 24/12/2026.
//

import SwiftUI

struct PointsAndLevelsView: View {
    @State private var model: AchievementsViewModel

    // The view model is main actor-isolated, so it's created inside the
    // init body rather than as a default argument expression.
    init(model: AchievementsViewModel? = nil) {
        _model = State(initialValue: model ?? AchievementsViewModel())
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                summaryCard
                pointsCard
                levelsCard
                streakNote
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .navigationTitle("Points and levels")
        .navigationBarTitleDisplayMode(.inline)
        .task { model.start() }
    }

    // Where the member stands now
    private var summaryCard: some View {
        HStack(spacing: 12) {
            Image(systemName: model.result.level.icon)
                .font(.title2)
                .foregroundStyle(Theme.brandPrimary)
                .frame(width: 52, height: 52)
                .background(Theme.brandTint, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text("\(model.result.level.rawValue) level")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text("\(model.result.points) points")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
        }
        .cardStyle()
        .accessibilityElement(children: .combine)
    }

    // The actions that give points
    private var pointsCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("How to earn points")
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
                .padding(.bottom, 12)

            ruleRow("Finish a workout", "+\(PointRule.workout)")
            Divider()
            ruleRow("Log meals for a day", "+\(PointRule.mealsLoggedDay)")
            Divider()
            ruleRow("Reach your water goal", "+\(PointRule.waterGoal)")
            Divider()
            ruleRow("Record a weigh-in", "+\(PointRule.weighIn)")
            Divider()
            ruleRow("Win a challenge", "+\(PointRule.challengeWin)")

            Text("Every badge you earn adds its own points too.")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .padding(.top, 12)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private func ruleRow(_ title: String, _ points: String) -> some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(Theme.textPrimary)
            Spacer()
            Text("\(points) points")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.brandOnTint)
        }
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }

    // The four levels, the current one is highlighted
    private var levelsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Levels")
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)

            ForEach(Level.allCases, id: \.self) { level in
                levelRow(level)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    private func levelRow(_ level: Level) -> some View {
        let isCurrent = level == model.result.level

        return HStack(spacing: 12) {
            Image(systemName: level.icon)
                .foregroundStyle(Theme.brandPrimary)
                .frame(width: 36, height: 36)
                .background(Theme.brandTint, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(level.rawValue)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text("From \(level.minPoints) points")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            if isCurrent {
                Text("You are here")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.brandOnTint)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Theme.brandTint, in: Capsule())
            }
        }
        .padding(10)
        .background(isCurrent ? Theme.brandTintSoft : Color.clear, in: .rect(cornerRadius: 10))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(level.rawValue), from \(level.minPoints) points\(isCurrent ? ", your level" : "")")
    }

    // What keeps and what breaks a streak
    private var streakNote: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Streaks", systemImage: "flame.fill")
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
            Text("A day counts when you log a workout, a meal or water. The streak breaks after a full day with nothing logged. If you delete the only entry of a day, that day no longer counts.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}
