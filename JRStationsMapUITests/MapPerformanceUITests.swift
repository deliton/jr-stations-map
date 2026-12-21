import XCTest

final class MapPerformanceUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testZoomingOutAndPanningTheStationMap() throws {
        let app = AppLaunch.app()
        app.launch()
        let status = app.staticTexts["map.status"]
        XCTAssertTrue(app.staticTexts["map.sheet.name"].waitForExistence(timeout: 30))
        let map = app.maps.firstMatch
        XCTAssertTrue(map.exists)
        let options = XCTMeasureOptions()
        options.iterationCount = 5
        let metrics: [XCTMetric] = [
            XCTCPUMetric(application: app), XCTMemoryMetric(application: app), XCTClockMetric(),
        ]
        measure(metrics: metrics, options: options) {
            map.pinch(withScale: 0.3, velocity: -1)
            map.swipeLeft()
            map.swipeRight()
            map.pinch(withScale: 3, velocity: 1)
        }
        XCTAssertTrue(status.exists)
        AppLaunch.attach(app, named: "Map after zooming and panning", to: self)
    }
}
