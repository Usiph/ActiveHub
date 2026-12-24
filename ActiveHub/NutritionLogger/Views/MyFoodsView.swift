//
//  MyFoodsView.swift
//  ActiveHub
//
//  Feature 4: foods the member saved to log again (Figma: MyFoods, ConfirmFoodRemoval).
//  Tap a food to select it. + logs one serving. "Delete selected food" removes it from My foods,
//  past diary entries stay.
//

import SwiftUI

struct MyFoodsView: View {
    let viewModel: NutritionViewModel
    let meal: MealType
    let onFinish: () -> Void

    @State private var searchText = ""
    @State private var selectedID: String?
    @State private var foodToDelete: SavedFood?

    private var foods: [SavedFood] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return viewModel.savedFoods }
        return viewModel.savedFoods.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    private var selectedFood: SavedFood? {
        viewModel.savedFoods.first { $0.id == selectedID }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Saved meals, ready to log again.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)

                VStack(alignment: .leading, spacing: 6) {
                    SectionCaption("Search")
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(Theme.textSecondary)
                            .accessibilityHidden(true)
                        TextField("Search your foods", text: $searchText)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .foregroundStyle(Theme.textPrimary)
                    }
                    .padding(14)
                    .background(Theme.bgCard, in: .rect(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.border))
                }

                HStack {
                    Text("Recently saved")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Text("\(foods.count) \(foods.count == 1 ? "food" : "foods")")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(.top, 4)

                if foods.isEmpty {
                    Text(viewModel.savedFoods.isEmpty
                         ? "No saved foods yet. Turn on “Save to My Foods” in Manual entry, or tap Create new food."
                         : "No saved foods match your search.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .cardStyle()
                }

                ForEach(foods) { food in
                    foodRow(food)
                }

                NavigationLink {
                    ManualEntryView(viewModel: viewModel, mode: .createSaved(meal))
                } label: {
                    Text("Create new food")
                }
                .buttonStyle(.main)
                .padding(.top, 6)

                Button("Delete selected food") {
                    foodToDelete = selectedFood
                }
                .buttonStyle(.outline)
                .disabled(selectedFood == nil)
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.bottom, 24)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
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
                    selectedID = nil
                }
            }
        }
        .task { await viewModel.loadSavedFoods() }
    }

    // • Greek yogurt bowl            285 kcal  [+]
    //   Breakfast · 1 serving
    private func foodRow(_ food: SavedFood) -> some View {
        let selected = selectedID == food.id
        return HStack(spacing: 8) {
            Button {
                selectedID = selected ? nil : food.id
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle.fill")
                        .font(selected ? .title3 : .caption2)
                        .foregroundStyle(selected ? Theme.brandAccent : Theme.brandPrimary)
                        .frame(width: 24)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(food.name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                            .multilineTextAlignment(.leading)
                        Text(food.summary)
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Spacer(minLength: 4)
                    Text("\(food.calories) kcal")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Theme.textPrimary)
                }
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(selected ? .isSelected : [])
            .accessibilityHint("Selects this food so it can be deleted")

            Button {
                Task {
                    if await viewModel.log(food, meal: meal) { onFinish() }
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
            .accessibilityLabel("Log \(food.name) to \(meal.title)")
        }
        .padding(.leading, 14)
        .padding(.trailing, 6)
        .padding(.vertical, 4)
        .background(Theme.bgCard, in: .rect(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(selected ? Theme.brandAccent : Color.clear, lineWidth: 1.5))
        .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
    }
}

#Preview {
    NavigationStack {
        MyFoodsView(viewModel: .preview, meal: .breakfast) {}
    }
    .tint(Theme.accent)
}
