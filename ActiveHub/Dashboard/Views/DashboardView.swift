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
    @StateObject private var schedule = WeeklyScheduleViewModel()
    @StateObject private var notificationsViewModel = NotificationsViewModel()

    private let accent = Theme.accent

    private var todaysWorkouts: [WorkoutSession] {
        schedule.sessions.filter {
            Calendar.current.isDateInToday($0.startedAt)
        }
    }

    private var plannedWorkoutsToday: Int {
        schedule.workouts(on: Date()).count
    }

    private var weeklyWorkoutCounts: [Int] {
        let calendar = Calendar.current

        return (0..<7).map { daysAgo in
            guard let date = calendar.date(
                byAdding: .day,
                value: -(6 - daysAgo),
                to: calendar.startOfDay(for: Date())
            ) else {
                return 0
            }

            return schedule.sessions.filter {
                calendar.isDate($0.startedAt, inSameDayAs: date)
            }.count
        }
    }

    private var weeklyMaximum: Int {
        max(weeklyWorkoutCounts.max() ?? 0, 1)
    }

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
                            value: "\(todaysWorkouts.count)",
                            goal: plannedWorkoutsToday == 0
                                ? "No workouts planned"
                                : "of \(plannedWorkoutsToday) planned",
                            progress: plannedWorkoutsToday > 0
                                ? min(Double(todaysWorkouts.count) / Double(plannedWorkoutsToday), 1)
                                : 0,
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
        .task {
            await wellness.load()
            await schedule.load()
            await notificationsViewModel.load()
        }
        .alert(
            "Dashboard",
            isPresented: Binding(
                get: {
                    wellness.errorMessage != nil ||
                    schedule.syncMessage != nil ||
                    notificationsViewModel.errorMessage != nil
                },
                set: {
                    if !$0 {
                        wellness.errorMessage = nil
                        schedule.syncMessage = nil
                        notificationsViewModel.errorMessage = nil
                    }
                }
            )
        ) {
            Button("OK", role: .cancel) {
                wellness.errorMessage = nil
                schedule.syncMessage = nil
                notificationsViewModel.errorMessage = nil
            }
        } message: {
            Text(
                wellness.errorMessage ??
                schedule.syncMessage ??
                notificationsViewModel.errorMessage ?? ""
            )
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                Text(Date.now.formatted(
                    .dateTime.weekday(.wide).month(.wide).day()
                ))
                .font(.subheadline)
                .foregroundStyle(.secondary)

                Text("Welcome Back!")
                    .font(.largeTitle.bold())

                Text(wellness.encouragement)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            NavigationLink {
                NotificationsView(viewModel: notificationsViewModel)
            } label: {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "bell")
                        .font(.title3)
                        .foregroundStyle(.primary)
                        .padding(12)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(Circle())

                    if notificationsViewModel.unreadCount > 0 {
                        Text(
                            notificationsViewModel.unreadCount > 99
                                ? "99+"
                                : "\(notificationsViewModel.unreadCount)"
                        )
                        .font(.caption2.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 3)
                        .background(.red)
                        .clipShape(Capsule())
                        .offset(x: 5, y: -5)
                    }
                }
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
            Text("Weekly Workout Progress")
                .font(.title2.bold())

            HStack(alignment: .bottom, spacing: 0) {
                ForEach(0..<7, id: \.self) { index in
                    weeklyBar(
                        day: dayLabel(index),
                        count: weeklyWorkoutCounts[index]
                    )
                }
            }
            .frame(height: 140)

            Text("\(weeklyWorkoutCounts.reduce(0, +)) workouts completed in the last 7 days")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private func weeklyBar(day: String, count: Int) -> some View {
        VStack(spacing: 8) {
            Spacer()

            RoundedRectangle(cornerRadius: 6)
                .fill(accent.opacity(count > 0 ? 0.85 : 0.2))
                .frame(height: max(
                    12,
                    95 * CGFloat(count) / CGFloat(weeklyMaximum)
                ))

            Text(day)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func dayLabel(_ index: Int) -> String {
        let calendar = Calendar.current
        let date = calendar.date(
            byAdding: .day,
            value: -(6 - index),
            to: Date()
        ) ?? Date()

        return date.formatted(.dateTime.weekday(.narrow))
    }

    private var motivationCard: some View {
        HStack(spacing: 14) {
            Image(systemName: "flame.fill")
                .font(.largeTitle)
                .foregroundStyle(.orange)

            VStack(alignment: .leading, spacing: 4) {
                Text("Keep it going!")
                    .font(.headline)

                Text(wellness.encouragement)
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
