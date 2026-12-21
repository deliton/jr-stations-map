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
        XCTAssertTrue(AppLaunch.element(in: app, "comingSoon").waitForExistence(timeout: 5))

        app.buttons["screen.back"].tap()
        XCTAssertTrue(app.buttons["home.search"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testLinesFromHereStepAlongTheLineAndOpenTheNextStation() throws {
        let app = AppLaunch.app(route: "station/Q801046")
        app.launch()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 15))

        let line = "Q1195820-jr-west"
        let toggle = app.buttons["station.line.\(line).toggle"]
        for _ in 0..<6 where !(toggle.exists && toggle.isHittable) {
            app.swipeUp()
        }
        toggle.tap()
        let position = app.staticTexts["station.line.\(line).position"]
        XCTAssertTrue(position.waitForExistence(timeout: 5))
        XCTAssertTrue(position.label.hasPrefix("Stop 1 of"), position.label)
        XCTAssertTrue(app.staticTexts["Start of line"].exists)
        app.buttons["station.line.\(line).next"].tap()
        XCTAssertTrue(position.label.hasPrefix("Stop 2 of"), position.label)
        AppLaunch.attach(app, named: "JR Kyoto Line from Kyoto", to: self)

        app.buttons["station.stop.Q1071821"].tap()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q1071821").waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Nishiōji Station"].exists)
        AppLaunch.attach(app, named: "Nishioji station", to: self)

        app.buttons["screen.back"].firstMatch.tap()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 10))
    }

    @MainActor
    func testKyotoShowsItsTownFactWithTheWikipediaCredit() throws {
        let app = AppLaunch.app(route: "station/Q801046")
        app.launch()
        let fact = AppLaunch.element(in: app, "station.fact")
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 15))
        for _ in 0..<8 where !(fact.exists && fact.isHittable) {
            app.swipeUp()
        }
        XCTAssertTrue(fact.exists)
        XCTAssertTrue(app.staticTexts["Did you know?"].exists)
        XCTAssertTrue(app.links["Authors"].exists)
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
