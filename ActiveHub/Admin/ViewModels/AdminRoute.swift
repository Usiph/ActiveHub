import Foundation

/// Every screen the admin tabs can open. Each tab's NavigationStack
/// handles these with .adminDestinations().
enum AdminRoute: Hashable {
    case reports
    case users
    case coachApprovals
    case library
    case report(UUID)
    case userDetail(String)
    case warnUser(userID: String, name: String, reportID: UUID?)
    case coachReview(CoachRequest)
    case libraryItem(UUID)
    case newLibraryItem(LibraryKind)
}
