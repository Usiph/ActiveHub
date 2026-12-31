//
//  AddFoodView.swift
//  ActiveHub
//
//  Feature 4: choose a meal and how to log the food (Figma: AddFood).
//  Scan barcode (camera or a photo from the gallery), Search food list, My foods and Enter manually.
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

    private var dayLabel: String {
        if Calendar.current.isDateInToday(viewModel.date) { return "Today" }
        if Calendar.current.isDateInYesterday(viewModel.date) { return "Yesterday" }
        if Calendar.current.isDateInTomorrow(viewModel.date) { return "Tomorrow" }
        return viewModel.date.formatted(.dateTime.month(.abbreviated).day())
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                contextBanner

                VStack(alignment: .leading, spacing: 8) {
                    SectionCaption("Which meal?")
                    MealChips(selection: $meal)
                }

                VStack(alignment: .leading, spacing: 10) {
                    SectionCaption("Choose how to add it")

                    NavigationLink {
                        BarcodeScannerView(viewModel: viewModel, meal: meal, onFinish: onFinish)
                    } label: {
                        optionRow(icon: "barcode.viewfinder",
                                  title: "Scan barcode",
                                  detail: "Quickly log packaged food",
                                  badge: nil)
                    }

                    NavigationLink {
                        FoodSearchView(viewModel: viewModel, meal: meal, onFinish: onFinish)
                    } label: {
                        optionRow(icon: "magnifyingglass",
                                  title: "Search food list",
                                  detail: "Browse local dishes, packaged items, and produce",
                                  badge: nil)
                    }

                    NavigationLink {
                        MyFoodsView(viewModel: viewModel, meal: meal, onFinish: onFinish)
                    } label: {
                        optionRow(icon: "heart.fill",
                                  title: "My foods",
                                  detail: "Quickly re-log meals you saved",
                                  badge: viewModel.savedFoods.isEmpty ? nil : "\(viewModel.savedFoods.count)")
                    }

                    NavigationLink {
                        ManualEntryView(viewModel: viewModel, mode: .log(meal), onFinish: onFinish)
                    } label: {
                        optionRow(icon: "square.and.pencil",
                                  title: "Enter manually",
                                  detail: "Type calories and macros for a custom meal",
                                  badge: nil)
                    }
                }
                .padding(.top, 4)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, Theme.screenPadding)
            .padding(.top, 8)
            .padding(.bottom, 28)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bgScreen)
        .navigationTitle("Add food")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.loadSavedFoods()
        }
    }

    private var contextBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: meal.icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.brandPrimary)
                .frame(width: 38, height: 38)
                .background(Theme.brandTint, in: .circle)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text("Logging to \(meal.title)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text("\(dayLabel) · \(viewModel.calories(for: meal).formatted()) kcal logged so far")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
        }
        .padding(12)
        .background(Theme.bgCard, in: .rect(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Theme.border.opacity(0.6), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
    }

    private func optionRow(icon: String, title: String, detail: String, badge: String?) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.brandPrimary)
                .frame(width: 44, height: 44)
                .background(Theme.brandTintSoft, in: .rect(cornerRadius: 12))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                    if let badge {
                        Text(badge)
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(Theme.brandOnTint)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Theme.brandTint, in: .capsule)
                    }
                }
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.textSecondary.opacity(0.8))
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

