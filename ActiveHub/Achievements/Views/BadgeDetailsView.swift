//
//  BadgeDetailsView.swift
//  ActiveHub
//
//  Created by BP-36-215-01 on 24/12/2026.
//

import SwiftUI

struct BadgeDetailsView: View {
    @Environment(AuthViewModel.self) private var auth
    @State private var model: AchievementsViewModel
    @State private var showShare = false
    @State private var didShare = false

    let badge: Badge

    // The view model is main actor-isolated, so it's created inside the
    // init body rather than as a default argument expression.
    init(badge: Badge, model: AchievementsViewModel? = nil) {
        self.badge = badge
        _model = State(initialValue: model ?? AchievementsViewModel())
    }

    private var earnedDate: Date? { model.result.earnedDate(badge) }
    private var isEarned: Bool { earnedDate != nil }
    private var canShare: Bool { auth.appUser?.shareWithFriends ?? false }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                header

                if !badge.why.isEmpty {
                    whyCard
                }

                if let date = earnedDate {
                    earnedBanner(date)
                } else {
                    progressCard
                }

                if isEarned, let next = model.result.nextBadge {
                    nextBadgeCard(next)
                }

                if didShare {
                    SuccessBanner(message: "Your badge was posted to the community.")
                }

                if isEarned {
                    shareSection
                }
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .navigationTitle("Badge details")
        .navigationBarTitleDisplayMode(.inline)
        .task { model.start() }
        .sheet(isPresented: $showShare) {
            ShareBadgeView(badge: badge) {
                didShare = true
            }
        }
    }

    // Icon, name and the requirement
    private var header: some View {
        VStack(spacing: 10) {
            Image(systemName: isEarned ? badge.icon : "lock.fill")
                .font(.system(size: 40))
                .foregroundStyle(isEarned ? Theme.brandPrimary : Theme.textSecondary)
                .frame(width: 88, height: 88)
                .background(isEarned ? Theme.brandTint : Theme.border.opacity(0.4), in: Circle())

            Text(badge.name)
                .font(.title2.bold())
                .foregroundStyle(Theme.textPrimary)

            Text(badge.requirement)
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .cardStyle()
        .accessibilityElement(children: .combine)
    }

    // Why the badge is worth earning
    private var whyCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Why it matters")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            Text(badge.why)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
        .accessibilityElement(children: .combine)
    }

    private func earnedBanner(_ date: Date) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.seal.fill")
            VStack(alignment: .leading, spacing: 2) {
                Text("Earned on \(date.achievementDay)")
                    .font(.subheadline.weight(.semibold))
                Text("+\(badge.points) points")
                    .font(.footnote)
            }
            Spacer()
        }
        .foregroundStyle(Theme.successText)
        .padding(14)
        .background(Theme.successBg, in: .rect(cornerRadius: Theme.cornerRadius))
        .accessibilityElement(children: .combine)
    }

    // How far the member is from a locked badge
    private var progressCard: some View {
        let progress = model.result.progress(for: badge)

        return VStack(alignment: .leading, spacing: 10) {
            Text("Your progress")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            ProgressBar(value: progress.fraction)
            Text("\(progress.text). Earn it for +\(badge.points) points.")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
        .accessibilityElement(children: .combine)
    }

    // For an earned badge: the badge to aim for next
    private func nextBadgeCard(_ next: Badge) -> some View {
        let progress = model.result.progress(for: next)

        return NavigationLink {
            BadgeDetailsView(badge: next).hidesTabBar()
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                Text("Next badge")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                HStack(spacing: 12) {
                    Image(systemName: next.icon)
                        .foregroundStyle(Theme.brandPrimary)
                        .frame(width: 44, height: 44)
                        .background(Theme.brandTint, in: Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text(next.name)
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

    // Sharing needs "Share activity with friends" to be on
    private var shareSection: some View {
        VStack(spacing: 8) {
            Button {
                showShare = true
            } label: {
                Label("Share to community", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(.main)
            .disabled(!canShare)

            if !canShare {
                Text("Turn on Share activity with friends in Privacy and sharing to post your badges.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }
        }
    }
}
