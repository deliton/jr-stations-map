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
}
