import SwiftUI

struct BlockedUsersView: View {
    @State private var members: [CommunityMember] = []
    @State private var isLoading = true
    @State private var isUnblocking = false
    @State private var memberToUnblock: CommunityMember?
    @State private var errorMessage: String?

    private let service = CommunityService.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("People you’ve blocked can’t see your shared posts or contact you through the community.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))

                if let errorMessage {
                    ErrorBanner(message: errorMessage)
                }

                if isLoading {
                    ProgressView("Loading blocked users…")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 32)
                } else if members.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "person.crop.circle.badge.checkmark")
                            .font(.largeTitle)
                            .foregroundStyle(Theme.brandPrimary)
                        Text("No blocked users")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        Text("People you block will appear here.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 28)
                    .cardStyle()
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(members.enumerated()), id: \.element.id) { index, member in
                            HStack(spacing: 12) {
                                CommunityAvatar(name: member.name, size: 44)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(member.name)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(Theme.textPrimary)
                                    Text("Blocked")
                                        .font(.caption)
                                        .foregroundStyle(Theme.textSecondary)
                                }
                                Spacer(minLength: 8)
                                Button("Unblock") {
                                    memberToUnblock = member
                                }
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.brandOnTint)
                                .padding(.horizontal, 14)
                                .frame(minHeight: 40)
                                .background(Theme.brandTint, in: .capsule)
                                .disabled(isUnblocking)
                                .accessibilityHint("Allows this person to see your shared community posts again")
                            }
                            .padding(14)

                            if index < members.count - 1 {
                                Divider().padding(.leading, 70)
                            }
                        }
                    }
                    .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
                }
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .navigationTitle("Blocked users")
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadBlockedUsers() }
        .refreshable { await loadBlockedUsers() }
        .confirmationDialog(
            "Unblock \(memberToUnblock?.name ?? "this person")?",
            isPresented: Binding(
                get: { memberToUnblock != nil },
                set: { if !$0 { memberToUnblock = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Unblock", role: .destructive) {
                guard let member = memberToUnblock else { return }
                Task { await unblock(member) }
            }
            Button("Cancel", role: .cancel) {
                memberToUnblock = nil
            }
        } message: {
            Text("They may see your shared community posts again.")
        }
    }

    private func loadBlockedUsers() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            members = try await service.fetchBlockedMembers()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func unblock(_ member: CommunityMember) async {
        isUnblocking = true
        errorMessage = nil
        defer {
            isUnblocking = false
            memberToUnblock = nil
        }
        do {
            try await service.unblock(member.id)
            members.removeAll { $0.id == member.id }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    NavigationStack {
        BlockedUsersView()
    }
}
