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
        let layer = AppLaunch.element(in: app, "map.layer.stations")
        let markers = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'map.station.'"))
        XCTAssertTrue(layer.waitForExistence(timeout: 30))
        XCTAssertTrue(markers.firstMatch.waitForExistence(timeout: 30))
        layer.tap()
        let gone = expectation(for: NSPredicate(format: "count == 0"), evaluatedWith: markers)
        XCTAssertEqual(XCTWaiter().wait(for: [gone], timeout: 10), .completed)
        measureZoomingAndPanning(app)
    }
}
