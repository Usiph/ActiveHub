//
//  HelpSupportView.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI

// Help and support: the privacy policy and the frequently asked questions.
struct HelpSupportView: View {
    private enum Page: String, CaseIterable {
        case faq = "FAQ"
        case policy = "Privacy policy"
    }

    @State private var page: Page = .faq

    // Change this to the team's real support email
    private let supportEmail = "support@activehub.example"

    private let questions: [(question: String, answer: String)] = [
        ("How are my daily targets worked out?",
         "We use the Mifflin-St Jeor formula with your age, height, weight, goal and activity level. You can edit them any time from your profile."),
        ("Who can see my activity?",
         "Nobody, unless you allow it. You choose whether friends and your coach can see your activity in Privacy and sharing."),
        ("How do I change my goal or weight?",
         "Open Profile, tap Edit profile and save. We will offer to recalculate your daily targets."),
        ("How do I become a coach?",
         "Sign up as a coach, fill in the application with your certificate details. An admin reviews it before you can start."),
        ("How do I delete my account?",
         "Open Settings and tap Delete account. This removes your account and all your data for good."),
        ("I forgot my password.",
         "On the log in screen tap Forgot password and enter your email. We will send you a link to choose a new one.")
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Picker("Page", selection: $page) {
                    ForEach(Page.allCases, id: \.self) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                .pickerStyle(.segmented)

                if page == .faq {
                    VStack(spacing: 0) {
                        ForEach(questions.indices, id: \.self) { index in
                            DisclosureGroup {
                                Text(questions[index].answer)
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.textSecondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.top, 6)
                            } label: {
                                Text(questions[index].question)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                    .multilineTextAlignment(.leading)
                            }
                            .tint(Theme.brandPrimary)
                            .padding(.vertical, 12)

                            if index < questions.count - 1 {
                                Divider()
                            }
                        }
                    }
                    .cardStyle()
                } else {
                    policy
                }

                // Contact card
                VStack(alignment: .leading, spacing: 6) {
                    Label("Still need help?", systemImage: "envelope")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Text("Email us and we will get back to you.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                    Text(supportEmail)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.brandPrimary)
                        .textSelection(.enabled)
                }
                .cardStyle()
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .navigationTitle("Help and support")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var policy: some View {
        VStack(alignment: .leading, spacing: 12) {
            policySection("What we store",
                          "Your account details, your profile, your daily targets and the workouts, meals, water and weight you log.")
            policySection("How we use it",
                          "Only to show your progress, work out your targets and run the features you use. We do not sell your data.")
            policySection("Sharing",
                          "Your activity is private. It is shared with friends or a coach only when you switch sharing on, and you can switch it off at any time.")
            policySection("Your control",
                          "You can edit your profile or delete your account in the app. Deleting removes all of your data.")
        }
        .cardStyle()
    }

    private func policySection(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
        }
    }
}

#Preview {
    NavigationStack {
        HelpSupportView()
    }
}
