//
//  FoodSearchView.swift
//  ActiveHub
//
//  Feature 4: browse the food list, with local dishes (Figma: FoodSearch, FoodDetails_LocalDish,
//  FoodDataUnavailable). Tap a food to see its details, tap + to log one portion.
//

import SwiftUI

struct FoodSearchView: View {
    let viewModel: NutritionViewModel
    let meal: MealType
    let onFinish: () -> Void

    @State private var searchText = ""
    @State private var filter = FoodFilter.all

    var body: some View {
        Group {
            if viewModel.libraryFailed {
                FoodDataUnavailableContent(viewModel: viewModel, meal: meal, onFinish: onFinish)
            } else {
                searchContent
            }
        }
        .background(Theme.bgScreen)
        .navigationTitle("Food Search")
        .navigationBarTitleDisplayMode(.inline)
        .nutritionAlert(viewModel)
        .task { await viewModel.loadLibrary() }
    }

    private var searchContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(Theme.textSecondary)
                        .accessibilityHidden(true)
                    TextField("Search foods", text: $searchText)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .foregroundStyle(Theme.textPrimary)
                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(Theme.textSecondary)
                                .frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Clear search")
                    }
                }
                .padding(.leading, 14)
                .frame(minHeight: 48)
                .background(Theme.bgCard, in: .rect(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border))

                filterChips

                let results = viewModel.results(matching: searchText, filter: filter)

                if viewModel.isLoadingLibrary && !viewModel.libraryLoaded {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(.top, 24)
                } else if results.isEmpty {
                    Text("No foods match “\(searchText.trimmingCharacters(in: .whitespaces))”.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .cardStyle()
                }

                ForEach(results) { item in
                    resultRow(item)
                }

                notListedCard
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.bottom, 24)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
    }

    // All  Local dishes  Packaged  Fruit and veg
    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(FoodFilter.allCases) { option in
                    let selected = filter == option
                    Button {
                        filter = option
                    } label: {
                        Text(option.rawValue)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(selected ? Theme.brandOnTint : Theme.textSecondary)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 36)
                            .background(selected ? Theme.brandTint : Theme.bgCard, in: .capsule)
                            .overlay(Capsule().stroke(selected ? Color.clear : Theme.border))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
    }

    // Chicken machboos
    // 1 plate · 620 kcal                  [+]
    private func resultRow(_ item: FoodItem) -> some View {
        HStack(spacing: 8) {
            NavigationLink {
                FoodDetailsView(viewModel: viewModel, item: item, initialMeal: meal, onFinish: onFinish)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .multilineTextAlignment(.leading)
                    Text(item.summary)
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)

            Button {
                Task {
                    if await viewModel.log(item, meal: meal) { onFinish() }
                }
            } label: {
                Image(systemName: "plus")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Theme.brandPrimary)
                    .frame(width: 28, height: 28)
                    .background(Theme.brandTint, in: .circle)
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .accessibilityLabel("Log \(item.name) to \(meal.title)")
            .accessibilityHint("Adds one \(item.portion)")
        }
        .padding(.leading, 14)
        .padding(.trailing, 6)
        .padding(.vertical, 4)
        .background(Theme.bgCard, in: .rect(cornerRadius: 16))
        .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
    }

    private var notListedCard: some View {
        VStack(spacing: 10) {
            Text("Not listed? Add it with Manual entry.")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
            NavigationLink {
                ManualEntryView(viewModel: viewModel, mode: .log(meal), onFinish: onFinish)
            } label: {
                Text("Enter manually")
            }
            .buttonStyle(.outline)

            NavigationLink {
                FoodDataUnavailableView(viewModel: viewModel, meal: meal, onFinish: onFinish)
            } label: {
                Text("Lookup unavailable? Use Manual entry or My foods.")
                    .font(.footnote)
                    .foregroundStyle(Theme.brandPrimary)
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 44)
            }
        }
        .padding(.top, 8)
    }
}

// MARK: - Food details

// A food from the list: pick the portion and the meal, then add it (Figma: FoodDetails_LocalDish)
struct FoodDetailsView: View {
    let viewModel: NutritionViewModel
    let item: FoodItem
    let onFinish: () -> Void

    @State private var meal: MealType
    @State private var servings = 1.0
    @State private var isSaving = false

    init(viewModel: NutritionViewModel, item: FoodItem, initialMeal: MealType, onFinish: @escaping () -> Void) {
        self.viewModel = viewModel
        self.item = item
        self.onFinish = onFinish
        _meal = State(initialValue: initialMeal)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    SectionCaption(item.isLocalDish ? "Dish" : "Food")
                    Text(item.name)
                        .font(.title2.bold())
                        .foregroundStyle(Theme.textPrimary)
                    Text(item.category)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.brandOnTint)
                        .padding(.horizontal, 10)
                        .frame(minHeight: 26)
                        .background(Theme.brandTint, in: .capsule)
                    Text("Per \(item.portion)")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.top, 2)
                }

                HStack(spacing: 10) {
                    statCard("Calories", value: "\(item.calories)", unit: "kcal")
                    statCard("Protein", value: NutritionFormat.servings(item.protein), unit: "g")
                    statCard("Carbs", value: NutritionFormat.servings(item.carbs), unit: "g")
                }

                VStack(alignment: .leading, spacing: 6) {
                    SectionCaption("Portion")
                    Stepper(value: $servings, in: 0.5...10, step: 0.5) {
                        Text(servings == 1 ? item.portion
                                           : "\(NutritionFormat.servings(servings)) × \(item.portion)")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Theme.bgCard, in: .rect(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border))
                    .accessibilityValue("\(NutritionFormat.servings(servings)) servings")
                }

                VStack(alignment: .leading, spacing: 6) {
                    SectionCaption("Meal")
                    MealChips(selection: $meal)
                }

                Text("Nutrition information per serving")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)

                Button(isSaving ? "Saving..." : "Add to log") {
                    isSaving = true
                    Task {
                        let saved = await viewModel.log(item, servings: servings, meal: meal)
                        isSaving = false
                        if saved { onFinish() }
                    }
                }
                .buttonStyle(.main)
                .disabled(isSaving)
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.bottom, 24)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bgScreen)
        .navigationTitle("Food details")
        .navigationBarTitleDisplayMode(.inline)
        .nutritionAlert(viewModel)
    }

    private func statCard(_ title: String, value: String, unit: String) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
            Text(value)
                .font(.title3.bold())
                .foregroundStyle(Theme.textPrimary)
            Text(unit)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(Theme.bgCard, in: .rect(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Food data unavailable

// "Food list unavailable": shown when the food list could not be loaded (Figma: FoodDataUnavailable)
struct FoodDataUnavailableContent: View {
    let viewModel: NutritionViewModel
    let meal: MealType
    let onFinish: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Image(systemName: "icloud.slash")
                    .font(.largeTitle)
                    .foregroundStyle(Theme.brandPrimary)
                    .frame(width: 80, height: 80)
                    .background(Theme.brandTint, in: .circle)
                    .padding(.top, 24)
                    .accessibilityHidden(true)

                VStack(spacing: 6) {
                    Text("Food list unavailable")
                        .font(.title3.bold())
                        .foregroundStyle(Theme.textPrimary)
                    Text("We couldn’t load food information. Try again or enter the meal yourself.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                }

                Button(viewModel.isLoadingLibrary ? "Trying..." : "Try again") {
                    Task { await viewModel.loadLibrary(force: true) }
                }
                .buttonStyle(.main)
                .disabled(viewModel.isLoadingLibrary)

                NavigationLink {
                    ManualEntryView(viewModel: viewModel, mode: .log(meal), onFinish: onFinish)
                } label: {
                    Text("Enter manually")
                }
                .buttonStyle(.outline)

                NavigationLink {
                    MyFoodsView(viewModel: viewModel, meal: meal, onFinish: onFinish)
                } label: {
                    Text("My foods")
                }
                .buttonStyle(.outline)
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.bottom, 24)
            .frame(maxWidth: 500)
            .frame(maxWidth: .infinity)
        }
    }
}

// The same content as its own screen, opened from the "Lookup unavailable?" link on Food Search
struct FoodDataUnavailableView: View {
    let viewModel: NutritionViewModel
    let meal: MealType
    let onFinish: () -> Void

    var body: some View {
        FoodDataUnavailableContent(viewModel: viewModel, meal: meal, onFinish: onFinish)
            .background(Theme.bgScreen)
            .navigationTitle("Food Data Unavailable")
            .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        FoodSearchView(viewModel: .preview, meal: .lunch) {}
    }
    .tint(Theme.accent)
}

#Preview("Unavailable") {
    NavigationStack {
        FoodDataUnavailableView(viewModel: .preview, meal: .lunch) {}
    }
    .tint(Theme.accent)
}
