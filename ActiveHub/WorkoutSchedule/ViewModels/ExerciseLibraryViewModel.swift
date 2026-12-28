import Combine
import Foundation
import SwiftUI

/// Search, filter and multi-select for the exercise library.
@MainActor
final class ExerciseLibraryViewModel: ObservableObject {
    @Published var searchText = ""
    @Published var filter: ExerciseCategory?
    @Published private(set) var selectedIDs: Set<String>

    /// nil means "All".
    let filters: [ExerciseCategory?] = [nil] + ExerciseCategory.allCases.map { Optional($0) }

    private let catalog: [LibraryExercise]

    init(selectedIDs: Set<String> = [], catalog: [LibraryExercise]? = nil) {
        self.selectedIDs = selectedIDs
        self.catalog = catalog ?? LibraryExercise.catalog
    }

    var visibleExercises: [LibraryExercise] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        return catalog.filter { exercise in
            let matchesFilter = filter == nil || exercise.category == filter
            let matchesSearch = query.isEmpty || exercise.name.localizedCaseInsensitiveContains(query)
            return matchesFilter && matchesSearch
        }
    }

    var selectedExercises: [LibraryExercise] {
        catalog.filter { selectedIDs.contains($0.id) }
    }

    func isSelected(_ exercise: LibraryExercise) -> Bool {
        selectedIDs.contains(exercise.id)
    }

    func toggle(_ exercise: LibraryExercise) {
        if selectedIDs.contains(exercise.id) {
            selectedIDs.remove(exercise.id)
        } else {
            selectedIDs.insert(exercise.id)
        }
    }
}
