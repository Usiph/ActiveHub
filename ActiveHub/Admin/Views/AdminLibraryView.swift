import SwiftUI

/// "Library": the exercises and foods members can search for.
struct AdminLibraryView: View {
    @Environment(AdminViewModel.self) private var admin
    @State private var kind: LibraryKind = .exercise
    @State private var search = ""

    var body: some View {
        let items = admin.libraryItems(kind: kind, search: search)

        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Picker("Type", selection: $kind) {
                    ForEach(LibraryKind.allCases) { option in
                        Text(option.pluralTitle).tag(option)
                    }
                }
                .pickerStyle(.segmented)

                AdminSearchField(prompt: "Search \(kind.pluralTitle.lowercased())", text: $search)

                NavigationLink(value: AdminRoute.newLibraryItem(kind)) {
                    Label("New item", systemImage: "plus")
                }
                .buttonStyle(.main)

                if let error = admin.errorMessage {
                    ErrorBanner(message: error)
                }

                if admin.isLoading && admin.libraryItems.isEmpty {
                    ProgressView("Loading library...")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                } else if items.isEmpty {
                    Text("No \(kind.pluralTitle.lowercased()) match your search.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .cardStyle()
                } else {
                    VStack(spacing: 0) {
                        ForEach(items) { item in
                            if item.id != items.first?.id {
                                Divider()
                            }
                            NavigationLink(value: AdminRoute.libraryItem(item.id)) {
                                libraryRow(item)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .background(Theme.bgCard, in: .rect(cornerRadius: Theme.cornerRadius))
                }

                Text("Hidden items stay in the library but members can't find them when they search.")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .navigationTitle("Library")
        .refreshable { await admin.reload() }
    }

    private func libraryRow(_ item: LibraryItem) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(item.details)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                AdminStatusTag(text: item.isVisible ? "Visible" : "Hidden",
                               style: item.isVisible ? .success : .danger)
                Text("Edit")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.brandPrimary)
            }
        }
        .padding(14)
        .contentShape(Rectangle())
    }
}

#Preview {
    NavigationStack {
        AdminLibraryView()
            .adminDestinations()
    }
    .environment(AdminViewModel())
}
