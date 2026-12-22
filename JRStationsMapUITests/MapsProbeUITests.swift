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
}
