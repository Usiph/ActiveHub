

import Foundation
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore

final class CoachNotesService {
    private let db = Firestore.firestore()
    private let collection = "coachNotes"

    var isAvailable: Bool {
        FirebaseApp.app() != nil
    }

    private var notesCollection: CollectionReference {
        db.collection(collection)
    }

    func addNote(_ note: CoachNote) async throws {
        try await notesCollection.document(note.id).setData(note.document)
    }

    func getNotes(forCoach coachID: String) async throws -> [CoachNote] {
        let snapshot = try await notesCollection
            .whereField("coachID", isEqualTo: coachID)
            .getDocuments()

        return snapshot.documents.compactMap {
            CoachNote(id: $0.documentID, document: $0.data())
        }
    }

    func updateNote(_ note: CoachNote) async throws {
        try await notesCollection.document(note.id).setData(note.document)
    }

    func deleteNote(_ note: CoachNote) async throws {
        try await notesCollection.document(note.id).delete()
    }
}
