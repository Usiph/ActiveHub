import SwiftUI

struct SelectFriendsView: View {
    @State private var viewModel: SelectFriendsViewModel
    let onDone: ([AppUser]) -> Void

    @Environment(\.dismiss) private var dismiss
    @ScaledMetric private var avatarSize = 40.0

    init(selected: [AppUser], locked: Set<String> = [], onDone: @escaping ([AppUser]) -> Void) {
        _viewModel = State(initialValue: SelectFriendsViewModel(selected: selected, locked: locked))
        self.onDone = onDone
    }

    var body: some View {
        List {
            if !viewModel.shownFriends.isEmpty {
                Section {
                    ForEach(viewModel.shownFriends) { member in
                        pickButton(member)
                    }
                } header: {
                    Text(viewModel.headerText)
                } footer: {
                    Text("Only your friends show here. Add more in Community > Friends.")
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.bgScreen)
        .overlay {
            if viewModel.isLoading && viewModel.isEmpty {
                ProgressView()
            } else if viewModel.isEmpty {
                if viewModel.search.isEmpty {
                    ContentUnavailableView("No friends yet", systemImage: "person.2",
                                           description: Text("Add friends in Community > Friends first, then invite them to a challenge."))
                } else {
                    ContentUnavailableView.search(text: viewModel.search)
                }
            }
        }
        .searchable(text: $viewModel.search, prompt: "Search by name")
        .navigationTitle("Select Friends")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") {
                    onDone(viewModel.selectedMembers)
                    dismiss()
                }
                .fontWeight(.semibold)
            }
        }
        .tint(Theme.brandPrimary)
        .task { await viewModel.load() }
        .alert("Something went wrong", isPresented: showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private func pickButton(_ member: AppUser) -> some View {
        Button {
            withAnimation(.snappy) { viewModel.toggle(member) }
        } label: {
            memberRow(member)
        }
        .buttonStyle(.plain)
        .disabled(viewModel.isLocked(member)
                  || (!viewModel.canPickMore && !viewModel.selectedIDs.contains(member.id)))
    }

    private func memberRow(_ member: AppUser) -> some View {
        let isPicked = viewModel.selectedIDs.contains(member.id)
        return HStack(spacing: 12) {
            // first letter of the name in a circle
            Text(String(member.name.prefix(1)).uppercased())
                .font(.headline)
                .foregroundStyle(Theme.brandOnTint)
                .frame(width: avatarSize, height: avatarSize)
                .background(Theme.brandTint, in: .circle)

            Text(member.name)
                .foregroundStyle(Theme.textPrimary)

            Spacer()

            if viewModel.isLocked(member) {
                Text("Joined")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }

            Image(systemName: isPicked ? "checkmark.circle.fill" : "circle")
                .font(.title3)
                .foregroundStyle(isPicked ? Theme.brandPrimary : Theme.textSecondary)
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }

    private var showError: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )
    }
}

#Preview {
    NavigationStack {
        SelectFriendsView(selected: []) { _ in }
    }
}
