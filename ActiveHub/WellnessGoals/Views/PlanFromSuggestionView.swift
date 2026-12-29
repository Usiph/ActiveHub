import SwiftUI

// a workout suggestion ("45 minute walk", "10 minute stretching") opens
// "Plan a workout" from Feature 3 (Saeed's screen, not changed), with today already picked
// the suggestion is only marked Done if a workout was really saved
struct PlanFromSuggestionView: View {
    let onSaved: () -> Void

    // Feature 3's schedule view model, it saves the workout to Firestore and sets its reminder
    @StateObject private var schedule = WeeklyScheduleViewModel()
    @State private var countBefore: Int?

    var body: some View {
        NavigationStack {
            if countBefore == nil {
                // load first, so the workout is saved to Firestore and not only on the phone
                ProgressView("Opening your plan…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Theme.bgScreen)
                    .task {
                        await schedule.load()
                        countBefore = schedule.workouts.count
                    }
            } else {
                PlanWorkoutView(schedule: schedule, preselectedDay: Weekday(date: .now))
            }
        }
        .onDisappear {
            if let countBefore, schedule.workouts.count > countBefore {
                onSaved()
            }
        }
    }
}
