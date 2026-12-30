import FirebaseFirestore
import Foundation

/// A coach waiting for approval: their user document joined with
/// their coachApplications/{uid} form.
struct CoachRequest: Identifiable, Hashable {
    let id: String              // the coach's user id
    var name: String
    var email: String
    var specialty: String
    var yearsExperience: Int
    var certificateName: String
    var certificateURL: URL?
    var submittedAt: Date?

    init(user: AppUser, application: [String: Any]) {
        let formName = application["name"] as? String ?? ""
        self.id = user.id
        self.name = formName.isEmpty ? (user.name.isEmpty ? user.email : user.name) : formName
        self.email = user.email
        self.specialty = Specialty(rawValue: application["specialty"] as? String ?? "")?.title ?? "Not given"
        self.yearsExperience = application["yearsExperience"] as? Int ?? 0
        self.certificateName = application["certificate"] as? String ?? "No file"
        self.certificateURL = (application["certificateURL"] as? String).flatMap { URL(string: $0) }
        self.submittedAt = (application["submittedAt"] as? Timestamp)?.dateValue()
    }

    /// "Strength · 5 years"
    var summary: String {
        let years = yearsExperience == 1 ? "1 year" : "\(yearsExperience) years"
        return "\(specialty) · \(years)"
    }

    /// True when the certificate can be shown as a picture (not a PDF).
    var certificateIsImage: Bool {
        guard let path = certificateURL?.path.lowercased() else { return false }
        return [".jpg", ".jpeg", ".png", ".heic", ".webp"].contains { path.hasSuffix($0) }
    }
}
