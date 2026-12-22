import XCTest

final class MapsProbeUITests: XCTestCase {
    @MainActor
    func testWhoOpensThePlace() throws {
        let geo = try XCTUnwrap(URL(string: "geo-navigation:///place?coordinate=34.9858,135.7588"))
        XCUIDevice.shared.system.open(geo)
        let maps = XCUIApplication(bundleIdentifier: "com.apple.Maps")
        let took = maps.wait(for: .runningForeground, timeout: 20)
        let texts = maps.staticTexts.allElementsBoundByIndex.prefix(12).map(\.label)
        XCTFail("PROBE geo-navigation maps in front \(took), iOS \(UIDevice.current.systemVersion), texts \(texts)")
    }

    @MainActor
    func testStatusBarOverTheHistoryHeader() throws {
        var notes: [String] = []
        for cover in ["NO", "YES"] {
            let app = AppLaunch.app(route: "station/Q801046")
            app.launchArguments += ["-probe.noCover", cover]
            app.launch()
            XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 15))
            try notes.append("noCover \(cover) overview \(Self.statusBar())")
            app.buttons["History"].tap()
            XCTAssertTrue(AppLaunch.element(in: app, "history.timeline").waitForExistence(timeout: 5))
            sleep(2)
            try notes.append("noCover \(cover) history \(Self.statusBar())")
            app.swipeUp()
            app.swipeUp()
            sleep(2)
            try notes.append("noCover \(cover) scrolled \(Self.statusBar())")
            app.terminate()
        }
        XCTFail("PROBE status bar \(notes)")
    }

    @MainActor
    private static func statusBar() throws -> String {
        let image = try XCTUnwrap(XCUIScreen.main.screenshot().image.cgImage)
        let width = image.width
        let height = Int(Double(width) / 393 * 54)
        var pixels = [UInt8](repeating: 0, count: width * height)
        let top = try XCTUnwrap(image.cropping(to: CGRect(x: 0, y: 0, width: width, height: height)))
        pixels.withUnsafeMutableBytes { buffer in
            let context = CGContext(
                data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
                space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue
            )
            context?.draw(top, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        let edge = width * 32 / 100
        let sides = pixels.enumerated().filter { $0.offset % width < edge || $0.offset % width > width - edge }
        let light = sides.count { $0.element > 200 }
        let dark = sides.count { $0.element < 60 }
        return "light \(light * 1000 / sides.count) dark \(dark * 1000 / sides.count) of 1000"
    }
}
