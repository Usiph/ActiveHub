import Combine
import Foundation
import SwiftUI

/// Screens reachable from the weekly schedule.
enum ScheduleRoute: Hashable {
    case planWorkout(preselectedDay: Weekday?)
    case workoutDetail(UUID)
    case workoutLogger(plannedWorkoutID: UUID)
    case workoutSaved(sessionID: UUID)
    case sessionDetail(sessionID: UUID)
    case editSession(sessionID: UUID)
    case history
}

/// Where a day sits compared with today.
enum DayStatus {
    case past, today, upcoming
}

/// Shared state for the whole Workout Schedule feature:
/// the weekly plan and the finished sessions.
@MainActor
final class WeeklyScheduleViewModel: ObservableObject {
    @Published private(set) var workouts: [PlannedWorkout] = []
    @Published private(set) var sessions: [WorkoutSession] = []
    /// Saved workout presets, sorted by name.
    @Published private(set) var presets: [WorkoutPreset] = []
    @Published private(set) var today: Date
    @Published var selectedDate: Date

    /// True while the plan is first loaded from Firebase.
    @Published private(set) var isLoading = false
    /// True when changes are saved to Firestore, false when only on this phone.
    @Published private(set) var isUsingCloud = false
    /// Shown as a banner when Firebase can't be reached or a save fails.
    @Published var syncMessage: String?

    let calendar = ScheduleCalendar.calendar
    private var repository: WorkoutScheduleRepository
    private let localRepository: LocalWorkoutScheduleRepository
    private let useCloud: Bool
    private var hasLoaded = false

    /// useCloud is false for previews, so they don't need Firebase.
    init(useCloud: Bool? = nil, now: Date = Date()) {
        let startOfToday = ScheduleCalendar.calendar.startOfDay(for: now)
        let isPreview = ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
        let local = LocalWorkoutScheduleRepository()
        self.useCloud = useCloud ?? !isPreview
        self.localRepository = local
        self.repository = local
        self.today = startOfToday
        self.selectedDate = startOfToday
    }

    // MARK: Loading

    /// Loads the plan and sessions once, from Firestore if possible,
    /// otherwise from this phone.
    func load() async {
        guard !hasLoaded else { return }
        hasLoaded = true
        isLoading = true
        defer { isLoading = false }

        if useCloud {
            do {
                let cloud = try await FirestoreWorkoutRepository.connect()
                try await uploadPhoneDataIfFirstTime(to: cloud)
                workouts = try await cloud.loadWorkouts()
                sessions = try await cloud.loadSessions()
                presets = Self.sortedByName(try await cloud.loadPresets())
                repository = cloud
                isUsingCloud = true
                return
            } catch {
                syncMessage = "Couldn't connect to Firebase, so changes are only saved on this phone. (\(error.localizedDescription))"
            }
        }

        workouts = (try? await localRepository.loadWorkouts()) ?? []
        sessions = (try? await localRepository.loadSessions()) ?? []
        presets = Self.sortedByName((try? await localRepository.loadPresets()) ?? [])
    }

    /// The first time an account connects, its Firestore plan is empty. Upload what this
    /// phone had saved (or the sample week and history) so the member starts with data.
    private func uploadPhoneDataIfFirstTime(to cloud: FirestoreWorkoutRepository) async throws {
        let key = "workoutSchedule.uploadedToCloud.\(cloud.userID)"
        guard !UserDefaults.standard.bool(forKey: key) else { return }

        if try await cloud.loadWorkouts().isEmpty {
            let plan = localRepository.storedWorkouts() ?? PlannedWorkout.samples
            let history = localRepository.storedSessions()
                ?? WorkoutSession.samples(for: plan, today: Date(), calendar: calendar)
            try await cloud.uploadAll(workouts: plan, sessions: history)
        }
        UserDefaults.standard.set(true, forKey: key)
    }

    /// Runs a save or delete in the background, so the screen never waits for the network.
    /// Firestore keeps offline changes and sends them when the phone is back online.
    private func persist(_ change: @escaping (WorkoutScheduleRepository) async throws -> Void) {
        let repository = self.repository
        Task {
            do {
                try await change(repository)
            } catch {
                syncMessage = "Couldn't save your change. (\(error.localizedDescription))"
            }
        }
    }

    // MARK: Week

    /// Sunday to Saturday of the current week.
    var weekDates: [Date] {
        let sunday = ScheduleCalendar.startOfWeek(for: today)
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: sunday) }
    }

    var selectedWeekday: Weekday { Weekday(date: selectedDate, calendar: calendar) }

    var selectedDateTitle: String { ScheduleCalendar.dayTitle(for: selectedDate) }

    var selectedDayStatus: DayStatus { status(of: selectedDate) }

    var selectedDayWorkouts: [PlannedWorkout] { workouts(on: selectedDate) }

    func select(_ date: Date) {
        selectedDate = calendar.startOfDay(for: date)
    }

    /// Call when the screen appears, so the week moves on after midnight.
    func refreshToday() {
        let startOfToday = calendar.startOfDay(for: Date())
        guard startOfToday != today else { return }
        today = startOfToday
        selectedDate = startOfToday
    }

    func status(of date: Date) -> DayStatus {
        let day = calendar.startOfDay(for: date)
        if day < today { return .past }
        if day > today { return .upcoming }
        return .today
    }

    // MARK: Planned workouts

    func workouts(on date: Date) -> [PlannedWorkout] {
        let weekday = Weekday(date: date, calendar: calendar)
        return workouts
            .filter { $0.weekday == weekday }
            .sorted { $0.startMinute < $1.startMinute }
    }

    func workout(withID id: UUID) -> PlannedWorkout? {
        workouts.first { $0.id == id }
    }

    /// The date this week on which the workout falls.
    func date(for workout: PlannedWorkout) -> Date {
        weekDates.first { Weekday(date: $0, calendar: calendar) == workout.weekday } ?? today
    }

    func status(of workout: PlannedWorkout) -> DayStatus {
        status(of: date(for: workout))
    }

    /// How long after a workout's planned end it can still be started (a late start).
    static let lateStartMinutes = 60

    /// True when today's workout is already over: its time plus its duration plus
    /// one hour has passed. Past days are already locked; this locks past times today.
    func hasTimePassed(_ workout: PlannedWorkout, now: Date = Date()) -> Bool {
        guard status(of: workout) == .today,
              let start = calendar.date(bySettingHour: workout.hour, minute: workout.minute,
                                        second: 0, of: today) else { return false }
        let latest = start.addingTimeInterval(Double(workout.durationMinutes + Self.lateStartMinutes) * 60)
        return now > latest
    }

    func add(_ workout: PlannedWorkout) {
        workouts.append(workout)
        persist { try await $0.saveWorkout(workout) }
        WorkoutReminderScheduler.schedule(for: workout)
        select(date(for: workout)) // show the day the workout was added to
    }

    func delete(_ workout: PlannedWorkout) {
        workouts.removeAll { $0.id == workout.id }
        persist { try await $0.deleteWorkout(workout) }
        WorkoutReminderScheduler.cancel(for: workout)
    }

    // MARK: Sessions

    var sessionsNewestFirst: [WorkoutSession] {
        sessions.sorted { $0.startedAt > $1.startedAt }
    }

    func session(withID id: UUID) -> WorkoutSession? {
        sessions.first { $0.id == id }
    }

    /// The session logged for a planned workout on a given day, if any.
    func completedSession(for workout: PlannedWorkout, on date: Date) -> WorkoutSession? {
        sessions.first {
            $0.plannedWorkoutID == workout.id && calendar.isDate($0.startedAt, inSameDayAs: date)
        }
    }

    /// Adds a new session or replaces an edited one.
    func saveSession(_ session: WorkoutSession) {
        if let index = sessions.firstIndex(where: { $0.id == session.id }) {
            sessions[index] = session
        } else {
            sessions.append(session)
        }
        persist { try await $0.saveSession(session) }
    }

    func deleteSession(_ session: WorkoutSession) {
        sessions.removeAll { $0.id == session.id }
        persist { try await $0.deleteSession(session) }
    }

    // MARK: Presets

    /// The preset with this name (ignoring case and spaces), if there is one.
    func preset(named name: String) -> WorkoutPreset? {
        let wanted = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return presets.first { $0.name.caseInsensitiveCompare(wanted) == .orderedSame }
    }

    /// Adds a new preset, or replaces the one with the same id.
    func savePreset(_ preset: WorkoutPreset) {
        if let index = presets.firstIndex(where: { $0.id == preset.id }) {
            presets[index] = preset
        } else {
            presets.append(preset)
        }
        presets = Self.sortedByName(presets)
        persist { try await $0.savePreset(preset) }
    }

    /// Saves a planned workout as a preset. A preset with the same name is updated
    /// instead of making a second copy.
    @discardableResult
    func savePreset(from workout: PlannedWorkout) -> WorkoutPreset {
        let existing = preset(named: workout.name)
        let preset = WorkoutPreset(
            id: existing?.id ?? UUID(),
            name: workout.name,
            type: workout.type,
            durationMinutes: workout.durationMinutes,
            exercises: workout.exercises,
            createdAt: existing?.createdAt ?? Date()
        )
        savePreset(preset)
        return preset
    }

    func deletePreset(_ preset: WorkoutPreset) {
        presets.removeAll { $0.id == preset.id }
        persist { try await $0.deletePreset(preset) }
    }

    private static func sortedByName(_ presets: [WorkoutPreset]) -> [WorkoutPreset] {
        presets.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
}
