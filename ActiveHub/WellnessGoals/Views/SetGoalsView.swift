import SwiftUI

struct SetGoalsView: View {
    // kg or lb from Settings (Feature 1), so the weights change when it's switched
    @AppStorage("useMetric") private var useMetric = true
    // the main screen's view model, so we can save the new goals into it
    let wellness: WellnessGoalsViewModel

    @State private var viewModel: SetGoalsViewModel
    @Environment(\.dismiss) private var dismiss

    init(wellness: WellnessGoalsViewModel) {
        self.wellness = wellness
        // start the form with the current goals
        _viewModel = State(initialValue: SetGoalsViewModel(goals: wellness.goals))
    }

    var body: some View {
        let _ = useMetric
        Form {
            Section("Daily water goal") {
                numberRow(value: $viewModel.waterLitres, unit: "L", keyboard: .decimalPad)
                errorText(viewModel.waterError)
            }

            Section("Goal weight") {
                numberRow(value: $viewModel.goalWeight, unit: viewModel.weightUnit, keyboard: .decimalPad)
                errorText(viewModel.weightError)

                Toggle("Target date", isOn: $viewModel.hasTargetDate.animation())
                if viewModel.hasTargetDate {
                    // only future dates can be picked
                    DatePicker("Reach it by", selection: $viewModel.targetDate,
                               in: Date.now..., displayedComponents: .date)
                }
            }

            Section("Daily step goal") {
                numberRow(value: $viewModel.steps, unit: "steps", keyboard: .numberPad)
                errorText(viewModel.stepsError)
            }

            Section {
                numberRow(value: $viewModel.sleepHours, unit: "hours", keyboard: .decimalPad)
                errorText(viewModel.sleepError)
            } header: {
                HStack { Text("Sleep goal"); SleepGuideButton() }
            }

            Section {
                Button(action: save) {
                    Text("Save goals")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .foregroundStyle(Theme.textInverse)
                .listRowBackground(Theme.brandAccent)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.bgScreen)
        .navigationTitle("Set Goals")
        .navigationBarTitleDisplayMode(.inline)
        .tint(Theme.brandPrimary)
    }

    // MARK: - Actions

    private func save() {
        // the view model checks the rules, the view only reacts
        if let newGoals = viewModel.makeGoals() {
            wellness.updateGoals(newGoals)
            dismiss()
        }
    }

    // MARK: - Helpers

    // a text field for a whole number with its unit on the right
    private func numberRow(value: Binding<Int>, unit: String, keyboard: UIKeyboardType) -> some View {
        HStack {
            LiveNumberField(value: value)
                .keyboardType(keyboard)
            Text(unit)
                .foregroundStyle(Theme.textSecondary)
        }
    }

    // same, for decimal numbers
    private func numberRow(value: Binding<Double>, unit: String, keyboard: UIKeyboardType) -> some View {
        HStack {
            LiveNumberField(value: value)
                .keyboardType(keyboard)
            Text(unit)
                .foregroundStyle(Theme.textSecondary)
        }
    }

    // red message under a field, only after the user tried to save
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
        SetGoalsView(wellness: WellnessGoalsViewModel())
    }
}
