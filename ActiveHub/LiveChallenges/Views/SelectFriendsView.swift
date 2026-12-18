import SwiftUI

struct SelectFriendsView: View {
    @State private var viewModel: SelectFriendsViewModel
    let onDone: ([AppUser]) -> Void

    @Environment(\.dismiss) private var dismiss
    @ScaledMetric private var avatarSize = 40.0

    init(selected: [AppUser], onDone: @escaping ([AppUser]) -> Void) {
        _viewModel = State(initialValue: SelectFriendsViewModel(selected: selected))
        self.onDone = onDone
    }

    var body: some View {
        List {
            Section {
                ForEach(viewModel.shownMembers) { member in
                    Button {
                        withAnimation(.snappy) { viewModel.toggle(member) }
                    } label: {
                        memberRow(member)
                    }
                    .buttonStyle(.plain)
                    .disabled(!viewModel.canPickMore && !viewModel.selectedIDs.contains(member.id))
                }
            } header: {
                Text("\(viewModel.selectedIDs.count) of \(CreateChallengeViewModel.maxFriends) picked")
            } footer: {
                Text("Only members who allow it in their privacy settings show here.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.bgScreen)
        .overlay {
            if viewModel.shownMembers.isEmpty {
                ContentUnavailableView.search(text: viewModel.search)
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
