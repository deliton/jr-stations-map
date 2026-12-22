import XCTest

final class MapDensityUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testFarOutTheStationsKeepTheirDistanceAndTheMapStillMoves() throws {
        let app = AppLaunch.app()
        app.launch()
        XCTAssertTrue(app.buttons["map.station.Q801046"].waitForExistence(timeout: 30))
        let map = app.maps.firstMatch
        AppLaunch.attach(app, named: "Stations near Kyoto", to: self)

        map.pinch(withScale: 0.2, velocity: -1.5)
        let status = app.staticTexts["map.status"]
        let partial = expectation(
            for: NSPredicate(format: "label MATCHES '[0-9]+ of [0-9]+ JR stations'"), evaluatedWith: status)
        XCTAssertEqual(XCTWaiter().wait(for: [partial], timeout: 15), .completed, status.label)
        AppLaunch.attach(app, named: "Stations far out", to: self)

        let pins = Self.pins(in: app).map(\.frame).filter { app.frame.contains($0) }
        XCTAssertGreaterThan(pins.count, 5)
        for (index, pin) in pins.enumerated() {
            for other in pins[(index + 1)...] {
                let gap = hypot(pin.midX - other.midX, pin.midY - other.midY)
                XCTAssertGreaterThan(gap, 20, "\(pin) and \(other) overlap")
            }
        }

        let top = status.frame.maxY + 40
        let bottom = AppLaunch.element(in: app, "map.sheet").frame.minY - 60
        let grabbed = try XCTUnwrap(
            Self.pins(in: app).first {
                (top...bottom).contains($0.frame.midY) && (80...280).contains($0.frame.midX) && $0.isHittable
            })
        let identifier = grabbed.identifier
        let before = grabbed.frame
        let start = grabbed.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(
            forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 60, dy: 0)), withVelocity: .slow,
            thenHoldForDuration: 0.3
        )
        XCTAssertEqual(app.buttons[identifier].frame.midX - before.midX, 60, accuracy: 25)
        app.buttons[identifier].tap()
        XCTAssertTrue(app.buttons[identifier].isSelected)
    }

    @MainActor
    private static func pins(in app: XCUIApplication) -> [XCUIElement] {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'map.station.'")).allElementsBoundByIndex
    }
}
