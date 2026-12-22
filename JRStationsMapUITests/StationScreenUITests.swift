import XCTest

final class StationScreenUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testKyotoStationOpensWithItsTabs() throws {
        let app = AppLaunch.app(route: "station/Q801046")
        app.launch()

        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Kyōto Station"].exists)
        XCTAssertTrue(app.staticTexts["Nara Line"].exists)
        AppLaunch.attach(app, named: "Kyoto station", to: self)

        app.buttons["History"].tap()
        XCTAssertTrue(AppLaunch.element(in: app, "history").waitForExistence(timeout: 5))

        app.buttons["screen.back"].tap()
        XCTAssertTrue(app.buttons["home.search"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testKyotoShowsItsTownFactWithTheWikipediaCredit() throws {
        let app = AppLaunch.app(route: "station/Q801046")
        app.launch()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 15))
        let authors = AppLaunch.element(in: app, "credit.authors")
        for _ in 0..<8 where !(authors.exists && authors.isHittable) {
            app.swipeUp()
        }
        XCTAssertTrue(authors.isHittable)
        XCTAssertTrue(AppLaunch.element(in: app, "credit.license").exists)
        AppLaunch.attach(app, named: "Kyoto town fact", to: self)
    }

    @MainActor
    func testUnknownStationSaysItIsNotFound() throws {
        let app = AppLaunch.app(route: "station/none")
        app.launch()

        XCTAssertTrue(app.staticTexts["Not found"].waitForExistence(timeout: 15))
        AppLaunch.attach(app, named: "Station not found", to: self)
    }
}
