//
//  NutritionService.swift
//  ActiveHub
//
//  Feature 4: everything that reads or writes nutrition data in Firestore.
//  Screens never call Firestore directly. They go through NutritionViewModel, which calls this.
//

import Foundation
import FirebaseFirestore

enum NutritionService {

    private static var db: Firestore { Firestore.firestore() }

    // MARK: - Diary

    // All the foods a member logged on one day, oldest first
    static func loadEntries(userID: String, dayKey: String) async throws -> [FoodEntry] {
        let snapshot = try await db.collection(Collections.foodEntries)
            .whereField("userID", isEqualTo: userID)
            .whereField("dayKey", isEqualTo: dayKey)
            .getDocuments()
        return snapshot.documents
            .compactMap { FoodEntry(id: $0.documentID, document: $0.data()) }
            .sorted { $0.loggedAt < $1.loggedAt }
    }

    // Creates the entry, or replaces it when the id already exists (Edit)
    static func saveEntry(_ entry: FoodEntry) async throws {
        try await db.collection(Collections.foodEntries).document(entry.id).setData(entry.document)
    }

    static func deleteEntry(id: String) async throws {
        try await db.collection(Collections.foodEntries).document(id).delete()
    }

    // MARK: - My foods

    static func loadSavedFoods(userID: String) async throws -> [SavedFood] {
        let snapshot = try await db.collection(Collections.savedFoods)
            .whereField("userID", isEqualTo: userID)
            .getDocuments()
        return snapshot.documents
            .compactMap { SavedFood(id: $0.documentID, document: $0.data()) }
            .sorted { $0.createdAt > $1.createdAt }     // recently saved first
    }

    static func saveSavedFood(_ food: SavedFood) async throws {
        try await db.collection(Collections.savedFoods).document(food.id).setData(food.document)
    }

    // Past diary entries stay: they keep their own copy of the nutrition values
    static func deleteSavedFood(id: String) async throws {
        try await db.collection(Collections.savedFoods).document(id).delete()
    }

    // MARK: - Food list (managed by the admin)

    static func loadFoodLibrary() async throws -> [FoodItem] {
        let snapshot = try await db.collection(Collections.foods).limit(to: 500).getDocuments()
        return snapshot.documents
            .compactMap { FoodItem(id: $0.documentID, document: $0.data()) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
}
