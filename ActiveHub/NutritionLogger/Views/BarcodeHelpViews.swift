//
//  BarcodeHelpViews.swift
//  ActiveHub
//
//  Feature 4: the screens that help when scanning does not work (Figma: BarcodeNotFound,
//  CameraAccessNeeded). Every one of them offers a way to still log the food.
//

import SwiftUI
import PhotosUI
import UIKit

// MARK: - Open Food Facts credit

// The Open Food Facts license asks for a visible credit with links wherever its data is shown
// (https://world.openfoodfacts.org/data)
struct OpenFoodFactsAttribution: View {
    var body: some View {
        Text("Contains data from [Open Food Facts](https://world.openfoodfacts.org), available under the [Open Database License](https://opendatacommons.org/licenses/odbl/1.0/).")
            .font(.caption)
            .foregroundStyle(Theme.textSecondary)
            .tint(Theme.brandPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Barcode not found (also: no nutrition, database unreachable, no barcode in the photo)

struct BarcodeProblemView: View {
    let problem: BarcodeProblem
    let viewModel: NutritionViewModel
    let meal: MealType
    let onFinish: () -> Void
    @Binding var photoItem: PhotosPickerItem?
    // goes back to the camera. A barcode is passed when the lookup should be tried again.
    let onRetry: (String?) -> Void

    private var title: String {
        switch problem {
        case .notFound, .noNutrition: return "Barcode not found"
        case .network: return "Can’t reach the food database"
        case .noBarcodeInPhoto: return "No barcode found"
        }
    }

    private var bannerTitle: String {
        switch problem {
        case .notFound: return "We couldn’t find this product"
        case .noNutrition: return "This product has no calories listed"
        case .network: return "We couldn’t look up this barcode"
        case .noBarcodeInPhoto: return "We couldn’t read a barcode in this photo"
        }
    }

    private var bannerDetail: String {
        switch problem {
        case .notFound: return "Try another barcode or add it manually."
        case .noNutrition: return "Add the nutrition details yourself."
        case .network: return "Check your connection and try again."
        case .noBarcodeInPhoto: return "Use a clear, close photo of the barcode."
        }
    }

    private var explanation: String {
        switch problem {
        case .notFound:
            return "This item may not be in our food database yet. You can still track it by entering the nutrition details."
        case .noNutrition:
            return "The product is in the food database, but nobody has added its nutrition values yet. You can still track it by entering them yourself."
        case .network:
            return "The barcode was read, but the food database did not answer. Try again, or add the food yourself."
        case .noBarcodeInPhoto:
            return "Make sure the barcode fills most of the photo, is in focus and is not cut off."
        }
    }

    private var code: String? {
        switch problem {
        case .notFound(let code), .noNutrition(let code), .network(let code): return code
        case .noBarcodeInPhoto: return nil
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Image(systemName: "questionmark")
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(Theme.brandPrimary)
                    .frame(width: 100, height: 100)
                    .background(Theme.brandTint, in: .circle)
                    .padding(.top, 24)
                    .accessibilityHidden(true)

                HStack(spacing: 12) {
                    Image(systemName: "exclamationmark")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Theme.brandPrimary)
                        .frame(width: 26, height: 26)
                        .background(Theme.brandTint, in: .circle)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(bannerTitle)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                        Text(bannerDetail)
                            .font(.footnote)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Spacer(minLength: 0)
                }
                .padding(14)
                .background(Theme.brandTintSoft, in: .rect(cornerRadius: 18))
                .accessibilityElement(children: .combine)

                VStack(spacing: 6) {
                    Text(explanation)
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.center)
                    if let code {
                        Text("Barcode \(code)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                .padding(.horizontal, 8)

                NavigationLink {
                    FoodSearchView(viewModel: viewModel, meal: meal, onFinish: onFinish)
                } label: {
                    Text("Search food list")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.brandPrimary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(Theme.bgCard, in: .rect(cornerRadius: 12))
                }
                .buttonStyle(.plain)

                actions

                Text("Your meal selection will be kept.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.bottom, 28)
            .frame(maxWidth: 500)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bgScreen)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }

    // The main button depends on what went wrong
    @ViewBuilder
    private var actions: some View {
        switch problem {
        case .notFound, .noNutrition:
            manualLink(style: .main)
            Button("Try scanning again") { onRetry(nil) }
                .buttonStyle(.outline)

        case .network(let code):
            Button("Try again") { onRetry(code) }
                .buttonStyle(.main)
            manualLink(style: .outline)

        case .noBarcodeInPhoto:
            PhotosPicker(selection: $photoItem, matching: .images, photoLibrary: .shared()) {
                Label("Upload another photo", systemImage: "photo.on.rectangle")
            }
            .buttonStyle(.main)
            manualLink(style: .outline)
            Button("Scan with the camera") { onRetry(nil) }
                .buttonStyle(.outline)
        }
    }

    private enum LinkStyle { case main, outline }

    @ViewBuilder
    private func manualLink(style: LinkStyle) -> some View {
        let link = NavigationLink {
            ManualEntryView(viewModel: viewModel, mode: .log(meal), onFinish: onFinish)
        } label: {
            Text("Add manually")
        }
        switch style {
        case .main: link.buttonStyle(.main)
        case .outline: link.buttonStyle(.outline)
        }
    }
}

// MARK: - Camera access needed

struct CameraAccessView: View {
    let viewModel: NutritionViewModel
    let meal: MealType
    let onFinish: () -> Void
    @Binding var photoItem: PhotosPickerItem?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Camera access is off")
                        .font(.headline)
                        .foregroundStyle(Theme.textPrimary)
                    Text("Allow camera access to scan barcodes. You can still log food by uploading a photo of the barcode, searching or entering it manually.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(Theme.brandTintSoft, in: .rect(cornerRadius: 14))

                Text("Camera access is needed only for barcode scanning.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)

                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                .buttonStyle(.outline)

                PhotosPicker(selection: $photoItem, matching: .images, photoLibrary: .shared()) {
                    Label("Upload a barcode photo", systemImage: "photo.on.rectangle")
                }
                .buttonStyle(.outline)

                NavigationLink {
                    FoodSearchView(viewModel: viewModel, meal: meal, onFinish: onFinish)
                } label: {
                    Text("Search food list")
                }
                .buttonStyle(.outline)

                NavigationLink {
                    ManualEntryView(viewModel: viewModel, mode: .log(meal), onFinish: onFinish)
                } label: {
                    Text("Enter manually")
                }
                .buttonStyle(.main)
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.top, 8)
            .padding(.bottom, 28)
            .frame(maxWidth: 500)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bgScreen)
        .navigationTitle("Camera Access Needed")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview("Not found") {
    NavigationStack {
        BarcodeProblemView(problem: .notFound("5449000000996"), viewModel: .preview, meal: .lunch,
                           onFinish: {}, photoItem: .constant(nil), onRetry: { _ in })
    }
    .tint(Theme.accent)
}

#Preview("Camera access") {
    NavigationStack {
        CameraAccessView(viewModel: .preview, meal: .lunch, onFinish: {}, photoItem: .constant(nil))
    }
    .tint(Theme.accent)
}
