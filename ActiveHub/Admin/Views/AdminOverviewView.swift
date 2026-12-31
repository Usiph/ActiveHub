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

                attentionSection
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

    private var appealSubtitle: String {
        let count = admin.pendingAppeals.count
        return count == 1 ? "1 member waiting for a decision" : "\(count) members waiting for a decision"
    }

    private var attentionCount: Int {
        admin.openReportCount + admin.coachRequests.count + admin.pendingAppeals.count
    }

    /// Only the work that is waiting for the admin: open reports, coach requests and appeals.
    private var attentionSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: attentionCount > 0 ? "exclamationmark.triangle.fill" : "checkmark.seal.fill")
                    .foregroundStyle(attentionCount > 0 ? Theme.dangerText : Theme.successText)
                Text("Needs your attention")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                if attentionCount > 0 {
                    Text("\(attentionCount) waiting")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.textInverse)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Theme.dangerText, in: Capsule())
                }
            }

            if attentionCount == 0 {
                Text("All clear. No reports, coach requests or appeals are waiting.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.successText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(Theme.successBg, in: .rect(cornerRadius: Theme.cornerRadius))
            } else {
                if admin.openReportCount > 0 {
                    NavigationLink(value: AdminRoute.reports) {
                        UrgentRow(icon: "flag.fill", count: admin.openReportCount,
                                  title: "Open reports",
                                  subtitle: "\(admin.openReportCount) waiting for review")
                    }
                    .buttonStyle(.plain)
                }

                if !admin.pendingAppeals.isEmpty {
                    NavigationLink(value: AdminRoute.appeals) {
                        UrgentRow(icon: "hand.raised.fill", count: admin.pendingAppeals.count,
                                  title: "Suspension appeals", subtitle: appealSubtitle)
                    }
                    .buttonStyle(.plain)
                }

                if !admin.coachRequests.isEmpty {
                    NavigationLink(value: AdminRoute.coachApprovals) {
                        UrgentRow(icon: "person.badge.clock.fill", count: admin.coachRequests.count,
                                  title: "Coach requests", subtitle: coachSubtitle)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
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

/// A red-edged row with a count, for work the admin should handle soon.
private struct UrgentRow: View {
    let icon: String
    let count: Int
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundStyle(Theme.dangerText)
                .frame(width: 40, height: 40)
                .background(Theme.dangerBg, in: Circle())

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(subtitle)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Theme.dangerText)
            }

            Spacer()

            Text("\(count)")
                .font(.headline.monospacedDigit())
                .foregroundStyle(Theme.textInverse)
                .frame(minWidth: 30, minHeight: 30)
                .background(Theme.dangerText, in: Circle())

            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
        }
        .padding(14)
        .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cornerRadius)
                .stroke(Theme.dangerText.opacity(0.35), lineWidth: 1)
        )
        .overlay(alignment: .leading) {
            UnevenRoundedRectangle(topLeadingRadius: Theme.cornerRadius, bottomLeadingRadius: Theme.cornerRadius)
                .fill(Theme.dangerText)
                .frame(width: 5)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Needs attention")
    }
}

#Preview {
    NavigationStack {
        AdminOverviewView()
            .adminDestinations()
    }
    .environment(AdminViewModel())
}
