//
//  FoodCatalog.swift
//  ActiveHub
//
//  Feature 4: a starter food list. It is used only while the admin's food library
//  (the "foods" collection, Feature 10) is empty, so Food Search works from day one.
//  The values are typical averages for one portion, not lab values.
//

import Foundation

enum FoodCatalog {
    private static func item(_ id: String, _ name: String, _ category: String, _ portion: String,
                             _ calories: Int, _ protein: Double, _ carbs: Double, _ fat: Double) -> FoodItem {
        FoodItem(id: "starter-\(id)", name: name, category: category, portion: portion,
                 calories: calories, protein: protein, carbs: carbs, fat: fat)
    }

    static let starter: [FoodItem] = [
        // Local dishes
        item("machboos", "Chicken machboos", "Local dish", "1 plate", 620, 38, 70, 20),
        item("machboos-laham", "Machboos laham (lamb)", "Local dish", "1 plate", 680, 36, 68, 28),
        item("muhammar", "Muhammar rice", "Local dish", "1 cup", 290, 5, 52, 6),
        item("balaleet", "Balaleet", "Local dish", "1 plate", 410, 9, 58, 16),
        item("harees", "Harees", "Local dish", "1 bowl", 330, 18, 40, 10),
        item("khobz", "Khobz (local bread)", "Local dish", "1 piece", 130, 4, 26, 1),
        item("samboosa", "Samboosa", "Local dish", "1 piece", 130, 4, 12, 7),
        item("hummus", "Hummus", "Local dish", "100 g", 177, 8, 14, 10),
        item("karak", "Karak tea", "Local dish", "1 cup", 65, 2, 10, 2),

        // Fruit and veg
        item("banana", "Banana", "Fruit and veg", "1 medium", 105, 1.3, 27, 0.4),
        item("apple", "Apple", "Fruit and veg", "1 medium", 95, 0.5, 25, 0.3),
        item("orange", "Orange", "Fruit and veg", "1 medium", 62, 1.2, 15, 0.2),
        item("dates", "Dates", "Fruit and veg", "3 pieces", 200, 1.6, 54, 0.1),
        item("salad", "Side salad", "Fruit and veg", "1 bowl", 80, 2, 10, 4),
        item("cucumber", "Cucumber and tomato salad", "Fruit and veg", "1 bowl", 70, 2, 11, 2),

        // Packaged
        item("oat-milk", "Oat milk", "Packaged", "1 cup (240 ml)", 120, 3, 16, 5),
        item("greek-yogurt", "Greek yogurt", "Packaged", "170 g", 100, 17, 6, 1),
        item("oats", "Oats with milk", "Packaged", "1 bowl", 250, 9, 40, 6),
        item("protein-bar", "Protein bar", "Packaged", "1 bar", 200, 20, 22, 7),
        item("wheat-bread", "Whole wheat bread", "Packaged", "1 slice", 80, 4, 14, 1),
        item("peanut-butter", "Peanut butter", "Packaged", "1 tbsp", 95, 4, 3, 8),

        // Everything else (shown under All)
        item("chicken-breast", "Chicken breast, cooked", "Protein", "100 g", 165, 31, 0, 3.6),
        item("egg", "Boiled egg", "Protein", "1 large", 78, 6, 0.6, 5),
        item("brown-rice", "Brown rice", "Food", "1 cup", 216, 5, 45, 1.8)
    ]
}
