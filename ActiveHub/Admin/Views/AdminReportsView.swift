import SwiftUI

/// "Reports": reported community posts, filtered by Open or Resolved.
struct AdminReportsView: View {
    @Environment(AdminViewModel.self) private var admin
    @State private var status: ReportStatus = .open

    var body: some View {
        let list = admin.reports(with: status)

        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    ForEach(ReportStatus.allCases) { option in
                        AdminChip(title: option.rawValue, isSelected: status == option) {
                            status = option
                        }
                    }
                }

                if let error = admin.errorMessage {
                    ErrorBanner(message: error)
                }

                if admin.isLoading && admin.reports.isEmpty {
                    ProgressView("Loading reports...")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                } else if list.isEmpty {
                    Text(status == .open ? "No open reports. Nice and quiet." : "No resolved reports yet.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .cardStyle()
                } else {
                    ForEach(list) { report in
                        NavigationLink(value: AdminRoute.report(report.id)) {
                            ReportCard(report: report)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .navigationTitle("Reports")
        .refreshable { await admin.reload() }
    }
}

/// A report in the list.
struct ReportCard: View {
    let report: PostReport

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    if report.status == .open {
                        AdminStatusTag(text: report.reason.title, style: .warning)
                    } else {
                        AdminStatusTag(text: "Resolved", style: .success)
                    }
                    if report.isSample {
                        AdminStatusTag(text: "Sample", style: .neutral)
                    }
                }
                Text(report.postText)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.leading)
                Text(report.subtitle)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
        }
        .padding(14)
        .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
        .contentShape(Rectangle())
    }
}

#Preview {
    NavigationStack {
        AdminReportsView()
            .adminDestinations()
    }
    .environment(AdminViewModel())
}
