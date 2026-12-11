import Foundation
import FirebaseFirestore

// one weigh-in, saved in users/uid/weights (one per day)
struct WeightEntry: Identifiable {
    var weightKg: Double
    var date: Date
    var note: String = ""

    var id: Date { date }
}

// MARK: - Firestore

extension WeightEntry {
    var document: [String: Any] {
        [
            "weightKg": weightKg,
            "date": Timestamp(date: date),
            "note": note
        ]
    }

    init?(document: [String: Any]) {
        guard let weight = document["weightKg"] as? Double,
              let timestamp = document["date"] as? Timestamp else {
            return nil
        }
        self.init(weightKg: weight,
                  date: timestamp.dateValue(),
                  note: document["note"] as? String ?? "")
    }
}
