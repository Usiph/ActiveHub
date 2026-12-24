//
//  NutritionDiaryView.swift
//  ActiveHub
//
//  Feature 4 (Yousuf): the Nutrition diary (Figma: NutritionDiary, PreviousDay, NextDay, FoodAdded).
//  Calories left, macros and the four meals of one day.
//

import SwiftUI

struct NutritionDiaryView: View {
    @Environment(AuthViewModel.self) private var auth
    @State private var viewModel: NutritionViewModel
    @State private var showAddFood = false
    @State private var addMeal = MealType.breakfast
    @State private var openMeal: MealType?

    // these get bigger when the user makes the text bigger
    @ScaledMetric private var ringSize = 116.0

    init(viewModel: NutritionViewModel = NutritionViewModel()) {
        _viewModel = State(initialValue: viewModel)
    }

    // no NavigationStack here, the tab that opens this screen already has one
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let loadError = viewModel.loadError {
                    ErrorBanner(message: loadError)
                }

                dateSelector
                caloriesCard
                macrosCard
                mealsSection
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.bottom, 24)
            // stop the cards from getting too wide on big screens
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bgScreen)
        .navigationTitle("Nutrition")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    startAdding(to: MealType.suggested())
                } label: {
                    Image(systemName: "plus")
                        .font(.headline.bold())
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.circle)
                .tint(Theme.brandAccent)
                .accessibilityLabel("Add food")
            }
        }
        .navigationDestination(isPresented: $showAddFood) {
            AddFoodView(viewModel: viewModel, initialMeal: addMeal) { showAddFood = false }
        }
        .navigationDestination(item: $openMeal) { meal in
            MealDetailsView(viewModel: viewModel, meal: meal)
        }
        .refreshable { await viewModel.loadDay() }
        .nutritionAlert(viewModel)
        .task {
            viewModel.configure(user: auth.appUser)
            await viewModel.loadDay()
        }
    }

    private func startAdding(to meal: MealType) {
        addMeal = meal
        showAddFood = true
    }

    // MARK: - Date

    // ‹  TUESDAY, NOV 10  ›
    private var dateSelector: some View {
        HStack {
            Button {
                viewModel.changeDay(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.headline)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Previous day")

            Spacer()
            Text(viewModel.dateTitle)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
                .accessibilityLabel(viewModel.date.formatted(date: .complete, time: .omitted))
            Spacer()

            Button {
                viewModel.changeDay(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.headline)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Next day")
        }
        .foregroundStyle(Theme.brandPrimary)
    }

    // MARK: - Calories

    private var caloriesCard: some View {
        let remaining = viewModel.remainingCalories
        return VStack(spacing: 12) {
            Text(viewModel.isToday ? "Calories left today" : "Calories left")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            ZStack {
                CalorieRing(progress: viewModel.calorieProgress)
                    .frame(width: ringSize, height: ringSize)
                VStack(spacing: 0) {
                    Text(abs(remaining).formatted())
                        .font(.title.bold())
                        .foregroundStyle(remaining < 0 ? Theme.dangerText : Theme.textPrimary)
                        .minimumScaleFactor(0.7)
                    Text(remaining < 0 ? "kcal over" : "kcal remaining")
                        .font(.caption2)
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(width: ringSize * 0.78)
            }

            Text("\(viewModel.eatenCalories.formatted()) eaten · \(viewModel.goals.calories.formatted()) goal")
                .font(.footnote.weight(.medium))
                .foregroundStyle(Theme.textPrimary)
        }
        .cardStyle()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(viewModel.isToday ? "Calories left today" : "Calories left")
        .accessibilityValue("\(abs(remaining)) \(remaining < 0 ? "over" : "remaining"). \(viewModel.eatenCalories) eaten of \(viewModel.goals.calories) goal.")
    }

    // MARK: - Macros

    private var macrosCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Macros")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            MacroBar(title: "Protein", eaten: viewModel.proteinEaten, goal: viewModel.goals.protein, color: MacroColors.protein)
            MacroBar(title: "Carbs", eaten: viewModel.carbsEaten, goal: viewModel.goals.carbs, color: MacroColors.carbs)
            MacroBar(title: "Fat", eaten: viewModel.fatEaten, goal: viewModel.goals.fat, color: MacroColors.fat)
        }
        .cardStyle()
    }

    // MARK: - Meals

    private var mealsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(viewModel.isToday ? "Today’s meals" : "Meals")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Text("\(MealType.allCases.count) meals · \(viewModel.eatenCalories.formatted()) kcal")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            .padding(.top, 4)

            ForEach(MealType.allCases) { meal in
                mealRow(meal)
            }
        }
    }

    // [+]  Breakfast / Oatmeal, banana      320 kcal  ›
    private func mealRow(_ meal: MealType) -> some View {
        let isEmpty = viewModel.entries(for: meal).isEmpty
        return HStack(spacing: 4) {
            Button {
                startAdding(to: meal)
            } label: {
                Image(systemName: "plus")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.brandPrimary)
                    .frame(width: 24, height: 24)
                    .background(Theme.brandTint, in: .circle)
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .accessibilityLabel("Add food to \(meal.title)")

            Button {
                openMeal = meal
            } label: {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(meal.diaryTitle)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                        Text(viewModel.summary(for: meal))
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 4)
                    if isEmpty {
                        Text("Add")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.brandPrimary)
                    } else {
                        Text("\(viewModel.calories(for: meal).formatted()) kcal")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(Theme.textPrimary)
                    }
                    Image(systemName: "chevron.right")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(meal.diaryTitle)
            .accessibilityValue(isEmpty ? meal.emptyDetail
                                        : "\(viewModel.summary(for: meal)), \(viewModel.calories(for: meal)) kilocalories")
            .accessibilityHint("Opens the meal details")
        }
        .padding(.trailing, 12)
        .padding(.vertical, 4)
        .background(Theme.bgCard, in: .rect(cornerRadius: 16))
        .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
    }
}

#Preview {
    NavigationStack {
        NutritionDiaryView(viewModel: .preview)
    }
    .environment(AuthViewModel())
    .tint(Theme.accent)
}
