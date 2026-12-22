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
    func testATappedStationKeepsTheSheetUntilTheLocationButtonIsPressed() throws {
        let app = launch(latitude: 35.6745, longitude: 139.7628, answer: "Allow While Using App")
        let name = app.staticTexts["map.sheet.name"]
        expect(name, label: "Yūrakuchō Station")
        let trip = AppLaunch.element(in: app, "map.sheet.trip")
        XCTAssertTrue(trip.label.contains("min walk"), trip.label)
        let locate = app.buttons["map.locate"]
        XCTAssertLessThanOrEqual(locate.frame.maxY, AppLaunch.element(in: app, "map.sheet").frame.minY)
        XCTAssertLessThan(locate.frame.maxX, app.frame.maxX)

        let station = app.buttons["map.station.Q801655"]
        XCTAssertTrue(station.waitForExistence(timeout: 15))
        station.tap()
        app.maps.firstMatch.swipeRight()
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 3))
        XCTAssertEqual(name.label, "Yūrakuchō Station", "the station under the position marker could not be tapped")
        locate.tap()
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 3))
        XCTAssertTrue(station.isSelected)
        app.maps.firstMatch.swipeRight()
        let moved = expectation(for: NSPredicate(format: "label != 'Yūrakuchō Station'"), evaluatedWith: name)
        XCTAssertEqual(XCTWaiter().wait(for: [moved], timeout: 15), .completed, name.label)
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
    private func expect(_ element: XCUIElement, label: String) {
        let matches = expectation(for: NSPredicate(format: "label == %@", label), evaluatedWith: element)
        XCTAssertEqual(XCTWaiter().wait(for: [matches], timeout: 30), .completed)
    }
}
