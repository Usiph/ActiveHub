//
//  EditProfileView.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI

// Edit profile change the details given at setup.
// Changing weight, height, activity or goal offers to recalculate the daily targets.
struct EditProfileView: View {
    @Environment(AuthViewModel.self) private var auth
    @Environment(\.dismiss) private var dismiss

    @State private var form: ProfileFormModel
    @State private var recalculate = true
    @State private var isLoading = false
    @State private var errorMessage: String?

    init() {
        _form = State(initialValue: ProfileFormModel())
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                ProfileFormFields(form: form, showsDOB: false)

                if affectsTargets {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("This change affects your daily targets.", systemImage: "info.circle")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.brandOnTint)
                        Toggle("Recalculate my daily targets", isOn: $recalculate)
                            .tint(Theme.brandAccent)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textPrimary)
                    }
                    .padding(12)
                    .background(Theme.brandTint, in: .rect(cornerRadius: 12))
                }

                if let errorMessage {
                    ErrorBanner(message: errorMessage)
                }

                Button {
                    Task { await save() }
                } label: {
                    if isLoading {
                        ProgressView().tint(Theme.textInverse)
                    } else {
                        Text("Save changes")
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
        .navigationTitle("Edit profile")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            // Fill the form with what is saved
            form = ProfileFormModel(user: auth.appUser)
        }
    }

    // True when height, weight, goal or activity differ from what is saved (only reads, changes nothing)
    private var affectsTargets: Bool {
        guard let user = auth.appUser else { return false }
        return form.bodyChanged(from: user)
            || form.goal != user.goal
            || form.activityLevel != user.activityLevel
    }

    private func save() async {
        guard var user = auth.appUser else { return }
        errorMessage = nil
        guard form.validate(includesDOB: false) else { return }

        isLoading = true
        defer { isLoading = false }

        do {
            let shouldRecalculate = affectsTargets && recalculate
            form.apply(to: &user, includesDOB: false)

            if shouldRecalculate {
                let targets = TargetCalculator.calculate(age: user.age, heightCm: user.heightCm,
                                                         weightKg: user.weightKg, goal: user.goal,
                                                         activity: user.activityLevel)
                user.calorieTarget = targets.calories
                user.proteinTarget = targets.protein
                user.carbsTarget = targets.carbs
                user.fatTarget = targets.fat
            }
            try await auth.save(user)
            dismiss()   // back to Profile
        } catch {
            errorMessage = "We could not save your changes. Try again"
        }
    }
}

#Preview {
    NavigationStack {
        EditProfileView()
    }
    .environment(AuthViewModel())
}
