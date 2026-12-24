//
//  ManualEntryView.swift
//  ActiveHub
//
//  Feature 4: type in a food yourself (Figma: ManualEntry). The same screen is used to edit a
//  food in a meal (Meal Details > Edit) and to create a food for My foods.
//

import SwiftUI

struct ManualEntryView: View {
    enum Mode {
        case log(MealType)          // add a new food to the diary
        case edit(FoodEntry)        // change a food that is already in a meal
        case createSaved(MealType)  // only save a food to My foods (from "Create new food")
    }

    let viewModel: NutritionViewModel
    let mode: Mode
    // closes the whole add-food flow. Not used when editing or creating a saved food
    var onFinish: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    @State private var draft: FoodDraft
    @State private var saveToMyFoods = false
    @State private var showErrors = false
    @State private var isSaving = false
    @State private var showDeleteSheet = false

    init(viewModel: NutritionViewModel, mode: Mode, onFinish: @escaping () -> Void = {}) {
        self.viewModel = viewModel
        self.mode = mode
        self.onFinish = onFinish
        switch mode {
        case .log(let meal), .createSaved(let meal):
            _draft = State(initialValue: FoodDraft(meal: meal))
        case .edit(let entry):
            _draft = State(initialValue: FoodDraft(entry: entry))
        }
    }

    private var isEditing: Bool {
        if case .edit = mode { return true }
        return false
    }

    private var isCreatingSaved: Bool {
        if case .createSaved = mode { return true }
        return false
    }

    private var errors: FoodDraft.Errors {
        showErrors ? draft.validate(requireServings: !isCreatingSaved) : FoodDraft.Errors()
    }

    private var title: String {
        switch mode {
        case .log: return "Manual entry"
        case .edit: return "Edit food"
        case .createSaved: return "Create new food"
        }
    }

    private var buttonTitle: String {
        if isSaving { return "Saving..." }
        switch mode {
        case .log: return "Add to log"
        case .edit: return "Save changes"
        case .createSaved: return "Save to My foods"
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(isEditing ? "Change the nutrition details for this food." : "Add nutrition details for your food.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)

                NutritionField(title: "Food name", text: $draft.name, prompt: "e.g. Chicken machboos",
                               error: errors.name)

                VStack(alignment: .leading, spacing: 6) {
                    SectionCaption("Meal")
                    MealChips(selection: $draft.meal)
                }

                if !isCreatingSaved {
                    NutritionField(title: "Servings", text: $draft.servings, prompt: "1",
                                   keyboard: .decimalPad, error: errors.servings)
                }

                NutritionField(title: "Portion size", text: $draft.portion, prompt: "1 bowl · 300 g",
                               error: errors.portion)

                NutritionField(title: "Calories", text: $draft.calories, prompt: "620", suffix: "kcal",
                               keyboard: .numberPad, error: errors.calories)

                SectionCaption("Macros per serving")
                    .padding(.top, 4)
                HStack(alignment: .top, spacing: 10) {
                    NutritionField(title: "Protein", text: $draft.protein, prompt: "38", suffix: "g",
                                   keyboard: .decimalPad, error: errors.protein)
                    NutritionField(title: "Carbs", text: $draft.carbs, prompt: "70", suffix: "g",
                                   keyboard: .decimalPad, error: errors.carbs)
                    NutritionField(title: "Fat", text: $draft.fat, prompt: "14", suffix: "g",
                                   keyboard: .decimalPad, error: errors.fat)
                }

                if case .log = mode {
                    Toggle("Save to My Foods", isOn: $saveToMyFoods)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .tint(Theme.brandAccent)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Theme.bgCard, in: .rect(cornerRadius: 12))
                }

                Text("Nutrition values are saved per serving.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)

                Button(buttonTitle) { save() }
                    .buttonStyle(.main)
                    .disabled(isSaving)

                if case .edit = mode {
                    Button("Delete item", role: .destructive) { showDeleteSheet = true }
                        .font(.headline)
                        .foregroundStyle(Theme.dangerText)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.bottom, 24)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.bgScreen)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .nutritionAlert(viewModel)
        .sheet(isPresented: $showDeleteSheet) {
            if case .edit(let entry) = mode {
                ConfirmRemovalSheet(title: "Remove this meal item?",
                                    message: "This item will be removed from the meal and the day’s nutrition totals will update.",
                                    itemTitle: entry.name, itemSubtitle: "\(entry.meal.title) · \(entry.totalCalories) kcal",
                                    keepTitle: "Keep item", deleteTitle: "Delete item") {
                    Task {
                        await viewModel.delete(entry)
                        dismiss()
                    }
                }
            }
        }
    }

    private func save() {
        showErrors = true
        guard draft.validate(requireServings: !isCreatingSaved).isEmpty else { return }
        isSaving = true
        Task {
            let saved: Bool
            switch mode {
            case .log:
                saved = await viewModel.log(draft, saveToMyFoods: saveToMyFoods)
            case .edit(let entry):
                saved = await viewModel.update(entry, with: draft)
            case .createSaved:
                saved = await viewModel.saveFood(draft)
            }
            isSaving = false
            guard saved else { return }
            switch mode {
            case .log: onFinish()
            case .edit, .createSaved: dismiss()
            }
        }
    }
}

#Preview {
    NavigationStack {
        ManualEntryView(viewModel: .preview, mode: .log(.lunch))
    }
    .tint(Theme.accent)
}
