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
        for index in 0..<4 {
            let start = place(of: station)
            let width = start.x > app.frame.midX ? -0.3 : 0.3
            drag(app, across: width)
            XCTAssertTrue(station.waitForExistence(timeout: 5), "gone after a drag from \(start), \(log)")
            let coast = watch(station, for: 2)
            let rest = watch(station, for: 2)
            log.append("drag \(index + 1): \(start), coast \(coast), rest \(rest), sheet \(name.label)")
            problems += faults(from: start, toward: width > 0 ? 1 : -1, coast: coast, rest: rest)
                .map { "drag \(index + 1) \($0)" }
            if name.label != "Yūrakuchō Station" { problems.append("drag \(index + 1) selected \(name.label)") }
        }
        let status = app.staticTexts["map.status"]
        for (scale, velocity) in [(0.6, -1.0), (1.6, 1.0)] {
            let count = status.label
            station.pinch(withScale: scale, velocity: velocity)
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
        XCTAssertEqual(name.label, "Yūrakuchō Station", "the drag selected a station")
        let before = place(of: home)
        let other = app.buttons["map.station.Q801436"]
        XCTAssertTrue(other.waitForExistence(timeout: 5))
        other.tap()
        let changed = expectation(for: NSPredicate(format: "label != 'Yūrakuchō Station'"), evaluatedWith: name)
        XCTAssertEqual(XCTWaiter().wait(for: [changed], timeout: 10), .completed, name.label)
        let tapped = name.label
        pause(2)
        XCTAssertTrue(other.isSelected)
        XCTAssertFalse(home.isSelected)
        let after = place(of: home)
        print("MAP LOG tap on \(tapped): \(before) to \(after)")
        XCTAssertLessThan(abs(after.x - before.x), 4, "the tap moved the map from \(before) to \(after)")
        AppLaunch.attach(app, named: "Tapped station", to: self)

        drag(app, across: -0.3)
        pause(3)
        XCTAssertGreaterThan(after.x - place(of: home).x, 40, "the drag did not move the map")
        XCTAssertEqual(name.label, tapped)
        home.tap()
        expect(name, label: "Yūrakuchō Station")
        XCTAssertTrue(home.isSelected, "the station under the position marker could not be tapped")
    }

    @MainActor
    func testADragOrAPinchThatStartsOnAStationMovesTheMapAndSelectsNothing() throws {
        let app = launch(latitude: 35.6745, longitude: 139.7628, answer: "Allow While Using App")
        let name = app.staticTexts["map.sheet.name"]
        expect(name, label: "Yūrakuchō Station")
        XCTAssertTrue(app.buttons["map.station.Q801655"].waitForExistence(timeout: 15))
        drag(app, across: 0.2)
        pause(3)
        let other = app.buttons[try otherStation(in: app)]
        let start = place(of: other)
        let toCentre: CGFloat = start.x < app.frame.midX ? 80 : -80
        let pin = other.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        pin.press(
            forDuration: 0.05, thenDragTo: pin.withOffset(CGVector(dx: toCentre, dy: 0)), withVelocity: .default,
            thenHoldForDuration: 0.3)
        pause(3)
        XCTAssertGreaterThan(abs(place(of: other).x - start.x), 40, "the drag from a station did not move the map")
        XCTAssertEqual(name.label, "Yūrakuchō Station", "the drag selected the station it started on")
        let status = app.staticTexts["map.status"]
        let count = status.label
        other.pinch(withScale: 0.6, velocity: -1)
        pause(3)
        AppLaunch.attach(app, named: "Map after a drag and a pinch from a station", to: self)
        XCTAssertNotEqual(status.label, count, "the pinch from a station did not zoom the map")
        XCTAssertEqual(name.label, "Yūrakuchō Station", "the pinch selected the station it started on")
    }

    @MainActor
    func testTheLocationButtonComesBackEveryTime() throws {
        let app = launch(latitude: 35.6745, longitude: 139.7628, answer: "Allow While Using App")
        let name = app.staticTexts["map.sheet.name"]
        let locate = app.buttons["map.locate"]
        let home = app.buttons["map.station.Q801655"]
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
        XCTAssertFalse(other.exists && other.isSelected)
        let first = place(of: home)
        drag(app, across: 0.2)
        pause(2)
        XCTAssertTrue(home.waitForExistence(timeout: 5), "gone after a drag from \(first)")
        XCTAssertGreaterThan(place(of: home).x - first.x, 40, "the drag did not move the map")
        locate.tap()
        pause(3)
        let second = place(of: home)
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
        let alerts = app.alerts
        XCTAssertTrue(
            alerts["No JR station near you"].waitForExistence(timeout: 15),
            "alerts shown: \(alerts.allElementsBoundByIndex.map(\.label))")
        AppLaunch.attach(app, named: "No JR station near you", to: self)
        app.alerts.buttons["Close"].tap()
        XCTAssertEqual(app.staticTexts["map.sheet.name"].label, "Kyōto Station")
    }
}

extension LocationUITests {
    @MainActor
    func testAStationBesideTheLargePinTakesItsOwnTap() throws {
        let app = launch(latitude: 35.6745, longitude: 139.7628, answer: "Allow While Using App")
        let name = app.staticTexts["map.sheet.name"]
        let yurakucho = app.buttons["map.station.Q801655"]
        let shimbashi = app.buttons["map.station.Q801436"]
        expect(name, label: "Yūrakuchō Station")
        XCTAssertTrue(shimbashi.waitForExistence(timeout: 15))
        pause(3)
        let taps = [(0.5, 0.5), (0.1, 0.9), (0.9, 0.9)].flatMap { across, down in
            [(shimbashi, "Shimbashi Station", 0.5, 0.5), (yurakucho, "Yūrakuchō Station", across, down)]
        }
        for (pin, label, across, down) in taps {
            let dot = AppLaunch.element(in: app, "map.user").frame
            let pins = "Yūrakuchō \(yurakucho.frame), Shimbashi \(shimbashi.frame), position dot \(dot)"
            XCTAssertTrue(yurakucho.frame.intersects(shimbashi.frame), "the pins are too far apart: \(pins)")
            pin.coordinate(withNormalizedOffset: CGVector(dx: across, dy: down)).tap()
            expect(name, label: label, "Tapped \(label) at \(across), \(down), still on the other one. \(pins)")
            XCTAssertTrue(pin.isSelected, pins)
            pause(2)
            AppLaunch.attach(app, named: "\(label) tapped", to: self)
        }
    }

    @MainActor
    private func launch(latitude: Double, longitude: Double, answer: String) -> XCUIApplication {
        XCUIDevice.shared.location = XCUILocation(location: CLLocation(latitude: latitude, longitude: longitude))
        let app = AppLaunch.app(onboarding: .pending)
        app.launch()
        let use = app.buttons["onboarding.useLocation"]
        XCTAssertTrue(use.waitForExistence(timeout: 15), "no location button on the first screen")
        use.tap()
        let prompt = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons[answer]
        XCTAssertTrue(prompt.waitForExistence(timeout: 15), "no location prompt with \(answer)")
        prompt.tap()
        return app
    }

    @MainActor
    private func drag(_ app: XCUIApplication, across width: Double) {
        let map = app.maps.firstMatch
        let edge = width > 0 ? 0.15 : 0.85
        let start = map.coordinate(withNormalizedOffset: CGVector(dx: edge, dy: 0.3))
        let end = map.coordinate(withNormalizedOffset: CGVector(dx: edge + width, dy: 0.3))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 1)
    }

    @MainActor
    private func place(of pin: XCUIElement) -> CGPoint {
        XCTAssertTrue(pin.waitForExistence(timeout: 5), "\(pin) left the map")
        let frame = pin.frame
        return CGPoint(x: frame.midX.rounded(), y: frame.midY.rounded())
    }

    @MainActor
    private func watch(_ pin: XCUIElement, for seconds: TimeInterval) -> [CGPoint] {
        var path = [place(of: pin)]
        let end = Date(timeIntervalSinceNow: seconds)
        while Date.now < end {
            pause(0.1)
            path.append(place(of: pin))
        }
        return path
    }

    private func faults(from start: CGPoint, toward side: CGFloat, coast: [CGPoint], rest: [CGPoint]) -> [String] {
        let path = coast + rest
        let steps = zip(path, path.dropFirst()).map { ($1.x - $0.x) * side }
        let checks = [
            ((path[path.count - 1].x - start.x) * side < 30, "did not move the map with the finger"),
            (path.contains { abs($0.y - start.y) > 4 }, "left the map shifting up or down"),
            (steps.contains { $0 < -4 }, "ended with the map pulled back"),
            (rest.contains { abs($0.x - rest[0].x) > 2 }, "left the map moving after 2 seconds"),
        ]
        return checks.filter(\.0).map(\.1)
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
        let home = place(of: app.buttons["map.station.Q801655"])
        let pins = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'map.station.'"))
        let found = pins.allElementsBoundByIndex.first { pin in
            let frame = pin.frame
            let isClear = visible.contains(frame) && hypot(frame.midX - home.x, frame.midY - home.y) > 50
            return isClear && pin.identifier != "map.station.Q801655" && pin.isHittable
        }
        return try XCTUnwrap(found).identifier
    }

    @MainActor
    private func expect(_ element: XCUIElement, label: String, _ detail: String = "", line: UInt = #line) {
        let matches = expectation(for: NSPredicate(format: "label == %@", label), evaluatedWith: element)
        let result = XCTWaiter().wait(for: [matches], timeout: 30)
        XCTAssertEqual(result, .completed, "wanted \(label), found \(element.label). \(detail)", line: line)
    }
}
