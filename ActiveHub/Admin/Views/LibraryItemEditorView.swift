import SwiftUI

/// "Library item": add a new exercise or food, or edit and delete one.
struct LibraryItemEditorView: View {
    @Environment(AdminViewModel.self) private var admin
    @Environment(\.dismiss) private var dismiss
    let itemID: UUID?

    @State private var draft: LibraryItem
    @State private var hasLoaded = false
    @State private var confirmDelete = false

    private let nameLimit = 40

    init(itemID: UUID?, kind: LibraryKind) {
        self.itemID = itemID
        _draft = State(initialValue: LibraryItem(kind: kind, name: "", category: kind.categories[0], details: ""))
    }

    private var isNew: Bool { itemID == nil }

    private var trimmedName: String {
        draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Add or edit an exercise or food in the member library.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)

                if isNew {
                    Picker("Type", selection: $draft.kind) {
                        ForEach(LibraryKind.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: draft.kind) { _, newKind in
                        draft.category = newKind.categories[0]
                    }
                }

                VStack(alignment: .leading, spacing: 14) {
                    field("Name", hint: "Required, up to \(nameLimit) characters") {
                        TextField(draft.kind == .exercise ? "e.g. Goblet squat" : "e.g. Chicken machboos",
                                  text: $draft.name)
                            .onChange(of: draft.name) { _, newValue in
                                if newValue.count > nameLimit {
                                    draft.name = String(newValue.prefix(nameLimit))
                                }
                            }
                    }

                    field("Category", hint: "Members can filter search by this") {
                        Picker("Category", selection: $draft.category) {
                            ForEach(draft.kind.categories, id: \.self) { category in
                                Text(category).tag(category)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(Theme.brandPrimary)
                    }

                    field(draft.kind == .exercise ? "Exercise details" : "Nutrition per serving",
                          hint: draft.kind.detailsHint) {
                        TextField("Details", text: $draft.details)
                    }

                    Toggle(draft.isVisible ? "Visible to members" : "Hidden from members", isOn: $draft.isVisible)
                        .font(.subheadline)
                        .tint(Theme.brandAccent)
                }
                .cardStyle()

                Button("Save item") {
                    draft.name = trimmedName
                    admin.saveLibraryItem(draft)
                    dismiss()
                }
                .buttonStyle(.main)
                .disabled(trimmedName.isEmpty)

                if !isNew {
                    Button("Delete item") { confirmDelete = true }
                        .buttonStyle(.adminDanger)
                }
            }
            .padding(Theme.screenPadding)
            .formWidth()
        }
        .background(Theme.bgScreen)
        .navigationTitle(isNew ? "New item" : "Library item")
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBar()
        .onAppear(perform: loadItem)
        .alert("Delete \(draft.name)?", isPresented: $confirmDelete) {
            Button("Delete item", role: .destructive) {
                admin.deleteLibraryItem(draft)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This item will be removed from member search. Existing diary and workout logs keep their saved values.")
        }
    }

    private func loadItem() {
        guard !hasLoaded else { return }
        hasLoaded = true
        if let itemID, let item = admin.libraryItem(withID: itemID) {
            draft = item
        }
    }

    private func field<Content: View>(_ title: String, hint: String,
                                      @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.textSecondary)
            content()
            Text(hint)
                .font(.caption2)
                .foregroundStyle(Theme.textSecondary)
        }
    }
}
