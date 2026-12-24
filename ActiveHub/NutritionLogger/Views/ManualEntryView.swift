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
        case .log: return "Add to \(draft.meal.title)"
        case .edit: return "Save changes"
        case .createSaved: return "Save to My foods"
        }
    }

    private var liveTotalCalories: Int? {
        guard let cal = draft.caloriesValue, cal >= 0 else { return nil }
        let mult = isCreatingSaved ? 1.0 : max(0, draft.servingsValue ?? 1.0)
        return Int((Double(cal) * mult).rounded())
    }

    private var liveMultiplier: Double {
        isCreatingSaved ? 1.0 : max(0, draft.servingsValue ?? 1.0)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(isEditing
                     ? "Update the details below. Values are per serving."
                     : "Enter calories and optional macros per serving.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)

                NutritionField(title: "Food name", text: $draft.name, prompt: "e.g. Chicken machboos",
                               error: errors.name)

                VStack(alignment: .leading, spacing: 6) {
                    SectionCaption("Meal")
                    MealChips(selection: $draft.meal)
                }

                if !isCreatingSaved {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .top, spacing: 10) {
                            NutritionField(title: "Servings", text: $draft.servings, prompt: "1",
                                           keyboard: .decimalPad, error: errors.servings)
                            NutritionField(title: "Portion size", text: $draft.portion, prompt: "1 bowl · 300 g",
                                           error: errors.portion)
                        }
                        VStack(spacing: 12) {
                            NutritionField(title: "Servings", text: $draft.servings, prompt: "1",
                                           keyboard: .decimalPad, error: errors.servings)
                            NutritionField(title: "Portion size", text: $draft.portion, prompt: "1 bowl · 300 g",
                                           error: errors.portion)
                        }
                    }
                } else {
                    NutritionField(title: "Portion size", text: $draft.portion, prompt: "1 bowl · 300 g",
                                   error: errors.portion)
                }

                NutritionField(title: "Calories per serving", text: $draft.calories, prompt: "620", suffix: "kcal",
                               keyboard: .numberPad, error: errors.calories)

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        SectionCaption("Macros per serving")
                        Spacer()
                        Text("Optional")
                            .font(.caption2)
                            .foregroundStyle(Theme.textSecondary)
                    }

                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .top, spacing: 10) {
                            macroFields
                        }
                        VStack(spacing: 10) {
                            macroFields
                        }
                    }
                }

                if let total = liveTotalCalories {
                    liveTotalCard(totalCalories: total)
                        .transition(.opacity.combined(with: .scale(scale: 0.98)))
                }

                if case .log = mode {
                    Toggle(isOn: $saveToMyFoods) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Save to My foods")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text("Re-log this meal in one tap later")
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                    .tint(Theme.brandAccent)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Theme.bgCard, in: .rect(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border.opacity(0.6)))
                }

                if case .edit = mode {
                    Button(role: .destructive) {
                        showDeleteSheet = true
                    } label: {
                        Label("Delete item", systemImage: "trash")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.dangerText)
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .background(Theme.dangerBg, in: .rect(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 4)
                }
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.top, 8)
            .padding(.bottom, 24)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
            .animation(.easeInOut(duration: 0.2), value: showErrors)
            .animation(.easeInOut(duration: 0.2), value: liveTotalCalories != nil)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 0) {
                Divider().overlay(Theme.border.opacity(0.6))
                Button {
                    dismissKeyboard()
                    save()
                } label: {
                    HStack(spacing: 8) {
                        if isSaving {
                            ProgressView()
                                .controlSize(.small)
                                .tint(Theme.textInverse)
                        }
                        Text(buttonTitle)
                    }
                }
                .buttonStyle(.main)
                .disabled(isSaving)
                .padding(.horizontal, Theme.screenPadding)
                .padding(.vertical, 12)
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.bgScreen)
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { dismissKeyboard() }
                    .fontWeight(.semibold)
            }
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

    @ViewBuilder
    private var macroFields: some View {
        NutritionField(title: "Protein", text: $draft.protein, prompt: "0", suffix: "g",
                       keyboard: .decimalPad, error: errors.protein)
        NutritionField(title: "Carbs", text: $draft.carbs, prompt: "0", suffix: "g",
                       keyboard: .decimalPad, error: errors.carbs)
        NutritionField(title: "Fat", text: $draft.fat, prompt: "0", suffix: "g",
                       keyboard: .decimalPad, error: errors.fat)
    }

    private func liveTotalCard(totalCalories: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(isCreatingSaved ? "Per serving" : "Total to log")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.brandOnTint)
                Spacer()
                Text("\(totalCalories.formatted()) kcal")
                    .font(.subheadline.bold())
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .foregroundStyle(Theme.textPrimary)
            }
            MacroSummaryLine(
                protein: draft.proteinValue * liveMultiplier,
                carbs: draft.carbsValue * liveMultiplier,
                fat: draft.fatValue * liveMultiplier
            )
        }
        .padding(12)
        .background(Theme.brandTintSoft, in: .rect(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }

    private func dismissKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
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

