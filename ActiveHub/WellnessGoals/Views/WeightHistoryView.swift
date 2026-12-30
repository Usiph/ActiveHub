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
        chartCard
    }

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            // what the chart is: the title, the dates and the range
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Weight over time")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Text("\(viewModel.rangeText) · \(viewModel.countText)")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer()
                Picker("Range", selection: $viewModel.range) {
                    ForEach(WeightHistoryViewModel.Range.allCases) { range in
                        Text(range.rawValue).tag(range)
                    }
                }
                .pickerStyle(.menu)
                // inside a List the picker shows its name too, so it's hidden
                .labelsHidden()
                .tint(Theme.brandPrimary)
            }

            if viewModel.shownEntries.isEmpty {
                Text("No weigh-ins in this range yet.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, minHeight: chartHeight)
            } else {
                chart
                Text(viewModel.selectedEntry == nil ? "Tap the chart to see a weigh-in." : " ")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }

            // the numbers for this range
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                statBox("Change", value: viewModel.changeText)
                statBox("To goal", value: viewModel.toGoalText)
                statBox("Lowest", value: viewModel.lowestText)
                statBox("Highest", value: viewModel.highestText)
            }
        }
        .padding(14)
        .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
        .onChange(of: viewModel.range) { viewModel.selectedDate = nil }
    }

    private var chart: some View {
        Chart {
            ForEach(viewModel.shownEntries) { entry in
                // soft orange under the line
                AreaMark(x: .value("Date", entry.date, unit: .day),
                         yStart: .value("Bottom", viewModel.yDomain.lowerBound),
                         yEnd: .value("Weight", WeightFormat.display(entry.weightKg)))
                    .foregroundStyle(LinearGradient(colors: [Theme.brandPrimary.opacity(0.35), Theme.brandPrimary.opacity(0.02)],
                                                    startPoint: .top, endPoint: .bottom))
                    .interpolationMethod(.monotone)

                // monotone doesn't swing past the real weights like a curve can
                LineMark(x: .value("Date", entry.date, unit: .day),
                         y: .value("Weight", WeightFormat.display(entry.weightKg)))
                    .foregroundStyle(Theme.brandPrimary)
                    .lineStyle(StrokeStyle(lineWidth: 2.5))
                    .interpolationMethod(.monotone)

                PointMark(x: .value("Date", entry.date, unit: .day),
                          y: .value("Weight", WeightFormat.display(entry.weightKg)))
                    .foregroundStyle(Theme.brandPrimary)
                    .symbolSize(entry.id == viewModel.selectedEntry?.id ? 150 : 50)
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

            // the weigh-in that was tapped, with its weight and the change on top
            if let entry = viewModel.selectedEntry {
                RuleMark(x: .value("Date", entry.date, unit: .day))
                    .foregroundStyle(Theme.textSecondary.opacity(0.35))
                    .annotation(position: .top, spacing: 4,
                                overflowResolution: .init(x: .fit(to: .chart), y: .fit(to: .chart))) {
                        VStack(spacing: 2) {
                            Text(viewModel.dateText(entry))
                                .font(.caption2)
                                .foregroundStyle(Theme.textSecondary)
                            Text(WeightFormat.text(entry.weightKg))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Theme.textPrimary)
                            if let change = viewModel.changeFromPrevious(entry) {
                                Text("\(change) since last")
                                    .font(.caption2)
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Theme.bgScreen, in: .rect(cornerRadius: 8))
                    }
            }
        }
        // a tap picks a day and it stays picked (the built-in selection only shows while a finger is down)
        .chartGesture { proxy in
            SpatialTapGesture().onEnded { tap in
                proxy.selectXValue(at: tap.location.x)
            }
        }
        .chartXSelection(value: $viewModel.selectedDate)
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine()
                AxisValueLabel(format: .dateTime.day().month(.abbreviated))
            }
        }
        // the goal is always in view, and the line isn't squashed flat
        .chartYScale(domain: viewModel.yDomain)
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 4))
        }
        .frame(height: chartHeight)
        .accessibilityLabel("Weight over time, \(viewModel.rangeText). Change \(viewModel.changeText).")
    }

    private func statBox(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(title)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Theme.bgScreen, in: .rect(cornerRadius: 10))
        .accessibilityElement(children: .combine)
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
