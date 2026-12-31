import Foundation

/// Every screen the admin tabs can open. Each tab's NavigationStack
/// handles these with .adminDestinations().
enum AdminRoute: Hashable {
    case reports
    case users
    case coachApprovals
    case library
    case appeals
    case report(String)
    case userDetail(String)
    case warnUser(userID: String, name: String, reportID: String?)
    case suspendUser(userID: String)
    case appeal(String)
    case coachReview(CoachRequest)
    case libraryItem(String)
    case newLibraryItem(LibraryKind)
}
