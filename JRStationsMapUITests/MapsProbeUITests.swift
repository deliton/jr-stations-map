import XCTest

final class MapsProbeUITests: XCTestCase {
    @MainActor
    func testStatusBarWithoutTheCover() throws {
        let app = AppLaunch.app(route: "station/Q801046")
        app.launchArguments += ["-probe.noCover", "YES"]
        app.launch()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 15))
        app.buttons["History"].tap()
        XCTAssertTrue(AppLaunch.element(in: app, "history.timeline").waitForExistence(timeout: 5))
        sleep(2)
        let bar = try StatusBarPixels.onScreen()
        XCTFail("PROBE without cover light \(bar.light) dark \(bar.dark), iOS \(UIDevice.current.systemVersion)")
    }
}
