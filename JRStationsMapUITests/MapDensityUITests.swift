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
        let status = app.staticTexts["map.status"]
        let near = Self.stationsInView(status.label)
        AppLaunch.attach(app, named: "Stations near Kyoto", to: self)

        app.maps.firstMatch.pinch(withScale: 0.2, velocity: -1.5)
        Self.waitForStations(moreThan: near * 2, in: status)
        AppLaunch.attach(app, named: "Stations far out", to: self)
        Self.checkSpacing(of: Self.pins(in: app).map(\.frame).filter { app.frame.contains($0) })

        let top = status.frame.maxY + 40
        let bottom = AppLaunch.element(in: app, "map.sheet").frame.minY - 60
        let grabbed = try XCTUnwrap(
            Self.pins(in: app).first {
                (top...bottom).contains($0.frame.midY) && (80...280).contains($0.frame.midX) && $0.isHittable
            })
        let identifier = grabbed.identifier
        app.buttons[identifier].tap()
        Self.wait { app.buttons[identifier].isSelected }
        XCTAssertTrue(app.buttons[identifier].isSelected)
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 1))
        let before = app.buttons[identifier].frame
        let start = app.buttons[identifier].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(
            forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 60, dy: 0)), withVelocity: .slow,
            thenHoldForDuration: 0.3
        )
        XCTAssertEqual(app.buttons[identifier].frame.midX - before.midX, 60, accuracy: 25)
    }

    @MainActor
    private static func waitForStations(moreThan count: Int, in status: XCUIElement) {
        wait { stationsInView(status.label) > count }
        XCTAssertGreaterThan(stationsInView(status.label), count, status.label)
        XCTAssertNotNil(status.label.range(of: "^[0-9,]+ of [0-9,]+ JR stations$", options: .regularExpression))
    }

    @MainActor
    private static func wait(until isTrue: () -> Bool) {
        let deadline = Date(timeIntervalSinceNow: 15)
        while !isTrue(), Date() < deadline {
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.3))
        }
    }

    private static func checkSpacing(of pins: [CGRect]) {
        XCTAssertGreaterThan(pins.count, 5)
        for (index, pin) in pins.enumerated() {
            for other in pins[(index + 1)...] {
                let gap = hypot(pin.midX - other.midX, pin.midY - other.midY)
                XCTAssertGreaterThan(gap, 20, "\(pin) and \(other) overlap")
            }
        }
    }

    private static func stationsInView(_ label: String) -> Int {
        label.replacingOccurrences(of: ",", with: "").split(separator: " ").compactMap { Int($0) }.max() ?? 0
    }

    @MainActor
    private static func pins(in app: XCUIApplication) -> [XCUIElement] {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'map.station.'")).allElementsBoundByIndex
    }
}
