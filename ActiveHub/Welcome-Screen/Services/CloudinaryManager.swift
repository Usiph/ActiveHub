//
//  CloudinaryManagaer.swift
//  ActiveHub
//
//  Created by BP-36-215-01 on 14/12/2026.
//

import Foundation
import UIKit

// What can go wrong when a file is uploaded, with a sentence the screen can show
enum CloudinaryError: LocalizedError {
    case notConfigured
    case fileTooLarge
    case uploadFailed(String)

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            return "Image upload is not set up yet. Add the Cloudinary cloud name and preset in CloudinaryManager.swift"
        case .fileTooLarge:
            return "That file is bigger than 10 MB. Choose a smaller one"
        case .uploadFailed(let reason):
            return "The upload failed: \(reason)"
        }
    }
}

// Uploads profile photos and coach certificates to Cloudinary and gives back the link.
// Only the link is saved in Firestore.
final class CloudinaryManager {
    static let shared = CloudinaryManager()

    // Fill these in from the Cloudinary dashboard:
    // cloudName: Dashboard, "Cloud name".
    // uploadPreset: Settings > Upload > Upload presets, a preset with Signing mode "Unsigned".
    private let cloudName = "xllx4dyf"
    private let uploadPreset = "xcodecloud"

    static let maxFileSize = 10 * 1024 * 1024   // 10 MB

    private var isConfigured: Bool {
        !cloudName.hasPrefix("YOUR_") && !uploadPreset.hasPrefix("YOUR_")
    }

    // A photo: shrunk to 1024 px on the long side and sent as a JPEG
    func uploadImage(_ image: UIImage) async throws -> String {
        let longSide = max(image.size.width, image.size.height)
        guard longSide > 0 else {
            throw CloudinaryError.uploadFailed("the photo could not be read")
        }
        let scale = min(1, 1024 / longSide)
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        // Use scale = 1 so the output matches exact pixel dimensions on @2x/@3x devices
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        guard let data = resized.jpegData(compressionQuality: 0.7) else {
            throw CloudinaryError.uploadFailed("the photo could not be read")
        }
        return try await upload(data: data, filename: "photo.jpg", mimeType: "image/jpeg")
    }

    // Any image or PDF. Returns the https link of the uploaded file.
    func upload(data: Data, filename: String, mimeType: String) async throws -> String {
        guard isConfigured else { throw CloudinaryError.notConfigured }
        guard data.count <= Self.maxFileSize else { throw CloudinaryError.fileTooLarge }
        guard let url = URL(string: "https://api.cloudinary.com/v1_1/\(cloudName)/auto/upload") else {
            throw CloudinaryError.uploadFailed("the address is wrong")
        }

        // A multipart form with two parts: the preset name and the file
        let boundary = "Boundary-\(UUID().uuidString)"
        var body = Data()
        func add(_ text: String) { body.append(Data(text.utf8)) }

        add("--\(boundary)\r\n")
        add("Content-Disposition: form-data; name=\"upload_preset\"\r\n\r\n")
        add("\(uploadPreset)\r\n")
        add("--\(boundary)\r\n")
        add("Content-Disposition: form-data; name=\"file\"; filename=\"\(filename)\"\r\n")
        add("Content-Type: \(mimeType)\r\n\r\n")
        body.append(data)
        add("\r\n--\(boundary)--\r\n")

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.httpBody = body

        let (responseData, response) = try await URLSession.shared.data(for: request)
        let json = try? JSONSerialization.jsonObject(with: responseData) as? [String: Any]

        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200, let link = json?["secure_url"] as? String else {
            // Cloudinary explains the problem in error.message (for example "Upload preset not found")
            let reason = (json?["error"] as? [String: Any])?["message"] as? String ?? "status \(status)"
            throw CloudinaryError.uploadFailed(reason)
        }
        return link
    }
}
