import Foundation
import CoreImage.CIFilterBuiltins
import UIKit

struct QRPayload: Codable {
    let token: String
    let sessionName: String
    let campName: String
}

enum QRCodeGenerator {
    private static let context = CIContext()

    static func encodePayload(_ payload: QRPayload) -> String {
        guard let data = try? JSONEncoder().encode(payload),
              let json = String(data: data, encoding: .utf8) else {
            return payload.token
        }
        return json
    }

    static func decodeToken(from scannedString: String) -> (token: String, sessionName: String?) {
        let trimmed = scannedString.trimmingCharacters(in: .whitespacesAndNewlines)
        if let data = trimmed.data(using: .utf8),
           let payload = try? JSONDecoder().decode(QRPayload.self, from: data) {
            return (payload.token, payload.sessionName)
        }
        return (trimmed, nil)
    }

    static func generateImage(from string: String, size: CGFloat = 240) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"

        guard let outputImage = filter.outputImage else { return nil }
        let scaleX = size / outputImage.extent.size.width
        let scaleY = size / outputImage.extent.size.height
        let transformed = outputImage.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))

        guard let cgImage = context.createCGImage(transformed, from: transformed.extent) else {
            return nil
        }
        return UIImage(cgImage: cgImage)
    }
}
