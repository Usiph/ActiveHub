
import Foundation
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore

final class NotificationService {

    private let db = Firestore.firestore()

    var isAvailable: Bool {
        let isPreview =
            ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"

        return FirebaseApp.app() != nil && !isPreview
    }

    private var notificationsRef: CollectionReference {
        let uid = Auth.auth().currentUser?.uid ?? "demo-user"

        return db.collection("users")
            .document(uid)
            .collection("notifications")
    }

    // MARK: - Load

    func loadNotifications() async throws -> [AppNotification] {
        let snapshot = try await notificationsRef
            .order(by: "createdAt", descending: true)
            .getDocuments()

        return snapshot.documents.compactMap {
            AppNotification(
                id: $0.documentID,
                document: $0.data()
            )
        }
    }

    // MARK: - Create

    func addNotification(
        id: String,
        title: String,
        message: String,
        icon: String
    ) async throws {

        let reference = notificationsRef.document(id)
        let existingDocument = try await reference.getDocument()

        // Keep existing notifications and their read status.
        guard !existingDocument.exists else { return }

        let notification = AppNotification(
            id: id,
            title: title,
            message: message,
            icon: icon
        )

        try await reference.setData(notification.document)
    }

    // MARK: - Mark as Read

    func markAsRead(_ notification: AppNotification) async throws {
        try await notificationsRef
            .document(notification.id)
            .updateData(["isRead": true])
    }

    // MARK: - Mark All as Read

    func markAllAsRead() async throws {
        let snapshot = try await notificationsRef
            .whereField("isRead", isEqualTo: false)
            .getDocuments()

        guard !snapshot.documents.isEmpty else { return }

        let batch = db.batch()

        for document in snapshot.documents {
            batch.updateData(
                ["isRead": true],
                forDocument: document.reference
            )
        }

        try await batch.commit()
    }
}
