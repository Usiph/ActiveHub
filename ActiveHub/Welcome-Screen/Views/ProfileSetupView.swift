//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//


import SwiftUI

// Profile setup: collects the details used to work out the daily targets.
struct ProfileSetupView: View {
    @Environment(AuthViewModel.self) private var auth
    @State private var form: ProfileFormModel
    @State private var isLoading = false
    @State private var errorMessage: String?

    init(user: AppUser?) {
        _form = State(initialValue: ProfileFormModel(user: user))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Tell us about you")
                        .font(.title.bold())
                        .foregroundStyle(Theme.textPrimary)

                    Text("We use this to work out your daily calorie and macro targets.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)


                    ProfileFormFields(form: form)

                    if let errorMessage {
                        ErrorBanner(message: errorMessage)
                    }

                    Button {
                        Task { await next() }
                    } label: {
                        if isLoading {
                            ProgressView().tint(Theme.textInverse)
                        } else {
                            Text("Next")
                        }
                    }
                    .buttonStyle(.main)
                    .disabled(isLoading)
                }
                .padding(Theme.screenPadding)
                .formWidth()
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.bgScreen)
            .navigationTitle("Profile setup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        auth.wantsToReviewConsent = true   // back to Consent
                    } label: {
                        Label("Back", systemImage: "chevron.left")
                    }
                }
            }
        }
    }

    private func next() async {
        guard var user = auth.appUser else { return }
        errorMessage = nil
        guard form.validate(includesDOB: true) else { return }

        isLoading = true
        defer { isLoading = false }

        do {
            // A new photo goes to Cloudinary first, and only its link is saved
            if let image = form.selectedImage {
                user.photoURL = try await CloudinaryManager.shared.uploadImage(image)
            }
            form.apply(to: &user, includesDOB: true)

            // The first targets come from the formula. The next screen lets the member edit them.
            let targets = TargetCalculator.calculate(age: user.age, heightCm: user.heightCm,
                                                     weightKg: user.weightKg, goal: user.goal,
                                                     activity: user.activityLevel)
            user.calorieTarget = targets.calories
            user.proteinTarget = targets.protein
            user.carbsTarget = targets.carbs
            user.fatTarget = targets.fat
            user.profileCompleted = true
            user.targetsConfirmed = false

            try await auth.save(user)
            auth.wantsToEditProfile = false   // RootView opens Daily targets
        } catch let error as CloudinaryError {
            errorMessage = error.errorDescription
        } catch {
            errorMessage = "We could not save your profile. Check your connection and try again"
        }
    }
}

#Preview {
    ProfileSetupView(user: SampleData.member)
        .environment(AuthViewModel())
}
