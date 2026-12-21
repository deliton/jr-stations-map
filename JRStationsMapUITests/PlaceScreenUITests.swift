import XCTest

final class PlaceScreenUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testUnknownPlaceSaysItIsNotFoundAndGoesBack() throws {
        let app = AppLaunch.app(route: "place/none")
        app.launch()

        XCTAssertTrue(app.staticTexts["Not found"].waitForExistence(timeout: 15))
        AppLaunch.attach(app, named: "Place not found", to: self)
        app.buttons["screen.back"].tap()
        XCTAssertTrue(app.buttons["home.search"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testKyotoTowerOpensWithItsNearestStation() throws {
        let app = AppLaunch.app(route: "place/Q1201304")
        app.launch()

        XCTAssertTrue(AppLaunch.element(in: app, "place.Q1201304").waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Kyoto Tower"].exists)
        AppLaunch.attach(app, named: "Kyoto Tower", to: self)
        let station = app.buttons["place.station.Q801046"]
        XCTAssertTrue(station.waitForExistence(timeout: 5))
        station.tap()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 10))
    }
}
