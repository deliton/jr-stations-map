import CoreLocation
import XCTest

final class LocationUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testTheMapOpensOnTheNearestStation() throws {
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

        let trip = AppLaunch.element(in: app, "map.sheet.trip")
        XCTAssertTrue(trip.label.contains("min walk"), trip.label)
        let locate = app.buttons["map.locate"].frame
        XCTAssertLessThanOrEqual(locate.maxY, AppLaunch.element(in: app, "map.sheet").frame.minY)
        XCTAssertLessThan(locate.maxX, app.frame.maxX)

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
    func testSeveralDragsAndPinchesChangeNoSelectionAndMoveNoCamera() throws {
        let app = launch(latitude: 35.6745, longitude: 139.7628, answer: "Allow While Using App")
        let name = app.staticTexts["map.sheet.name"]
        let station = app.buttons["map.station.Q801655"]
        expect(name, label: "Yūrakuchō Station")
        XCTAssertTrue(station.waitForExistence(timeout: 15))
        pause(3)
        var log = ["opened: \(name.label), selected \(station.isSelected)"]
        var problems = station.isSelected ? [] : ["the nearest station is not selected on opening"]
        for (index, width) in [0.3, -0.6, 0.6, -0.6].enumerated() {
            let start = marker(in: app)
            drag(app, across: width)
            let dropped = marker(in: app)
            let rest = (0..<8).map { _ in
                pause(0.4)
                return marker(in: app)
            }
            log.append("drag \(index + 1): \(start) to \(dropped), then \(rest), sheet \(name.label)")
            if abs(dropped.x - start.x) < abs(width) * app.frame.width / 2 {
                problems.append("drag \(index + 1) did not move the map")
            }
            if rest.contains(where: { hypot($0.x - dropped.x, $0.y - dropped.y) > 4 }) {
                problems.append("the map moved by itself after drag \(index + 1)")
            }
            if name.label != "Yūrakuchō Station" { problems.append("drag \(index + 1) selected \(name.label)") }
        }
        let status = app.staticTexts["map.status"]
        for (scale, velocity) in [(0.6, -1.0), (1.6, 1.0)] {
            let count = status.label
            app.maps.firstMatch.pinch(withScale: scale, velocity: velocity)
            pause(3)
            log.append("zoom \(scale): sheet \(name.label), \(count) to \(status.label)")
            if status.label == count { problems.append("zoom \(scale) did not move the map") }
            if name.label != "Yūrakuchō Station" { problems.append("zoom \(scale) selected \(name.label)") }
        }
        AppLaunch.attach(app, named: "Map after the drags and the pinches", to: self)
        print("MAP LOG \(log.joined(separator: " | "))")
        XCTAssertEqual(problems, [], log.joined(separator: " | "))
    }

    @MainActor
    func testOnlyATapSelectsAnotherStation() throws {
        let app = launch(latitude: 35.6745, longitude: 139.7628, answer: "Allow While Using App")
        let name = app.staticTexts["map.sheet.name"]
        let home = app.buttons["map.station.Q801655"]
        expect(name, label: "Yūrakuchō Station")
        XCTAssertTrue(home.waitForExistence(timeout: 15))
        drag(app, across: 0.2)
        pause(2)
        let before = marker(in: app)
        let other = app.buttons[try otherStation(in: app)]
        other.tap()
        let changed = expectation(for: NSPredicate(format: "label != 'Yūrakuchō Station'"), evaluatedWith: name)
        XCTAssertEqual(XCTWaiter().wait(for: [changed], timeout: 10), .completed, name.label)
        let tapped = name.label
        pause(2)
        XCTAssertTrue(other.isSelected)
        XCTAssertFalse(home.isSelected)
        let after = marker(in: app)
        print("MAP LOG tap on \(tapped): \(before) to \(after)")
        XCTAssertLessThan(abs(after.x - before.x), 4, "the tap moved the map from \(before) to \(after)")
        AppLaunch.attach(app, named: "Tapped station", to: self)

        drag(app, across: -0.3)
        pause(3)
        XCTAssertGreaterThan(after.x - marker(in: app).x, 40, "the drag did not move the map")
        XCTAssertEqual(name.label, tapped)
        home.tap()
        expect(name, label: "Yūrakuchō Station")
        XCTAssertTrue(home.isSelected, "the station under the position marker could not be tapped")
    }

    @MainActor
    func testTheLocationButtonComesBackEveryTime() throws {
        let app = launch(latitude: 35.6745, longitude: 139.7628, answer: "Allow While Using App")
        let name = app.staticTexts["map.sheet.name"]
        let locate = app.buttons["map.locate"]
        expect(name, label: "Yūrakuchō Station")
        drag(app, across: 0.2)
        pause(2)
        let other = app.buttons[try otherStation(in: app)]
        other.tap()
        pause(3)
        XCTAssertNotEqual(name.label, "Yūrakuchō Station")
        locate.tap()
        expect(name, label: "Yūrakuchō Station")
        pause(3)
        XCTAssertFalse(other.isSelected)
        let first = marker(in: app)
        drag(app, across: 0.3)
        pause(2)
        XCTAssertGreaterThan(marker(in: app).x - first.x, 40, "the drag did not move the map")
        locate.tap()
        pause(3)
        let second = marker(in: app)
        AppLaunch.attach(app, named: "Map back on the position", to: self)
        XCTAssertLessThan(hypot(second.x - first.x, second.y - first.y), 10, "\(first) and then \(second)")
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
        drag(app, across: 0.6)
        pause(3)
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
    private func drag(_ app: XCUIApplication, across width: Double) {
        let map = app.maps.firstMatch
        let edge = width > 0 ? 0.15 : 0.85
        let start = map.coordinate(withNormalizedOffset: CGVector(dx: edge, dy: 0.3))
        let end = map.coordinate(withNormalizedOffset: CGVector(dx: edge + width, dy: 0.3))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .default, thenHoldForDuration: 0.3)
    }

    @MainActor
    private func marker(in app: XCUIApplication) -> CGPoint {
        let frame = AppLaunch.element(in: app, "map.user").frame
        return CGPoint(x: frame.midX.rounded(), y: frame.midY.rounded())
    }

    @MainActor
    private func pause(_ seconds: TimeInterval) {
        RunLoop.current.run(until: Date(timeIntervalSinceNow: seconds))
    }

    @MainActor
    private func otherStation(in app: XCUIApplication) throws -> String {
        let floor = AppLaunch.element(in: app, "map.sheet").frame.minY - 80
        let ceiling = app.staticTexts["map.status"].frame.maxY + 20
        let visible = CGRect(x: 10, y: ceiling, width: app.frame.width - 20, height: floor - ceiling)
        let person = marker(in: app)
        let pins = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'map.station.'"))
        let found = pins.allElementsBoundByIndex.first { pin in
            let frame = pin.frame
            let isClear = visible.contains(frame) && hypot(frame.midX - person.x, frame.midY - person.y) > 50
            return isClear && pin.identifier != "map.station.Q801655" && pin.isHittable
        }
        return try XCTUnwrap(found).identifier
    }

    @MainActor
    private func expect(_ element: XCUIElement, label: String) {
        let matches = expectation(for: NSPredicate(format: "label == %@", label), evaluatedWith: element)
        XCTAssertEqual(XCTWaiter().wait(for: [matches], timeout: 30), .completed)
    }
}
