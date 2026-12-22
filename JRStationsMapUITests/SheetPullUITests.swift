import XCTest

final class SheetPullUITests: XCTestCase {
    static let kyoto = "map.station.Q801046"

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testPullingTheSheetUpOpensTheStation() throws {
        let app = launch()
        let sheet = AppLaunch.element(in: app, "map.sheet")
        let before = sheet.frame
        pull(app.staticTexts["map.sheet.name"], by: -320)
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 15))
        AppLaunch.attach(app, named: "Station opened by pulling the sheet up", to: self)

        app.buttons["screen.back"].tap()
        XCTAssertTrue(sheet.waitForExistence(timeout: 10))
        pause(1)
        XCTAssertEqual(sheet.frame, before, "the sheet did not go back to its place")
        app.buttons["map.sheet.open"].tap()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 15))
    }

    @MainActor
    func testAShortPullBringsTheSheetBackAndPressesNoButton() throws {
        let app = launch()
        let sheet = AppLaunch.element(in: app, "map.sheet")
        let kyoto = app.buttons[Self.kyoto]
        let before = sheet.frame
        let map = kyoto.frame
        for (start, distance) in [("map.sheet.nearby", -90.0), ("map.sheet.open", 35), ("map.sheet.lines", -90)] {
            pull(AppLaunch.element(in: app, start), by: distance)
            pause(1.5)
            XCTAssertTrue(sheet.exists, "\(start) \(distance)")
            XCTAssertEqual(sheet.frame, before, "\(start) \(distance)")
            XCTAssertTrue(kyoto.isSelected)
        }
        XCTAssertEqual(kyoto.frame.midX, map.midX, accuracy: 2, "the map moved under the sheet")
        XCTAssertEqual(kyoto.frame.midY, map.midY, accuracy: 2, "the map moved under the sheet")
        AppLaunch.attach(app, named: "Sheet back after short pulls", to: self)
    }

    @MainActor
    func testPullingTheSheetDownLeavesNoStationSelected() throws {
        let app = launch()
        let sheet = AppLaunch.element(in: app, "map.sheet")
        let kyoto = app.buttons[Self.kyoto]
        let before = sheet.frame
        let map = kyoto.frame
        XCTAssertEqual(app.buttons["map.sheet.deselect"].label, "Deselect station")

        pull(app.staticTexts["map.sheet.name"], by: 130)
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 5))
        pause(1)
        XCTAssertFalse(kyoto.isSelected)
        XCTAssertEqual(kyoto.frame.midX, map.midX, accuracy: 2, "the map moved sideways")
        XCTAssertEqual(kyoto.frame.midY, map.midY, accuracy: 2, "the map moved up or down")
        AppLaunch.attach(app, named: "No station selected", to: self)

        let start = app.maps.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.35))
        start.press(
            forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 100, dy: 0)), withVelocity: .default,
            thenHoldForDuration: 0.3
        )
        pause(3)
        XCTAssertGreaterThan(kyoto.frame.midX - map.midX, 40, "the drag did not move the map")
        XCTAssertFalse(sheet.exists, "moving the map selected a station")
        XCTAssertFalse(kyoto.isSelected)

        kyoto.tap()
        XCTAssertTrue(app.staticTexts["map.sheet.name"].waitForExistence(timeout: 10))
        pause(1)
        XCTAssertTrue(kyoto.isSelected)
        XCTAssertEqual(sheet.frame, before, "the new sheet is not in its place")
        AppLaunch.attach(app, named: "Station selected again", to: self)
    }

    @MainActor
    func testPullingTheTownFactDownGoesBackToTheStation() throws {
        let app = launch()
        app.buttons["map.area.chip"].tap()
        let area = AppLaunch.element(in: app, "map.area")
        XCTAssertTrue(area.waitForExistence(timeout: 5))
        pause(1)
        pull(area, from: 0.3, by: 150)
        XCTAssertTrue(area.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["map.sheet.name"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons[Self.kyoto].isSelected)
    }

    @MainActor
    private func pull(_ element: XCUIElement, from height: Double = 0.5, by distance: Double) {
        let start = element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: height))
        start.press(
            forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: distance)), withVelocity: .slow,
            thenHoldForDuration: 0.3
        )
    }

    @MainActor
    private func pause(_ seconds: TimeInterval) {
        RunLoop.current.run(until: Date(timeIntervalSinceNow: seconds))
    }

    @MainActor
    private func launch() -> XCUIApplication {
        let app = AppLaunch.app()
        app.launch()
        XCTAssertTrue(app.staticTexts["map.sheet.name"].waitForExistence(timeout: 30))
        XCTAssertTrue(app.buttons[Self.kyoto].waitForExistence(timeout: 15))
        pause(1)
        return app
    }
}
