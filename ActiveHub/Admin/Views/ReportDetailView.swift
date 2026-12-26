import SwiftUI

/// "Report details": the reported post and the three actions.
struct ReportDetailView: View {
    @Environment(AdminViewModel.self) private var admin
    @Environment(\.dismiss) private var dismiss
    let reportID: String

    @State private var confirmRemove = false
    @State private var confirmDismiss = false
    @State private var isWorking = false
    @State private var finishedOutcome: ReportOutcome?

    var body: some View {
        Group {
            if let outcome = finishedOutcome {
                result(for: outcome)
            } else if let report = admin.report(withID: reportID) {
                content(for: report)
            } else {
                ContentUnavailableView("Report not found", systemImage: "flag.slash")
            }
        }
        .navigationTitle("Report details")
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBar()
    }

    private func content(for report: PostReport) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        AdminAvatar(name: report.authorName)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(report.authorName)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text(AdminFormat.relative(report.createdAt))
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }

                    Text(report.postText)
                        .font(.body)
                        .foregroundStyle(Theme.textPrimary)

                    HStack(spacing: 8) {
                        AdminStatusTag(text: report.reason.title, style: .warning)
                        Text("\(report.reportCount) reports · reported by members")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .cardStyle()

                if report.isSample {
                    Text("Sample report for testing. Real reports come from Community posts.")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }

                if let error = admin.errorMessage {
                    ErrorBanner(message: error)
                }

                if isWorking {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                } else if report.status == .open {
                    Button("Remove post") { confirmRemove = true }
                        .buttonStyle(.adminDanger)

                    NavigationLink(value: AdminRoute.warnUser(userID: report.authorID,
                                                              name: report.authorName,
                                                              reportID: report.id)) {
                        Text("Warn user")
                    }
                    .buttonStyle(.outline)

                    Button("Dismiss report") { confirmDismiss = true }
                        .buttonStyle(.outline)
                } else if let outcome = report.outcome {
                    HStack {
                        Text("Decision")
                            .foregroundStyle(Theme.textSecondary)
                        Spacer()
                        AdminStatusTag(text: outcome.title, style: .success)
                    }
                    .cardStyle()
                }
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .alert("Remove this reported post?", isPresented: $confirmRemove) {
            Button("Remove post", role: .destructive) {
                Task { await resolve(report, .postRemoved) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will delete the post from the community and notify the people who reported it.")
        }
        .alert("Dismiss this report?", isPresented: $confirmDismiss) {
            Button("Dismiss report", role: .destructive) {
                Task { await resolve(report, .dismissed) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will close the report without removing the content. The decision will be recorded and the reporter notified.")
        }
    }

    private func resolve(_ report: PostReport, _ outcome: ReportOutcome) async {
        isWorking = true
        defer { isWorking = false }
        if await admin.resolve(report, outcome: outcome) {
            finishedOutcome = outcome
        }
    }

    @ViewBuilder
    private func result(for outcome: ReportOutcome) -> some View {
        switch outcome {
        case .postRemoved:
            AdminResultView(tag: "Post removed", tagStyle: .success,
                            title: "Post removed successfully",
                            message: "The reported content was removed. Members who reported it will be notified of the moderator's decision.",
                            buttonTitle: "Back to reports") { dismiss() }
        case .dismissed:
            AdminResultView(tag: "Report dismissed", tagStyle: .success,
                            title: "Report dismissed successfully",
                            message: "The report was dismissed without removing the content. The moderation decision has been recorded and the reporter will be notified.",
                            buttonTitle: "Back to reports") { dismiss() }
        case .userWarned:
            AdminResultView(tag: "Warning sent", tagStyle: .success,
                            title: "Warning sent",
                            message: "The member will see the warning the next time they open ActiveHub.",
                            buttonTitle: "Back to reports") { dismiss() }
        }
    }
}

#Preview {
    let admin = AdminViewModel()
    admin.reports = AdminSampleData.reports
    return NavigationStack {
        ReportDetailView(reportID: admin.reports[0].id)
            .adminDestinations()
    }
    .environment(admin)
}
