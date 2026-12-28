import SwiftUI

struct AddWeightEntryView: View {
    // kg or lb from Settings (Feature 1), so the weights change when it's switched
    @AppStorage("useMetric") private var useMetric = true
    // the main screen's view model, so the weight is saved there
    let wellness: WellnessGoalsViewModel

    @State private var viewModel: AddWeightEntryViewModel
    @Environment(\.dismiss) private var dismiss

    // entry is nil when adding a new weight, or the entry to change when editing
    init(wellness: WellnessGoalsViewModel, entry: WeightEntry? = nil) {
        self.wellness = wellness
        if let entry {
            _viewModel = State(initialValue: AddWeightEntryViewModel(entry: entry))
        } else {
            // start with the current weight
            _viewModel = State(initialValue: AddWeightEntryViewModel(currentWeight: wellness.today.currentWeightKg))
        }
    }

    var body: some View {
        let _ = useMetric
        Form {
            Section("Weight") {
                HStack {
                    TextField("0", value: $viewModel.weightValue, format: .number)
                        .keyboardType(.decimalPad)
                    Text(viewModel.unit)
                        .foregroundStyle(Theme.textSecondary)
                }
                if viewModel.triedToSave, let error = viewModel.weightError {
                    Label(error, systemImage: "exclamationmark.circle")
                        .font(.footnote)
                        .foregroundStyle(Theme.dangerText)
                }
            }

            Section("Date") {
                // weights can't be in the future
                DatePicker("Date", selection: $viewModel.date,
                           in: ...Date.now, displayedComponents: .date)
                    // the day can't change when editing, only the weight and note
                    .disabled(viewModel.isEditing)
            }

            Section("Note (optional)") {
                TextField("How are you feeling about your progress?",
                          text: $viewModel.note, axis: .vertical)
                    .lineLimit(3...6)
            }

            Section {
                Button {
                    Task { await save() }
                } label: {
                    Text("Save entry")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .foregroundStyle(Theme.textInverse)
                .listRowBackground(Theme.brandAccent)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.bgScreen)
        .navigationTitle(viewModel.isEditing ? "Edit Weight Entry" : "Add Weight Entry")
        .navigationBarTitleDisplayMode(.inline)
        .tint(Theme.brandPrimary)
        // a second entry on the same day asks before replacing the first
        .confirmationDialog("Replace this day's weight?", isPresented: $viewModel.showReplaceDialog,
                            titleVisibility: .visible) {
            Button("Replace") {
                Task { await saveEntry() }
            }
        } message: {
            Text("There is already a weight saved for this day.")
        }
    }

    // MARK: - Actions

    private func save() async {
        guard viewModel.makeEntry() != nil else { return }

        if !viewModel.isEditing, await wellness.hasWeightEntry(on: viewModel.date) {
            viewModel.showReplaceDialog = true
        } else {
            await saveEntry()
        }
    }

    private func saveEntry() async {
        guard let entry = viewModel.makeEntry() else { return }
        await wellness.addWeightEntry(entry)
        dismiss()
    }
}

#Preview {
    NavigationStack {
        AddWeightEntryView(wellness: WellnessGoalsViewModel())
    }
}
