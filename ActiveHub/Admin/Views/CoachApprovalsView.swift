import SwiftUI

/// "Coach approvals": coaches waiting for their certificate to be checked.
struct CoachApprovalsView: View {
    @Environment(AdminViewModel.self) private var admin

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Review the applications waiting for approval.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)

                if let error = admin.errorMessage {
                    ErrorBanner(message: error)
                }

                if admin.isLoading && admin.coachRequests.isEmpty {
                    ProgressView("Loading requests...")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                } else if admin.coachRequests.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("All coach applications have been reviewed.")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                        Text("New requests show up here when a coach signs up.")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .cardStyle()
                } else {
                    ForEach(admin.coachRequests) { request in
                        NavigationLink(value: AdminRoute.coachReview(request)) {
                            HStack(spacing: 10) {
                                AdminAvatar(name: request.name)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(request.name)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(Theme.textPrimary)
                                    Text(request.summary)
                                        .font(.caption)
                                        .foregroundStyle(Theme.textSecondary)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 4) {
                                    AdminStatusTag(text: "Pending", style: .warning)
                                    Text("Review")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(Theme.brandPrimary)
                                }
                            }
                            .padding(12)
                            .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .navigationTitle("Coach approvals")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await admin.reload() }
    }
}

#Preview {
    NavigationStack {
        CoachApprovalsView()
            .adminDestinations()
    }
    .environment(AdminViewModel())
}
