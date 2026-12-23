//
//  DashboardView.swift
//  ActiveHub
//
//  Created by BP-36-201-17 on 23/12/2026.
//


import Foundation
import SwiftUI

struct DashboardView: View {

    @State private var wellness = WellnessGoalsViewModel()

    private let accent = Theme.accent

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header

                VStack(alignment: .leading, spacing: 14) {
                    Text("Today's Overview")
                        .font(.title2.bold())

                    HStack(spacing: 12) {
                        overviewCard(
                            title: "Steps",
                            value: wellness.today.steps.formatted(),
                            goal: "\(wellness.goals.steps.formatted()) steps",
                            progress: wellness.stepsProgress,
                            icon: "figure.walk"
                        )

                        overviewCard(
                            title: "Water",
                            value: String(format: "%.1f L", wellness.today.waterLitres),
                            goal: String(format: "%.1f L goal", wellness.goals.waterLitres),
                            progress: wellness.waterProgress,
                            icon: "drop.fill"
                        )
                    }

                    HStack(spacing: 12) {
                        overviewCard(
                            title: "Sleep",
                            value: String(format: "%.1f hrs", wellness.today.sleepHours),
                            goal: String(format: "%.1f hrs goal", wellness.goals.sleepHours),
                            progress: wellness.sleepProgress,
                            icon: "moon.fill"
                        )

                        overviewCard(
                            title: "Workouts",
                            value: "—",
                            goal: "Workout data unavailable",
                            progress: 0,
                            icon: "dumbbell.fill"
                        )
                    }
                }

                dailyGoals
                weeklyProgress
                motivationCard
            }
            .padding()
        }
        .background(Color(.systemBackground))
        .navigationTitle("Dashboard")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                Text("Good morning,")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Text("Welcome Back!")
                    .font(.largeTitle.bold())
            }

            Spacer()

            NavigationLink {
                NotificationsView()
            } label: {
                Image(systemName: "bell")
                    .font(.title3)
                    .foregroundStyle(.primary)
                    .padding(12)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(Circle())
            }
        }
    }

    private func overviewCard(
        title: String,
        value: String,
        goal: String,
        progress: Double,
        icon: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(accent)

            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text(value)
                .font(.title2.bold())

            ProgressView(value: progress)
                .tint(accent)

            Text(goal)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var dailyGoals: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Daily Goals")
                .font(.title2.bold())

            goalRow(
                title: "Drink more water",
                detail: "\(wellness.waterText) \(wellness.waterGoalText)",
                progress: wellness.waterProgress,
                icon: "drop.fill"
            )

            goalRow(
                title: "Reach your step goal",
                detail: wellness.stepsText,
                progress: wellness.stepsProgress,
                icon: "figure.walk"
            )

            goalRow(
                title: "Get enough sleep",
                detail: wellness.sleepText,
                progress: wellness.sleepProgress,
                icon: "moon.fill"
            )
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private func goalRow(
        title: String,
        detail: String,
        progress: Double,
        icon: String
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(accent)
                .frame(width: 35)

            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.subheadline.bold())

                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                ProgressView(value: progress)
                    .tint(accent)
            }
        }
    }

    private var weeklyProgress: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Weekly Progress")
                .font(.title2.bold())

            HStack(alignment: .bottom, spacing: 0) {
                weeklyBar(day: "M", height: 0.45)
                weeklyBar(day: "T", height: 0.75)
                weeklyBar(day: "W", height: 0.6)
                weeklyBar(day: "T", height: 0.9)
                weeklyBar(day: "F", height: 0.5)
                weeklyBar(day: "S", height: 0.8)
                weeklyBar(day: "S", height: 0.3)
            }
            .frame(height: 140)

            Text("Your activity this week")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private func weeklyBar(day: String, height: Double) -> some View {
        VStack(spacing: 8) {
            Spacer()

            RoundedRectangle(cornerRadius: 6)
                .fill(accent.opacity(0.85))
                .frame(height: max(12, 95 * height))

            Text(day)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var motivationCard: some View {
        HStack(spacing: 14) {
            Image(systemName: "flame.fill")
                .font(.largeTitle)
                .foregroundStyle(.orange)

            VStack(alignment: .leading, spacing: 4) {
                Text("Keep it going!")
                    .font(.headline)

                Text("Small steps every day lead to big results.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

#Preview {
    NavigationStack {
        DashboardView()
    }
}
