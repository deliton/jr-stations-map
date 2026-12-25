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

    @MainActor
    func testWithLargeTextTheTownFactScrollsUnderItsCloseButton() throws {
        let app = AppLaunch.app()
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"]
        app.launch()

        let chip = app.buttons["map.area.chip"]
        XCTAssertTrue(chip.waitForExistence(timeout: 30))
        chip.tap()
        let area = AppLaunch.element(in: app, "map.area")
        XCTAssertTrue(area.waitForExistence(timeout: 5))
        let toggle = app.buttons["screenCredits.toggle"]
        for _ in 0..<5 where !toggle.isHittable {
            area.swipeUp()
        }
        toggle.tap()
        let source = AppLaunch.element(in: app, "credit.text")
        XCTAssertTrue(source.waitForExistence(timeout: 5))
        for _ in 0..<5 where source.frame.maxY > area.frame.maxY {
            area.swipeUp()
        }
        XCTAssertLessThanOrEqual(source.frame.maxY, area.frame.maxY)
        XCTAssertLessThan(area.frame.height, app.frame.height * 0.8)
        AppLaunch.attach(app, named: "Area fact sheet with large text", to: self)

        let close = app.buttons["map.area.close"]
        XCTAssertTrue(close.isHittable)
        close.tap()
        XCTAssertTrue(app.staticTexts["map.sheet.name"].waitForExistence(timeout: 5))
    }
}
