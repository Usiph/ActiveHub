import Combine
import SwiftUI

/// "Exercise library": search, filter and pick exercises for a workout.
struct ExerciseLibraryView: View {
    @StateObject private var viewModel: ExerciseLibraryViewModel
    @Environment(\.dismiss) private var dismiss

    let onAdd: ([LibraryExercise]) -> Void

    init(initialSelection: Set<String>, onAdd: @escaping ([LibraryExercise]) -> Void) {
        _viewModel = StateObject(wrappedValue: ExerciseLibraryViewModel(selectedIDs: initialSelection))
        self.onAdd = onAdd
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            WSBackHeader(title: "Exercise library") {
                Button("Done", action: apply)
                    .font(.headline)
                    .foregroundStyle(WSTheme.brandPrimary)
            }

            searchField

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(viewModel.filters, id: \.self) { filter in
                        WSFilterChip(title: filter?.rawValue ?? "All",
                                     isSelected: viewModel.filter == filter) {
                            viewModel.filter = filter
                        }
                    }
                }
                .padding(.vertical, 1)
            }

            ScrollView {
                if viewModel.visibleExercises.isEmpty {
                    Text("No exercises match your search.")
                        .font(.footnote)
                        .foregroundStyle(WSTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 24)
                } else {
                    VStack(spacing: 0) {
                        ForEach(viewModel.visibleExercises) { exercise in
                            if exercise.id != viewModel.visibleExercises.first?.id {
                                Divider()
                            }
                            exerciseRow(exercise)
                        }
                    }
                    .wsCard(padding: 0)
                }
            }
            .scrollDismissesKeyboard(.interactively)

            VStack(alignment: .leading, spacing: 8) {
                Text("Tap an exercise to select or remove it.")
                    .font(.footnote)
                    .foregroundStyle(WSTheme.textSecondary)
                Text("\(viewModel.selectedIDs.count) selected")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(WSTheme.textPrimary)

                Button("Add to workout", action: apply)
                    .buttonStyle(WSPrimaryButtonStyle())
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(WSTheme.screenBackground.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .hidesTabBar()   // shared helper in Shared/Navigation
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(WSTheme.textSecondary)
            TextField("Search exercises", text: $viewModel.searchText)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            if !viewModel.searchText.isEmpty {
                Button {
                    viewModel.searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(WSTheme.textSecondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .wsCard(padding: 12)
    }

    private func exerciseRow(_ exercise: LibraryExercise) -> some View {
        let isSelected = viewModel.isSelected(exercise)

        return Button {
            viewModel.toggle(exercise)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(exercise.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(WSTheme.textPrimary)
                    Text(exercise.subtitle)
                        .font(.caption)
                        .foregroundStyle(WSTheme.textSecondary)
                }
                Spacer()
                Image(systemName: isSelected ? "checkmark.circle.fill" : "plus.circle")
                    .font(.title3)
                    .foregroundStyle(WSTheme.brandPrimary)
            }
            .padding(14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func apply() {
        onAdd(viewModel.selectedExercises)
        dismiss()
    }
}

#Preview {
    NavigationStack {
        ExerciseLibraryView(initialSelection: ["bench-press"]) { _ in }
    }
}
