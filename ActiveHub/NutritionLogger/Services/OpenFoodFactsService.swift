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

    // Keeps only the digits, and only a length a food barcode can have (EAN-8, UPC-A, EAN-13, ITF-14)
    nonisolated static func cleanCode(_ text: String) -> String? {
        let digits = text.filter { $0.isNumber }
        return [8, 12, 13, 14].contains(digits.count) ? digits : nil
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

enum BarcodeImageReader {
    // The first food barcode found in the photo, or nil
    nonisolated static func firstBarcode(in data: Data) -> String? {
        guard let image = UIImage(data: data), let cgImage = image.cgImage else { return nil }

        let request = VNDetectBarcodesRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation(of: image), options: [:])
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

    // a photo can be saved sideways, so Vision needs to know which way is up
    nonisolated private static func orientation(of image: UIImage) -> CGImagePropertyOrientation {
        switch image.imageOrientation {
        case .up: return .up
        case .upMirrored: return .upMirrored
        case .down: return .down
        case .downMirrored: return .downMirrored
        case .left: return .left
        case .leftMirrored: return .leftMirrored
        case .right: return .right
        case .rightMirrored: return .rightMirrored
        @unknown default: return .up
        }
    }
}
