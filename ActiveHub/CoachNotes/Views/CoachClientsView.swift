
import SwiftUI

struct CoachClientsView: View {

    @State private var searchText = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {

                    // MARK: - Header

                    VStack(alignment: .leading, spacing: 6) {
                        Text("My Clients")
                            .font(.title.bold())
                            .foregroundStyle(Theme.textPrimary)

                        Text("Manage your clients and track their progress.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    }

                    // MARK: - Summary

                    HStack(spacing: 12) {
                        summaryCard(title: "Total Clients", value: "0",
                                    icon: "person.2.fill")

                        summaryCard(title: "Need Attention", value: "0",
                                    icon: "exclamationmark.circle.fill")
                    }

                    // MARK: - Search

                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(Theme.textSecondary)

                        TextField("Search clients", text: $searchText)
                            .font(.subheadline)
                    }
                    .padding()
                    .background(Theme.bgCard, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Theme.border, lineWidth: 1)
                    )

                    // MARK: - Client List

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Your Clients")
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)

                        VStack(spacing: 10) {
                            Image(systemName: "person.2")
                                .font(.system(size: 32))
                                .foregroundStyle(Theme.textSecondary)

                            Text("No clients yet")
                                .font(.headline)
                                .foregroundStyle(Theme.textPrimary)

                            Text("Add a client to start managing their progress.")
                                .font(.subheadline)
                                .foregroundStyle(Theme.textSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 30)
                        .background(Theme.bgCard, in: RoundedRectangle(cornerRadius: 12))
                    }

                    // MARK: - Add Client Button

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

                }
                .padding(Theme.screenPadding)
                .frame(maxWidth: 700)
            }
            .background(Theme.bgScreen)
            .navigationTitle("Clients")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Summary Card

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
    CoachClientsView()
}
