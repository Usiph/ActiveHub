import SwiftUI
import Charts

struct WeightHistoryView: View {
    // kg or lb from Settings (Feature 1), so the weights change when it's switched
    @AppStorage("useMetric") private var useMetric = true
    // the main screen's view model, it has the goals and the weigh-ins
    let wellness: WellnessGoalsViewModel

    @State private var viewModel: WeightHistoryViewModel

    // compact = iPhone, regular = iPad
    @Environment(\.horizontalSizeClass) private var sizeClass

    // false while another screen is opened on top of this one
    @State private var isOnScreen = false

    // the chart gets taller when the text is bigger
    @ScaledMetric private var chartHeight = 220.0

    init(wellness: WellnessGoalsViewModel) {
        self.wellness = wellness
        _viewModel = State(initialValue: WeightHistoryViewModel(wellness: wellness))
    }

    var body: some View {
        let _ = useMetric
        Group {
            if sizeClass == .regular {
                // iPad: chart on the left, list on the right
                HStack(alignment: .top, spacing: 0) {
                    // each side takes half of the screen
                    ScrollView {
                        summary.padding(Theme.screenPadding)
                    }
                    .frame(maxWidth: .infinity)

                    List { entriesSection }
                        .scrollContentBackground(.hidden)
                        .frame(maxWidth: .infinity)
                }
            } else {
                // iPhone: chart on top, list under it
                List {
                    Section {
                        summary
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())

                    entriesSection
                }
                .scrollContentBackground(.hidden)
            }
        }
        .background(Theme.bgScreen)
        .navigationTitle("Weight History")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    AddWeightEntryView(wellness: wellness)
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add weight entry")
                .tint(Theme.brandPrimary)
            }
        }
        .task {
            await viewModel.load()
        }
        .confirmationDialog("Delete this weigh-in?", isPresented: showDeleteDialog,
                            titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                // read it now, the dialog clears it as it closes
                let item = viewModel.entryToDelete
                Task { await viewModel.confirmDelete(item) }
            }
        } message: {
            Text("This can't be undone.")
        }
        .onAppear { isOnScreen = true }
        .onDisappear { isOnScreen = false }
        .alert("Something went wrong", isPresented: showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(wellness.errorMessage ?? "")
        }
    }

    // MARK: - Chart and summary

    private var summary: some View {
        VStack(spacing: 14) {
            Picker("Range", selection: $viewModel.range) {
                ForEach(WeightHistoryViewModel.Range.allCases) { range in
                    Text(range.rawValue).tag(range)
                }
            }
            .pickerStyle(.segmented)

            chartCard

            HStack(spacing: 12) {
                statCard("Change", value: viewModel.changeText)
                statCard("Lowest", value: viewModel.lowestText)
                statCard("Highest", value: viewModel.highestText)
            }
        }
    }

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Weight", systemImage: "chart.line.uptrend.xyaxis")
                .font(.caption.weight(.bold))
                .textCase(.uppercase)
                .foregroundStyle(Theme.textSecondary)

            if viewModel.shownEntries.isEmpty {
                Text("No weigh-ins in this range yet.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: chartHeight)
            } else {
                chart
            }
        }
        .cardStyle()
    }

    private var chart: some View {
        Chart {
            ForEach(viewModel.shownEntries) { entry in
                LineMark(x: .value("Date", entry.date, unit: .day),
                         y: .value("Weight", WeightFormat.display(entry.weightKg)))
                    .foregroundStyle(Theme.brandPrimary)
                    .interpolationMethod(.catmullRom)

                PointMark(x: .value("Date", entry.date, unit: .day),
                          y: .value("Weight", WeightFormat.display(entry.weightKg)))
                    .foregroundStyle(Theme.brandPrimary)
            }

            // dashed line for the goal weight
            RuleMark(y: .value("Goal", WeightFormat.display(viewModel.goalWeight)))
                .foregroundStyle(Theme.textSecondary)
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [5]))
                .annotation(position: .top, alignment: .leading) {
                    Text("Goal \(WeightFormat.whole(viewModel.goalWeight))")
                        .font(.caption2)
                        .foregroundStyle(Theme.textSecondary)
                }
        }
        // don't start the y axis at 0, or the line looks flat
        .chartYScale(domain: .automatic(includesZero: false))
        .frame(height: chartHeight)
    }

    private func statCard(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
            Text(value)
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }

    // MARK: - List

    private var entriesSection: some View {
        Section("All entries") {
            if viewModel.newestFirst.isEmpty {
                Text("Tap + to add your first weigh-in.")
                    .foregroundStyle(Theme.textSecondary)
            }

            ForEach(viewModel.newestFirst) { entry in
                NavigationLink {
                    AddWeightEntryView(wellness: wellness, entry: entry)
                } label: {
                    entryRow(entry)
                }
                .swipeActions {
                    Button("Delete", systemImage: "trash", role: .destructive) {
                        viewModel.entryToDelete = entry
                    }
                }
            }
        }
        .listRowBackground(Theme.bgCard)
    }

    private func entryRow(_ entry: WeightEntry) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.date.formatted(date: .abbreviated, time: .omitted))
                    .font(.body.weight(.medium))
                    .foregroundStyle(Theme.textPrimary)
                if !entry.note.isEmpty {
                    Text(entry.note)
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(WeightFormat.text(entry.weightKg))
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                if let change = viewModel.changeFromPrevious(entry) {
                    Text(change)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
    }

    // MARK: - Helpers

    private var showDeleteDialog: Binding<Bool> {
        Binding(
            get: { viewModel.entryToDelete != nil },
            set: { if !$0 { viewModel.entryToDelete = nil } }
        )
    }

    private var showError: Binding<Bool> {
        Binding(
            // only show it while this screen is the one on top
            get: { wellness.errorMessage != nil && isOnScreen },
            set: { if !$0 { wellness.errorMessage = nil } }
        )
    }
}

#Preview("Light") {
    NavigationStack {
        WeightHistoryView(wellness: WellnessGoalsViewModel())
    }
}

#Preview("Dark") {
    NavigationStack {
        WeightHistoryView(wellness: WellnessGoalsViewModel())
    }
    .preferredColorScheme(.dark)
}
