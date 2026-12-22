import XCTest

struct StatusBarPixels {
    let light: Double
    let dark: Double

    @MainActor
    static func onScreen() throws -> StatusBarPixels {
        let image = try XCTUnwrap(XCUIScreen.main.screenshot().image.cgImage)
        let width = image.width
        let height = width / 8
        let top = try XCTUnwrap(image.cropping(to: CGRect(x: 0, y: 0, width: width, height: height)))
        var pixels = [UInt8](repeating: 0, count: width * height)
        pixels.withUnsafeMutableBytes { buffer in
            let context = CGContext(
                data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
                space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue
            )
            context?.draw(top, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        return StatusBarPixels(gray: pixels, width: width)
    }

    init(gray pixels: [UInt8], width: Int) {
        let side = width * 32 / 100
        let besideTheIsland = pixels.enumerated().filter { pixel in
            let column = pixel.offset % width
            return column < side || column > width - side
        }
        let total = Double(besideTheIsland.count)
        light = Double(besideTheIsland.count { $0.element > 200 }) / total
        dark = Double(besideTheIsland.count { $0.element < 60 }) / total
    }
}
