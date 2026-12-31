//
//  OpenFoodFactsService.swift
//  ActiveHub
//
//  Feature 4: barcode lookup. Turns a barcode into a food with the Open Food Facts API
//  (https://world.openfoodfacts.org) and reads a barcode from a photo from the gallery.
//  No account or API key is needed. Open Food Facts asks apps to send a User-Agent (set below).
//

import Foundation
import UIKit
import Vision
import ImageIO
import CoreImage
import CoreImage.CIFilterBuiltins

// MARK: - What can go wrong

// Each one has its own screen (Figma: BarcodeNotFound)
enum BarcodeProblem: Hashable {
    case notFound(String)       // the barcode is not in the database
    case noNutrition(String)    // the product is there but has no calories
    case network(String)        // the database did not answer. Keeps the code to try again
    case noBarcodeInPhoto       // no barcode could be read in the gallery photo
}

// MARK: - Look up

enum BarcodeLookup {
    enum Outcome {
        case found(FoodItem)
        case problem(BarcodeProblem)
    }

    // A barcode from the camera
    static func resolve(code: String) async -> Outcome {
        guard let code = OpenFoodFactsService.cleanCode(code) else { return .problem(.noBarcodeInPhoto) }
        do {
            return .found(try await OpenFoodFactsService.product(code: code))
        } catch OpenFoodFactsService.LookupError.notFound {
            return .problem(.notFound(code))
        } catch OpenFoodFactsService.LookupError.noNutrition {
            return .problem(.noNutrition(code))
        } catch {
            return .problem(.network(code))
        }
    }

    // A photo from the gallery
    static func resolve(imageData: Data) async -> Outcome {
        // reading the photo is slow work, so it runs away from the screen
        let code = await Task.detached { BarcodeImageReader.firstBarcode(in: imageData) }.value
        guard let code else { return .problem(.noBarcodeInPhoto) }
        return await resolve(code: code)
    }
}

// MARK: - Open Food Facts

enum OpenFoodFactsService {
    enum LookupError: Error {
        case notFound
        case noNutrition
        case network
    }

    // Open Food Facts asks for the app name, version and a way to contact the team
    private static let userAgent = "ActiveHub/1.0 (IT8108 student project, iOS)"

    private static let fields = "code,product_name,product_name_en,generic_name,brands,serving_size,serving_quantity,nutriments"

    // A food barcode is only digits, and only some lengths are possible (EAN-8, UPC-A, EAN-13, ITF-14)
    nonisolated static func cleanCode(_ text: String) -> String? {
        let code = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !code.isEmpty, code.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        return [8, 12, 13, 14].contains(code.count) ? code : nil
    }

    // MARK: Request

    static func product(code: String) async throws -> FoodItem {
        do {
            return try await fetch(code: code)
        } catch LookupError.notFound where code.count == 12 {
            // some UPC-A codes are stored with a leading 0
            return try await fetch(code: "0" + code)
        }
    }

    private static func fetch(code: String) async throws -> FoodItem {
        guard let url = URL(string: "https://world.openfoodfacts.org/api/v2/product/\(code).json?fields=\(fields)") else {
            throw LookupError.network
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw LookupError.network
        }

        // the API answers 404 for a barcode it does not know
        let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
        if statusCode == 404 { throw LookupError.notFound }
        guard statusCode == 200 else { throw LookupError.network }

        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw LookupError.network
        }
        guard let product = json["product"] as? [String: Any], (json["status"] as? Int ?? 1) != 0 else {
            throw LookupError.notFound
        }
        return try makeFood(code: code, product: product)
    }

    // MARK: Product to food

    // The nutrition is saved per serving, the way the rest of the diary works:
    // 1. the serving values from the label, 2. the 100 g values scaled to the serving size, 3. per 100 g.
    private static func makeFood(code: String, product: [String: Any]) throws -> FoodItem {
        let nutriments = product["nutriments"] as? [String: Any] ?? [:]

        let servingSize = text(product["serving_size"])
        let servingGrams = number(product["serving_quantity"]) ?? 0

        let perServing = nutrition(nutriments, suffix: "_serving")
        let per100 = nutrition(nutriments, suffix: "_100g")

        let values: (kcal: Double, protein: Double, carbs: Double, fat: Double)
        let portion: String
        if let perServing {
            values = perServing
            portion = servingSize.isEmpty ? "1 serving" : servingSize
        } else if let per100, servingGrams > 0 {
            let scale = servingGrams / 100
            values = (per100.kcal * scale, per100.protein * scale, per100.carbs * scale, per100.fat * scale)
            portion = servingSize.isEmpty ? "\(NutritionFormat.servings(servingGrams)) g" : servingSize
        } else if let per100 {
            values = per100
            portion = "100 g"
        } else {
            throw LookupError.noNutrition
        }

        return FoodItem(id: "barcode-\(code)",
                        name: foodName(product),
                        category: "Packaged",
                        portion: String(portion.prefix(40)),
                        calories: Int(min(max(values.kcal, 0), 5000).rounded()),
                        protein: roundedGrams(values.protein),
                        carbs: roundedGrams(values.carbs),
                        fat: roundedGrams(values.fat))
    }

    // calories, protein, carbs and fat for one suffix ("_serving" or "_100g"). Nil without calories.
    private static func nutrition(_ n: [String: Any], suffix: String) -> (kcal: Double, protein: Double, carbs: Double, fat: Double)? {
        // calories come as kcal, or only as kilojoules (1 kcal = 4.184 kJ)
        var kcal = number(n["energy-kcal" + suffix])
        if kcal == nil, let kilojoules = number(n["energy" + suffix]) {
            kcal = kilojoules / 4.184
        }
        guard let kcal else { return nil }
        return (kcal,
                number(n["proteins" + suffix]) ?? 0,
                number(n["carbohydrates" + suffix]) ?? 0,
                number(n["fat" + suffix]) ?? 0)
    }

    // "Almarai Greek yogurt" (the brand first, but only when the name does not already have it)
    private static func foodName(_ product: [String: Any]) -> String {
        var name = text(product["product_name"])
        if name.isEmpty { name = text(product["product_name_en"]) }
        if name.isEmpty { name = text(product["generic_name"]) }

        let brand = text(product["brands"]).split(separator: ",").first
            .map { $0.trimmingCharacters(in: .whitespaces) } ?? ""

        if name.isEmpty { name = brand.isEmpty ? "Packaged food" : brand }
        else if !brand.isEmpty && !name.localizedCaseInsensitiveContains(brand) { name = "\(brand) \(name)" }
        return String(name.prefix(60))      // the diary form allows 60 characters
    }

    private static func roundedGrams(_ value: Double) -> Double {
        (min(max(value, 0), 500) * 10).rounded() / 10
    }

    private static func text(_ value: Any?) -> String {
        (value as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    // The API sends numbers as numbers or as text
    private static func number(_ value: Any?) -> Double? {
        if let number = value as? NSNumber { return number.doubleValue }
        if let string = value as? String { return Double(string.replacingOccurrences(of: ",", with: ".")) }
        return nil
    }
}

// MARK: - Barcode in a photo

// Reads a food barcode from a photo from the gallery.
// The camera scanner is built for live video. A photo is harder: the barcode can be small, tilted, sideways,
// faint, or in a very large picture. So the photo is tried in several ways, and the first one that works wins:
//  1. the photo, turned the right way up and not larger than 2000 pixels
//  2. the same photo in black and white with strong contrast
//  3. close-ups of the middle and the four corners
// Each of them is also tried turned a quarter, a half and three quarters round.
enum BarcodeImageReader {
    nonisolated static func firstBarcode(in data: Data) -> String? {
        guard let photo = decode(data) else { return nil }

        var candidates: [CGImage] = [photo]
        if let boosted = highContrast(photo) { candidates.append(boosted) }
        candidates += closeUps(of: photo)

        let turns: [CGImagePropertyOrientation] = [.up, .right, .left, .down]
        for image in candidates {
            for turn in turns {
                if let code = scan(image, turn: turn) { return code }
            }
        }
        return nil
    }

    // MARK: One try

    nonisolated private static func scan(_ image: CGImage, turn: CGImagePropertyOrientation) -> String? {
        let request = VNDetectBarcodesRequest()
        // only the codes on food, so a QR code or text code in the photo is never taken for a product
        request.symbologies = [.ean13, .ean8, .upce, .itf14]
        let handler = VNImageRequestHandler(cgImage: image, orientation: turn, options: [:])
        do {
            try handler.perform([request])
        } catch {
            return nil
        }
        for result in request.results ?? [] {
            if let payload = result.payloadStringValue, let code = OpenFoodFactsService.cleanCode(payload) {
                return code
            }
        }
        return nil
    }

    // MARK: The photo in different shapes

    // Opens the photo, turns it the right way up, and keeps it at 2000 pixels or less.
    // A very small photo is made bigger, because the bars need enough pixels.
    nonisolated private static func decode(_ data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: 2000
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }

        let longest = CGFloat(max(image.width, image.height))
        guard longest < 1000 else { return image }

        let filter = CIFilter.lanczosScaleTransform()
        filter.inputImage = CIImage(cgImage: image)
        filter.scale = Float(1600 / longest)
        filter.aspectRatio = 1
        guard let output = filter.outputImage,
              let bigger = CIContext().createCGImage(output, from: output.extent) else { return image }
        return bigger
    }

    // Black and white with strong contrast: helps a faint or washed-out barcode
    nonisolated private static func highContrast(_ image: CGImage) -> CGImage? {
        let filter = CIFilter.colorControls()
        filter.inputImage = CIImage(cgImage: image)
        filter.saturation = 0
        filter.contrast = 1.8
        guard let output = filter.outputImage else { return nil }
        return CIContext().createCGImage(output, from: output.extent)
    }

    // The middle and the four corners. A barcode in a big photo is bigger in a close-up.
    nonisolated private static func closeUps(of image: CGImage) -> [CGImage] {
        let w = CGFloat(image.width)
        let h = CGFloat(image.height)
        let areas = [
            CGRect(x: w * 0.15, y: h * 0.15, width: w * 0.7, height: h * 0.7),
            CGRect(x: 0, y: 0, width: w * 0.6, height: h * 0.6),
            CGRect(x: w * 0.4, y: 0, width: w * 0.6, height: h * 0.6),
            CGRect(x: 0, y: h * 0.4, width: w * 0.6, height: h * 0.6),
            CGRect(x: w * 0.4, y: h * 0.4, width: w * 0.6, height: h * 0.6)
        ]
        return areas.compactMap { image.cropping(to: $0.integral) }
    }
}
