import SwiftUI

struct CreateChallengeView: View {
    @State private var viewModel = CreateChallengeViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("e.g. Hydration Week", text: $viewModel.title)
                        .textInputAutocapitalization(.words)
                    if viewModel.triedToSave, let error = viewModel.titleError {
                        errorText(error)
                    }
                }

                Section {
                    Picker("Type", selection: $viewModel.metric) {
                        ForEach(ChallengeMetric.allCases) { metric in
                            Label(metric.title, systemImage: metric.icon).tag(metric)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("What do you compete on?")
                } footer: {
                    Text("Everyone's \(viewModel.metric.title.lowercased()) comes from Wellness Goals. Each day counts up to \(viewModel.metric.format(viewModel.metric.dailyCap)).")
                }

                Section {
                    Picker("How to win", selection: $viewModel.mode) {
                        ForEach(ChallengeMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    if viewModel.mode != .mostTotal {
                        HStack {
                            Text(viewModel.mode == .dailyGoal ? "Goal each day" : "Target")
                            Spacer()
                            TextField("0", text: $viewModel.targetText)
                                .keyboardType(viewModel.metric == .steps ? .numberPad : .decimalPad)
                                .multilineTextAlignment(.trailing)
                                .frame(maxWidth: 120)
                            Text(viewModel.targetUnit)
                                .foregroundStyle(Theme.textSecondary)
                        }
                        if let error = viewModel.targetError {
                            errorText(error)
                        }
                    }
                } header: {
                    Text("How do you win?")
                } footer: {
                    Text(viewModel.mode.explanation)
                }

                Section("When") {
                    // a challenge can't start in the past
                    DatePicker("Starts", selection: $viewModel.startDate,
                               in: Calendar.current.startOfDay(for: .now)...,
                               displayedComponents: .date)
                    Picker("Length", selection: $viewModel.lengthDays) {
                        ForEach(viewModel.lengthOptions, id: \.self) { days in
                            Text("\(days) days").tag(days)
                        }
                    }
                    LabeledContent("Ends", value: viewModel.endDate.formatted(date: .abbreviated, time: .omitted))
                }

                Section("Friends") {
                    NavigationLink {
                        SelectFriendsView(selected: viewModel.friends) { picked in
                            viewModel.friends = picked
                        }
                    } label: {
                        LabeledContent("Invite", value: viewModel.friendsText)
                    }
                    if viewModel.triedToSave, let error = viewModel.friendsError {
                        errorText(error)
                    }
                }

                Section {
                    Button {
                        Task {
                            if await viewModel.create() { dismiss() }
                        }
                    } label: {
                        if viewModel.isSaving {
                            ProgressView().frame(maxWidth: .infinity)
                        } else {
                            Text("Start challenge")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .foregroundStyle(Theme.textInverse)
                    .listRowBackground(Theme.brandAccent)
                    .disabled(viewModel.isSaving)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.bgScreen)
            .onChange(of: viewModel.metric) { viewModel.resetTarget() }
            .onChange(of: viewModel.mode) { viewModel.resetTarget() }
            .navigationTitle("Create Challenge")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .tint(Theme.brandPrimary)
            .alert("Something went wrong", isPresented: showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
    }

    private func errorText(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.circle")
            .font(.footnote)
            .foregroundStyle(Theme.dangerText)
    }

    private var showError: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )
    }
}

#Preview {
    CreateChallengeView()
}
