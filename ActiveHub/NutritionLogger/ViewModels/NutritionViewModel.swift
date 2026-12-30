//
//  NutritionViewModel.swift
//  ActiveHub
//
//  Feature 4: the state behind every Nutrition Logger screen. The diary creates one and passes it
//  to the screens it opens, so they all see the same day, entries and saved foods.
//

import Foundation
import Observation

@Observable
final class NutritionViewModel {

    // MARK: - State

    var date = Date()                       // the day shown in the diary
    var entries: [FoodEntry] = []           // foods logged on that day
    var savedFoods: [SavedFood] = []        // My foods
    var library: [FoodItem] = []            // the food list for Food Search
    var isLoading = false
    var isLoadingLibrary = false
    var libraryLoaded = false
    var libraryFailed = false               // true shows the "Food list unavailable" screen
    var savedFoodsLoaded = false
    var loadError: String?                  // shown as a banner on the diary
    var errorText: String?                  // shown as an alert after an action fails
    private(set) var goals = NutritionGoals.fallback
    private(set) var userID: String?

    // MARK: - Setup

    // Called by the diary with the signed-in member. The goals are the daily targets from Feature 1.
    func configure(user: AppUser?) {
        userID = user?.id
        if let user, user.calorieTarget > 0 {
            let fallback = NutritionGoals.fallback
            goals = NutritionGoals(calories: user.calorieTarget,
                                   protein: user.proteinTarget > 0 ? user.proteinTarget : fallback.protein,
                                   carbs: user.carbsTarget > 0 ? user.carbsTarget : fallback.carbs,
                                   fat: user.fatTarget > 0 ? user.fatTarget : fallback.fat)
        }
    }

    // MARK: - The day

    var dayKey: String { DayKey.string(for: date) }
    var isToday: Bool { Calendar.current.isDateInToday(date) }

    // "TUESDAY, NOV 10"
    var dateTitle: String {
        date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()).uppercased()
    }

    func changeDay(by days: Int) {
        date = Calendar.current.date(byAdding: .day, value: days, to: date) ?? date
        entries = []
        Task { await loadDay() }
    }

    func loadDay() async {
        guard let userID else { return }
        let key = dayKey
        isLoading = true
        defer { isLoading = false }
        do {
            let loaded = try await NutritionService.loadEntries(userID: userID, dayKey: key)
            guard key == dayKey else { return }     // the person already moved to another day
            entries = loaded
            loadError = nil
        } catch {
            guard key == dayKey else { return }
            loadError = "We couldn’t load your meals. Pull down to try again."
        }
    }

    // MARK: - Totals

    var eatenCalories: Int { entries.reduce(0) { $0 + $1.totalCalories } }
    var remainingCalories: Int { goals.calories - eatenCalories }
    var calorieProgress: Double {
        goals.calories > 0 ? min(1, Double(eatenCalories) / Double(goals.calories)) : 0
    }
    var proteinEaten: Double { entries.reduce(0) { $0 + $1.totalProtein } }
    var carbsEaten: Double { entries.reduce(0) { $0 + $1.totalCarbs } }
    var fatEaten: Double { entries.reduce(0) { $0 + $1.totalFat } }

    func entries(for meal: MealType) -> [FoodEntry] {
        entries.filter { $0.meal == meal }
    }

    func calories(for meal: MealType) -> Int {
        entries(for: meal).reduce(0) { $0 + $1.totalCalories }
    }

    func protein(for meal: MealType) -> Double {
        entries(for: meal).reduce(0) { $0 + $1.totalProtein }
    }

    // "Oatmeal, banana" under the meal name, or "Not logged yet"
    func summary(for meal: MealType) -> String {
        let names = entries(for: meal).map { $0.name }
        return names.isEmpty ? meal.emptyDetail : names.joined(separator: ", ")
    }

    // MARK: - Logging

    // Adds a food to the day shown in the diary. Returns true when it was saved.
    @discardableResult
    func log(_ draft: FoodDraft, saveToMyFoods: Bool = false) async -> Bool {
        guard let userID else { errorText = "Please sign in again to log food."; return false }
        guard draft.validate().isEmpty, let servings = draft.servingsValue,
              let calories = draft.caloriesValue else { return false }

        let entry = FoodEntry(id: UUID().uuidString, userID: userID, dayKey: dayKey, meal: draft.meal,
                              name: draft.cleanName, portion: draft.cleanPortion, servings: servings,
                              calories: calories, protein: draft.proteinValue, carbs: draft.carbsValue,
                              fat: draft.fatValue, loggedAt: Date())
        do {
            try await NutritionService.saveEntry(entry)
            entries.append(entry)
            if saveToMyFoods { await saveFood(draft) }
            return true
        } catch {
            errorText = "We couldn’t save this food. Check your connection and try again."
            return false
        }
    }

    // One serving of a food from the food list (the + on Food Search)
    @discardableResult
    func log(_ item: FoodItem, servings: Double = 1, meal: MealType) async -> Bool {
        var draft = FoodDraft(meal: meal)
        draft.name = item.name
        draft.portion = item.portion
        draft.servings = NutritionFormat.servings(servings)
        draft.calories = String(item.calories)
        draft.protein = NutritionFormat.grams(item.protein)
        draft.carbs = NutritionFormat.grams(item.carbs)
        draft.fat = NutritionFormat.grams(item.fat)
        return await log(draft)
    }

    // One serving of a saved food (the + on My foods)
    @discardableResult
    func log(_ food: SavedFood, meal: MealType) async -> Bool {
        var draft = FoodDraft(meal: meal)
        draft.name = food.name
        draft.portion = food.portion
        draft.calories = String(food.calories)
        draft.protein = NutritionFormat.grams(food.protein)
        draft.carbs = NutritionFormat.grams(food.carbs)
        draft.fat = NutritionFormat.grams(food.fat)
        return await log(draft)
    }

    // Edit: keeps the same entry (same day and time) with the new values
    @discardableResult
    func update(_ entry: FoodEntry, with draft: FoodDraft) async -> Bool {
        guard draft.validate().isEmpty, let servings = draft.servingsValue,
              let calories = draft.caloriesValue else { return false }

        var updated = entry
        updated.meal = draft.meal
        updated.name = draft.cleanName
        updated.portion = draft.cleanPortion
        updated.servings = servings
        updated.calories = calories
        updated.protein = draft.proteinValue
        updated.carbs = draft.carbsValue
        updated.fat = draft.fatValue
        do {
            try await NutritionService.saveEntry(updated)
            if let index = entries.firstIndex(where: { $0.id == entry.id }) {
                entries[index] = updated
            }
            return true
        } catch {
            errorText = "We couldn’t save your changes. Check your connection and try again."
            return false
        }
    }

    func delete(_ entry: FoodEntry) async {
        do {
            try await NutritionService.deleteEntry(id: entry.id)
            entries.removeAll { $0.id == entry.id }
        } catch {
            errorText = "We couldn’t remove this item. Check your connection and try again."
        }
    }

    // MARK: - My foods

    func loadSavedFoods(force: Bool = false) async {
        guard let userID, force || !savedFoodsLoaded else { return }
        do {
            savedFoods = try await NutritionService.loadSavedFoods(userID: userID)
            savedFoodsLoaded = true
        } catch {
            errorText = "We couldn’t load My foods. Check your connection and try again."
        }
    }

    // Saves the form's values as a food in My foods (nutrition per serving)
    @discardableResult
    func saveFood(_ draft: FoodDraft) async -> Bool {
        guard let userID else { return false }
        guard draft.validate(requireServings: false).isEmpty, let calories = draft.caloriesValue else { return false }

        let food = SavedFood(id: UUID().uuidString, userID: userID, name: draft.cleanName, meal: draft.meal,
                             portion: draft.cleanPortion, calories: calories, protein: draft.proteinValue,
                             carbs: draft.carbsValue, fat: draft.fatValue, createdAt: Date())
        do {
            try await NutritionService.saveSavedFood(food)
            savedFoods.insert(food, at: 0)
            return true
        } catch {
            errorText = "We couldn’t save this food to My foods. Check your connection and try again."
            return false
        }
    }

    func delete(_ food: SavedFood) async {
        do {
            try await NutritionService.deleteSavedFood(id: food.id)
            savedFoods.removeAll { $0.id == food.id }
        } catch {
            errorText = "We couldn’t delete this food. Check your connection and try again."
        }
    }

    // MARK: - Food list

    // Reads the admin's food list. While that list is empty the starter list is used instead.
    func loadLibrary(force: Bool = false) async {
        guard force || !libraryLoaded else { return }
        isLoadingLibrary = true
        defer { isLoadingLibrary = false }
        do {
            let items = try await NutritionService.loadFoodLibrary()
            library = items.isEmpty ? FoodCatalog.starter : items
            libraryLoaded = true
            libraryFailed = false
        } catch {
            libraryFailed = true
        }
    }

    // Foods that match the search text and the chip
    func results(matching text: String, filter: FoodFilter) -> [FoodItem] {
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return library.filter { item in
            let matchesFilter = filter.category == nil || item.category == filter.category
            let matchesText = query.isEmpty || item.name.localizedCaseInsensitiveContains(query)
            return matchesFilter && matchesText
        }
    }
}

// Sample values for #Preview (no sign-in needed)
extension NutritionViewModel {
    static var preview: NutritionViewModel {
        let model = NutritionViewModel()
        let day = DayKey.string(for: Date())
        func entry(_ name: String, _ meal: MealType, _ portion: String, _ kcal: Int, _ p: Double, _ c: Double, _ f: Double) -> FoodEntry {
            FoodEntry(id: UUID().uuidString, userID: "preview", dayKey: day, meal: meal, name: name, portion: portion,
                      servings: 1, calories: kcal, protein: p, carbs: c, fat: f, loggedAt: Date())
        }
        model.entries = [
            entry("Oats with milk", .breakfast, "1 bowl", 250, 9, 40, 6),
            entry("Banana", .breakfast, "1 medium", 105, 1.3, 27, 0.4),
            entry("Chicken grain bowl", .lunch, "1 serving", 540, 38, 60, 14)
        ]
        model.savedFoods = [
            SavedFood(id: "s1", userID: "preview", name: "Greek yogurt bowl", meal: .breakfast, portion: "1 serving",
                      calories: 285, protein: 20, carbs: 30, fat: 8, createdAt: Date()),
            SavedFood(id: "s2", userID: "preview", name: "Lentil soup", meal: .lunch, portion: "1 bowl",
                      calories: 320, protein: 18, carbs: 44, fat: 7, createdAt: Date())
        ]
        model.savedFoodsLoaded = true
        model.library = FoodCatalog.starter
        model.libraryLoaded = true
        return model
    }
}
