import XCTest

final class MapPerformanceUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func measureZoomingAndPanning(_ app: XCUIApplication) {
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
    }

    @MainActor
    func testZoomingOutAndPanningTheStationMap() throws {
        let app = AppLaunch.app()
        app.launch()
        XCTAssertTrue(app.staticTexts["map.sheet.name"].waitForExistence(timeout: 30))
        measureZoomingAndPanning(app)
        XCTAssertTrue(app.staticTexts["map.status"].exists)
        AppLaunch.attach(app, named: "Map after zooming and panning", to: self)
    }

    @MainActor
    func testZoomingOutAndPanningWithTheStationsHidden() throws {
        let app = AppLaunch.app()
        app.launch()
        let layer = app.buttons["map.layer.stations"]
        XCTAssertTrue(layer.waitForExistence(timeout: 30))
        XCTAssertTrue(app.buttons["map.station.Q801046"].waitForExistence(timeout: 10))
        XCTAssertTrue(layer.isSelected)
        layer.tap()
        XCTAssertFalse(layer.isSelected)
        XCTAssertFalse(app.buttons["map.station.Q801046"].exists)
        measureZoomingAndPanning(app)
    }
}
