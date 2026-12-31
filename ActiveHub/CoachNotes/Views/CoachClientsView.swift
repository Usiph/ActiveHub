import Foundation
import SwiftUI

struct CoachClientsView: View {
    @State private var viewModel = CoachNotesViewModel()
    @State private var searchText = ""

    private var filteredClients: [CommunityMember] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !query.isEmpty else { return viewModel.clients }

        return viewModel.clients.filter {
            $0.name.localizedCaseInsensitiveContains(query) ||
            ($0.userCode ?? "").localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("My Clients")
                        .font(.title.bold())
                        .foregroundStyle(Theme.textPrimary)

                    Text("Manage your clients and their coaching notes.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }

                HStack(spacing: 12) {
                    summaryCard(
                        title: "Total Clients",
                        value: "\(viewModel.totalClients)",
                        icon: "person.2.fill"
                    )

                    summaryCard(
                        title: "Need Attention",
                        value: "\(viewModel.attentionCount)",
                        icon: "exclamationmark.circle.fill"
                    )
                }

                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(Theme.textSecondary)

                    TextField("Search clients", text: $searchText)
                        .font(.subheadline)
                }
                .padding()
                .background(Theme.bgCard, in: RoundedRectangle(cornerRadius: 12))
                .overlay {
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Theme.border, lineWidth: 1)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Your Clients")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)

                    if viewModel.isLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding(30)
                    } else if filteredClients.isEmpty {
                        VStack(spacing: 10) {
                            Image(systemName: "person.2")
                                .font(.system(size: 32))
                                .foregroundStyle(Theme.textSecondary)

                            Text(searchText.isEmpty ? "No clients yet" : "No matching clients")
                                .font(.headline)
                                .foregroundStyle(Theme.textPrimary)

                            Text(searchText.isEmpty
                                 ? "Send an invitation to a member to add your first client."
                                 : "Try searching with another name or User Code.")
                                .font(.subheadline)
                                .foregroundStyle(Theme.textSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 30)
                        .background(Theme.bgCard, in: RoundedRectangle(cornerRadius: 12))
                    } else {
                        ForEach(filteredClients) { client in
                            NavigationLink {
                                ClientDetailsView(
                                    memberID: client.id,
                                    memberName: client.name
                                )
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "person.crop.circle.fill")
                                        .font(.system(size: 38))
                                        .foregroundStyle(Theme.brandPrimary)

                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(client.name)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(Theme.textPrimary)

                                        Text(client.userCode ?? "ActiveHub Member")
                                            .font(.caption)
                                            .foregroundStyle(Theme.textSecondary)
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(Theme.textSecondary)
                                }
                                .padding()
                                .background(Theme.bgCard, in: RoundedRectangle(cornerRadius: 12))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                NavigationLink {
                    AddClientView()
                } label: {
                    Label("Add Client", systemImage: "plus")
                        .font(.headline)
                        .foregroundStyle(Theme.textInverse)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Theme.brandPrimary, in: RoundedRectangle(cornerRadius: 12))
                }

                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
            .padding(Theme.screenPadding)
            .frame(maxWidth: 700)
        }
        .background(Theme.bgScreen)
        .navigationTitle("Clients")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.loadClients()
        }
        .refreshable {
            await viewModel.loadClients()
        }
    }

    private func summaryCard(title: String, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(Theme.brandPrimary)

            Text(value)
                .font(.title.bold())
                .foregroundStyle(Theme.textPrimary)

            Text(title)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Theme.bgCard, in: RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    NavigationStack {
        CoachClientsView()
    }
}