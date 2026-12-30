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
    @State private var loggingItemID: String?
    @State private var skeletonPulse = false

    var body: some View {
        Group {
            if viewModel.libraryFailed {
                FoodDataUnavailableContent(viewModel: viewModel, meal: meal, onFinish: onFinish)
            } else {
                searchContent
            }
        }
        .background(Theme.bgScreen)
        .navigationTitle("Search foods")
        .navigationBarTitleDisplayMode(.inline)
        .nutritionAlert(viewModel)
        .task { await viewModel.loadLibrary() }
    }

    private var searchContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    Image(systemName: meal.icon)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.brandPrimary)
                    Text("Adding to \(meal.title)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.brandOnTint)
                    Spacer()
                    Text("Tap + for 1 serving")
                        .font(.caption2)
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Theme.brandTintSoft, in: .rect(cornerRadius: 10))

                NutritionSearchField(text: $searchText, prompt: "Search local dishes, fruits, snacks...")

                filterChips

                let results = viewModel.results(matching: searchText, filter: filter)

                if viewModel.isLoadingLibrary && !viewModel.libraryLoaded {
                    loadingSkeleton
                } else if results.isEmpty {
                    emptySearchCard
                } else {
                    HStack {
                        SectionCaption("\(results.count) \(results.count == 1 ? "result" : "results")")
                        Spacer()
                    }
                    .padding(.top, 2)

                    LazyVStack(spacing: 10) {
                        ForEach(results) { item in
                            resultRow(item)
                        }
                    }
                }

                notListedCard
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.top, 8)
            .padding(.bottom, 28)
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
                        withAnimation(.easeInOut(duration: 0.2)) {
                            filter = option
                        }
                    } label: {
                        Text(option.rawValue)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(selected ? Theme.brandOnTint : Theme.textSecondary)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 38)
                            .background(selected ? Theme.brandTint : Theme.bgCard, in: .capsule)
                            .overlay(Capsule().stroke(selected ? Theme.brandPrimary : Theme.border, lineWidth: selected ? 1.5 : 1))
                            .contentShape(.capsule)
                    }
                    .buttonStyle(.plain)
                    .sensoryFeedback(.selection, trigger: selected)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(.vertical, 2)
        }
    }

    private var loadingSkeleton: some View {
        VStack(spacing: 10) {
            ForEach(0..<4, id: \.self) { _ in
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Capsule()
                            .fill(Theme.border.opacity(0.5))
                            .frame(width: 150, height: 13)
                        Capsule()
                            .fill(Theme.border.opacity(0.35))
                            .frame(width: 110, height: 10)
                    }
                    Spacer()
                    Circle()
                        .fill(Theme.border.opacity(0.4))
                        .frame(width: 34, height: 34)
                }
                .padding(14)
                .background(Theme.bgCard, in: .rect(cornerRadius: 16))
            }
        }
        .opacity(skeletonPulse ? 0.55 : 1)
        .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: skeletonPulse)
        .onAppear { skeletonPulse = true }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Loading food list")
    }

    private var emptySearchCard: some View {
        VStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.title3)
                .foregroundStyle(Theme.brandPrimary)
                .frame(width: 48, height: 48)
                .background(Theme.brandTintSoft, in: .circle)
                .accessibilityHidden(true)

            Text("No matching foods")
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)

            Text(searchText.trimmingCharacters(in: .whitespaces).isEmpty
                 ? "No foods found in \(filter.rawValue)."
                 : "No foods match “\(searchText.trimmingCharacters(in: .whitespaces))”.")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)

            if filter != .all || !searchText.isEmpty {
                Button("Reset search & filter") {
                    searchText = ""
                    filter = .all
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.brandPrimary)
                .frame(minHeight: 40)
            }
        }
        .frame(maxWidth: .infinity)
        .cardStyle()
    }

    // Chicken machboos [Local dish]
    // 1 plate · 620 kcal   P 38g · C 60g · F 14g         [+]
    private func resultRow(_ item: FoodItem) -> some View {
        let isAdding = loggingItemID == item.id
        return HStack(spacing: 6) {
            NavigationLink {
                FoodDetailsView(viewModel: viewModel, item: item, initialMeal: meal, onFinish: onFinish)
            } label: {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(item.name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                            .multilineTextAlignment(.leading)
                        if item.isLocalDish {
                            Text("Local")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(Theme.brandOnTint)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Theme.brandTint, in: .capsule)
                        }
                    }

                    Text(item.summary)
                        .font(.footnote)
                        .monospacedDigit()
                        .foregroundStyle(Theme.textSecondary)

                    MacroSummaryLine(protein: item.protein, carbs: item.carbs, fat: item.fat)
                }
                .padding(.vertical, 12)
                .padding(.leading, 14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)

            Button {
                guard loggingItemID == nil else { return }
                loggingItemID = item.id
                Task {
                    let saved = await viewModel.log(item, meal: meal)
                    loggingItemID = nil
                    if saved { onFinish() }
                }
            } label: {
                Group {
                    if isAdding {
                        ProgressView()
                            .controlSize(.small)
                            .tint(Theme.brandPrimary)
                    } else {
                        Image(systemName: "plus")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.brandPrimary)
                    }
                }
                .frame(width: 34, height: 34)
                .background(Theme.brandTint, in: .circle)
                .frame(width: 48, height: 52)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .disabled(loggingItemID != nil)
            .accessibilityLabel("Quick add \(item.name) to \(meal.title)")
            .accessibilityHint("Adds one \(item.portion)")
        }
        .padding(.trailing, 4)
        .background(Theme.bgCard, in: .rect(cornerRadius: 16))
        .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
    }

    private var notListedCard: some View {
        VStack(spacing: 10) {
            Text("Can’t find what you ate?")
                .font(.footnote.weight(.medium))
                .foregroundStyle(Theme.textSecondary)
            NavigationLink {
                ManualEntryView(viewModel: viewModel, mode: .log(meal), onFinish: onFinish)
            } label: {
                Label("Enter manually", systemImage: "square.and.pencil")
            }
            .buttonStyle(.outline)

            NavigationLink {
                FoodDataUnavailableView(viewModel: viewModel, meal: meal, onFinish: onFinish)
            } label: {
                Text("Trouble loading foods?")
                    .font(.caption)
                    .foregroundStyle(Theme.brandPrimary)
                    .frame(minHeight: 40)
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

    private let quickServings: [Double] = [0.5, 1, 1.5, 2]

    init(viewModel: NutritionViewModel, item: FoodItem, initialMeal: MealType, onFinish: @escaping () -> Void) {
        self.viewModel = viewModel
        self.item = item
        self.onFinish = onFinish
        _meal = State(initialValue: initialMeal)
    }

    private var totalCalories: Int { Int((Double(item.calories) * servings).rounded()) }
    private var totalProtein: Double { item.protein * servings }
    private var totalCarbs: Double { item.carbs * servings }
    private var totalFat: Double { item.fat * servings }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        SectionCaption(item.isLocalDish ? "Local dish" : "Food")
                        Text(item.category)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(Theme.brandOnTint)
                            .padding(.horizontal, 9)
                            .frame(minHeight: 22)
                            .background(Theme.brandTint, in: .capsule)
                    }

                    Text(item.name)
                        .font(.title2.bold())
                        .foregroundStyle(Theme.textPrimary)

                    Text("Base serving: \(item.portion) (\(item.calories) kcal)")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        SectionCaption("Total for selected portion")
                        Spacer()
                        Text(servings == 1 ? item.portion : "\(NutritionFormat.servings(servings)) × \(item.portion)")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Theme.textSecondary)
                    }

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        statCard("Calories", value: "\(totalCalories.formatted())", unit: "kcal", color: Theme.brandAccent)
                        statCard("Protein", value: NutritionFormat.servings(totalProtein), unit: "g", color: MacroColors.protein)
                        statCard("Carbs", value: NutritionFormat.servings(totalCarbs), unit: "g", color: MacroColors.carbs)
                        statCard("Fat", value: NutritionFormat.servings(totalFat), unit: "g", color: MacroColors.fat)
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    SectionCaption("Servings")

                    HStack(spacing: 8) {
                        ForEach(quickServings, id: \.self) { value in
                            let selected = abs(servings - value) < 0.01
                            Button {
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                    servings = value
                                }
                            } label: {
                                Text("\(NutritionFormat.servings(value))×")
                                    .font(.footnote.weight(.semibold))
                                    .monospacedDigit()
                                    .foregroundStyle(selected ? Theme.brandOnTint : Theme.textPrimary)
                                    .frame(maxWidth: .infinity, minHeight: 40)
                                    .background(selected ? Theme.brandTint : Theme.bgCard, in: .rect(cornerRadius: 10))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(selected ? Theme.brandPrimary : Theme.border, lineWidth: selected ? 1.5 : 1)
                                    )
                            }
                            .buttonStyle(.plain)
                            .sensoryFeedback(.selection, trigger: selected)
                            .accessibilityAddTraits(selected ? .isSelected : [])
                        }
                    }

                    Stepper(value: $servings, in: 0.5...10, step: 0.5) {
                        Text("\(NutritionFormat.servings(servings)) \(servings == 1 ? "serving" : "servings")")
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(Theme.textPrimary)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Theme.bgCard, in: .rect(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border))
                    .accessibilityValue("\(NutritionFormat.servings(servings)) servings")
                }

                VStack(alignment: .leading, spacing: 8) {
                    SectionCaption("Log to meal")
                    MealChips(selection: $meal)
                }

                // foods from a barcode come from Open Food Facts, which must be credited
                if item.id.hasPrefix("barcode-") {
                    OpenFoodFactsAttribution()
                }
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.top, 8)
            .padding(.bottom, 24)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 0) {
                Divider().overlay(Theme.border.opacity(0.6))
                Button {
                    isSaving = true
                    Task {
                        let saved = await viewModel.log(item, servings: servings, meal: meal)
                        isSaving = false
                        if saved { onFinish() }
                    }
                } label: {
                    HStack(spacing: 8) {
                        if isSaving {
                            ProgressView()
                                .controlSize(.small)
                                .tint(Theme.textInverse)
                        }
                        Text(isSaving ? "Adding..." : "Add to \(meal.title) · \(totalCalories.formatted()) kcal")
                            .monospacedDigit()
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
        .background(Theme.bgScreen)
        .navigationTitle("Food details")
        .navigationBarTitleDisplayMode(.inline)
        .nutritionAlert(viewModel)
    }

    private func statCard(_ title: String, value: String, unit: String, color: Color) -> some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 2)
                .fill(color)
                .frame(width: 4, height: 34)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(value)
                        .font(.title3.bold())
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .foregroundStyle(Theme.textPrimary)
                    Text(unit)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Theme.bgCard, in: .rect(cornerRadius: 14))
        .shadow(color: .black.opacity(0.03), radius: 4, y: 1)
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

// The same content as its own screen, opened from the "Trouble loading foods?" link on Food Search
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

#Preview("Details") {
    NavigationStack {
        FoodDetailsView(viewModel: .preview, item: FoodCatalog.starter[0], initialMeal: .lunch) {}
    }
    .tint(Theme.accent)
}

#Preview("Unavailable") {
    NavigationStack {
        FoodDataUnavailableView(viewModel: .preview, meal: .lunch) {}
    }
    .tint(Theme.accent)
}

