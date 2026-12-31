import Foundation
import Observation

/// One bar in the Overview chart.
struct AdminDayCount: Identifiable {
    let day: Date
    let count: Int
    var id: Date { day }
}

/// What the Overview chart shows.
enum OverviewChart: String, CaseIterable, Identifiable {
    case reports = "Reports"
    case signUps = "Sign-ups"
    case activeMembers = "Active"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .reports: return "Reports per day"
        case .signUps: return "New sign-ups per day"
        case .activeMembers: return "Active members per day"
        }
    }
}

/// Shared state for every admin screen. AdminTabView makes one and passes it down
/// with .environment, so a change on one tab shows on the others straight away.
@Observable
final class AdminViewModel {
    var users: [AdminUser] = []
    var coachRequests: [CoachRequest] = []
    var reports: [PostReport] = []
    var libraryItems: [LibraryItem] = []
    var appeals: [SuspensionAppeal] = []
    var activeCounts: [Date: Int] = [:]
    var isLoading = false
    var errorMessage: String?
    private var hasLoaded = false

    // MARK: Loading

    func loadIfNeeded() async {
        guard !hasLoaded else { return }
        hasLoaded = true
        await reload()
    }

    /// Reads everything the admin screens show from Firestore again.
    func reload() async {
        isLoading = true
        defer { isLoading = false }
        do {
            users = try await AdminService.loadUsers()
            coachRequests = try await AdminService.loadCoachRequests()
            reports = try await AdminService.loadReports()
            libraryItems = try await AdminService.loadLibrary()
            appeals = (try? await AdminService.loadAppeals()) ?? []
            try await uploadStartingDataIfNeeded()
            activeCounts = (try? await AdminService.loadActiveCounts(for: lastSevenDays)) ?? [:]
            errorMessage = nil
        } catch {
            errorMessage = "Couldn't load from Firebase. Pull down to try again."
        }
    }

    /// The very first time, the reports and library collections are empty, so the sample
    /// reports and a starter library are uploaded once. A flag stops them coming back
    /// after the admin deletes them.
    private func uploadStartingDataIfNeeded() async throws {
        let key = "admin.uploadedStartingData"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        let sampleReports = reports.isEmpty ? AdminSampleData.reports : []
        let starterLibrary = libraryItems.isEmpty ? AdminSampleData.libraryItems : []
        if !sampleReports.isEmpty || !starterLibrary.isEmpty {
            try await AdminService.uploadStartingData(reports: sampleReports, library: starterLibrary)
            reports += sampleReports
            libraryItems += starterLibrary
        }
        UserDefaults.standard.set(true, forKey: key)
    }

    private var lastSevenDays: [Date] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (0..<7).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: today) }
    }

    // MARK: Overview

    var openReportCount: Int { reports.filter { $0.status == .open }.count }

    /// The last 7 days, oldest first.
    func dailyCounts(for chart: OverviewChart) -> [AdminDayCount] {
        let calendar = Calendar.current
        let dates: [Date]
        switch chart {
        case .reports: dates = reports.map { $0.createdAt }
        case .signUps: dates = users.map { $0.joinedAt }
        case .activeMembers:
            return lastSevenDays.map { AdminDayCount(day: $0, count: activeCounts[$0] ?? 0) }
        }
        return lastSevenDays.map { day in
            AdminDayCount(day: day, count: dates.filter { calendar.isDate($0, inSameDayAs: day) }.count)
        }
    }

    // MARK: Users

    func user(withID id: String) -> AdminUser? {
        users.first { $0.id == id }
    }

    func filteredUsers(search: String, filter: AdminUserFilter) -> [AdminUser] {
        let query = search.trimmingCharacters(in: .whitespaces)
        return users.filter { user in
            filter.includes(user) && (query.isEmpty
                || user.displayName.localizedCaseInsensitiveContains(query)
                || user.email.localizedCaseInsensitiveContains(query))
        }
    }

    /// Reports about this user's posts.
    func reportCount(forUserID id: String) -> Int {
        reports.filter { $0.authorID == id }.count
    }

    func history(forUserID id: String) async -> [ModerationEntry] {
        (try? await AdminService.loadHistory(userID: id)) ?? []
    }

    /// Returns false and sets errorMessage when Firebase refuses the change.
    func suspend(_ user: AdminUser, reason: ModerationReason, duration: SuspensionDuration) async -> Bool {
        do {
            try await AdminService.suspend(userID: user.id, reason: reason, duration: duration)
            updateUser(user.id) {
                $0.accountStatus = .suspended
                $0.suspensionReason = reason.title
                $0.suspendedUntil = duration.endDate(from: Date())
                $0.suspensionCount += 1
            }
            return true
        } catch {
            errorMessage = "Couldn't suspend \(user.displayName). Try again."
            return false
        }
    }

    func restore(_ user: AdminUser) async -> Bool {
        do {
            try await AdminService.restore(userID: user.id)
            updateUser(user.id) {
                $0.accountStatus = .active
                $0.suspensionReason = nil
                $0.suspendedUntil = nil
            }
            return true
        } catch {
            errorMessage = "Couldn't restore \(user.displayName). Try again."
            return false
        }
    }

    /// Warns a real account in Firestore. Authors of the sample reports are not real
    /// accounts, so for them only the report is updated.
    func warn(userID: String, message: String, reportID: String?) async -> Bool {
        if user(withID: userID) != nil {
            do {
                try await AdminService.warn(userID: userID, message: message)
                updateUser(userID) { $0.warningCount += 1 }
            } catch {
                errorMessage = "Couldn't send the warning. Try again."
                return false
            }
        }
        if let reportID, let report = report(withID: reportID) {
            return await resolve(report, outcome: .userWarned)
        }
        return true
    }

    private func updateUser(_ id: String, _ change: (inout AdminUser) -> Void) {
        guard let index = users.firstIndex(where: { $0.id == id }) else { return }
        change(&users[index])
    }

    // MARK: Coach approvals

    func approve(_ request: CoachRequest) async -> Bool {
        do {
            try await AdminService.approveCoach(userID: request.id)
            finishCoachRequest(request, status: .approved)
            return true
        } catch {
            errorMessage = "Couldn't approve \(request.name). Try again."
            return false
        }
    }

    func reject(_ request: CoachRequest, reason: CoachRejectionReason) async -> Bool {
        do {
            try await AdminService.rejectCoach(userID: request.id, reason: reason)
            finishCoachRequest(request, status: .rejected)
            return true
        } catch {
            errorMessage = "Couldn't reject \(request.name). Try again."
            return false
        }
    }

    private func finishCoachRequest(_ request: CoachRequest, status: CoachStatus) {
        coachRequests.removeAll { $0.id == request.id }
        updateUser(request.id) { $0.coachStatus = status }
    }

    // MARK: Reports

    func reports(with status: ReportStatus) -> [PostReport] {
        reports
            .filter { $0.status == status }
            .sorted { ($0.resolvedAt ?? $0.createdAt) > ($1.resolvedAt ?? $1.createdAt) }
    }

    func report(withID id: String) -> PostReport? {
        reports.first { $0.id == id }
    }

    /// Removes the reported post or comment, tells the author, and warns them too
    /// when a warning message is given. Sample authors are not real accounts, so
    /// they get no notice or warning.
    func removeContent(_ report: PostReport, warningMessage: String?) async -> Bool {
        let isRealAuthor = user(withID: report.authorID) != nil
        let warning = warningMessage?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let warns = isRealAuthor && !warning.isEmpty
        do {
            try await AdminService.resolveReport(report, outcome: .postRemoved, authorWarned: !warning.isEmpty)
            if isRealAuthor {
                try await AdminService.notifyContentRemoved(userID: report.authorID, report: report)
            }
            if warns {
                try await AdminService.warn(userID: report.authorID, message: warning)
                updateUser(report.authorID) { $0.warningCount += 1 }
            }
            if let index = reports.firstIndex(where: { $0.id == report.id }) {
                reports[index].status = .resolved
                reports[index].outcome = .postRemoved
                reports[index].authorWarned = !warning.isEmpty
                reports[index].resolvedAt = Date()
            }
            return true
        } catch {
            errorMessage = "Couldn't remove the \(report.contentType.lowercased). Try again."
            return false
        }
    }

    /// Warn user or Dismiss report.
    func resolve(_ report: PostReport, outcome: ReportOutcome) async -> Bool {
        do {
            try await AdminService.resolveReport(report, outcome: outcome)
            if let index = reports.firstIndex(where: { $0.id == report.id }) {
                reports[index].status = .resolved
                reports[index].outcome = outcome
                reports[index].resolvedAt = Date()
            }
            return true
        } catch {
            errorMessage = "Couldn't update the report. Try again."
            return false
        }
    }

    // MARK: Appeals

    /// Appeals waiting for a decision, oldest first. An appeal from someone the admin
    /// has already restored another way is left out.
    var pendingAppeals: [SuspensionAppeal] {
        appeals
            .filter { $0.status == .pending && (user(withID: $0.userID)?.isSuspended ?? true) }
            .sorted { $0.createdAt < $1.createdAt }
    }

    /// Approved and denied appeals, newest decision first.
    var decidedAppeals: [SuspensionAppeal] {
        appeals
            .filter { $0.status != .pending }
            .sorted { ($0.decidedAt ?? $0.createdAt) > ($1.decidedAt ?? $1.createdAt) }
    }

    func appeal(withID id: String) -> SuspensionAppeal? {
        appeals.first { $0.id == id }
    }

    func decide(_ appeal: SuspensionAppeal, approve: Bool, note: String) async -> Bool {
        let note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try await AdminService.decideAppeal(appeal, approve: approve, note: note)
            if let index = appeals.firstIndex(where: { $0.id == appeal.id }) {
                appeals[index].status = approve ? .approved : .denied
                appeals[index].decisionNote = note.isEmpty ? nil : note
                appeals[index].decidedAt = Date()
            }
            if approve {
                updateUser(appeal.userID) {
                    $0.accountStatus = .active
                    $0.suspensionReason = nil
                    $0.suspendedUntil = nil
                }
            }
            return true
        } catch {
            errorMessage = "Couldn't save the decision for \(appeal.displayName). Try again."
            return false
        }
    }

    // MARK: Library

    func libraryItems(kind: LibraryKind, search: String) -> [LibraryItem] {
        let query = search.trimmingCharacters(in: .whitespaces)
        return libraryItems
            .filter { $0.kind == kind && (query.isEmpty || $0.name.localizedCaseInsensitiveContains(query)) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func libraryItem(withID id: String) -> LibraryItem? {
        libraryItems.first { $0.id == id }
    }

    func saveLibraryItem(_ item: LibraryItem) async -> Bool {
        do {
            try await AdminService.saveLibraryItem(item)
            if let index = libraryItems.firstIndex(where: { $0.id == item.id }) {
                libraryItems[index] = item
            } else {
                libraryItems.append(item)
            }
            return true
        } catch {
            errorMessage = "Couldn't save \(item.name). Try again."
            return false
        }
    }

    func deleteLibraryItem(_ item: LibraryItem) async -> Bool {
        do {
            try await AdminService.deleteLibraryItem(id: item.id)
            libraryItems.removeAll { $0.id == item.id }
            return true
        } catch {
            errorMessage = "Couldn't delete \(item.name). Try again."
            return false
        }
    }
}
