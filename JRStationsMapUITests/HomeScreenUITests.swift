import XCTest

final class HomeScreenUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testHomeMapShowsTheJRStationsAroundKyoto() throws {
        let app = AppLaunch.app()
        app.launch()

        let status = app.staticTexts["map.status"]
        XCTAssertTrue(status.waitForExistence(timeout: 15))
        let loaded = NSPredicate(format: "label ENDSWITH ' JR stations'")
        let wait = expectation(for: loaded, evaluatedWith: status)
        XCTAssertEqual(XCTWaiter().wait(for: [wait], timeout: 60), .completed, status.label)

        let stations = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'map.station.'"))
        XCTAssertTrue(stations.firstMatch.waitForExistence(timeout: 10))
        XCTAssertGreaterThan(stations.count, 1)

        let shot = app.screenshot()
        let kyotoLineBlue = Self.pixels(in: shot.image, near: RGB(red: 0x00, green: 0x72, blue: 0xBC))
        XCTAssertGreaterThan(kyotoLineBlue, 300, "pixels in the JR Kyoto Line colour: \(kyotoLineBlue)")

        let screenshot = XCTAttachment(screenshot: shot)
        screenshot.name = "Home map around Kyoto"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    struct RGB {
        let red: Int
        let green: Int
        let blue: Int
    }

    static func pixels(in image: UIImage, near colour: RGB, tolerance: Int = 12) -> Int {
        guard let bytes = rgba(image) else { return 0 }
        return stride(from: 0, to: bytes.count, by: 4).filter { index in
            abs(Int(bytes[index]) - colour.red) <= tolerance
                && abs(Int(bytes[index + 1]) - colour.green) <= tolerance
                && abs(Int(bytes[index + 2]) - colour.blue) <= tolerance
        }.count
    }

    static func row(in image: UIImage, fromBottom offset: Int) -> [[UInt8]] {
        guard let bytes = rgba(image), let width = image.cgImage?.width else { return [] }
        let start = bytes.count - (offset + 1) * width * 4
        return stride(from: start, to: start + width * 4, by: 4).map { Array(bytes[$0..<($0 + 3)]) }
    }

    static func rgba(_ image: UIImage) -> [UInt8]? {
        guard let cgImage = image.cgImage else { return nil }
        let width = cgImage.width
        let height = cgImage.height
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = bytes.withUnsafeMutableBytes { buffer in
            let context = CGContext(
                data: buffer.baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            )
            context?.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
            return context != nil
        }
        return drawn ? bytes : nil
    }
}
