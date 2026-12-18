//
//  DailyTargetView.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import SwiftUI

// Daily targets: the calories and macros worked out from the profile.
// Tap a number to change it. A small popup asks for the new value, one number at a time.
//
// isSetup = true: the last step of set-up, with a Back and a Finish button.
// isSetup = false: opened from Profile, and every change is saved at once.
struct DailyTargetsView: View {
    @Environment(AuthViewModel.self) private var auth
    var isSetup = true

    // The four numbers that can be changed
    private enum Target: String {
        case calories, protein, carbs, fat

        var title: String {
            switch self {
            case .calories: return "Calories"
            case .protein: return "Protein"
            case .carbs: return "Carbs"
            case .fat: return "Fat"
            }
        }
        var unit: String { self == .calories ? "kcal" : "g" }
        var hint: String {
            self == .calories ? "Protein, carbs and fat change to match."
                              : "Calories change to match your macros."
        }
    }

    @State private var calories = 0
    @State private var protein = 0
    @State private var carbs = 0
    @State private var fat = 0

    @State private var editing: Target = .calories
    @State private var showEditor = false
    @State private var input = ""

    @State private var errorMessage: String?
    @State private var isLoading = false

    var body: some View {
        if isSetup {
            NavigationStack { content }
        } else {
            content
        }
    }

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if isSetup {
                    Text("Your daily targets")
                        .font(.title.bold())
                        .foregroundStyle(Theme.textPrimary)
                }

                // Method note
                Label("Worked out with the Mifflin-St Jeor formula from your age, height, weight, goal and activity level. Tap a number to change it.",
                      systemImage: "info.circle")
                    .font(.footnote)
                    .foregroundStyle(Theme.brandOnTint)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.brandTint, in: .rect(cornerRadius: 12))

                HStack(spacing: 12) {
                    tile(.calories, value: calories, icon: "flame.fill")
                    tile(.protein, value: protein, icon: "bolt.fill")
                }
                HStack(spacing: 12) {
                    tile(.carbs, value: carbs, icon: "leaf.fill")
                    tile(.fat, value: fat, icon: "drop.fill")
                }

                if let errorMessage {
                    ErrorBanner(message: errorMessage)
                }

                // Goes back to the numbers worked out by the formula
                Button("Reset to default") {
                    resetToDefault()
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.brandPrimary)
                .frame(maxWidth: .infinity, minHeight: 44)

                if isSetup {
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
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .navigationTitle("Daily targets")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isSetup {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        auth.wantsToEditProfile = true   // back to Profile setup
                    } label: {
                        Label("Back", systemImage: "chevron.left")
                    }
                }
            }
        }
        // The popup that changes one number
        .alert("Change \(editing.title.lowercased())", isPresented: $showEditor) {
            TextField(editing.unit, text: $input)
                .keyboardType(.numberPad)
            Button("Save") { saveEdit() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(editing.hint)
        }
        .onAppear(perform: load)
    }

    // A tile that shows one number. Tapping it opens the popup.
    private func tile(_ target: Target, value: Int, icon: String) -> some View {
        Button {
            input = String(value)
            editing = target
            showEditor = true
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Label(target.title, systemImage: icon)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                Text("\(value)")
                    .font(.title.bold())
                    .foregroundStyle(Theme.textPrimary)
                Text(target.unit)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()
        }
        .buttonStyle(.plain)
    }

    private func load() {
        guard let user = auth.appUser else { return }
        calories = user.calorieTarget
        protein = user.proteinTarget
        carbs = user.carbsTarget
        fat = user.fatTarget
    }

    // Applies the number typed in the popup, and keeps calories and macros matching
    private func saveEdit() {
        errorMessage = nil
        guard let value = Int(input.trimmingCharacters(in: .whitespaces)), value >= 0 else {
            errorMessage = "Enter a whole number"
            return
        }

        var newCalories = calories
        var newProtein = protein
        var newCarbs = carbs
        var newFat = fat

        switch editing {
        case .calories:
            guard (1200...5000).contains(value) else {
                errorMessage = "Calories must be between 1,200 and 5,000"
                return
            }
            // The macros keep the same share of the new calories
            let scale = Double(value) / Double(max(calories, 1))
            newProtein = Int((Double(protein) * scale).rounded())
            newCarbs = Int((Double(carbs) * scale).rounded())
            newFat = Int((Double(fat) * scale).rounded())
            newCalories = value
        case .protein, .carbs, .fat:
            guard value <= 600 else {
                errorMessage = "\(editing.title) must be 600 g or less"
                return
            }
            if editing == .protein { newProtein = value }
            if editing == .carbs { newCarbs = value }
            if editing == .fat { newFat = value }
            // Calories are the sum of the macros: 4 per g of protein and carbs, 9 per g of fat
            newCalories = newProtein * 4 + newCarbs * 4 + newFat * 9
            guard (1200...5000).contains(newCalories) else {
                errorMessage = "That makes \(newCalories) kcal. Calories must be between 1,200 and 5,000"
                return
            }
        }

        calories = newCalories
        protein = newProtein
        carbs = newCarbs
        fat = newFat

        // Opened from Profile: save each change straight away
        if !isSetup {
            Task { await save() }
        }
    }

    // Puts back the targets worked out from the profile, and drops any number the person changed
    private func resetToDefault() {
        guard let user = auth.appUser else { return }
        let targets = TargetCalculator.calculate(age: user.age, heightCm: user.heightCm,
                                                 weightKg: user.weightKg, goal: user.goal,
                                                 activity: user.activityLevel)
        calories = targets.calories
        protein = targets.protein
        carbs = targets.carbs
        fat = targets.fat
        errorMessage = nil

        // Opened from Profile: save it straight away, like every other change there
        if !isSetup {
            Task { await save() }
        }
    }

    private func save() async {
        guard var user = auth.appUser else { return }
        user.calorieTarget = calories
        user.proteinTarget = protein
        user.carbsTarget = carbs
        user.fatTarget = fat
        user.targetsConfirmed = true
        do {
            try await auth.save(user)
        } catch {
            errorMessage = "We could not save your targets. Try again"
        }
    }

    private func finish() async {
        errorMessage = Validators.targets(calories: calories, protein: protein, carbs: carbs, fat: fat)
        guard errorMessage == nil else { return }

        isLoading = true
        defer { isLoading = false }
        await save()   // RootView opens the Dashboard
    }
}

#Preview {
    DailyTargetsView()
        .environment(AuthViewModel())
}
