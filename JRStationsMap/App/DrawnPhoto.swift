import UIKit

enum DrawnPhoto {
    static let tall = CGSize(width: 300, height: 600)
    static let landscape = CGSize(width: 400, height: 300)
    static let wide = CGSize(width: 600, height: 120)
    static let shapes = [tall, landscape, wide]

    static let store = PhotoStore(
        directory: FileManager.default.temporaryDirectory.appendingPathComponent("DrawnPhotos"), fetch: fetch)

    static let images: [URL: UIImage] = Dictionary(
        uniqueKeysWithValues: shapes.compactMap { size in
            Self.drawing(size).map { (Self.url(size), UIImage(cgImage: $0)) }
        }
    )

    static func url(_ size: CGSize) -> URL {
        URL(filePath: "/drawn/\(Int(size.width))x\(Int(size.height)).png")
    }

    static func size(for url: URL) -> CGSize {
        let sides = url.deletingPathExtension().lastPathComponent.split(separator: "x").compactMap { Double($0) }
        if sides.count == 2 {
            return CGSize(width: sides[0], height: sides[1])
        }
        let sum = url.absoluteString.utf8.reduce(0) { $0 + Int($1) }
        return shapes[sum % shapes.count]
    }

    @Sendable static func fetch(_ url: URL) async throws -> Data {
        try png(size(for: url))
    }

    static func png(_ size: CGSize) throws -> Data {
        guard let data = drawing(size).flatMap({ UIImage(cgImage: $0).pngData() }) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return data
    }

    private static func drawing(_ size: CGSize) -> CGImage? {
        let context = CGContext(
            data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )
        guard let context else { return nil }
        let bounds = CGRect(origin: .zero, size: size)
        let side = min(size.width, size.height)
        context.setFillColor(red: 0.29, green: 0.45, blue: 0.62, alpha: 1)
        context.fill(bounds)
        context.setStrokeColor(red: 0.91, green: 0.33, blue: 0.27, alpha: 1)
        context.setLineWidth(side / 10)
        context.stroke(bounds)
        context.setFillColor(red: 0.98, green: 0.86, blue: 0.55, alpha: 1)
        context.fillEllipse(in: bounds.insetBy(dx: (size.width - side * 0.6) / 2, dy: (size.height - side * 0.6) / 2))
        return context.makeImage()
    }
}
