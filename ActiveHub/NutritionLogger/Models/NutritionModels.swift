//
//  NutritionModels.swift
//  ActiveHub
//
//  Feature 4 (Yousuf): Nutrition Logger. The data shapes for the diary, My foods and the food list.
//

import Foundation
import FirebaseFirestore

// MARK: - Meals

enum MealType: String, CaseIterable, Identifiable, Hashable {
    case breakfast, lunch, dinner, snack

    var id: String { rawValue }

    // name on the meal chips and screen titles
    var title: String {
        switch self {
        case .breakfast: return "Breakfast"
        case .lunch: return "Lunch"
        case .dinner: return "Dinner"
        case .snack: return "Snack"
        }
    }

    // name on the diary row
    var diaryTitle: String {
        self == .snack ? "Snacks" : title
    }

    // line under the name when nothing is logged
    var emptyDetail: String {
        self == .snack ? "Add a snack" : "Not logged yet"
    }

    // the meal that fits the time of day, used by the + button at the top of the diary
    static func suggested(at date: Date = Date()) -> MealType {
        let hour = Calendar.current.component(.hour, from: date)
        switch hour {
        case 4..<11: return .breakfast
        case 11..<16: return .lunch
        case 16..<21: return .dinner
        default: return .snack
        }
    }
}

// MARK: - Day key

// Diary entries are saved with the day they belong to ("2026-11-10"), in the phone's time zone,
// so one day can be read with a single query.
enum DayKey {
    static func string(for date: Date) -> String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}

// MARK: - A food in the diary: foodEntries/{id}

struct FoodEntry: Identifiable, Hashable {
    let id: String
    var userID: String
    var dayKey: String
    var meal: MealType
    var name: String
    var portion: String        // for example "1 bowl · 300 g"
    var servings: Double
    // Everything below is PER SERVING. The totals are worked out with the servings.
    var calories: Int
    var protein: Double
    var carbs: Double
    var fat: Double
    var loggedAt: Date

    var totalCalories: Int { Int((Double(calories) * servings).rounded()) }
    var totalProtein: Double { protein * servings }
    var totalCarbs: Double { carbs * servings }
    var totalFat: Double { fat * servings }

    // "1 bowl · 250 kcal" or "2 × 1 bowl · 500 kcal"
    var summary: String {
        let amount = servings == 1 ? portion : "\(NutritionFormat.servings(servings)) × \(portion)"
        return "\(amount) · \(totalCalories) kcal"
    }

    init(id: String, userID: String, dayKey: String, meal: MealType, name: String, portion: String,
         servings: Double, calories: Int, protein: Double, carbs: Double, fat: Double, loggedAt: Date) {
        self.id = id
        self.userID = userID
        self.dayKey = dayKey
        self.meal = meal
        self.name = name
        self.portion = portion
        self.servings = servings
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.loggedAt = loggedAt
    }

    init?(id: String, document: [String: Any]) {
        guard let userID = document["userID"] as? String,
              let dayKey = document["dayKey"] as? String,
              let name = document["name"] as? String,
              let meal = MealType(rawValue: document["meal"] as? String ?? "") else {
            return nil
        }
        self.id = id
        self.userID = userID
        self.dayKey = dayKey
        self.meal = meal
        self.name = name
        self.portion = document["portion"] as? String ?? "1 serving"
        self.servings = document.number("servings") ?? 1
        self.calories = Int((document.number("calories") ?? 0).rounded())
        self.protein = document.number("protein") ?? 0
        self.carbs = document.number("carbs") ?? 0
        self.fat = document.number("fat") ?? 0
        self.loggedAt = (document["loggedAt"] as? Timestamp)?.dateValue() ?? Date()
    }

    var document: [String: Any] {
        [
            "userID": userID,
            "dayKey": dayKey,
            "meal": meal.rawValue,
            "name": name,
            "portion": portion,
            "servings": servings,
            "calories": calories,
            "protein": protein,
            "carbs": carbs,
            "fat": fat,
            "loggedAt": Timestamp(date: loggedAt)
        ]
    }
}

// MARK: - A saved food (My foods): savedFoods/{id}

struct SavedFood: Identifiable, Hashable {
    let id: String
    var userID: String
    var name: String
    var meal: MealType         // the meal it was saved from, shown under the name
    var portion: String
    var calories: Int          // per serving
    var protein: Double
    var carbs: Double
    var fat: Double
    var createdAt: Date

    var summary: String { "\(meal.title) · \(portion)" }

    init(id: String, userID: String, name: String, meal: MealType, portion: String,
         calories: Int, protein: Double, carbs: Double, fat: Double, createdAt: Date) {
        self.id = id
        self.userID = userID
        self.name = name
        self.meal = meal
        self.portion = portion
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.createdAt = createdAt
    }

    init?(id: String, document: [String: Any]) {
        guard let userID = document["userID"] as? String,
              let name = document["name"] as? String else {
            return nil
        }
        self.id = id
        self.userID = userID
        self.name = name
        self.meal = MealType(rawValue: document["meal"] as? String ?? "") ?? .breakfast
        self.portion = document["portion"] as? String ?? "1 serving"
        self.calories = Int((document.number("calories") ?? 0).rounded())
        self.protein = document.number("protein") ?? 0
        self.carbs = document.number("carbs") ?? 0
        self.fat = document.number("fat") ?? 0
        self.createdAt = (document["createdAt"] as? Timestamp)?.dateValue() ?? Date()
    }

    var document: [String: Any] {
        [
            "userID": userID,
            "name": name,
            "meal": meal.rawValue,
            "portion": portion,
            "calories": calories,
            "protein": protein,
            "carbs": carbs,
            "fat": fat,
            "createdAt": Timestamp(date: createdAt)
        ]
    }
}

// MARK: - A food from the food list: foods/{id}
// The admin manages this list in Library > Foods (Feature 10). Nutrition values are per portion.

struct FoodItem: Identifiable, Hashable {
    let id: String
    var name: String
    var category: String       // "Local dish", "Packaged", "Fruit and veg" (or anything else the admin types)
    var portion: String        // for example "1 plate"
    var calories: Int
    var protein: Double
    var carbs: Double
    var fat: Double

    var summary: String { "\(portion) · \(calories) kcal" }
    var isLocalDish: Bool { category == FoodFilter.localDishCategory }

    init(id: String, name: String, category: String, portion: String,
         calories: Int, protein: Double, carbs: Double, fat: Double) {
        self.id = id
        self.name = name
        self.category = category
        self.portion = portion
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
    }

    // Hidden foods (visible = false) are left out of the search
    init?(id: String, document: [String: Any]) {
        guard let name = document["name"] as? String,
              document["visible"] as? Bool ?? true else {
            return nil
        }
        self.id = id
        self.name = name
        self.category = document["category"] as? String ?? "Food"
        self.portion = document["portion"] as? String ?? "1 serving"
        self.calories = Int((document.number("calories") ?? 0).rounded())
        self.protein = document.number("protein") ?? 0
        self.carbs = document.number("carbs") ?? 0
        self.fat = document.number("fat") ?? 0
    }
}

// The chips on the Food Search screen
enum FoodFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case local = "Local dishes"
    case packaged = "Packaged"
    case fruitVeg = "Fruit and veg"

    var id: String { rawValue }

    static let localDishCategory = "Local dish"

    // the category text saved in foods/{id}.category
    var category: String? {
        switch self {
        case .all: return nil
        case .local: return Self.localDishCategory
        case .packaged: return "Packaged"
        case .fruitVeg: return "Fruit and veg"
        }
    }
}

// MARK: - Daily goals (from the targets saved in Feature 1)

struct NutritionGoals {
    var calories: Int
    var protein: Int
    var carbs: Int
    var fat: Int

    // used when the member has no targets saved yet
    static let fallback = NutritionGoals(calories: 2000, protein: 120, carbs: 220, fat: 70)
}

// MARK: - The form on Manual entry / Edit

struct FoodDraft {
    var name = ""
    var meal: MealType
    var servings = "1"
    var portion = ""
    var calories = ""
    var protein = ""
    var carbs = ""
    var fat = ""

    struct Errors {
        var name: String?
        var servings: String?
        var portion: String?
        var calories: String?
        var protein: String?
        var carbs: String?
        var fat: String?

        var isEmpty: Bool {
            [name, servings, portion, calories, protein, carbs, fat].allSatisfy { $0 == nil }
        }
    }

    init(meal: MealType) {
        self.meal = meal
    }

    init(entry: FoodEntry) {
        self.name = entry.name
        self.meal = entry.meal
        self.servings = NutritionFormat.servings(entry.servings)
        self.portion = entry.portion
        self.calories = String(entry.calories)
        self.protein = NutritionFormat.grams(entry.protein)
        self.carbs = NutritionFormat.grams(entry.carbs)
        self.fat = NutritionFormat.grams(entry.fat)
    }

    // Reads a number the way people type it ("12.5" or "12,5")
    static func number(_ text: String) -> Double? {
        let cleaned = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        return Double(cleaned)
    }

    var cleanName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    var cleanPortion: String {
        let text = portion.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? "1 serving" : text
    }
    var servingsValue: Double? { Self.number(servings) }
    var caloriesValue: Int? { Self.number(calories).map { Int($0.rounded()) } }
    var proteinValue: Double { Self.number(protein) ?? 0 }
    var carbsValue: Double { Self.number(carbs) ?? 0 }
    var fatValue: Double { Self.number(fat) ?? 0 }

    // requireServings is false when only saving a food to My foods
    func validate(requireServings: Bool = true) -> Errors {
        var errors = Errors()

        if cleanName.isEmpty {
            errors.name = "Enter a food name."
        } else if cleanName.count > 60 {
            errors.name = "Use 60 characters or fewer."
        }

        if requireServings {
            if let value = servingsValue {
                if value <= 0 { errors.servings = "Enter more than 0 servings." }
                else if value > 50 { errors.servings = "Enter 50 servings or fewer." }
            } else {
                errors.servings = "Enter the number of servings."
            }
        }

        if portion.trimmingCharacters(in: .whitespacesAndNewlines).count > 40 {
            errors.portion = "Use 40 characters or fewer."
        }

        if let value = Self.number(calories) {
            if value < 0 { errors.calories = "Calories can’t be negative." }
            else if value > 5000 { errors.calories = "Enter 5,000 kcal or fewer per serving." }
        } else {
            errors.calories = "Enter the calories per serving."
        }

        errors.protein = macroError(protein)
        errors.carbs = macroError(carbs)
        errors.fat = macroError(fat)
        return errors
    }

    // macros can be left empty (counted as 0)
    private func macroError(_ text: String) -> String? {
        if text.trimmingCharacters(in: .whitespaces).isEmpty { return nil }
        guard let value = Self.number(text) else { return "Enter a number." }
        if value < 0 { return "Can’t be negative." }
        if value > 500 { return "Enter 500 g or less." }
        return nil
    }
}

// MARK: - Text for the screens

enum NutritionFormat {
    // 1 -> "1", 1.5 -> "1.5"
    static func servings(_ value: Double) -> String {
        value == value.rounded() ? String(Int(value)) : String(format: "%g", (value * 100).rounded() / 100)
    }

    // grams without a trailing ".0"
    static func grams(_ value: Double) -> String {
        value == 0 ? "" : servings(value)
    }

    // "62g"
    static func gramsShort(_ value: Double) -> String {
        "\(Int(value.rounded()))g"
    }
}

extension Dictionary where Key == String, Value == Any {
    // Firestore returns whole numbers as Int and the others as Double
    func number(_ key: String) -> Double? {
        (self[key] as? NSNumber)?.doubleValue
    }
}
