import Foundation

struct DailyWellness {
    var waterLitres: Double
    var sleepHours: Double
    var steps: Int
    var currentWeightKg: Double
    var startWeightKg: Double   // first weight, we need it for the weight bar
    var mood: Mood? = nil       // from the daily check-in
    var note: String = ""       // optional note from the daily check-in
}

// MARK: - Firestore

extension DailyWellness {
    // the dictionary saved to Firestore (one document per day)
    var document: [String: Any] {
        var data: [String: Any] = [
            "waterLitres": waterLitres,
            "sleepHours": sleepHours,
            "steps": steps,
            "currentWeightKg": currentWeightKg,
            "startWeightKg": startWeightKg,
            "note": note
        ]
        if let mood { data["mood"] = mood.rawValue }
        return data
    }

    // build the day back from a Firestore document
    init?(document: [String: Any]) {
        guard let water = document["waterLitres"] as? Double,
              let sleep = document["sleepHours"] as? Double,
              let steps = document["steps"] as? Int,
              let current = document["currentWeightKg"] as? Double,
              let start = document["startWeightKg"] as? Double else {
            return nil
        }
        self.init(waterLitres: water,
                  sleepHours: sleep,
                  steps: steps,
                  currentWeightKg: current,
                  startWeightKg: start,
                  mood: Mood(rawValue: document["mood"] as? String ?? ""),
                  note: document["note"] as? String ?? "")
    }
}
