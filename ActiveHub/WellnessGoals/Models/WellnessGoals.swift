import Foundation
import FirebaseFirestore

struct WellnessGoals {
    var waterLitres: Double    // 0.5 - 8 L
    var goalWeightKg: Double   // 30 - 300 kg
    var steps: Int             // 1000 - 50000
    var sleepHours: Double     // 4 - 12 hours
    var targetDate: Date? = nil   // optional date to reach the goal weight
}

// MARK: - Firestore

extension WellnessGoals {
    // the dictionary saved to Firestore
    var document: [String: Any] {
        var data: [String: Any] = [
            "waterLitres": waterLitres,
            "goalWeightKg": goalWeightKg,
            "steps": steps,
            "sleepHours": sleepHours
        ]
        if let targetDate { data["targetDate"] = Timestamp(date: targetDate) }
        return data
    }

    // build the goals back from a Firestore document
    init?(document: [String: Any]) {
        guard let water = document["waterLitres"] as? Double,
              let weight = document["goalWeightKg"] as? Double,
              let steps = document["steps"] as? Int,
              let sleep = document["sleepHours"] as? Double else {
            return nil
        }
        self.init(waterLitres: water,
                  goalWeightKg: weight,
                  steps: steps,
                  sleepHours: sleep,
                  targetDate: (document["targetDate"] as? Timestamp)?.dateValue())
    }
}
