import XCTest

final class HomeScreenUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testHomeMapShowsTheJRStationsAroundKyoto() throws {
        let app = XCUIApplication()
        app.launch()

        let status = app.staticTexts["map.status"]
        XCTAssertTrue(status.waitForExistence(timeout: 15))
        let loaded = NSPredicate(format: "label ENDSWITH ' JR stations'")
        let wait = expectation(for: loaded, evaluatedWith: status)
        XCTAssertEqual(XCTWaiter().wait(for: [wait], timeout: 20), .completed, status.label)

        let stations = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'map.station.'"))
        XCTAssertTrue(stations.firstMatch.waitForExistence(timeout: 10))
        XCTAssertGreaterThan(stations.count, 1)

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Home map around Kyoto"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
