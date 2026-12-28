import Combine
import SwiftUI

/// Card for one planned workout on the schedule.
struct PlannedWorkoutCard: View {
    let workout: PlannedWorkout

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(workout.timeText)
                    .font(.caption)
                    .foregroundStyle(WSTheme.textSecondary)
                Spacer()
                Text("\(workout.durationMinutes) min")
                    .font(.subheadline)
                    .foregroundStyle(WSTheme.textSecondary)
            }

            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(workout.name)
                        .font(.headline)
                        .foregroundStyle(WSTheme.textPrimary)
                    Text(workout.exerciseSummary.isEmpty ? "No exercises added" : workout.exerciseSummary)
                        .font(.caption)
                        .foregroundStyle(WSTheme.textSecondary)
                        .lineLimit(2)
                }
                Spacer(minLength: 8)
                WSTypeChip(type: workout.type)
            }
        }
        .wsCard()
        .contentShape(Rectangle())
    }
}
