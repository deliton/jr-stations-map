import XCTest

final class MapDensityUITests: XCTestCase {
    private struct Pin: Equatable {
        let identifier: String
        let frame: CGRect
    }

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

        app.buttons["map.station.Q801046"].pinch(withScale: 0.2, velocity: -1.5)
        Self.waitForStations(moreThan: near * 2, in: status)
        AppLaunch.attach(app, named: "Stations far out", to: self)
        let pins = try Self.settledPins(in: app)
        Self.checkSpacing(of: pins.map(\.frame).filter { app.frame.contains($0) })

        let top = status.frame.maxY + 40
        let bottom = AppLaunch.element(in: app, "map.sheet").frame.minY - 60
        let grabbed = pins.first {
            (top...bottom).contains($0.frame.midY) && (80...280).contains($0.frame.midX)
                && app.buttons[$0.identifier].isHittable
        }
        let identifier = try XCTUnwrap(grabbed).identifier
        app.buttons[identifier].tap()
        Self.wait { app.buttons[identifier].isSelected }
        XCTAssertTrue(app.buttons[identifier].isSelected)
        try Self.checkADragMovesTheMap(from: identifier, in: app)
    }

    @MainActor
    private static func checkADragMovesTheMap(from identifier: String, in app: XCUIApplication) throws {
        let pin = app.buttons[identifier]
        let before = try XCTUnwrap(settledPins(in: app).first { $0.identifier == identifier }).frame
        let side: CGFloat = before.midX > app.frame.midX ? -1 : 1
        let start = pin.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(
            forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 100 * side, dy: 0)), withVelocity: .slow,
            thenHoldForDuration: 1
        )
        let after = try XCTUnwrap(settledPins(in: app).first { $0.identifier == identifier }).frame
        let detail = "from \(before) to \(after)"
        XCTAssertGreaterThan((after.midX - before.midX) * side, 30, "the map did not follow the finger, \(detail)")
        XCTAssertEqual(after.midY, before.midY, accuracy: 4, "the map shifted up or down, \(detail)")
        XCTAssertTrue(pin.isSelected, "the drag changed the selection")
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
    private static func settledPins(in app: XCUIApplication) throws -> [Pin] {
        var seen = pins(under: try app.snapshot())
        for _ in 0..<20 {
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.5))
            let now = pins(under: try app.snapshot())
            if now == seen { return now }
            seen = now
        }
        XCTFail("the stations did not come to rest")
        return seen
    }

    @MainActor
    private static func pins(under element: any XCUIElementSnapshot) -> [Pin] {
        let isPin = element.elementType == .button && element.identifier.hasPrefix("map.station.")
        let own = isPin ? [Pin(identifier: element.identifier, frame: element.frame)] : []
        return own + element.children.flatMap { pins(under: $0) }
    }
}
