import SwiftUI
import PhotosUI

struct ProgressPhotosView: View {
    // kg or lb from Settings (Feature 1), so the weights change when it's switched
    @AppStorage("useMetric") private var useMetric = true
    @State private var viewModel: ProgressPhotosViewModel

    // compact = iPhone, regular = iPad
    @Environment(\.horizontalSizeClass) private var sizeClass
    @ScaledMetric private var compareHeight = 220.0

    init(wellness: WellnessGoalsViewModel) {
        _viewModel = State(initialValue: ProgressPhotosViewModel(wellness: wellness))
    }

    var body: some View {
        let _ = useMetric
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if viewModel.photos.isEmpty {
                    emptyState
                } else {
                    if viewModel.latestPhoto != nil {
                        beforeAfterCard
                    }
                    allPhotos
                }
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.bottom, 24)
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bgScreen)
        .navigationTitle("Progress Photos")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                PhotosPicker(selection: $viewModel.pickedItem, matching: .images) {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add progress photo")
                .tint(Theme.brandPrimary)
                .disabled(viewModel.isUploading)
            }
        }
        // upload as soon as a photo is picked
        .onChange(of: viewModel.pickedItem) {
            Task { await viewModel.uploadPicked() }
        }
        .overlay {
            if viewModel.isUploading {
                ProgressView("Uploading…")
                    .padding(24)
                    .background(.regularMaterial, in: .rect(cornerRadius: 16))
            }
        }
        .task {
            await viewModel.load()
        }
        .sheet(item: $viewModel.selectedPhoto) { photo in
            PhotoDetailView(photo: photo) {
                viewModel.selectedPhoto = nil
                viewModel.photoToDelete = photo
            }
        }
        .confirmationDialog("Delete this photo?", isPresented: showDeleteDialog, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                // read it now, the dialog clears it as it closes
                let item = viewModel.photoToDelete
                Task { await viewModel.confirmDelete(item) }
            }
        } message: {
            Text("It will be removed from your progress photos.")
        }
        .alert("Something went wrong", isPresented: showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    // MARK: - Before and after

    private var beforeAfterCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Before and after", systemImage: "arrow.left.arrow.right")
                    .font(.caption.weight(.bold))
                    .textCase(.uppercase)
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                if let change = viewModel.changeText {
                    Text(change)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Theme.brandTint, in: .capsule)
                        .foregroundStyle(Theme.brandOnTint)
                }
            }

            HStack(spacing: 12) {
                if let first = viewModel.firstPhoto {
                    compareTile(first, label: "First")
                }
                if let latest = viewModel.latestPhoto {
                    compareTile(latest, label: "Latest")
                }
            }
        }
        .cardStyle()
    }

    private func compareTile(_ photo: ProgressPhoto, label: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            // the photo sits inside a fixed box, so a wide photo can't push the screen wider
            Color.clear
                .frame(maxWidth: .infinity)
                .frame(height: compareHeight)
                .overlay { PhotoImage(url: photo.imageURL) }
                .clipShape(.rect(cornerRadius: 12))
            Text(label)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            Text("\(photo.date.formatted(date: .abbreviated, time: .omitted)) · \(WeightFormat.text(photo.weightKg))")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .contentShape(.rect)
        .onTapGesture { viewModel.selectedPhoto = photo }
    }

    // MARK: - All photos

    // 3 columns on iPhone, 5 on iPad
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 8), count: sizeClass == .regular ? 5 : 3)
    }

    private var allPhotos: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("All photos (\(viewModel.photos.count))")
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(viewModel.photos) { photo in
                    Button {
                        viewModel.selectedPhoto = photo
                    } label: {
                        // a clear 3:4 box holds the photo, so every tile is the same size
                        Color.clear
                            .aspectRatio(3 / 4, contentMode: .fit)
                            .overlay { PhotoImage(url: photo.imageURL) }
                            .clipShape(.rect(cornerRadius: 10))
                            .overlay(alignment: .bottomLeading) {
                                Text(photo.date.formatted(.dateTime.day().month(.abbreviated)))
                                    .font(.caption2.weight(.semibold))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 3)
                                    .background(.black.opacity(0.5), in: .capsule)
                                    .foregroundStyle(.white)
                                    .padding(6)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Photo from \(photo.date.formatted(date: .long, time: .omitted))")
                    .contextMenu {
                        Button("Delete", systemImage: "trash", role: .destructive) {
                            viewModel.photoToDelete = photo
                        }
                    }
                }
            }
        }
    }

    // MARK: - Empty

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "camera.on.rectangle")
                .font(.system(size: 44))
                .foregroundStyle(Theme.brandPrimary)
            Text("Your first progress photo")
                .font(.headline)
                .foregroundStyle(Theme.textPrimary)
            Text("Photos show changes the scale can't. Add one today and compare later.")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
            PhotosPicker(selection: $viewModel.pickedItem, matching: .images) {
                Label("Add a photo", systemImage: "plus")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Theme.brandAccent, in: .rect(cornerRadius: 14))
                    .foregroundStyle(Theme.textInverse)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .cardStyle()
        .padding(.top, 16)
    }

    // MARK: - Helpers

    private var showDeleteDialog: Binding<Bool> {
        Binding(
            get: { viewModel.photoToDelete != nil },
            set: { if !$0 { viewModel.photoToDelete = nil } }
        )
    }

    private var showError: Binding<Bool> {
        Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )
    }
}

// loads the photo from its Cloudinary link, with a grey box while it loads
struct PhotoImage: View {
    let url: String

    var body: some View {
        AsyncImage(url: URL(string: url)) { phase in
            if let image = phase.image {
                image.resizable().scaledToFill()
            } else {
                Rectangle()
                    .fill(Theme.brandTint)
                    .overlay {
                        Image(systemName: phase.error == nil ? "photo" : "exclamationmark.triangle")
                            .font(.title2)
                            .foregroundStyle(Theme.brandPrimary)
                    }
            }
        }
    }
}

#Preview("Light") {
    NavigationStack {
        ProgressPhotosView(wellness: WellnessGoalsViewModel())
    }
}

#Preview("Dark") {
    NavigationStack {
        ProgressPhotosView(wellness: WellnessGoalsViewModel())
    }
    .preferredColorScheme(.dark)
}
