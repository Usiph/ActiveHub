import SwiftUI

// one photo full size, opened as a sheet
struct PhotoDetailView: View {
    // kg or lb from Settings (Feature 1), so the weights change when it's switched
    @AppStorage("useMetric") private var useMetric = true
    let photo: ProgressPhoto
    let onDelete: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let _ = useMetric
        NavigationStack {
            VStack(spacing: 16) {
                Color.clear
                    .aspectRatio(3 / 4, contentMode: .fit)
                    .overlay { PhotoImage(url: photo.imageURL) }
                    .clipShape(.rect(cornerRadius: 16))

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(photo.date.formatted(date: .long, time: .omitted))
                            .font(.headline)
                            .foregroundStyle(Theme.textPrimary)
                        if !photo.note.isEmpty {
                            Text(photo.note)
                                .font(.subheadline)
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                    Spacer()
                    Text(WeightFormat.text(photo.weightKg))
                        .font(.title3.bold())
                        .foregroundStyle(Theme.brandPrimary)
                }

                Spacer(minLength: 0)
            }
            .padding(Theme.screenPadding)
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
            .background(Theme.bgScreen)
            .navigationTitle("Progress Photo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .destructiveAction) {
                    Button("Delete", systemImage: "trash", role: .destructive, action: onDelete)
                        .tint(Theme.dangerText)
                }
            }
            .tint(Theme.brandPrimary)
        }
    }
}

#Preview {
    PhotoDetailView(photo: ProgressPhoto.samples[2]) { }
}
