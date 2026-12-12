
import Foundation
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore

// MARK: - Coach Notes Service

final class CoachNotesService {

    private let db = Firestore.firestore()

    private let collection = "coachNotes"

    // MARK: - Availability

    var isAvailable: Bool {
        FirebaseApp.app() != nil
    }

    // MARK: - Collection Reference

    private var notesCollection: CollectionReference {
        db.collection(collection)
    }

    // MARK: - Add Note

    func addNote(_ note: CoachNote) async throws {

        let document = notesCollection.document(note.id)

        try await document.setData(note.document)
    }

    // MARK: - Get Notes

    func getNotes(for memberID: String) async throws -> [CoachNote] {

        let snapshot = try await notesCollection
            .whereField("memberID", isEqualTo: memberID)
            .getDocuments()

        return snapshot.documents.compactMap { document in
            CoachNote(
                id: document.documentID,
                document: document.data()
            )
        }
    }

    // MARK: - Update Note

    func updateNote(_ note: CoachNote) async throws {

        let document = notesCollection.document(note.id)

        try await document.setData(note.document)
    }

    // MARK: - Delete Note

    func deleteNote(_ note: CoachNote) async throws {

        let document = notesCollection.document(note.id)

        try await document.delete()
    }
}
