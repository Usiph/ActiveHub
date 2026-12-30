import Foundation
import Observation

// the last 30 days from the daily check-in: water, sleep, steps, mood and the note
// uses the days Wellness Goals already loaded, so nothing new is read from Firestore
@Observable
final class CheckInHistoryViewModel {

    struct Day: Identifiable {
        let id: String          // "2026-12-29", the Firestore document name
        let date: Date
        let wellness: DailyWellness
    }

    private let wellness: WellnessGoalsViewModel

    init(wellness: WellnessGoalsViewModel) {
        self.wellness = wellness
    }

    var goals: WellnessGoals { wellness.goals }

    // newest first, only days where something was saved
    var days: [Day] {
        var all = wellness.pastDays
        // today comes from the screen, so a check-in just saved shows straight away
        all[todayID] = wellness.today

        return all.compactMap { id, day in
            guard let date = Self.formatter.date(from: id), hasData(day) else { return nil }
            return Day(id: id, date: date, wellness: day)
        }
        .sorted { $0.date > $1.date }
    }

    // MARK: - Chart

    enum ChartKind: String, CaseIterable, Identifiable {
        case sleep = "Sleep", water = "Water", steps = "Steps", mood = "Mood"
        var id: String { rawValue }
    }

    var chartKind: ChartKind = .sleep

    // the chart shows one bar per day, for the last week or the last month
    enum ChartRange: String, CaseIterable, Identifiable {
        case week = "7 days", month = "30 days"
        var id: String { rawValue }
        var dayCount: Int { self == .week ? 7 : 30 }
        // a label under every day for a week, every 7 days for a month
        var labelStride: Int { self == .week ? 1 : 7 }
    }

    var chartRange: ChartRange = .week

    // the day the user tapped on the chart
    var selectedDate: Date?

    // first and last day of the chart, so days with nothing logged still take their place
    var startDay: Date {
        Calendar.current.date(byAdding: .day, value: -(chartRange.dayCount - 1),
                              to: Calendar.current.startOfDay(for: .now)) ?? .now
    }

    var xDomain: ClosedRange<Date> {
        let end = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: .now)) ?? .now
        return startDay...end
    }

    // oldest first, only the days in the picked range
    var chartDays: [Day] {
        days.reversed().filter { $0.date >= startDay }
    }

    // every day in the range, oldest first (also the days with nothing logged)
    var rangeDates: [Date] {
        (0..<chartRange.dayCount).compactMap {
            Calendar.current.date(byAdding: .day, value: $0, to: startDay)
        }
    }

    func day(on date: Date) -> Day? {
        chartDays.first { Calendar.current.isDate($0.date, inSameDayAs: date) }
    }

    // the start of the tapped day, if it's inside the range
    var selectedDayStart: Date? {
        guard let selectedDate else { return nil }
        let start = Calendar.current.startOfDay(for: selectedDate)
        return rangeDates.contains(start) ? start : nil
    }

    // what the bubble on the chart says for the tapped day
    var selectedValueText: String {
        guard let date = selectedDayStart else { return "" }
        guard let day = day(on: date) else { return "No check-in" }
        return valueText(day)
    }

    func dateText(for date: Date) -> String {
        if Calendar.current.isDateInToday(date) { return "Today" }
        if Calendar.current.isDateInYesterday(date) { return "Yesterday" }
        return date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }

    var selectedDay: Day? {
        guard let selectedDate else { return nil }
        return chartDays.first { Calendar.current.isDate($0.date, inSameDayAs: selectedDate) }
    }

    // "Sleep per day · 23 – 29 Dec"
    var chartTitle: String {
        chartKind == .mood ? "Mood each day" : "\(chartKind.rawValue) per day"
    }

    var rangeText: String {
        let start = startDay.formatted(.dateTime.day().month(.abbreviated))
        let end = Date.now.formatted(.dateTime.day().month(.abbreviated))
        return "\(start) – \(end)"
    }

    // the number for one day, written out: "6.8 h", "3 L", "6,000 steps", "Great"
    func valueText(_ day: Day) -> String {
        switch chartKind {
        case .sleep: return SleepFormat.text(day.wellness.sleepHours)
        case .water: return waterText(day)
        case .steps: return "\(day.wellness.steps.formatted()) steps"
        case .mood:  return day.wellness.mood?.title ?? "No mood picked"
        }
    }

    func reachedGoal(_ day: Day) -> Bool {
        switch chartKind {
        case .sleep: return reachedSleep(day)
        case .water: return reachedWater(day)
        case .steps: return reachedSteps(day)
        case .mood:  return false
        }
    }

    // under the chart: the average and how many days hit the goal
    var averageText: String {
        // days with 0 weren't logged for this, so they don't pull the average down
        let values = chartDays.compactMap(value).filter { $0 > 0 }
        guard !values.isEmpty else { return "-" }
        let avg = average(values)
        switch chartKind {
        case .sleep: return SleepFormat.text(avg)
        case .water: return "\(avg.formatted(.number.precision(.fractionLength(0...2)))) L"
        case .steps: return Int(avg.rounded()).formatted()
        case .mood:
            // the mood picked most often
            // a Dictionary has no order, so a tie used to flip between moods; ties now show both
            let counts = Dictionary(grouping: chartDays.compactMap(\.wellness.mood), by: { $0 }).mapValues(\.count)
            guard let top = counts.values.max() else { return "-" }
            return Mood.allCases                     // great first
                .filter { counts[$0] == top }
                .map(\.title)
                .joined(separator: " & ")
        }
    }

    var averageTitle: String { chartKind == .mood ? "Most often" : "Average" }

    var goalDaysText: String {
        let logged = chartDays.filter { value($0) != nil }
        if chartKind == .mood {
            return "\(logged.count) of \(chartRange.dayCount) days"
        }
        return "\(logged.filter(reachedGoal).count) of \(chartRange.dayCount) days"
    }

    var goalDaysTitle: String { chartKind == .mood ? "Mood picked" : "Goal reached" }

    func value(_ day: Day) -> Double? {
        switch chartKind {
        case .sleep: return day.wellness.sleepHours
        case .water: return day.wellness.waterLitres
        case .steps: return Double(day.wellness.steps)
        case .mood:  return day.wellness.mood.map { Double(Self.moodLevel($0)) }
        }
    }

    // the dashed goal line (mood has none)
    var goalValue: Double? {
        switch chartKind {
        case .sleep: return goals.sleepHours
        case .water: return goals.waterLitres
        case .steps: return Double(goals.steps)
        case .mood:  return nil
        }
    }

    var goalText: String {
        switch chartKind {
        case .sleep: return "Goal \(SleepFormat.text(goals.sleepHours))"
        case .water: return "Goal \(goals.waterLitres.formatted()) L"
        case .steps: return "Goal \(goals.steps.formatted())"
        case .mood:  return ""
        }
    }

    // the chart's height: mood is 1 to 4, the others go from 0 to a bit above the top value or the goal
    var yTop: Double {
        if chartKind == .mood { return 4.5 }
        return tickStep * 4
    }

    // round steps for the side labels (3K, 6K... or 2, 4, 6 L), not odd numbers like 3.9K
    private var tickStep: Double {
        let top = max(chartDays.compactMap(value).max() ?? 0, goalValue ?? 0) * 1.1
        let raw = max(top, 1) / 4
        let size = pow(10, floor(log10(raw)))
        let first = raw / size
        let nice: Double = [1, 2, 2.5, 3, 4, 5, 10].first { first <= $0 } ?? 10
        return nice * size
    }

    var yBottom: Double { chartKind == .mood ? -0.5 : 0 }

    // the numbers on the side: the 4 moods, or 4 even steps
    var yTicks: [Double] {
        if chartKind == .mood { return [0, 1, 2, 3, 4] }
        return (0...4).map { tickStep * Double($0) }
    }

    func tickText(_ value: Double) -> String {
        switch chartKind {
        case .mood:  return Self.mood(atLevel: Int(value.rounded()))?.title ?? "None"
        case .steps: return Int(value.rounded()).formatted(.number.notation(.compactName))
        case .sleep: return SleepFormat.text(value)
        case .water: return "\(value.formatted(.number.precision(.fractionLength(0...1)))) L"
        }
    }

    // low = 1 ... great = 4, so a better mood sits higher on the chart
    static func moodLevel(_ mood: Mood) -> Int {
        switch mood {
        case .low: return 1
        case .tired: return 2
        case .good: return 3
        case .great: return 4
        }
    }

    static func mood(atLevel level: Int) -> Mood? {
        Mood.allCases.first { moodLevel($0) == level }
    }

    // MARK: - Delete

    var dayToDelete: Day?

    // the day is passed in, because closing the dialog clears dayToDelete first
    func delete(_ day: Day?) async {
        guard let day else { return }
        dayToDelete = nil
        await wellness.deleteCheckIn(dayID: day.id)
    }

    // MARK: - Summary

    // compares sleep on hard days (tired or low) with the other days, once there's enough to compare
    var sleepInsight: String? {
        let withMood = days.filter { $0.wellness.mood != nil && $0.wellness.sleepHours > 0 }
        let hard = withMood.filter { $0.wellness.mood?.isHardDay == true }
        let good = withMood.filter { $0.wellness.mood?.isHardDay == false }
        guard !hard.isEmpty, !good.isEmpty else { return nil }

        let hardSleep = average(hard.map(\.wellness.sleepHours))
        let goodSleep = average(good.map(\.wellness.sleepHours))
        guard goodSleep > hardSleep else { return nil }
        let total = hard.count + good.count
        return "On days you felt tired or low you slept \(SleepFormat.text(hardSleep)) on average, and \(SleepFormat.text(goodSleep)) on the other days. (From \(total) check-ins with a mood and sleep.)"
    }

    var moodCounts: [(mood: Mood, count: Int)] {
        Mood.allCases.map { mood in
            (mood, days.filter { $0.wellness.mood == mood }.count)
        }
        .filter { $0.count > 0 }
    }

    // MARK: - Row text

    func dateText(_ day: Day) -> String {
        if Calendar.current.isDateInToday(day.date) { return "Today" }
        if Calendar.current.isDateInYesterday(day.date) { return "Yesterday" }
        return day.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }

    func waterText(_ day: Day) -> String {
        "\(day.wellness.waterLitres.formatted(.number.precision(.fractionLength(0...2)))) L"
    }

    func stepsText(_ day: Day) -> String {
        day.wellness.steps.formatted()
    }

    func reachedWater(_ day: Day) -> Bool { day.wellness.waterLitres >= goals.waterLitres }
    func reachedSleep(_ day: Day) -> Bool { day.wellness.sleepHours >= goals.sleepHours }
    func reachedSteps(_ day: Day) -> Bool { day.wellness.steps >= goals.steps }

    // MARK: - Helpers

    private var todayID: String { Self.formatter.string(from: .now) }

    private func hasData(_ day: DailyWellness) -> Bool {
        day.waterLitres > 0 || day.sleepHours > 0 || day.steps > 0 || day.mood != nil || !day.note.isEmpty
    }

    private func average(_ values: [Double]) -> Double {
        values.isEmpty ? 0 : values.reduce(0, +) / Double(values.count)
    }

    // same names as the Firestore documents
    private static let formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
}
