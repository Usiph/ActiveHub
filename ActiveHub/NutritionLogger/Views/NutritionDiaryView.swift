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
    @State private var showDatePicker = false
    @State private var skeletonPulse = false

    // these get bigger when the user makes the text bigger
    @ScaledMetric private var ringSize = 112.0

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
            .padding(.top, 8)
            .padding(.bottom, 28)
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
                .accessibilityLabel("Add food to \(MealType.suggested().title)")
            }
        }
        .navigationDestination(isPresented: $showAddFood) {
            AddFoodView(viewModel: viewModel, initialMeal: addMeal) { showAddFood = false }
        }
        .navigationDestination(item: $openMeal) { meal in
            MealDetailsView(viewModel: viewModel, meal: meal)
        }
        .sheet(isPresented: $showDatePicker) {
            datePickerSheet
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

    private var relativeDayLabel: String {
        let cal = Calendar.current
        if cal.isDateInToday(viewModel.date) { return "Today" }
        if cal.isDateInYesterday(viewModel.date) { return "Yesterday" }
        if cal.isDateInTomorrow(viewModel.date) { return "Tomorrow" }
        return viewModel.date.formatted(.dateTime.weekday(.wide))
    }

    private var shortDateLabel: String {
        viewModel.date.formatted(.dateTime.month(.abbreviated).day().year())
    }

    private func jumpToDate(_ newDate: Date) {
        let days = Calendar.current.dateComponents(
            [.day],
            from: Calendar.current.startOfDay(for: viewModel.date),
            to: Calendar.current.startOfDay(for: newDate)
        ).day ?? 0
        if days != 0 {
            viewModel.changeDay(by: days)
        }
    }

    // MARK: - Date

    private var dateSelector: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Button {
                    viewModel.changeDay(by: -1)
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.brandPrimary)
                        .frame(width: 44, height: 44)
                        .background(Theme.brandTintSoft, in: .circle)
                }
                .accessibilityLabel("Previous day")

                Spacer(minLength: 4)

                Button {
                    showDatePicker = true
                } label: {
                    VStack(spacing: 2) {
                        HStack(spacing: 4) {
                            Text(relativeDayLabel)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Image(systemName: "calendar")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(Theme.brandPrimary)
                        }
                        Text(shortDateLabel)
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .frame(minHeight: 44)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(relativeDayLabel), \(viewModel.date.formatted(date: .complete, time: .omitted))")
                .accessibilityHint("Opens calendar to choose a day")

                Spacer(minLength: 4)

                Button {
                    viewModel.changeDay(by: 1)
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.brandPrimary)
                        .frame(width: 44, height: 44)
                        .background(Theme.brandTintSoft, in: .circle)
                }
                .accessibilityLabel("Next day")
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(Theme.bgCard, in: .rect(cornerRadius: 16))
            .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
            .sensoryFeedback(.selection, trigger: viewModel.dayKey)

            if !viewModel.isToday {
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        jumpToDate(Date())
                    }
                } label: {
                    Label("Jump back to today", systemImage: "arrow.uturn.backward")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.brandOnTint)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 32)
                        .background(Theme.brandTint, in: .capsule)
                }
                .buttonStyle(.plain)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: viewModel.isToday)
    }

    private var datePickerSheet: some View {
        NavigationStack {
            VStack(spacing: 16) {
                DatePicker(
                    "Choose a day",
                    selection: Binding(
                        get: { viewModel.date },
                        set: { newDate in
                            jumpToDate(newDate)
                            showDatePicker = false
                        }
                    ),
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)
                .tint(Theme.brandAccent)
                .padding(.horizontal)

                if !viewModel.isToday {
                    Button("Go to today") {
                        jumpToDate(Date())
                        showDatePicker = false
                    }
                    .buttonStyle(.outline)
                    .padding(.horizontal)
                }
                Spacer()
            }
            .padding(.top, 8)
            .background(Theme.bgScreen)
            .navigationTitle("Select date")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showDatePicker = false }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    // MARK: - Calories

    private var caloriesCard: some View {
        let remaining = viewModel.remainingCalories
        let isOver = remaining < 0
        let pct = viewModel.goals.calories > 0
            ? Int((Double(viewModel.eatenCalories) / Double(viewModel.goals.calories) * 100).rounded())
            : 0

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(viewModel.isToday ? "Today’s calories" : "Daily calories")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Text("\(pct)% of goal")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(isOver ? Theme.dangerText : Theme.brandOnTint)
                    .padding(.horizontal, 10)
                    .frame(minHeight: 24)
                    .background(isOver ? Theme.dangerBg : Theme.brandTint, in: .capsule)
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 20) {
                    ringView(remaining: remaining, isOver: isOver)
                    calorieBreakdown(isOver: isOver)
                }
                VStack(spacing: 14) {
                    ringView(remaining: remaining, isOver: isOver)
                    calorieBreakdown(isOver: isOver)
                }
            }
        }
        .cardStyle()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(viewModel.isToday ? "Today’s calories" : "Daily calories")
        .accessibilityValue("\(abs(remaining)) kilocalories \(isOver ? "over" : "remaining"). \(viewModel.eatenCalories) eaten of \(viewModel.goals.calories) goal.")
    }

    private func ringView(remaining: Int, isOver: Bool) -> some View {
        ZStack {
            CalorieRing(progress: viewModel.calorieProgress, isOver: isOver)
                .frame(width: ringSize, height: ringSize)
            VStack(spacing: 1) {
                Text(abs(remaining).formatted())
                    .font(.title2.bold())
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .foregroundStyle(isOver ? Theme.dangerText : Theme.textPrimary)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                Text(isOver ? "kcal over" : "kcal left")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(isOver ? Theme.dangerText : Theme.textSecondary)
            }
            .frame(width: ringSize * 0.74)
        }
    }

    private func calorieBreakdown(isOver: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            calorieStatRow(title: "Eaten", value: "\(viewModel.eatenCalories.formatted()) kcal", icon: "fork.knife", tint: Theme.brandPrimary)
            Divider().overlay(Theme.border.opacity(0.6))
            calorieStatRow(title: "Daily goal", value: "\(viewModel.goals.calories.formatted()) kcal", icon: "target", tint: Theme.textSecondary)
            Divider().overlay(Theme.border.opacity(0.6))
            calorieStatRow(title: isOver ? "Over by" : "Remaining",
                           value: "\(abs(viewModel.remainingCalories).formatted()) kcal",
                           icon: isOver ? "exclamationmark.triangle.fill" : "flame.fill",
                           tint: isOver ? Theme.dangerText : Theme.brandAccent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func calorieStatRow(title: String, value: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 18)
                .accessibilityHidden(true)
            Text(title)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
            Spacer(minLength: 4)
            Text(value)
                .font(.footnote.weight(.semibold))
                .monospacedDigit()
                .contentTransition(.numericText())
                .foregroundStyle(Theme.textPrimary)
        }
    }

    // MARK: - Macros

    private var macrosCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Daily macros")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Text("in grams")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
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
                Text("Tap + to quick add")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            .padding(.top, 4)

            if viewModel.isLoading && viewModel.entries.isEmpty {
                mealSkeleton
            } else {
                ForEach(MealType.allCases) { meal in
                    mealRow(meal)
                }
            }
        }
    }

    private var mealSkeleton: some View {
        VStack(spacing: 10) {
            ForEach(0..<4, id: \.self) { _ in
                HStack(spacing: 12) {
                    Circle()
                        .fill(Theme.border.opacity(0.5))
                        .frame(width: 40, height: 40)
                    VStack(alignment: .leading, spacing: 6) {
                        Capsule()
                            .fill(Theme.border.opacity(0.5))
                            .frame(width: 90, height: 12)
                        Capsule()
                            .fill(Theme.border.opacity(0.35))
                            .frame(width: 150, height: 10)
                    }
                    Spacer()
                }
                .padding(14)
                .background(Theme.bgCard, in: .rect(cornerRadius: 16))
            }
        }
        .opacity(skeletonPulse ? 0.55 : 1)
        .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: skeletonPulse)
        .onAppear { skeletonPulse = true }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Loading meals")
    }

    // [Icon]  Breakfast (2) · Oatmeal, banana       320 kcal  ›   [+]
    private func mealRow(_ meal: MealType) -> some View {
        let items = viewModel.entries(for: meal)
        let isEmpty = items.isEmpty
        let kcal = viewModel.calories(for: meal)

        return HStack(spacing: 6) {
            Button {
                openMeal = meal
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: meal.icon)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(isEmpty ? Theme.textSecondary : Theme.brandPrimary)
                        .frame(width: 40, height: 40)
                        .background(isEmpty ? Theme.bgScreen : Theme.brandTintSoft, in: .circle)
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(meal.diaryTitle)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.textPrimary)
                            if !isEmpty {
                                Text("\(items.count)")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(Theme.brandOnTint)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Theme.brandTint, in: .capsule)
                            }
                        }

                        Text(viewModel.summary(for: meal))
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 4)

                    if !isEmpty {
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("\(kcal.formatted())")
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(Theme.textPrimary)
                            Text("kcal")
                                .font(.caption2)
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary.opacity(0.7))
                        .accessibilityHidden(true)
                }
                .padding(.vertical, 8)
                .padding(.leading, 12)
                .frame(minHeight: 60)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(meal.diaryTitle)
            .accessibilityValue(isEmpty ? meal.emptyDetail
                                        : "\(items.count) \(items.count == 1 ? "item" : "items"), \(viewModel.summary(for: meal)), \(kcal) kilocalories")
            .accessibilityHint("Opens the meal details")

            Divider()
                .frame(height: 30)
                .overlay(Theme.border.opacity(0.6))

            Button {
                startAdding(to: meal)
            } label: {
                Image(systemName: "plus")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.brandPrimary)
                    .frame(width: 34, height: 34)
                    .background(Theme.brandTint, in: .circle)
                    .frame(width: 48, height: 52)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.impact(flexibility: .soft), trigger: showAddFood)
            .accessibilityLabel("Add food to \(meal.title)")
        }
        .padding(.trailing, 4)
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

