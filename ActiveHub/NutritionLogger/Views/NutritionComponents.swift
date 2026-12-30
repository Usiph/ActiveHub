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

// Meal icons used across the diary, picker chips, and meal screens
extension MealType {
    var icon: String {
        switch self {
        case .breakfast: return "sunrise.fill"
        case .lunch: return "sun.max.fill"
        case .dinner: return "moon.stars.fill"
        case .snack: return "leaf.fill"
        }
    }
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
            .tracking(0.4)
            .foregroundStyle(Theme.textSecondary)
            .accessibilityAddTraits(.isHeader)
    }
}

// Responsive Breakfast, Lunch, Dinner, Snack selector (4 across on regular phones, 2×2 on compact/large text)
struct MealChips: View {
    @Binding var selection: MealType

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                ForEach(MealType.allCases) { meal in
                    chip(meal)
                }
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(MealType.allCases) { meal in
                    chip(meal)
                }
            }
        }
    }

    private func chip(_ meal: MealType) -> some View {
        let selected = selection == meal
        return Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                selection = meal
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: meal.icon)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(selected ? Theme.brandPrimary : Theme.textSecondary)
                    .accessibilityHidden(true)
                Text(meal.title)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .foregroundStyle(selected ? Theme.brandOnTint : Theme.textPrimary)
            }
            .frame(maxWidth: .infinity, minHeight: 54)
            .padding(.horizontal, 6)
            .background(selected ? Theme.brandTint : Theme.bgCard, in: .rect(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(selected ? Theme.brandPrimary : Theme.border, lineWidth: selected ? 1.5 : 1)
            )
            .contentShape(.rect(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: selected)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

// Reusable search box with focus highlight and clear button
struct NutritionSearchField: View {
    @Binding var text: String
    var prompt: String
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(isFocused ? Theme.brandPrimary : Theme.textSecondary)
                .accessibilityHidden(true)

            TextField(prompt, text: $text)
                .focused($isFocused)
                .submitLabel(.search)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .foregroundStyle(Theme.textPrimary)

            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.body)
                        .foregroundStyle(Theme.textSecondary)
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.leading, 14)
        .padding(.trailing, text.isEmpty ? 14 : 0)
        .frame(minHeight: 48)
        .background(Theme.bgCard, in: .rect(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isFocused ? Theme.brandPrimary : Theme.border, lineWidth: isFocused ? 1.5 : 1)
        )
        .animation(.easeInOut(duration: 0.15), value: isFocused)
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
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionCaption(title)
            HStack(spacing: 6) {
                TextField(prompt, text: $text)
                    .focused($isFocused)
                    .keyboardType(keyboard)
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityLabel(suffix == nil ? title : "\(title), \(suffix ?? "")")
                if let suffix {
                    Text(suffix)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.textSecondary)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 48)
            .background(Theme.bgCard, in: .rect(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(borderColor, lineWidth: isFocused || error != nil ? 1.5 : 1)
            )
            .contentShape(.rect(cornerRadius: 12))
            .onTapGesture { isFocused = true }

            if let error {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(Theme.dangerText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var borderColor: Color {
        if error != nil { return Theme.dangerText }
        return isFocused ? Theme.brandPrimary : Theme.border
    }
}

// Compact macro pill readout (e.g. "P 22g") used on meal and food rows
struct MacroSummaryLine: View {
    let protein: Double
    let carbs: Double
    let fat: Double

    var body: some View {
        HStack(spacing: 10) {
            item("P", value: protein, color: MacroColors.protein)
            item("C", value: carbs, color: MacroColors.carbs)
            item("F", value: fat, color: MacroColors.fat)
        }
        .font(.caption2.weight(.semibold))
        .monospacedDigit()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Protein \(Int(protein.rounded())) grams, Carbs \(Int(carbs.rounded())) grams, Fat \(Int(fat.rounded())) grams")
    }

    private func item(_ label: String, value: Double, color: Color) -> some View {
        HStack(spacing: 3) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            Text("\(label) \(NutritionFormat.gramsShort(value))")
                .foregroundStyle(Theme.textSecondary)
        }
    }
}

// The big ring on the diary. progress goes from 0 to 1.
struct CalorieRing: View {
    let progress: Double
    var isOver = false
    var lineWidth: CGFloat = 12

    var body: some View {
        ZStack {
            Circle()
                .stroke(Theme.border.opacity(0.6), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(isOver ? Theme.dangerText : Theme.brandAccent,
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.45), value: progress)
                .animation(.easeInOut(duration: 0.25), value: isOver)
        }
    }
}

// "Protein  62g / 120g  (58g left)" with a coloured bar under it
struct MacroBar: View {
    let title: String
    let eaten: Double
    let goal: Int
    let color: Color

    private var progress: Double {
        goal > 0 ? min(1, eaten / Double(goal)) : 0
    }

    private var difference: Int {
        goal - Int(eaten.rounded())
    }

    var body: some View {
        VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Circle()
                    .fill(color)
                    .frame(width: 8, height: 8)
                    .accessibilityHidden(true)

                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)

                Spacer(minLength: 4)

                Text("\(NutritionFormat.gramsShort(eaten)) / \(goal)g")
                    .font(.footnote.weight(.medium))
                    .monospacedDigit()
                    .foregroundStyle(difference < 0 ? Theme.dangerText : Theme.textPrimary)

                if goal > 0 {
                    Text(difference < 0 ? "(\(abs(difference))g over)" : "(\(difference)g left)")
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(difference < 0 ? Theme.dangerText : Theme.textSecondary)
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.border.opacity(0.6))
                    Capsule().fill(difference < 0 ? Theme.dangerText : color)
                        .frame(width: geo.size.width * progress)
                }
            }
            .frame(height: 8)
            .animation(.easeOut(duration: 0.4), value: progress)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue("\(Int(eaten.rounded())) of \(goal) grams, \(abs(difference)) grams \(difference < 0 ? "over" : "left")")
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
        ScrollView {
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
                        .multilineTextAlignment(.center)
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
        }
        .background(Theme.bgScreen)
        .presentationDetents([.medium, .large])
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

