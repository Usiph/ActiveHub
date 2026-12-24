//
//  MealDetailsView.swift
//  ActiveHub
//
//  Feature 4: the foods in one meal of the day (Figma: MealDetails, MealDetails_Lunch,
//  MealDetails_Dinner, ConfirmMealItemRemoval). Edit a food, swipe to delete it, or add more.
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

    var body: some View {
        List {
            Section {
                totalCard
            }
            .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 4, trailing: 0))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)

            Section {
                if items.isEmpty {
                    emptyCard
                }
                ForEach(items) { entry in
                    itemRow(entry)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button("Delete item", role: .destructive) {
                                entryToDelete = entry
                            }
                        }
                }
            }
            .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)

            Section {
                Text("Empty meal? Add food to this meal.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity)
            }
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .contentMargins(.horizontal, Theme.screenPadding, for: .scrollContent)
        .background(Theme.bgScreen)
        .navigationTitle(meal.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddFood = true
                } label: {
                    Label("Add", systemImage: "plus")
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

    // Breakfast total
    // 420 kcal · 22 g protein
    private var totalCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(meal.title) total")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
            Text("\(viewModel.calories(for: meal).formatted()) kcal · \(Int(viewModel.protein(for: meal).rounded())) g protein")
                .font(.title3.bold())
                .foregroundStyle(Theme.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
        .accessibilityElement(children: .combine)
    }

    private var emptyCard: some View {
        VStack(spacing: 4) {
            Text("No foods logged yet")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            Text("Tap + Add food to start \(meal.title.lowercased())")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .cardStyle()
        .accessibilityElement(children: .combine)
    }

    // Oats with milk
    // 1 bowl · 250 kcal                    [Edit]
    private func itemRow(_ entry: FoodEntry) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(entry.summary)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 4)
            Button("Edit") {
                entryToEdit = entry
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Theme.brandPrimary)
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .accessibilityLabel("Edit \(entry.name)")
        }
        .padding(.leading, 16)
        .padding(.trailing, 4)
        .padding(.vertical, 2)
        .background(Theme.bgCard, in: .rect(cornerRadius: 14))
        .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
        .accessibilityElement(children: .contain)
    }
}

#Preview {
    NavigationStack {
        MealDetailsView(viewModel: .preview, meal: .breakfast)
    }
    .tint(Theme.accent)
}
