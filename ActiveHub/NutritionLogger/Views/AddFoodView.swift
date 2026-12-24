//
//  AddFoodView.swift
//  ActiveHub
//
//  Feature 4: choose a meal and how to log the food (Figma: AddFood).
//  The "Scan barcode" option is not part of this version. It goes at the top of the list below.
//

import SwiftUI

struct AddFoodView: View {
    let viewModel: NutritionViewModel
    let initialMeal: MealType
    // closes the whole add-food flow and goes back to the screen that opened it
    let onFinish: () -> Void

    @State private var meal: MealType

    init(viewModel: NutritionViewModel, initialMeal: MealType, onFinish: @escaping () -> Void) {
        self.viewModel = viewModel
        self.initialMeal = initialMeal
        self.onFinish = onFinish
        _meal = State(initialValue: initialMeal)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SectionCaption("Add to a meal")
                MealChips(selection: $meal)

                Text("How would you like to log it?")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                    .padding(.top, 8)

                // Feature 4, later: a "Scan barcode" row goes here (Figma: ScanBarcode).

                NavigationLink {
                    ManualEntryView(viewModel: viewModel, mode: .log(meal), onFinish: onFinish)
                } label: {
                    optionRow(icon: "plus", title: "Enter food manually", detail: "Add a homemade meal")
                }

                NavigationLink {
                    MyFoodsView(viewModel: viewModel, meal: meal, onFinish: onFinish)
                } label: {
                    optionRow(icon: "heart", title: "My foods", detail: "Choose something you saved")
                }

                NavigationLink {
                    FoodSearchView(viewModel: viewModel, meal: meal, onFinish: onFinish)
                } label: {
                    optionRow(icon: "magnifyingglass", title: "Search food list", detail: "Browse local dishes and foods")
                }
            }
            .buttonStyle(.plain)
            .padding(.horizontal, Theme.screenPadding)
            .padding(.bottom, 24)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bgScreen)
        .navigationTitle("Add food")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func optionRow(icon: String, title: String, detail: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundStyle(Theme.brandPrimary)
                .frame(width: 44, height: 44)
                .background(Theme.brandTint, in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
        }
        .cardStyle()
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        AddFoodView(viewModel: .preview, initialMeal: .breakfast) {}
    }
    .tint(Theme.accent)
}
