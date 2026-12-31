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

// MARK: - Sample data

extension WeightEntry {
    // fake weigh-ins for previews, one every 10 days going down from 80 kg
    static let samples: [WeightEntry] = {
        let weights = [80.0, 79.2, 78.5, 77.9, 76.8, 76.1, 75.0, 74.6, 73.8]
        return weights.enumerated().map { index, weight in
            let daysAgo = (weights.count - 1 - index) * 10
            let date = Calendar.current.date(byAdding: .day, value: -daysAgo, to: .now) ?? .now
            return WeightEntry(weightKg: weight, date: date)
        }
    }()
}
