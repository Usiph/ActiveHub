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

                if list.isEmpty {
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

                Text("These are sample reports. Real ones will come from Community posts (Feature 8).")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .navigationTitle("Reports")
    }
}

/// A report in the list.
struct ReportCard: View {
    let report: PostReport

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                if report.status == .open {
                    AdminStatusTag(text: report.reason.title, style: .warning)
                } else {
                    AdminStatusTag(text: "Resolved", style: .success)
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
