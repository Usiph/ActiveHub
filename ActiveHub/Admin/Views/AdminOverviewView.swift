import Charts
import SwiftUI

/// "Admin overview": today's numbers, a 7-day chart and shortcuts to the work waiting.
struct AdminOverviewView: View {
    @Environment(AdminViewModel.self) private var admin
    @State private var chart: OverviewChart = .reports

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Today's moderation summary")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)

                if let error = admin.errorMessage {
                    ErrorBanner(message: error)
                }

                HStack(spacing: 10) {
                    AdminStatTile(value: "\(admin.openReportCount)", label: "Open reports")
                    AdminStatTile(value: admin.isLoading ? "–" : "\(admin.users.count)", label: "Users")
                    AdminStatTile(value: admin.isLoading ? "–" : "\(admin.coachRequests.count)", label: "Coach requests")
                }

                chartCard

                Text("Needs your attention")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)

                NavigationLink(value: AdminRoute.reports) {
                    AdminLinkRow(title: "Open reports", subtitle: "\(admin.openReportCount) waiting for review")
                }
                .buttonStyle(.plain)

                NavigationLink(value: AdminRoute.coachApprovals) {
                    AdminLinkRow(title: "Coach requests", subtitle: coachSubtitle)
                }
                .buttonStyle(.plain)

                NavigationLink(value: AdminRoute.users) {
                    AdminLinkRow(title: "User management", subtitle: "\(admin.users.count) accounts")
                }
                .buttonStyle(.plain)

                NavigationLink(value: AdminRoute.library) {
                    AdminLinkRow(title: "Exercise and food library", subtitle: "Manage searchable content")
                }
                .buttonStyle(.plain)
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .navigationTitle("Admin overview")
        .refreshable { await admin.reload() }
    }

    private var coachSubtitle: String {
        let count = admin.coachRequests.count
        return count == 1 ? "1 certificate to verify" : "\(count) certificates to verify"
    }

    private var chartCard: some View {
        let days = admin.dailyCounts(for: chart)
        let highest = days.map { $0.count }.max() ?? 0

        return VStack(alignment: .leading, spacing: 12) {
            Text(chart.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)

            Picker("Chart", selection: $chart) {
                ForEach(OverviewChart.allCases) { option in
                    Text(option.rawValue).tag(option)
                }
            }
            .pickerStyle(.segmented)

            Chart(days) { day in
                BarMark(
                    x: .value("Day", day.day, unit: .day),
                    y: .value("Count", day.count),
                    width: .ratio(0.5)
                )
                .foregroundStyle(Theme.brandAccent)
                .cornerRadius(4)
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true)
                }
            }
            .chartYScale(domain: 0...max(3, highest + 1))
            .frame(height: 140)
        }
        .cardStyle()
    }
}

#Preview {
    NavigationStack {
        AdminOverviewView()
            .adminDestinations()
    }
    .environment(AdminViewModel())
}
