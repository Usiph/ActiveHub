import Combine
import SwiftUI

/// Small tile with a label and a value ("Elapsed 24:18").
struct WSStatTile: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(WSTheme.textSecondary)
            Text(value)
                .font(.headline.monospacedDigit())
                .foregroundStyle(WSTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .wsCard(padding: 12)
    }
}

/// Read-only card for an exercise in a saved session.
struct LoggedExerciseSummaryCard: View {
    let exercise: LoggedExercise

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(exercise.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(WSTheme.textPrimary)
                Spacer()
                Text(exercise.type.rawValue)
                    .font(.caption)
                    .foregroundStyle(WSTheme.textSecondary)
            }

            if exercise.usesSets {
                ForEach(Array(exercise.sets.enumerated()), id: \.element.id) { index, set in
                    infoLine("Set \(index + 1)",
                             "\(LoggedExercise.weightText(set.weightKg)) kg × \(set.reps)")
                }
            } else {
                if let distance = exercise.distanceKm {
                    infoLine("Distance", "\(PlannedExercise.formatKm(distance)) km")
                }
                if let minutes = exercise.minutes {
                    infoLine("Time", "\(minutes) min")
                }
                if let pace = exercise.paceText {
                    infoLine("Avg pace", pace)
                }
            }
        }
        .wsCard(padding: 14)
    }

    private func infoLine(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(WSTheme.textSecondary)
            Spacer()
            Text(value)
                .foregroundStyle(WSTheme.textPrimary)
        }
        .font(.subheadline)
    }
}

/// A row in the "Recent sessions" list.
struct SessionRow: View {
    let session: WorkoutSession

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(ScheduleCalendar.shortDayTitle(for: session.startedAt))
                    .font(.caption)
                    .foregroundStyle(WSTheme.brandPrimary)
                Text(session.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(WSTheme.textPrimary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 3) {
                Text("\(session.durationMinutes) min")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(WSTheme.textPrimary)
                Text(session.type.rawValue)
                    .font(.caption)
                    .foregroundStyle(WSTheme.textSecondary)
            }
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(WSTheme.textSecondary)
        }
        .padding(14)
        .contentShape(Rectangle())
    }
}

/// Back chevron that runs a custom action (for screens that must
/// confirm before leaving, or jump back to the plan).
struct WSBackButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.left")
                .font(.body.weight(.semibold))
                .foregroundStyle(WSTheme.brandPrimary)
                .frame(width: 40, height: 40)
                .background(WSTheme.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .accessibilityLabel("Back")
    }
}
