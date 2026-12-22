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
        Thread.sleep(forTimeInterval: 3)
        XCTAssertTrue(callout.exists, "the callout closed by itself")
        XCTAssertTrue(callout.label.contains(name), callout.label)
        XCTAssertTrue(callout.label.contains("min walk"), callout.label)
        AppLaunch.attach(app, named: "Place callout", to: self)

        XCTAssertTrue(app.buttons[identifier].exists, "\(name) left the map when it was chosen")
        let before = app.buttons[identifier].frame
        checkCallout(callout.frame, pointsAt: before)
        try dragDown(app)
        XCTAssertTrue(callout.exists, "the callout closed when the map moved")
        XCTAssertTrue(app.buttons[identifier].exists, "\(name) left the map when it moved")
        var after = before
        waitUntil("the drag moved the pin from \(before) to \(after)") {
            let last = after
            after = app.buttons[identifier].frame
            return after == last && after.midY - before.midY > 10
        }
        checkCallout(callout.frame, pointsAt: after)
        AppLaunch.attach(app, named: "Callout after moving the map", to: self)

        callout.tap()
        let id = identifier.replacingOccurrences(of: "map.place.", with: "place.")
        XCTAssertTrue(AppLaunch.element(in: app, id).waitForExistence(timeout: 15), id)
        AppLaunch.attach(app, named: "Place opened from the map", to: self)
        app.buttons["screen.back"].tap()
        XCTAssertTrue(AppLaunch.element(in: app, "map.layer.history").waitForExistence(timeout: 10))
    }

    private func checkCallout(_ callout: CGRect, pointsAt pin: CGRect, line: UInt = #line) {
        let gap = max(pin.minY - callout.maxY, callout.minY - pin.maxY)
        XCTAssertEqual(gap, 4, accuracy: 4, "callout \(callout), pin \(pin)", line: line)
        XCTAssertTrue((callout.minX...callout.maxX).contains(pin.midX), "callout \(callout), pin \(pin)", line: line)
    }

    @MainActor
    func testTheChipsShowAndHideEachLayer() throws {
        let app = launch()
        _ = try reachablePin(in: app)
        let history = ["Temple", "Shrine", "Castle", "Garden"]
        AppLaunch.element(in: app, "map.layer.sights").tap()
        waitUntil { Self.kinds(in: app).allSatisfy(history.contains) && !Self.kinds(in: app).isEmpty }
        AppLaunch.attach(app, named: "History layer only", to: self)
        AppLaunch.element(in: app, "map.layer.history").tap()
        waitUntil { Self.kinds(in: app).isEmpty }
        AppLaunch.attach(app, named: "Stations only", to: self)
        AppLaunch.element(in: app, "map.layer.sights").tap()
        waitUntil { !Self.kinds(in: app).isEmpty && !Self.kinds(in: app).contains(where: history.contains) }
        AppLaunch.attach(app, named: "Sights layer only", to: self)
    }

    @MainActor
    func testNoStationIsUnderAPinAndAStationAnswersATap() throws {
        let app = launch()
        _ = try reachablePin(in: app)
        let kyoto = app.buttons["map.station.Q801046"]
        let tofukuji = app.buttons["map.station.Q1044897"]
        XCTAssertTrue(kyoto.isSelected)
        tofukuji.tap()
        waitUntil { tofukuji.isSelected && !kyoto.isSelected }
        kyoto.tap()
        waitUntil { kyoto.isSelected && !tofukuji.isSelected }
        let pins = Self.pins(in: app).map(\.frame)
        for station in Self.elements(in: app, prefix: "map.station.") {
            let dot = CGPoint(x: station.frame.midX, y: station.frame.midY)
            XCTAssertFalse(pins.contains { $0.contains(dot) }, "\(station.label) is under a pin")
        }
    }

    @MainActor
    func testDraggingAndPinchingFromAStationMoveTheMapAndKeepTheChoice() throws {
        let app = launch()
        let kyoto = app.buttons["map.station.Q801046"]
        let nishioji = app.buttons["map.station.Q1071821"]
        XCTAssertEqual(Self.chosen(in: app), [kyoto.identifier])

        let before = kyoto.frame
        let dot = kyoto.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        dot.press(
            forDuration: 0.1, thenDragTo: dot.withOffset(CGVector(dx: 40, dy: 40)), withVelocity: .slow,
            thenHoldForDuration: 0.3
        )
        waitUntil("the drag from the station moved the map from \(before) to \(kyoto.frame)") {
            kyoto.frame.midX - before.midX > 10
        }
        XCTAssertEqual(Self.chosen(in: app), [kyoto.identifier])

        let apart = kyoto.frame.midX - nishioji.frame.midX
        app.maps.firstMatch.pinch(withScale: 1.4, velocity: 1)
        waitUntil { kyoto.frame.midX - nishioji.frame.midX > apart * 1.1 }
        Thread.sleep(forTimeInterval: 3)
        XCTAssertEqual(Self.chosen(in: app), [kyoto.identifier])
        AppLaunch.attach(app, named: "Map after a drag and a pinch", to: self)
    }

    @MainActor
    func testMovingTheMapTakesNoLongerWithPinsAndACallout() throws {
        let app = launch()
        try reachablePin(in: app).tap()
        XCTAssertTrue(app.buttons["map.callout"].waitForExistence(timeout: 5))
        let withPins = timeToMove(app)
        AppLaunch.element(in: app, "map.layer.sights").tap()
        AppLaunch.element(in: app, "map.layer.history").tap()
        waitUntil { Self.pins(in: app).isEmpty }
        let without = timeToMove(app)
        print("moving the map: \(withPins) with pins and a callout, \(without) without")
        XCTAssertLessThan(withPins, without * 1.5)
    }

    @MainActor
    private func timeToMove(_ app: XCUIApplication) -> Duration {
        let map = app.maps.firstMatch
        return ContinuousClock().measure {
            for _ in 0..<3 {
                map.swipeLeft()
                map.swipeRight()
                map.pinch(withScale: 0.5, velocity: -1)
                map.pinch(withScale: 2, velocity: 1)
            }
        }
    }

    @MainActor
    private func launch() -> XCUIApplication {
        let app = AppLaunch.app()
        app.launch()
        XCTAssertTrue(app.staticTexts["map.sheet.name"].waitForExistence(timeout: 30))
        let opened = Self.state(of: app)
        app.maps.firstMatch.pinch(withScale: 2.5, velocity: 1.5)
        var last: [CGRect] = []
        waitUntil("opened with \(opened), then \(Self.state(of: app)), last \(last), \(Self.arranged(app))") {
            let now = Self.pins(in: app).map(\.frame)
            defer { last = now }
            return !now.isEmpty && now == last
        }
        return app
    }

    @MainActor
    private static func arranged(_ app: XCUIApplication) -> String {
        AppLaunch.element(in: app, "map.layer.sights").tap()
        AppLaunch.element(in: app, "map.layer.sights").tap()
        Thread.sleep(forTimeInterval: 2)
        return "arranged again by the chips: \(state(of: app))"
    }

    @MainActor
    private static func state(of app: XCUIApplication) -> String {
        let status = app.staticTexts["map.status"].label
        let stations = elements(in: app, prefix: "map.station.").count
        let anyPins = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", "map.place.")).count
        return "\(status), \(stations) stations, \(pins(in: app).count) pins as buttons, \(anyPins) pins"
    }

    @MainActor
    private func dragDown(_ app: XCUIApplication) throws {
        let taken = Self.elements(in: app, prefix: "map.").map { $0.frame.insetBy(dx: -8, dy: -8) }
        let top = app.staticTexts["map.status"].frame.maxY + 10
        let bottom = AppLaunch.element(in: app, "map.sheet").frame.minY - 60
        let spots = stride(from: top, to: bottom, by: 12).flatMap { down in
            stride(from: 40, to: app.frame.width - 40, by: 12).map { CGPoint(x: $0, y: down) }
        }
        let free = try XCTUnwrap(spots.first { spot in !taken.contains { $0.contains(spot) } })
        let corner = app.coordinate(withNormalizedOffset: .zero)
        let start = corner.withOffset(CGVector(dx: free.x, dy: free.y))
        start.press(
            forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: 40)), withVelocity: .slow,
            thenHoldForDuration: 0.3
        )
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
    private func waitUntil(_ goal: @autoclosure () -> String = "", line: UInt = #line, _ condition: () -> Bool) {
        for _ in 0..<30 where !condition() {
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.5))
        }
        XCTAssertTrue(condition(), goal(), line: line)
    }
}

extension MapPlacesUITests {
    @MainActor
    private static func elements(in app: XCUIApplication, prefix: String) -> [XCUIElement] {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix)).allElementsBoundByIndex
    }

    @MainActor
    private static func pins(in app: XCUIApplication) -> [XCUIElement] {
        elements(in: app, prefix: "map.place.")
    }

    @MainActor
    private static func chosen(in app: XCUIApplication) -> [String] {
        (elements(in: app, prefix: "map.station.") + pins(in: app)).filter(\.isSelected).map(\.identifier)
    }

    @MainActor
    private static func kinds(in app: XCUIApplication) -> [String] {
        pins(in: app).compactMap { $0.value as? String }
    }
}
