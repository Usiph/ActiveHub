import Combine
import SwiftUI

/// "Workout presets": the saved workouts the member can plan again in one tap.
struct WorkoutPresetsView: View {
    @ObservedObject var schedule: WeeklyScheduleViewModel
    /// Called when a preset is picked. nil hides the "Use" buttons.
    let onUse: ((WorkoutPreset) -> Void)?

    @State private var presetToDelete: WorkoutPreset?
    @Environment(\.dismiss) private var dismiss

    init(schedule: WeeklyScheduleViewModel, onUse: ((WorkoutPreset) -> Void)? = nil) {
        self.schedule = schedule
        self.onUse = onUse
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                WSBackHeader(title: "Workout presets")

                Text("A preset keeps a workout's type, duration and exercises, so you can put it on your plan again without building it from scratch.")
                    .font(.footnote)
                    .foregroundStyle(WSTheme.textSecondary)

                if schedule.presets.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "bookmark")
                            .font(.title2)
                            .foregroundStyle(WSTheme.brandPrimary)
                        Text("No presets yet")
                            .font(.headline)
                            .foregroundStyle(WSTheme.textPrimary)
                        Text("Tick \"Save as preset\" when you plan a workout, or tap \"Save as preset\" on a workout in your plan.")
                            .font(.footnote)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(WSTheme.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .wsCard(padding: 24)
                } else {
                    ForEach(schedule.presets) { preset in
                        presetCard(preset)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .background(WSTheme.screenBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .hidesTabBar()
        .alert("Delete this preset?",
               isPresented: Binding(get: { presetToDelete != nil },
                                    set: { if !$0 { presetToDelete = nil } })) {
            Button("Delete", role: .destructive) {
                if let preset = presetToDelete {
                    schedule.deletePreset(preset)
                }
                presetToDelete = nil
            }
            Button("Cancel", role: .cancel) { presetToDelete = nil }
        } message: {
            Text("Workouts already on your plan stay as they are.")
        }
    }

    private func presetCard(_ preset: WorkoutPreset) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(preset.name)
                        .font(.headline)
                        .foregroundStyle(WSTheme.textPrimary)
                    Text(preset.detailText)
                        .font(.caption)
                        .foregroundStyle(WSTheme.textSecondary)
                }
                Spacer()
                WSTypeChip(type: preset.type)
            }

            if !preset.exercises.isEmpty {
                Text(preset.exerciseSummary)
                    .font(.footnote)
                    .foregroundStyle(WSTheme.textSecondary)
                    .lineLimit(2)
            }

            HStack(spacing: 10) {
                if let onUse {
                    Button("Use preset") {
                        onUse(preset)
                        dismiss()
                    }
                    .buttonStyle(WSPrimaryButtonStyle())
                }
                Button {
                    presetToDelete = preset
                } label: {
                    Label("Delete", systemImage: "trash")
                }
                .buttonStyle(WSSecondaryButtonStyle(textColor: WSTheme.dangerText))
                .frame(maxWidth: onUse == nil ? .infinity : 120)
            }
        }
        .wsCard(padding: 14)
    }
}

#Preview {
    NavigationStack {
        WorkoutPresetsView(schedule: WeeklyScheduleViewModel(useCloud: false))
    }
}
