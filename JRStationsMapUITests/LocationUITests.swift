import CoreLocation
import XCTest

final class LocationUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testTheMapOpensOnTheNearestStationAndComesBackToIt() throws {
        let app = launch(latitude: 35.6745, longitude: 139.7628, answer: "Allow While Using App")
        let name = app.staticTexts["map.sheet.name"]
        expect(name, label: "Yūrakuchō Station")
        XCTAssertTrue(AppLaunch.element(in: app, "map.sheet.nearest").exists)
        let person = AppLaunch.element(in: app, "map.user")
        XCTAssertTrue(person.waitForExistence(timeout: 10))
        let accent = HomeScreenUITests.RGB(red: 0x2F, green: 0x80, blue: 0xFF)
        let drawn = HomeScreenUITests.pixels(in: person.screenshot().image, near: accent)
        XCTAssertGreaterThan(drawn, 1000, "pixels in the colour of the position marker: \(drawn)")
        AppLaunch.attach(app, named: "Map opened on the nearest station", to: self)

        let station = app.buttons["map.station.Q801655"]
        XCTAssertTrue(station.waitForExistence(timeout: 15))
        station.tap()
        XCTAssertTrue(station.isSelected, "the station under the position marker could not be tapped")
        station.tap()

        app.maps.firstMatch.swipeRight()
        let moved = expectation(for: NSPredicate(format: "label != 'Yūrakuchō Station'"), evaluatedWith: name)
        XCTAssertEqual(XCTWaiter().wait(for: [moved], timeout: 15), .completed, name.label)
        app.buttons["map.locate"].tap()
        expect(name, label: "Yūrakuchō Station")
        AppLaunch.attach(app, named: "Map back on the position", to: self)

        app.buttons["home.search"].tap()
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("tokyo station")
        let tokyo = AppLaunch.button(in: app, containing: "Tokyo Station")
        XCTAssertTrue(tokyo.waitForExistence(timeout: 10))
        XCTAssertTrue(tokyo.label.contains("800 m"), tokyo.label)
        AppLaunch.attach(app, named: "Search results with the distance", to: self)
    }

    @MainActor
    func testDraggingTheMapAwayReleasesTheStationItOpenedOn() throws {
        let app = launch(latitude: 35.6745, longitude: 139.7628, answer: "Allow While Using App")
        let name = app.staticTexts["map.sheet.name"]
        expect(name, label: "Yūrakuchō Station")
        drag(app, across: 0.6)
        let moved = expectation(for: NSPredicate(format: "label != 'Yūrakuchō Station'"), evaluatedWith: name)
        XCTAssertEqual(XCTWaiter().wait(for: [moved], timeout: 15), .completed, name.label)
        AppLaunch.attach(app, named: "Sheet after dragging the map away", to: self)
    }

    @MainActor
    func testATappedStationStaysWhenTheMapIsDraggedAway() throws {
        let app = launch(latitude: 35.6745, longitude: 139.7628, answer: "Allow While Using App")
        let name = app.staticTexts["map.sheet.name"]
        expect(name, label: "Yūrakuchō Station")
        let station = app.buttons["map.station.Q801655"]
        XCTAssertTrue(station.waitForExistence(timeout: 15))
        station.tap()
        XCTAssertTrue(station.isSelected)
        let person = AppLaunch.element(in: app, "map.user")
        XCTAssertTrue(person.waitForExistence(timeout: 10))
        let before = person.frame.midX
        drag(app, across: 0.3)
        let left = expectation(for: NSPredicate(format: "label != 'Yūrakuchō Station'"), evaluatedWith: name)
        XCTAssertEqual(XCTWaiter().wait(for: [left], timeout: 5), .timedOut, name.label)
        XCTAssertGreaterThan(person.frame.midX - before, 40, "the drag did not move the map")
        AppLaunch.attach(app, named: "Tapped station after dragging the map away", to: self)
    }

    @MainActor
    func testWithoutPermissionTheMapStaysOnKyotoAndTheButtonExplains() throws {
        let app = launch(latitude: 35.6745, longitude: 139.7628, answer: "Don’t Allow")
        expect(app.staticTexts["map.sheet.name"], label: "Kyōto Station")
        app.buttons["map.locate"].tap()
        XCTAssertTrue(app.alerts["Location is off"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.alerts.buttons["Open Settings"].exists)
        AppLaunch.attach(app, named: "Location is off", to: self)
        app.alerts.buttons["Close"].tap()
        XCTAssertEqual(app.staticTexts["map.sheet.name"].label, "Kyōto Station")
    }

    @MainActor
    func testFarFromJapanTheMapStaysOnKyotoAndTheButtonExplains() throws {
        let app = launch(latitude: -23.55, longitude: -46.63, answer: "Allow While Using App")
        expect(app.staticTexts["map.sheet.name"], label: "Kyōto Station")
        app.buttons["map.locate"].tap()
        XCTAssertTrue(app.alerts["No JR station near you"].waitForExistence(timeout: 15))
        AppLaunch.attach(app, named: "No JR station near you", to: self)
        app.alerts.buttons["Close"].tap()
        XCTAssertEqual(app.staticTexts["map.sheet.name"].label, "Kyōto Station")
    }

    @MainActor
    private func launch(latitude: Double, longitude: Double, answer: String) -> XCUIApplication {
        XCUIDevice.shared.location = XCUILocation(location: CLLocation(latitude: latitude, longitude: longitude))
        let app = AppLaunch.app(onboarding: .pending)
        app.launch()
        let use = app.buttons["onboarding.useLocation"]
        XCTAssertTrue(use.waitForExistence(timeout: 15))
        use.tap()
        let prompt = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons[answer]
        XCTAssertTrue(prompt.waitForExistence(timeout: 15))
        prompt.tap()
        return app
    }

    @MainActor
    private func drag(_ app: XCUIApplication, across width: CGFloat) {
        let map = app.maps.firstMatch
        let start = map.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.3))
        let end = map.coordinate(withNormalizedOffset: CGVector(dx: 0.15 + width, dy: 0.3))
        start.press(forDuration: 0.05, thenDragTo: end)
    }

    @MainActor
    private func expect(_ element: XCUIElement, label: String) {
        let matches = expectation(for: NSPredicate(format: "label == %@", label), evaluatedWith: element)
        XCTAssertEqual(XCTWaiter().wait(for: [matches], timeout: 30), .completed)
    }
}
