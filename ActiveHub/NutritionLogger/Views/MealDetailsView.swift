//
//  MealDetailsView.swift
//  ActiveHub
//
//  Feature 4: the foods in one meal of the day (Figma: MealDetails, MealDetails_Lunch,
//  MealDetails_Dinner, ConfirmMealItemRemoval). Edit a food, swipe or tap menu to delete it, or add more.
//

import SwiftUI

struct MealDetailsView: View {
    let viewModel: NutritionViewModel
    let meal: MealType

    @State private var showAddFood = false
    @State private var entryToEdit: FoodEntry?
    @State private var entryToDelete: FoodEntry?

    private var items: [FoodEntry] {
        viewModel.entries(for: meal)
    }

    private var totalCalories: Int { viewModel.calories(for: meal) }
    private var totalProtein: Double { items.reduce(0) { $0 + $1.totalProtein } }
    private var totalCarbs: Double { items.reduce(0) { $0 + $1.totalCarbs } }
    private var totalFat: Double { items.reduce(0) { $0 + $1.totalFat } }

    var body: some View {
        List {
            Section {
                totalCard
            }
            .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 6, trailing: 0))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)

            Section {
                if items.isEmpty {
                    emptyCard
                } else {
                    ForEach(items) { entry in
                        itemRow(entry)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button("Delete", systemImage: "trash", role: .destructive) {
                                    entryToDelete = entry
                                }
                            }
                    }

                    Button {
                        showAddFood = true
                    } label: {
                        Label("Add more to \(meal.title.lowercased())", systemImage: "plus.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.brandOnTint)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(Theme.brandTintSoft, in: .rect(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 6)
                }
            } header: {
                if !items.isEmpty {
                    HStack {
                        SectionCaption("\(items.count) \(items.count == 1 ? "item" : "items") logged")
                        Spacer()
                        Text("Tap to edit · Swipe to delete")
                            .font(.caption2)
                            .foregroundStyle(Theme.textSecondary)
                            .textCase(nil)
                    }
                    .padding(.bottom, 2)
                }
            }
            .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .contentMargins(.horizontal, Theme.screenPadding, for: .scrollContent)
        .contentMargins(.bottom, 24, for: .scrollContent)
        .background(Theme.bgScreen)
        .navigationTitle(meal.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddFood = true
                } label: {
                    Image(systemName: "plus")
                        .font(.headline.bold())
                }
                .accessibilityLabel("Add food to \(meal.title)")
            }
        }
        .navigationDestination(isPresented: $showAddFood) {
            AddFoodView(viewModel: viewModel, initialMeal: meal) { showAddFood = false }
        }
        .navigationDestination(item: $entryToEdit) { entry in
            ManualEntryView(viewModel: viewModel, mode: .edit(entry))
        }
        .sheet(item: $entryToDelete) { entry in
            ConfirmRemovalSheet(title: "Remove this meal item?",
                                message: "This item will be removed from the meal and the day’s nutrition totals will update.",
                                itemTitle: entry.name, itemSubtitle: "\(entry.meal.title) · \(entry.totalCalories) kcal",
                                keepTitle: "Keep item", deleteTitle: "Delete item") {
                Task { await viewModel.delete(entry) }
            }
        }
        .nutritionAlert(viewModel)
    }

    private var totalCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: meal.icon)
                    .font(.headline)
                    .foregroundStyle(Theme.brandPrimary)
                    .frame(width: 44, height: 44)
                    .background(Theme.brandTint, in: .circle)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text("\(meal.title) total")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                    Text("\(totalCalories.formatted()) kcal")
                        .font(.title2.bold())
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .foregroundStyle(Theme.textPrimary)
                }
                Spacer()
            }

            Divider().overlay(Theme.border.opacity(0.6))

            HStack(spacing: 10) {
                macroPill("Protein", value: totalProtein, color: MacroColors.protein)
                macroPill("Carbs", value: totalCarbs, color: MacroColors.carbs)
                macroPill("Fat", value: totalFat, color: MacroColors.fat)
            }
        }
        .cardStyle()
        .accessibilityElement(children: .combine)
    }

    private func macroPill(_ title: String, value: Double, color: Color) -> some View {
        VStack(spacing: 3) {
            HStack(spacing: 4) {
                Circle().fill(color).frame(width: 6, height: 6)
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(Theme.textSecondary)
            }
            Text(NutritionFormat.gramsShort(value))
                .font(.footnote.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(Theme.textPrimary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Theme.bgScreen, in: .rect(cornerRadius: 10))
    }

    private var emptyCard: some View {
        VStack(spacing: 12) {
            Image(systemName: meal.icon)
                .font(.title2)
                .foregroundStyle(Theme.brandPrimary)
                .frame(width: 58, height: 58)
                .background(Theme.brandTintSoft, in: .circle)
                .accessibilityHidden(true)

            VStack(spacing: 4) {
                Text("No foods logged yet")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text("Start tracking your \(meal.title.lowercased()) by adding a food.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }

            Button {
                showAddFood = true
            } label: {
                Label("Add food to \(meal.title)", systemImage: "plus")
            }
            .buttonStyle(.main)
            .padding(.top, 4)
        }
        .padding(.vertical, 8)
        .cardStyle()
    }

    private func itemRow(_ entry: FoodEntry) -> some View {
        HStack(spacing: 6) {
            Button {
                entryToEdit = entry
            } label: {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(entry.name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 6)
                        Text("\(entry.totalCalories.formatted()) kcal")
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(Theme.textPrimary)
                    }

                    Text(entry.servings == 1 ? entry.portion : "\(NutritionFormat.servings(entry.servings)) × \(entry.portion)")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)

                    MacroSummaryLine(protein: entry.totalProtein, carbs: entry.totalCarbs, fat: entry.totalFat)
                }
                .padding(.vertical, 12)
                .padding(.leading, 14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(entry.name), \(entry.totalCalories) kilocalories")
            .accessibilityHint("Tap to edit this food")

            Menu {
                Button("Edit item", systemImage: "pencil") {
                    entryToEdit = entry
                }
                Button("Delete item", systemImage: "trash", role: .destructive) {
                    entryToDelete = entry
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 44, height: 48)
                    .contentShape(.rect)
            }
            .accessibilityLabel("Options for \(entry.name)")
        }
        .padding(.trailing, 2)
        .background(Theme.bgCard, in: .rect(cornerRadius: 16))
        .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
    }
}

#Preview {
    NavigationStack {
        MealDetailsView(viewModel: .preview, meal: .breakfast)
    }
    .tint(Theme.accent)
}

