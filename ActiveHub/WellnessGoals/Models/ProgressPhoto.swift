import Foundation
import FirebaseFirestore

// one progress photo, the image itself is on Cloudinary and only the link is in Firestore
// saved in users/uid/progressPhotos
struct ProgressPhoto: Identifiable {
    var id: String          // the Firestore document name
    var imageURL: String
    var date: Date
    var weightKg: Double    // the weight on the day the photo was taken
    var note: String = ""
}

// MARK: - Firestore

extension ProgressPhoto {
    var document: [String: Any] {
        [
            "imageURL": imageURL,
            "date": Timestamp(date: date),
            "weightKg": weightKg,
            "note": note
        ]
    }

    init?(id: String, document: [String: Any]) {
        guard let url = document["imageURL"] as? String,
              let timestamp = document["date"] as? Timestamp else {
            return nil
        }
        self.init(id: id,
                  imageURL: url,
                  date: timestamp.dateValue(),
                  weightKg: document["weightKg"] as? Double ?? 0,
                  note: document["note"] as? String ?? "")
    }
}

// MARK: - Sample data

extension ProgressPhoto {
    // empty links show the placeholder, so previews work without internet
    // newest first, the same order Firestore gives back
    static let samples: [ProgressPhoto] = [
        ProgressPhoto(id: "3", imageURL: "", date: .now, weightKg: 73.8),
        ProgressPhoto(id: "2", imageURL: "", date: .now.addingTimeInterval(-30 * 86_400), weightKg: 77.9),
        ProgressPhoto(id: "1", imageURL: "", date: .now.addingTimeInterval(-60 * 86_400), weightKg: 80)
    ]
}
