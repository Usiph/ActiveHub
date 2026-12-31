import SwiftUI

extension View {
    /// Lets a tab's NavigationStack open every admin screen. Add it once per tab, on the root view.
    func adminDestinations() -> some View {
        navigationDestination(for: AdminRoute.self) { route in
            AdminDestinationView(route: route)
        }
    }
}

private struct AdminDestinationView: View {
    let route: AdminRoute

    var body: some View {
        switch route {
        case .reports:
            AdminReportsView()
        case .users:
            AdminUsersView()
        case .coachApprovals:
            CoachApprovalsView()
        case .library:
            AdminLibraryView()
        case .appeals:
            AppealsListView()
        case .appeal(let id):
            AppealReviewView(appealID: id)
        case .report(let id):
            ReportDetailView(reportID: id)
        case .userDetail(let id):
            AdminUserDetailView(userID: id)
        case .warnUser(let userID, let name, let reportID):
            WarnUserView(userID: userID, userName: name, reportID: reportID)
        case .suspendUser(let userID):
            SuspendUserView(userID: userID)
        case .coachReview(let request):
            CoachReviewView(request: request)
        case .libraryItem(let id):
            LibraryItemEditorView(itemID: id, kind: .exercise)
        case .newLibraryItem(let kind):
            LibraryItemEditorView(itemID: nil, kind: kind)
        }
    }
}
