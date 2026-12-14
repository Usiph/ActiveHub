//
//  DailyTargetView.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI

// Daily targets: the calories and macros worked out from the profile.
// The member can accept them or change them.
struct DailyTargetsView: View {
    @Environment(AuthViewModel.self) private var auth

    @State private var calories = 0
    @State private var protein = 0
    @State private var carbs = 0
    @State private var fat = 0
    @State private var isEditing = false
    @State private var errorMessage: String?
    @State private var isLoading = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Your daily targets")
                        .font(.title.bold())
                        .foregroundStyle(Theme.textPrimary)

                    // Method note
                    Label("Worked out with the Mifflin-St Jeor formula from your age, height, weight, goal and activity level.",
                          systemImage: "info.circle")
                        .font(.footnote)
                        .foregroundStyle(Theme.brandOnTint)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.brandTint, in: .rect(cornerRadius: 12))

                    HStack(spacing: 12) {
                        tile("Calories", value: $calories, unit: "kcal", icon: "flame.fill")
                        tile("Protein", value: $protein, unit: "g", icon: "bolt.fill")
                    }
                    HStack(spacing: 12) {
                        tile("Carbs", value: $carbs, unit: "g", icon: "leaf.fill")
                        tile("Fat", value: $fat, unit: "g", icon: "drop.fill")
                    }

                    if let errorMessage {
                        ErrorBanner(message: errorMessage)
                    }

                    if isEditing {
                        Button("Recalculate") {
                            recalculate()
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.brandPrimary)
                        .frame(maxWidth: .infinity)
                    } else {
                        Button("Edit targets") {
                            isEditing = true
                        }
                        .buttonStyle(.outline)
                    }

                    Button {
                        Task { await finish() }
                    } label: {
                        if isLoading {
                            ProgressView().tint(Theme.textInverse)
                        } else {
                            Text("Finish")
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
            .navigationTitle("Daily targets")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        auth.wantsToEditProfile = true   // back to Profile setup
                    } label: {
                        Label("Back", systemImage: "chevron.left")
                    }
                }
            }
            .onAppear(perform: load)
        }
    }

    // A tile that shows the number, or a number box while editing
    private func tile(_ title: String, value: Binding<Int>, unit: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: icon)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)

            if isEditing {
                TextField(title, value: value, format: .number)
                    .keyboardType(.numberPad)
                    .font(.title2.bold())
                    .foregroundStyle(Theme.textPrimary)
                    .padding(8)
                    .background(Theme.bgScreen, in: .rect(cornerRadius: 8))
            } else {
                Text("\(value.wrappedValue)")
                    .font(.title.bold())
                    .foregroundStyle(Theme.textPrimary)
            }
            Text(unit)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
        }
        .cardStyle()
    }

    private func load() {
        guard let user = auth.appUser else { return }
        calories = user.calorieTarget
        protein = user.proteinTarget
        carbs = user.carbsTarget
        fat = user.fatTarget
    }

    // Goes back to the numbers worked out by the formula
    private func recalculate() {
        guard let user = auth.appUser else { return }
        let targets = TargetCalculator.calculate(age: user.age, heightCm: user.heightCm,
                                                 weightKg: user.weightKg, goal: user.goal,
                                                 activity: user.activityLevel)
        calories = targets.calories
        protein = targets.protein
        carbs = targets.carbs
        fat = targets.fat
        errorMessage = nil
    }

    private func finish() async {
        guard var user = auth.appUser else { return }
        errorMessage = Validators.targets(calories: calories, protein: protein, carbs: carbs, fat: fat)
        guard errorMessage == nil else { return }

        isLoading = true
        defer { isLoading = false }

        user.calorieTarget = calories
        user.proteinTarget = protein
        user.carbsTarget = carbs
        user.fatTarget = fat
        user.targetsConfirmed = true
        do {
            try await auth.save(user)   // RootView opens the Dashboard
        } catch {
            errorMessage = "We could not save your targets. Try again"
        }
    }
}

#Preview {
    DailyTargetsView()
        .environment(AuthViewModel())
}
