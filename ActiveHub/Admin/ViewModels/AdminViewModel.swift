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

    var id: String { rawValue }

    var title: String {
        switch self {
        case .reports: return "Reports per day"
        case .signUps: return "New sign-ups per day"
        }
    }
}

/// Shared state for every admin screen. AdminTabView makes one and passes it down
/// with .environment, so a change on one tab shows on the others straight away.
@Observable
final class AdminViewModel {
    var users: [AdminUser] = []
    var coachRequests: [CoachRequest] = []
    var reports: [PostReport] = AdminSampleData.reports         // sample until Feature 8 posts exist
    var libraryItems: [LibraryItem] = AdminSampleData.libraryItems
    var isLoading = false
    var errorMessage: String?
    private var hasLoaded = false

    // MARK: Loading

    func loadIfNeeded() async {
        guard !hasLoaded else { return }
        hasLoaded = true
        await reload()
    }

    /// Reads the accounts and coach requests from Firestore again.
    func reload() async {
        isLoading = true
        defer { isLoading = false }
        do {
            users = try await AdminService.loadUsers()
            coachRequests = try await AdminService.loadCoachRequests()
            errorMessage = nil
        } catch {
            errorMessage = "Couldn't load accounts from Firebase. Pull down to try again."
        }
    }

    // MARK: Overview

    var openReportCount: Int { reports.filter { $0.status == .open }.count }

    /// The last 7 days, oldest first.
    func dailyCounts(for chart: OverviewChart) -> [AdminDayCount] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let dates: [Date]
        switch chart {
        case .reports: dates = reports.map { $0.createdAt }
        case .signUps: dates = users.map { $0.joinedAt }
        }
        return (0..<7).reversed().compactMap { daysAgo in
            guard let day = calendar.date(byAdding: .day, value: -daysAgo, to: today) else { return nil }
            let count = dates.filter { calendar.isDate($0, inSameDayAs: day) }.count
            return AdminDayCount(day: day, count: count)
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
    func warn(userID: String, message: String, reportID: UUID?) async -> Bool {
        if user(withID: userID) != nil {
            do {
                try await AdminService.warn(userID: userID, message: message)
                updateUser(userID) { $0.warningCount += 1 }
            } catch {
                errorMessage = "Couldn't send the warning. Try again."
                return false
            }
        }
        if let reportID {
            resolveReport(reportID, outcome: .userWarned)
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

    // MARK: Reports (sample data for now)

    func reports(with status: ReportStatus) -> [PostReport] {
        reports
            .filter { $0.status == status }
            .sorted { ($0.resolvedAt ?? $0.createdAt) > ($1.resolvedAt ?? $1.createdAt) }
    }

    func report(withID id: UUID) -> PostReport? {
        reports.first { $0.id == id }
    }

    func resolveReport(_ id: UUID, outcome: ReportOutcome) {
        guard let index = reports.firstIndex(where: { $0.id == id }) else { return }
        reports[index].status = .resolved
        reports[index].outcome = outcome
        reports[index].resolvedAt = Date()
    }

    // MARK: Library (sample data for now)

    func libraryItems(kind: LibraryKind, search: String) -> [LibraryItem] {
        let query = search.trimmingCharacters(in: .whitespaces)
        return libraryItems
            .filter { $0.kind == kind && (query.isEmpty || $0.name.localizedCaseInsensitiveContains(query)) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func libraryItem(withID id: UUID) -> LibraryItem? {
        libraryItems.first { $0.id == id }
    }

    func saveLibraryItem(_ item: LibraryItem) {
        if let index = libraryItems.firstIndex(where: { $0.id == item.id }) {
            libraryItems[index] = item
        } else {
            libraryItems.append(item)
        }
    }

    func deleteLibraryItem(_ item: LibraryItem) {
        libraryItems.removeAll { $0.id == item.id }
    }
}
