import XCTest

final class MapPlacesUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testAPinShowsItsCalloutWhichFollowsTheMapAndOpensThePlace() throws {
        let app = launch()
        let pin = try reachablePin(in: app)
        let identifier = pin.identifier
        let name = pin.label
        AppLaunch.attach(app, named: "Map with place pins", to: self)

        pin.tap()
        let callout = app.buttons["map.callout"]
        XCTAssertTrue(callout.waitForExistence(timeout: 5))
        XCTAssertTrue(callout.label.contains(name), callout.label)
        XCTAssertTrue(callout.label.contains("min walk"), callout.label)
        AppLaunch.attach(app, named: "Place callout", to: self)

        let before = callout.frame
        let pinBefore = app.buttons[identifier].frame
        let start = app.maps.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(
            forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: 40)), withVelocity: .slow,
            thenHoldForDuration: 0.3
        )
        let pinMove = app.buttons[identifier].frame.midY - pinBefore.midY
        XCTAssertGreaterThan(pinMove, 10)
        XCTAssertEqual(callout.frame.midY - before.midY, pinMove, accuracy: 4)
        AppLaunch.attach(app, named: "Callout after moving the map", to: self)

        callout.tap()
        let id = identifier.replacingOccurrences(of: "map.place.", with: "place.")
        XCTAssertTrue(AppLaunch.element(in: app, id).waitForExistence(timeout: 15), id)
        AppLaunch.attach(app, named: "Place opened from the map", to: self)
        app.buttons["screen.back"].tap()
        XCTAssertTrue(app.buttons["map.layer.history"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testTheChipsShowAndHideEachLayer() throws {
        let app = launch()
        _ = try reachablePin(in: app)
        let history = ["Temple", "Shrine", "Castle", "Garden"]
        app.buttons["map.layer.sights"].tap()
        waitUntil { Self.kinds(in: app).allSatisfy(history.contains) && !Self.kinds(in: app).isEmpty }
        AppLaunch.attach(app, named: "History layer only", to: self)
        app.buttons["map.layer.history"].tap()
        waitUntil { Self.kinds(in: app).isEmpty }
        AppLaunch.attach(app, named: "Stations only", to: self)
        app.buttons["map.layer.sights"].tap()
        waitUntil { !Self.kinds(in: app).isEmpty && !Self.kinds(in: app).contains(where: history.contains) }
        AppLaunch.attach(app, named: "Sights layer only", to: self)
    }

    @MainActor
    func testEveryStationStaysTappableBetweenThePins() throws {
        let app = launch()
        _ = try reachablePin(in: app)
        let kyoto = app.buttons["map.station.Q801046"]
        kyoto.tap()
        XCTAssertTrue(kyoto.isSelected)
        let pins = Self.pins(in: app).map(\.frame)
        for station in Self.elements(in: app, prefix: "map.station.") {
            let dot = CGPoint(x: station.frame.midX, y: station.frame.midY)
            XCTAssertFalse(pins.contains { $0.contains(dot) }, "\(station.label) is under a pin")
        }
    }

    @MainActor
    private func launch() -> XCUIApplication {
        let app = AppLaunch.app()
        app.launch()
        XCTAssertTrue(app.staticTexts["map.sheet.name"].waitForExistence(timeout: 30))
        app.maps.firstMatch.pinch(withScale: 2.5, velocity: 1.5)
        return app
    }

    @MainActor
    private func reachablePin(in app: XCUIApplication) throws -> XCUIElement {
        let sheet = AppLaunch.element(in: app, "map.sheet").frame.minY
        let top = app.staticTexts["map.status"].frame.maxY
        var found: XCUIElement?
        waitUntil {
            found = Self.pins(in: app).first {
                $0.isHittable && $0.frame.minY > top + 20 && $0.frame.maxY < sheet - 80
            }
            return found != nil
        }
        return try XCTUnwrap(found)
    }

    @MainActor
    private func waitUntil(_ condition: () -> Bool) {
        for _ in 0..<30 where !condition() {
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.5))
        }
        XCTAssertTrue(condition())
    }

    @MainActor
    private static func elements(in app: XCUIApplication, prefix: String) -> [XCUIElement] {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix)).allElementsBoundByIndex
    }

    @MainActor
    private static func pins(in app: XCUIApplication) -> [XCUIElement] {
        elements(in: app, prefix: "map.place.")
    }

    @MainActor
    private static func kinds(in app: XCUIApplication) -> [String] {
        pins(in: app).compactMap { $0.value as? String }
    }
}
