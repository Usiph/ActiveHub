import SwiftUI
import Charts

// every daily check-in of the last 30 days, with the mood and the note
struct CheckInHistoryView: View {
    @State private var viewModel: CheckInHistoryViewModel

    // compact = iPhone, regular = iPad
    @Environment(\.horizontalSizeClass) private var sizeClass
    @ScaledMetric private var moodSize = 40.0

    init(wellness: WellnessGoalsViewModel) {
        _viewModel = State(initialValue: CheckInHistoryViewModel(wellness: wellness))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if viewModel.days.isEmpty {
                    ContentUnavailableView("No check-ins yet",
                                           systemImage: "calendar",
                                           description: Text("Your daily check-ins will show here."))
                        .padding(.top, 60)
                } else {
                    summaryCard
                    chartCard
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(viewModel.days) { day in
                            dayCard(day)
                        }
                    }
                }
            }
            .padding(Theme.screenPadding)
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bgScreen)
        .navigationTitle("Check-in history")
        .navigationBarTitleDisplayMode(.inline)
        // the day is read when the button is tapped, before the dialog clears it
        .confirmationDialog("Delete this check-in?", isPresented: showDeleteDialog,
                            titleVisibility: .visible, presenting: viewModel.dayToDelete) { day in
            Button("Delete check-in", role: .destructive) {
                Task { await viewModel.delete(day) }
            }
            Button("Cancel", role: .cancel) { }
        } message: { day in
            Text("\(viewModel.dateText(day)): water, sleep, steps, mood and the note will be cleared. Your weight stays.")
        }
    }

    private var showDeleteDialog: Binding<Bool> {
        Binding(get: { viewModel.dayToDelete != nil },
                set: { if !$0 { viewModel.dayToDelete = nil } })
    }

    // 1 column on iPhone, 2 on iPad
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 12), count: sizeClass == .regular ? 2 : 1)
    }

    // MARK: - Chart

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Picker("What to show", selection: $viewModel.chartKind) {
                ForEach(CheckInHistoryViewModel.ChartKind.allCases) { kind in
                    Text(kind.rawValue).tag(kind)
                }
            }
            .pickerStyle(.segmented)

            // what the chart is: the title, the dates and the range
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.chartTitle)
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Text(viewModel.rangeText)
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer()
                Picker("Range", selection: $viewModel.chartRange) {
                    ForEach(CheckInHistoryViewModel.ChartRange.allCases) { range in
                        Text(range.rawValue).tag(range)
                    }
                }
                .pickerStyle(.menu)
                // inside a List the picker shows its name too, so it's hidden
                .labelsHidden()
                .tint(Theme.brandPrimary)
            }

            chart
                .frame(height: 210)

            Text(viewModel.selectedDayStart == nil ? "Tap a day on the chart to see it." : " ")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)

            // the average and how often the goal was reached in this range
            HStack(spacing: 10) {
                statBox(title: viewModel.averageTitle, value: viewModel.averageText)
                statBox(title: viewModel.goalDaysTitle, value: viewModel.goalDaysText)
            }
        }
        .padding(14)
        .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
        // a new type or range starts with nothing picked
        .onChange(of: viewModel.chartKind) { viewModel.selectedDate = nil }
        .onChange(of: viewModel.chartRange) { viewModel.selectedDate = nil }
    }

    private var chart: some View {
        Chart {
            if viewModel.chartKind == .mood {
                // every day gets a dot: the mood's colour, or a grey ring on "None" when no mood was picked
                ForEach(viewModel.rangeDates, id: \.self) { date in
                    if let mood = viewModel.day(on: date)?.wellness.mood {
                        PointMark(x: .value("Day", date, unit: .day),
                                  y: .value("Mood", Double(CheckInHistoryViewModel.moodLevel(mood))))
                            .foregroundStyle(color(for: mood))
                            .symbolSize(viewModel.chartRange == .week ? 180 : 90)
                    } else {
                        PointMark(x: .value("Day", date, unit: .day),
                                  y: .value("Mood", 0.0))
                            .symbol {
                                Circle()
                                    .strokeBorder(Theme.textSecondary.opacity(0.6), lineWidth: 2)
                                    .frame(width: viewModel.chartRange == .week ? 12 : 8,
                                           height: viewModel.chartRange == .week ? 12 : 8)
                            }
                    }
                }
            }

            ForEach(viewModel.chartDays) { day in
                if viewModel.chartKind != .mood, let value = viewModel.value(day) {
                    // one bar a day: full orange when the goal was reached
                    BarMark(x: .value("Day", day.date, unit: .day),
                            y: .value(viewModel.chartKind.rawValue, value))
                        .foregroundStyle(viewModel.reachedGoal(day)
                                         ? Theme.brandPrimary : Theme.brandPrimary.opacity(0.35))
                        .cornerRadius(4)
                }
            }

            if let goal = viewModel.goalValue {
                RuleMark(y: .value("Goal", goal))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [5]))
                    .foregroundStyle(Theme.textSecondary)
                    .annotation(position: .top, alignment: .leading) {
                        Text(viewModel.goalText)
                            .font(.caption2)
                            .foregroundStyle(Theme.textSecondary)
                    }
            }

            // the day that was tapped, with its number on top
            if let date = viewModel.selectedDayStart {
                RuleMark(x: .value("Day", date, unit: .day))
                    .foregroundStyle(Theme.textSecondary.opacity(0.35))
                    .annotation(position: .top, spacing: 4,
                                overflowResolution: .init(x: .fit(to: .chart), y: .fit(to: .chart))) {
                        VStack(spacing: 2) {
                            Text(viewModel.dateText(for: date))
                                .font(.caption2)
                                .foregroundStyle(Theme.textSecondary)
                            Text(viewModel.selectedValueText)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Theme.textPrimary)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Theme.bgScreen, in: .rect(cornerRadius: 8))
                    }
            }
        }
        .chartXScale(domain: viewModel.xDomain)
        // a tap picks a day and it stays picked (the built-in selection only shows while a finger is down)
        .chartGesture { proxy in
            SpatialTapGesture().onEnded { tap in
                proxy.selectXValue(at: tap.location.x)
            }
        }
        .chartXSelection(value: $viewModel.selectedDate)
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: viewModel.chartRange.labelStride)) { _ in
                AxisGridLine()
                AxisValueLabel(format: viewModel.chartRange == .week
                               ? .dateTime.weekday(.abbreviated)
                               : .dateTime.day().month(.abbreviated),
                               centered: true)
            }
        }
        .chartYScale(domain: viewModel.yBottom...viewModel.yTop)
        .chartYAxis {
            AxisMarks(position: .trailing, values: viewModel.yTicks) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let number = value.as(Double.self) {
                        Text(viewModel.tickText(number))
                    }
                }
            }
        }
        .accessibilityLabel("\(viewModel.chartTitle), \(viewModel.rangeText). \(viewModel.averageTitle) \(viewModel.averageText).")
    }

    private func statBox(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(title)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Theme.bgScreen, in: .rect(cornerRadius: 10))
        .accessibilityElement(children: .combine)
    }

    // MARK: - Summary

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Your mood in the last 30 days")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)

            if !viewModel.moodCounts.isEmpty {
                // wraps to a second line when all 4 moods are there
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8, alignment: .leading)],
                          alignment: .leading, spacing: 8) {
                    ForEach(viewModel.moodCounts, id: \.mood) { item in
                        // the name too, so the icons don't have to be guessed
                        Label("\(item.count) \(item.mood.title)", systemImage: item.mood.icon)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(color(for: item.mood))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(color(for: item.mood).opacity(0.15), in: .capsule)
                            .accessibilityLabel("\(item.mood.title): \(item.count) days")
                    }
                }
            }

            if let insight = viewModel.sleepInsight {
                Label(insight, systemImage: "lightbulb")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
            } else {
                Text("Pick how you feel in your check-ins to see how it links to your sleep.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.brandTintSoft, in: .rect(cornerRadius: Theme.cornerRadius))
    }

    // MARK: - One day

    private func dayCard(_ day: CheckInHistoryViewModel.Day) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                moodBadge(day.wellness.mood)
                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.dateText(day))
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Text(day.wellness.mood?.title ?? "No mood picked")
                        .font(.subheadline)
                        .foregroundStyle(day.wellness.mood.map(color(for:)) ?? Theme.textSecondary)
                }
                Spacer()
                // delete this day's check-in
                Menu {
                    Button("Delete check-in", systemImage: "trash", role: .destructive) {
                        viewModel.dayToDelete = day
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("More options")
            }

            HStack(spacing: 8) {
                stat(icon: "drop.fill", text: viewModel.waterText(day), reached: viewModel.reachedWater(day))
                stat(icon: "moon.fill", text: SleepFormat.text(day.wellness.sleepHours), reached: viewModel.reachedSleep(day))
                stat(icon: "figure.walk", text: viewModel.stepsText(day), reached: viewModel.reachedSteps(day))
            }

            if !day.wellness.note.isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "quote.opening")
                        .font(.caption)
                        .foregroundStyle(Theme.brandPrimary)
                    Text(day.wellness.note)
                        .font(.subheadline)
                        .italic()
                        .foregroundStyle(Theme.textSecondary)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.bgScreen, in: .rect(cornerRadius: 10))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
        // contain, not combine, so the ⋯ button can still be reached with VoiceOver
        .accessibilityElement(children: .contain)
    }

    private func moodBadge(_ mood: Mood?) -> some View {
        Image(systemName: mood?.icon ?? "calendar")
            .font(.title3)
            .foregroundStyle(mood.map(color(for:)) ?? Theme.textSecondary)
            .frame(width: moodSize, height: moodSize)
            .background((mood.map(color(for:)) ?? Theme.textSecondary).opacity(0.15), in: .circle)
    }

    // the goal reached shows a tick and the brand colour
    private func stat(icon: String, text: String, reached: Bool) -> some View {
        HStack(spacing: 4) {
            Image(systemName: reached ? "checkmark.circle.fill" : icon)
                .font(.caption)
            Text(text)
                .font(.footnote.weight(.semibold).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .foregroundStyle(reached ? Theme.brandOnTint : Theme.textSecondary)
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity)
        .background(reached ? Theme.brandTint : Theme.bgScreen, in: .capsule)
        .accessibilityLabel("\(text)\(reached ? ", goal reached" : "")")
    }

    private func color(for mood: Mood) -> Color {
        switch mood {
        case .great: return Theme.successText
        case .good:  return Theme.brandPrimary
        case .tired: return Theme.info
        case .low:   return Theme.textSecondary
        }
    }
}

#Preview {
    NavigationStack {
        CheckInHistoryView(wellness: WellnessGoalsViewModel())
    }
    .environment(AuthViewModel())
}
