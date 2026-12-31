import SwiftUI

/// "Suspension appeals": members asking for their suspension to be lifted.
struct AppealsListView: View {
    @Environment(AdminViewModel.self) private var admin

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Waiting for a decision")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)

                if admin.pendingAppeals.isEmpty {
                    Text("No appeals are waiting.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.successText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .background(Theme.successBg, in: .rect(cornerRadius: Theme.cornerRadius))
                } else {
                    ForEach(admin.pendingAppeals) { appeal in
                        NavigationLink(value: AdminRoute.appeal(appeal.id)) {
                            AdminLinkRow(title: appeal.displayName,
                                         subtitle: "\(appeal.suspensionReason) · sent \(AdminFormat.relative(appeal.createdAt))")
                        }
                        .buttonStyle(.plain)
                    }
                }

                if !admin.decidedAppeals.isEmpty {
                    Text("Decided")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                        .padding(.top, 8)

                    ForEach(admin.decidedAppeals) { appeal in
                        NavigationLink(value: AdminRoute.appeal(appeal.id)) {
                            AdminLinkRow(title: appeal.displayName,
                                         subtitle: "\(appeal.status.title) · \(AdminFormat.day(appeal.decidedAt ?? appeal.createdAt))")
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .navigationTitle("Suspension appeals")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await admin.reload() }
        .hidesTabBar()
    }
}

#Preview {
    NavigationStack {
        AppealsListView()
            .adminDestinations()
    }
    .environment(AdminViewModel())
}
