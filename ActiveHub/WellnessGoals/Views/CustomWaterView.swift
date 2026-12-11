import SwiftUI

struct CustomWaterView: View {
    // the main screen's view model, so the water gets added there
    let wellness: WellnessGoalsViewModel

    @State private var viewModel = CustomWaterViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        TextField("350", value: $viewModel.amountMl, format: .number)
                            .keyboardType(.numberPad)
                        Text("ml")
                            .foregroundStyle(Theme.textSecondary)
                    }
                    if viewModel.triedToAdd, let error = viewModel.amountError {
                        Label(error, systemImage: "exclamationmark.circle")
                            .font(.footnote)
                            .foregroundStyle(Theme.dangerText)
                    }
                } header: {
                    Text("Amount")
                } footer: {
                    Text("Add a custom amount, from 50 to 2,000 ml.")
                }

                Section {
                    Button(action: add) {
                        Text("Add water")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .foregroundStyle(Theme.textInverse)
                    .listRowBackground(Theme.brandAccent)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.bgScreen)
            .navigationTitle("Custom Water Amount")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .tint(Theme.brandPrimary)
        }
        // a sheet that sits at half height
        .presentationDetents([.medium])
    }

    private func add() {
        if let litres = viewModel.litresToAdd() {
            wellness.addWater(litres: litres)
            dismiss()
        }
    }
}

#Preview {
    Text("Main screen")
        .sheet(isPresented: .constant(true)) {
            CustomWaterView(wellness: WellnessGoalsViewModel())
        }
}
