import XCTest

final class MapSheetUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testTheSheetShowsTheStationAtTheMapCentreAndOpensIt() throws {
        let app = AppLaunch.app()
        app.launch()

        let name = app.staticTexts["map.sheet.name"]
        XCTAssertTrue(name.waitForExistence(timeout: 30))
        XCTAssertEqual(name.label, "Kyōto Station")
        let shot = app.screenshot()
        AppLaunch.attach(app, named: "Map with the Kyoto sheet", to: self)
        let strip = HomeScreenUITests.row(in: shot.image, fromBottom: 6)
        XCTAssertGreaterThan(strip.count, 100)
        XCTAssertEqual(Set(strip).count, 1, "the map shows under the sheet")

        app.buttons["map.sheet.open"].tap()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 15))
        AppLaunch.attach(app, named: "Kyoto station from the map", to: self)

        app.buttons["screen.back"].tap()
        XCTAssertTrue(name.waitForExistence(timeout: 10))
    }

    @MainActor
    func testTheAreaChipShowsTheTownFactWithItsCredit() throws {
        let app = AppLaunch.app()
        app.launch()

        let chip = app.buttons["map.area.chip"]
        XCTAssertTrue(chip.waitForExistence(timeout: 30))
        chip.tap()
        XCTAssertTrue(AppLaunch.element(in: app, "map.area").waitForExistence(timeout: 5))
        let list = AppLaunch.openCredits(in: app, scrolling: false)
        let texts = AppLaunch.labels(in: list, "credit.text")
        XCTAssertEqual(texts.count, 1, "\(texts)")
        AppLaunch.attach(app, named: "Area fact sheet", to: self)

        app.buttons["map.area.close"].tap()
        XCTAssertTrue(app.staticTexts["map.sheet.name"].waitForExistence(timeout: 5))
    }
}
