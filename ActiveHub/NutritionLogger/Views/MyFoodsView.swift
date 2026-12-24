//
//  MyFoodsView.swift
//  ActiveHub
//
//  Feature 4: foods the member saved to log again (Figma: MyFoods, ConfirmFoodRemoval).
//  Tap + to quickly log one serving to the selected meal, or use the menu to remove a saved food.
//

import SwiftUI

struct MyFoodsView: View {
    let viewModel: NutritionViewModel
    let meal: MealType
    let onFinish: () -> Void

    @State private var searchText = ""
    @State private var loggingFoodID: String?
    @State private var foodToDelete: SavedFood?

    private var foods: [SavedFood] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return viewModel.savedFoods }
        return viewModel.savedFoods.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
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
                    Text("Tap + to log 1 serving")
                        .font(.caption2)
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Theme.brandTintSoft, in: .rect(cornerRadius: 10))

                NutritionSearchField(text: $searchText, prompt: "Search your saved foods")

                HStack {
                    SectionCaption("Recently saved")
                    Spacer()
                    Text("\(foods.count) \(foods.count == 1 ? "food" : "foods")")
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(.top, 2)

                if foods.isEmpty {
                    emptyCard
                } else {
                    LazyVStack(spacing: 10) {
                        ForEach(foods) { food in
                            foodRow(food)
                        }
                    }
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
                NavigationLink {
                    ManualEntryView(viewModel: viewModel, mode: .createSaved(meal))
                } label: {
                    Label("Create new food", systemImage: "plus")
                }
                .buttonStyle(.main)
                .padding(.horizontal, Theme.screenPadding)
                .padding(.vertical, 12)
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.bgScreen)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.bgScreen)
        .navigationTitle("My foods")
        .navigationBarTitleDisplayMode(.inline)
        .nutritionAlert(viewModel)
        .sheet(item: $foodToDelete) { food in
            ConfirmRemovalSheet(title: "Remove this saved food?",
                                message: "\(food.name) will be removed from My foods. Past diary entries will stay.",
                                itemTitle: food.name, itemSubtitle: "Saved meal · \(food.calories) kcal",
                                keepTitle: "Keep food", deleteTitle: "Delete food") {
                Task {
                    await viewModel.delete(food)
                }
            }
        }
        .task { await viewModel.loadSavedFoods() }
    }

    private var emptyCard: some View {
        VStack(spacing: 10) {
            Image(systemName: "heart")
                .font(.title3)
                .foregroundStyle(Theme.brandPrimary)
                .frame(width: 48, height: 48)
                .background(Theme.brandTintSoft, in: .circle)
                .accessibilityHidden(true)

            Text(viewModel.savedFoods.isEmpty ? "No saved foods yet" : "No matching foods")
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)

            Text(viewModel.savedFoods.isEmpty
                 ? "Save your go-to meals here to log them in one tap. Turn on “Save to My Foods” when adding manually, or tap Create new food below."
                 : "No saved foods match “\(searchText.trimmingCharacters(in: .whitespaces))”.")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)

            if !searchText.isEmpty {
                Button("Clear search") {
                    searchText = ""
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.brandPrimary)
                .frame(minHeight: 40)
            }
        }
        .frame(maxWidth: .infinity)
        .cardStyle()
    }

    private func foodRow(_ food: SavedFood) -> some View {
        let isAdding = loggingFoodID == food.id
        return HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(food.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 4)
                    Text("\(food.calories.formatted()) kcal")
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(Theme.textPrimary)
                }

                Text(food.summary)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)

                MacroSummaryLine(protein: food.protein, carbs: food.carbs, fat: food.fat)
            }
            .padding(.vertical, 12)
            .padding(.leading, 14)
            .frame(maxWidth: .infinity, alignment: .leading)

            Menu {
                Button("Add to \(meal.title)", systemImage: "plus") {
                    quickLog(food)
                }
                Button("Delete from My foods", systemImage: "trash", role: .destructive) {
                    foodToDelete = food
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 36, height: 48)
                    .contentShape(.rect)
            }
            .accessibilityLabel("Options for \(food.name)")

            Button {
                quickLog(food)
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
                .frame(width: 46, height: 52)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .disabled(loggingFoodID != nil)
            .accessibilityLabel("Log \(food.name) to \(meal.title)")
        }
        .padding(.trailing, 4)
        .background(Theme.bgCard, in: .rect(cornerRadius: 16))
        .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
    }

    private func quickLog(_ food: SavedFood) {
        guard loggingFoodID == nil else { return }
        loggingFoodID = food.id
        Task {
            let saved = await viewModel.log(food, meal: meal)
            loggingFoodID = nil
            if saved { onFinish() }
        }
    }
}

#Preview {
    NavigationStack {
        MyFoodsView(viewModel: .preview, meal: .breakfast) {}
    }
    .tint(Theme.accent)
}

