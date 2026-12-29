import SwiftUI

struct DailyCheckInView: View {
    // the main screen's view model, so the check-in is saved there
    let wellness: WellnessGoalsViewModel

    @State private var viewModel: DailyCheckInViewModel
    @State private var showDeleteDialog = false
    @Environment(\.dismiss) private var dismiss

    init(wellness: WellnessGoalsViewModel) {
        self.wellness = wellness
        // start the form with today's values
        _viewModel = State(initialValue: DailyCheckInViewModel(day: wellness.today))
    }

    var body: some View {
        Form {
            Section("Water") {
                numberRow(value: $viewModel.waterLitres, unit: "L")
                errorText(viewModel.waterError)
            }

            Section {
                numberRow(value: $viewModel.sleepHours, unit: "hours")
                errorText(viewModel.sleepError)
            } header: {
                // the (i) explains that 7.5 means 7 h 30 min
                HStack { Text("Sleep"); SleepGuideButton() }
            }

            Section("Steps") {
                HStack {
                    LiveNumberField(value: $viewModel.steps)
                        .keyboardType(.numberPad)
                    Text("steps")
                        .foregroundStyle(Theme.textSecondary)
                }
                errorText(viewModel.stepsError)
            }

            Section("How are you feeling?") {
                Picker("Mood", selection: $viewModel.mood) {
                    ForEach(Mood.allCases) { mood in
                        Text(mood.title).tag(Optional(mood))
                    }
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
            }

            Section("Note (optional)") {
                TextField("Add a note...", text: $viewModel.note, axis: .vertical)
                    .lineLimit(3...6)
            }

            Section {
                Button(action: save) {
                    Text("Save check-in")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .foregroundStyle(Theme.textInverse)
                .listRowBackground(Theme.brandAccent)
            }

            Section {
                // destructive, so the system shows it in red
                Button("Delete today's check-in", role: .destructive) {
                    showDeleteDialog = true
                }
                .frame(maxWidth: .infinity)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.bgScreen)
        .navigationTitle("Daily Check-in")
        .navigationBarTitleDisplayMode(.inline)
        .tint(Theme.brandPrimary)
        // asks before deleting, like the HIG says for destructive actions
        .confirmationDialog("Delete today's check-in?", isPresented: $showDeleteDialog,
                            titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                wellness.deleteCheckIn()
                dismiss()
            }
        } message: {
            Text("Today's water, sleep, steps and note will be cleared.")
        }
    }

    // MARK: - Actions

    private func save() {
        if let day = viewModel.makeDay() {
            wellness.saveCheckIn(day)
            dismiss()
        }
    }

    // MARK: - Helpers

    private func numberRow(value: Binding<Double>, unit: String) -> some View {
        HStack {
            LiveNumberField(value: value)
                .keyboardType(.decimalPad)
            Text(unit)
                .foregroundStyle(Theme.textSecondary)
        }
    }

    @ViewBuilder
    private func errorText(_ message: String?) -> some View {
        if viewModel.triedToSave, let message {
            Label(message, systemImage: "exclamationmark.circle")
                .font(.footnote)
                .foregroundStyle(Theme.dangerText)
        }
    }
}

#Preview {
    NavigationStack {
        DailyCheckInView(wellness: WellnessGoalsViewModel())
    }
}
