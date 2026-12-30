import FirebaseAuth
import SwiftUI

/// Shown on Feature 1's Account suspended screen: why the account is suspended and until when.
struct SuspensionDetailsCard: View {
    @Environment(AuthViewModel.self) private var auth
    @State private var reason: String?
    @State private var until: Date?
    @State private var hasLoaded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            AdminStatusTag(text: "ACCOUNT SUSPENDED", style: .danger)

            if hasLoaded {
                Text(until.map { "Suspended until \(AdminFormat.day($0))" } ?? "Suspended with no end date")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text("Reason: \(reason ?? "Community guideline violations")")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                if until != nil {
                    Text("You can log in again after this date.")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            } else {
                ProgressView()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
        .task {
            guard let uid = auth.firebaseUser?.uid else { return }
            let details = await MemberModerationService.suspensionDetails(userID: uid)
            reason = details.reason
            until = details.until
            hasLoaded = true
        }
    }
}
