//
//  UserService.swift
//  ActiveHub
//
//  Created by BP-36-201-01 on 10/12/2026.
//

import Foundation
import FirebaseFirestore

// Everything that reads or writes the account data in Firestore.
// Screens never call Firestore directly. They go through AuthViewModel, which calls this.
enum UserService {

    private static var db: Firestore { Firestore.firestore() }

    // Reads users/{uid}. Returns nil when the document does not exist.
    static func loadUser(id: String) async throws -> AppUser? {
        let snapshot = try await db.collection(Collections.users).document(id).getDocument()
        guard let data = snapshot.data() else { return nil }
        return AppUser(id: id, document: data)
    }

    // Writes Feature 1's fields. merge keeps fields that other features added to the same
    // document (points, streaks, userCode...), so saving a profile never erases them.
    static func saveUser(_ user: AppUser) async throws {
        try await db.collection(Collections.users).document(user.id).setData(user.document, merge: true)
    }

    // Changes only the fields you pass, and leaves the rest of the document alone
    static func updateFields(id: String, _ fields: [String: Any]) async throws {
        try await db.collection(Collections.users).document(id).setData(fields, merge: true)
    }

    // The coach's form, saved for the admin to review: coachApplications/{uid}
    static func saveCoachApplication(userID: String, name: String, specialty: Specialty,
                                     years: Int, certificate: String,
                                     certificateURL: String) async throws {
        let data: [String: Any] = [
            "userID": userID,
            "name": name,
            "specialty": specialty.rawValue,
            "yearsExperience": years,
            "certificate": certificate,          // the file name
            "certificateURL": certificateURL,    // where the admin opens it
            "submittedAt": Timestamp(date: Date())
        ]
        try await db.collection(Collections.coachApplications).document(userID).setData(data)
    }

    // Reads the saved coach application so "Apply again" can fill in the old details
    static func loadCoachApplication(userID: String) async throws -> [String: Any]? {
        let snapshot = try await db.collection(Collections.coachApplications).document(userID).getDocument()
        return snapshot.data()
    }

    // Deletes everything stored for this user (used by Delete account and by Decline)
    static func deleteAllData(id: String) async throws {
        // The documents inside the user's achievements folder (Feature 5)
        let achievementDocs = try await db.collection(Collections.users).document(id)
            .collection(Collections.achievements).getDocuments()
        for document in achievementDocs.documents {
            try await document.reference.delete()
        }

        // Documents other features saved with this user's id
        for collection in Collections.ownedByUser {
            let owned = try await db.collection(collection).whereField("userID", isEqualTo: id).getDocuments()
            for document in owned.documents {
                try await document.reference.delete()
            }
        }

        try await db.collection(Collections.coachApplications).document(id).delete()
        try await db.collection(Collections.users).document(id).delete()
    }
}
