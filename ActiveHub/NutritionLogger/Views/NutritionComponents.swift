//
//  NutritionComponents.swift
//  ActiveHub
//
//  Feature 4: small pieces used by several Nutrition Logger screens.
//

import SwiftUI

// Macro colours from the Figma diary (protein, carbs, fat)
enum MacroColors {
    static let protein = Color(red: 249 / 255, green: 115 / 255, blue: 22 / 255)
    static let carbs = Color(red: 245 / 255, green: 171 / 255, blue: 71 / 255)
    static let fat = Color(red: 178 / 255, green: 143 / 255, blue: 110 / 255)
}

// Small grey capital label above a field or section ("FOOD NAME", "MEAL")
struct SectionCaption: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text.uppercased())
            .font(.caption.weight(.semibold))
            .foregroundStyle(Theme.textSecondary)
            .accessibilityAddTraits(.isHeader)
    }
}

// Breakfast, Lunch, Dinner, Snack
struct MealChips: View {
    @Binding var selection: MealType

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 74), spacing: 8)], alignment: .leading, spacing: 8) {
            ForEach(MealType.allCases) { meal in
                let selected = selection == meal
                Button {
                    selection = meal
                } label: {
                    Text(meal.title)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(selected ? Theme.brandOnTint : Theme.textPrimary)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(selected ? Theme.brandTint : Theme.bgCard, in: .rect(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12)
                            .stroke(selected ? Theme.brandPrimary : Theme.border))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }
}

// A labelled text box. The unit ("kcal", "g") sits inside it on the right.
struct NutritionField: View {
    let title: String
    @Binding var text: String
    var prompt = ""
    var suffix: String?
    var keyboard: UIKeyboardType = .default
    var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionCaption(title)
            HStack {
                TextField(prompt, text: $text)
                    .keyboardType(keyboard)
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityLabel(suffix == nil ? title : "\(title), \(suffix ?? "")")
                if let suffix {
                    Text(suffix)
                        .foregroundStyle(Theme.textSecondary)
                        .accessibilityHidden(true)
                }
            }
            .padding(14)
            .background(Theme.bgCard, in: .rect(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12)
                .stroke(error == nil ? Theme.border : Theme.dangerText, lineWidth: 1))

            if let error {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(Theme.dangerText)
            }
        }
    }
}

// The big ring on the diary. progress goes from 0 to 1.
struct CalorieRing: View {
    let progress: Double
    var lineWidth: CGFloat = 10

    var body: some View {
        ZStack {
            Circle().stroke(Theme.border, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(Theme.accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.4), value: progress)
        }
    }
}

// "Protein  62g / 120g" with a coloured bar under it
struct MacroBar: View {
    let title: String
    let eaten: Double
    let goal: Int
    let color: Color

    private var progress: Double {
        goal > 0 ? min(1, eaten / Double(goal)) : 0
    }

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text(title)
                    .font(.footnote)
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Text("\(NutritionFormat.gramsShort(eaten)) / \(goal)g")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.border)
                    Capsule().fill(color)
                        .frame(width: geo.size.width * progress)
                }
            }
            .frame(height: 6)
            .animation(.easeOut(duration: 0.4), value: progress)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue("\(Int(eaten.rounded())) of \(goal) grams")
    }
}

// Red filled button for the final "Delete" choice
struct DangerButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Theme.danger.opacity(configuration.isPressed ? 0.8 : 1), in: .rect(cornerRadius: 14))
    }
}

// "Remove this saved food?" and "Remove this meal item?" (Figma: ConfirmFoodRemoval, ConfirmMealItemRemoval)
struct ConfirmRemovalSheet: View {
    let title: String
    let message: String
    let itemTitle: String
    let itemSubtitle: String
    let keepTitle: String
    let deleteTitle: String
    let onDelete: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "trash")
                .font(.title2)
                .foregroundStyle(Theme.dangerText)
                .frame(width: 56, height: 56)
                .background(Theme.dangerBg, in: .circle)
                .accessibilityHidden(true)

            VStack(spacing: 6) {
                Text(title)
                    .font(.title3.bold())
                    .foregroundStyle(Theme.textPrimary)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(itemTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(itemSubtitle)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()
            .accessibilityElement(children: .combine)

            VStack(spacing: 10) {
                Button(keepTitle) { dismiss() }
                    .buttonStyle(.outline)
                Button(deleteTitle) {
                    dismiss()
                    onDelete()
                }
                .buttonStyle(DangerButtonStyle())
            }
        }
        .padding(24)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.bgScreen)
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }
}

// The alert shown when saving or deleting fails
extension View {
    func nutritionAlert(_ viewModel: NutritionViewModel) -> some View {
        alert("Something went wrong",
              isPresented: Binding(get: { viewModel.errorText != nil },
                                   set: { if !$0 { viewModel.errorText = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorText ?? "")
        }
    }
}
