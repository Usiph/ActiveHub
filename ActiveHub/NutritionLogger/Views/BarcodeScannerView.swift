//
//  BarcodeScannerView.swift
//  ActiveHub
//
//  Feature 4: scan a barcode with the camera, or upload a photo of one from the gallery
//  (Figma: ScanBarcode). A found product opens Food details, where the member picks the servings
//  and the meal. If the product is not found, or the database cannot be reached, a help screen opens.
//
//  The app needs "Privacy - Camera Usage Description" (NSCameraUsageDescription) in the target's
//  Info tab. Without it the camera is not used (see prepareCamera).
//

import SwiftUI
import AVFoundation
import PhotosUI
import Vision
import VisionKit

struct BarcodeScannerView: View {
    let viewModel: NutritionViewModel
    let meal: MealType
    // closes the whole add-food flow after a food is added
    let onFinish: () -> Void

    // the screens this one opens
    private enum Route: Hashable {
        case details(FoodItem)
        case problem(BarcodeProblem)
        case cameraAccess
    }

    private enum CameraState {
        case checking, ready, unsupported, denied
    }

    @Environment(\.scenePhase) private var scenePhase
    @State private var camera = CameraState.checking
    @State private var route: Route?
    @State private var isLookingUp = false
    @State private var torchOn = false
    @State private var scanTick = 0
    @State private var photoItem: PhotosPickerItem?
    @State private var lookupText = "Looking up product..."

    // the camera looks for barcodes only while nothing else is happening
    private var isScanning: Bool {
        camera == .ready && route == nil && !isLookingUp
    }

    private var hasTorch: Bool {
        camera == .ready && (AVCaptureDevice.default(for: .video)?.hasTorch ?? false)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Center a barcode inside the frame")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)

                viewfinder

                Text("Good lighting helps us find a match.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)

                // a photo of a barcode works too, and does not need the camera
                PhotosPicker(selection: $photoItem, matching: .images, photoLibrary: .shared()) {
                    Label("Upload a barcode photo", systemImage: "photo.on.rectangle")
                }
                .buttonStyle(.outline)
                .disabled(isLookingUp)

                NavigationLink {
                    ManualEntryView(viewModel: viewModel, mode: .log(meal), onFinish: onFinish)
                } label: {
                    Text("Enter manually instead")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(Theme.bgCard, in: .rect(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.border.opacity(0.6)))
                }
                .buttonStyle(.plain)

                VStack(spacing: 4) {
                    Text("Move closer if the barcode looks small.")
                        .font(.footnote)
                        .foregroundStyle(Theme.brandOnTint)

                    NavigationLink {
                        FoodSearchView(viewModel: viewModel, meal: meal, onFinish: onFinish)
                    } label: {
                        Text("Barcode not found? Search the food list")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.brandPrimary)
                            .frame(minHeight: 44)
                    }

                    Button("Camera access turned off? See options") {
                        route = .cameraAccess
                    }
                    .font(.caption)
                    .foregroundStyle(Theme.brandPrimary)
                    .frame(minHeight: 44)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 6)

                OpenFoodFactsAttribution()
            }
            .padding(.horizontal, Theme.screenPadding)
            .padding(.top, 8)
            .padding(.bottom, 28)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bgScreen)
        .navigationTitle("Scan barcode")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if hasTorch {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        torchOn.toggle()
                        setTorch(torchOn)
                    } label: {
                        Image(systemName: torchOn ? "flashlight.on.fill" : "flashlight.off.fill")
                    }
                    .accessibilityLabel(torchOn ? "Turn the light off" : "Turn the light on")
                }
            }
        }
        .navigationDestination(item: $route) { destination in
            switch destination {
            case .details(let item):
                FoodDetailsView(viewModel: viewModel, item: item, initialMeal: meal, onFinish: onFinish)
            case .problem(let problem):
                BarcodeProblemView(problem: problem, viewModel: viewModel, meal: meal, onFinish: onFinish,
                                   photoItem: $photoItem) { code in
                    // "Try scanning again" and "Try again" come back to the camera
                    route = nil
                    if let code { lookUp(code) }
                }
            case .cameraAccess:
                CameraAccessView(viewModel: viewModel, meal: meal, onFinish: onFinish, photoItem: $photoItem)
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: scanTick)
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            photoItem = nil                 // so the same photo can be picked again
            Task { await lookUp(photo: item) }
        }
        .onChange(of: scenePhase) { _, phase in
            // back from Settings: check the camera again
            if phase == .active && camera == .denied {
                Task { await prepareCamera() }
            }
        }
        .onDisappear {
            if torchOn { torchOn = false }
            setTorch(false)
        }
        .task { await prepareCamera() }
    }

    // MARK: - Viewfinder

    // The dark rounded box from Figma with the orange corners. The camera shows inside it.
    private var viewfinder: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(red: 31 / 255, green: 33 / 255, blue: 38 / 255))

            switch camera {
            case .ready:
                BarcodeCameraView(isScanning: isScanning) { code in
                    lookUp(code)
                }
                .clipShape(.rect(cornerRadius: 24))
            case .checking:
                ProgressView()
                    .tint(.white)
            case .unsupported:
                viewfinderMessage(icon: "camera.metering.unknown",
                                  title: "The camera can’t scan on this device",
                                  detail: "Upload a photo of the barcode instead.")
            case .denied:
                viewfinderMessage(icon: "camera.fill",
                                  title: "Camera access is off",
                                  detail: "Turn it on in Settings, or upload a photo of the barcode.")
            }

            // the four orange corners
            ZStack {
                corner(.topLeading, flipX: false, flipY: false)
                corner(.topTrailing, flipX: true, flipY: false)
                corner(.bottomLeading, flipX: false, flipY: true)
                corner(.bottomTrailing, flipX: true, flipY: true)
            }
            .padding(.horizontal, 44)
            .padding(.vertical, 100)
            .allowsHitTesting(false)
            .accessibilityHidden(true)

            if isLookingUp {
                VStack(spacing: 10) {
                    ProgressView()
                        .tint(.white)
                    Text(lookupText)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.white)
                }
                .padding(20)
                .background(.black.opacity(0.65), in: .rect(cornerRadius: 16))
            }
        }
        .frame(height: 400)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Barcode scanner")
    }

    private func viewfinderMessage(icon: String, title: String, detail: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title)
                .foregroundStyle(Theme.brandAccent)
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
            Text(detail)
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.75))
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 40)
    }

    // one orange corner: two short bars. Mirrored for the other three corners.
    private func corner(_ alignment: Alignment, flipX: Bool, flipY: Bool) -> some View {
        ZStack(alignment: .topLeading) {
            Capsule().frame(width: 26, height: 4)
            Capsule().frame(width: 4, height: 26)
        }
        .foregroundStyle(Theme.brandAccent)
        .frame(width: 26, height: 26, alignment: .topLeading)
        .scaleEffect(x: flipX ? -1 : 1, y: flipY ? -1 : 1)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: alignment)
    }

    // MARK: - Looking up

    // A barcode from the camera
    private func lookUp(_ code: String) {
        guard !isLookingUp, route == nil else { return }
        scanTick += 1
        lookupText = "Looking up product..."
        isLookingUp = true
        Task {
            let outcome = await BarcodeLookup.resolve(code: code)
            isLookingUp = false
            show(outcome)
        }
    }

    // A photo from the gallery
    private func lookUp(photo item: PhotosPickerItem) async {
        guard !isLookingUp else { return }
        lookupText = "Reading photo..."
        isLookingUp = true
        defer { isLookingUp = false }
        guard let data = try? await item.loadTransferable(type: Data.self) else {
            show(.problem(.noBarcodeInPhoto))
            return
        }
        // the photo is read, then the product is looked up
        let outcome = await BarcodeLookup.resolve(imageData: data)
        show(outcome)
    }

    private func show(_ outcome: BarcodeLookup.Outcome) {
        switch outcome {
        case .found(let item): route = .details(item)
        case .problem(let problem): route = .problem(problem)
        }
    }

    // MARK: - Camera

    private func prepareCamera() async {
        // Asking for the camera without the Info text would close the app, so stop here instead
        guard Bundle.main.object(forInfoDictionaryKey: "NSCameraUsageDescription") != nil else {
            print("Barcode scanner: add NSCameraUsageDescription (Privacy - Camera Usage Description) to the target's Info tab.")
            camera = .denied
            return
        }
        guard DataScannerViewController.isSupported else {
            camera = .unsupported
            return
        }
        var status = AVCaptureDevice.authorizationStatus(for: .video)
        if status == .notDetermined {
            _ = await AVCaptureDevice.requestAccess(for: .video)
            status = AVCaptureDevice.authorizationStatus(for: .video)
        }
        camera = (status == .authorized && DataScannerViewController.isAvailable) ? .ready : .denied
    }

    private func setTorch(_ on: Bool) {
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else { return }
        do {
            try device.lockForConfiguration()
            device.torchMode = on ? .on : .off
            device.unlockForConfiguration()
        } catch {
            torchOn = false
        }
    }
}

// MARK: - The camera

// VisionKit's scanner, with only food barcodes (EAN-13, EAN-8, UPC-E). UPC-A codes arrive as EAN-13.
struct BarcodeCameraView: UIViewControllerRepresentable {
    let isScanning: Bool
    let onCode: (String) -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(
            recognizedDataTypes: [.barcode(symbologies: [.ean13, .ean8, .upce])],
            qualityLevel: .balanced,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: false,
            isPinchToZoomEnabled: true,
            isGuidanceEnabled: false,
            isHighlightingEnabled: true
        )
        scanner.delegate = context.coordinator
        return scanner
    }

    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {
        context.coordinator.onCode = onCode
        if isScanning {
            if !scanner.isScanning {
                try? scanner.startScanning()
            }
        } else if scanner.isScanning {
            scanner.stopScanning()
        }
    }

    static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Coordinator) {
        scanner.stopScanning()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onCode: onCode)
    }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        var onCode: (String) -> Void

        init(onCode: @escaping (String) -> Void) {
            self.onCode = onCode
        }

        // a barcode came into view
        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem],
                         allItems: [RecognizedItem]) {
            send(addedItems)
        }

        // tapping a highlighted barcode works too
        func dataScanner(_ dataScanner: DataScannerViewController, didTapOn item: RecognizedItem) {
            send([item])
        }

        private func send(_ items: [RecognizedItem]) {
            for item in items {
                if case .barcode(let barcode) = item, let payload = barcode.payloadStringValue {
                    onCode(payload)
                    return
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        BarcodeScannerView(viewModel: .preview, meal: .lunch) {}
    }
    .tint(Theme.accent)
}
