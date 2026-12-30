import SwiftUI
import PhotosUI
import Observation

@Observable
final class ProgressPhotosViewModel {

    private let service = WellnessService()

    // the main view model, for today's weight
    let wellness: WellnessGoalsViewModel

    var photos: [ProgressPhoto] = ProgressPhoto.samples
    var pickedItem: PhotosPickerItem?
    var note = ""
    var isUploading = false
    var errorMessage: String?

    // the photo opened full screen, and the one waiting for delete
    var selectedPhoto: ProgressPhoto?
    var photoToDelete: ProgressPhoto?

    init(wellness: WellnessGoalsViewModel) {
        self.wellness = wellness
        // samples are for previews only
        if service.isAvailable { photos = [] }
    }

    // MARK: - Before and after

    // oldest and newest, shown side by side at the top
    var firstPhoto: ProgressPhoto? { photos.last }
    var latestPhoto: ProgressPhoto? { photos.count > 1 ? photos.first : nil }

    var changeText: String? {
        guard let first = firstPhoto, let latest = latestPhoto,
              first.weightKg > 0, latest.weightKg > 0 else { return nil }
        let days = Calendar.current.dateComponents([.day], from: first.date, to: latest.date).day ?? 0
        // both on the same day: nothing to compare yet
        guard days > 0 else { return nil }
        return "\(WeightFormat.change(latest.weightKg - first.weightKg)) in \(days) \(days == 1 ? "day" : "days")"
    }

    // MARK: - Actions

    func load() async {
        guard service.isAvailable else { return }
        do {
            photos = try await service.loadPhotos()
        } catch {
            errorMessage = "Couldn't load your photos. Check your connection."
        }
    }

    // called when a photo is picked from the library
    func uploadPicked() async {
        guard let item = pickedItem else { return }
        isUploading = true
        defer {
            isUploading = false
            pickedItem = nil
        }

        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data) else {
                errorMessage = "This photo couldn't be opened. Try another one."
                return
            }
            let photo = try await service.addPhoto(image,
                                                   weightKg: wellness.today.currentWeightKg,
                                                   note: note.trimmingCharacters(in: .whitespacesAndNewlines))
            withAnimation { photos.insert(photo, at: 0) }
            note = ""
        } catch {
            errorMessage = "Upload failed: \(error.localizedDescription)"
        }
    }

    // the item is passed in, because closing the dialog clears photoToDelete before this runs
    func confirmDelete(_ photo: ProgressPhoto?) async {
        guard let photo else { return }
        photoToDelete = nil
        withAnimation { photos.removeAll { $0.id == photo.id } }

        guard service.isAvailable else { return }
        do {
            try await service.deletePhoto(photo)
        } catch {
            errorMessage = "Couldn't delete this photo. Check your connection."
        }
    }
}
