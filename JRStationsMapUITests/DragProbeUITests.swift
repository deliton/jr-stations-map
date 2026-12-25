import QuartzCore
import XCTest

final class DragProbeUITests: XCTestCase {
    @MainActor
    func testProbe() throws {
        continueAfterFailure = true
        for stall in [0, 300, 500, 700, 1000] {
            let app = AppLaunch.app()
            app.launchEnvironment = ["STALL": "\(stall)"]
            app.launch()
            XCTAssertTrue(app.staticTexts["map.sheet.name"].waitForExistence(timeout: 30))
            let pin = app.buttons["map.station.Q801046"]
            XCTAssertTrue(pin.waitForExistence(timeout: 15))
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 3))
            var moved: [Int] = []
            for index in 0..<6 {
                let before = pin.frame.midX
                let side: CGFloat = index.isMultiple(of: 2) ? 0.2 : -0.2
                let map = app.maps.firstMatch
                let start = map.coordinate(withNormalizedOffset: CGVector(dx: side > 0 ? 0.15 : 0.85, dy: 0.3))
                AppLaunch.drag(from: start, by: CGVector(dx: map.frame.width * side, dy: 0))
                RunLoop.current.run(until: Date(timeIntervalSinceNow: 1))
                moved.append(Int(abs(pin.frame.midX - before)))
            }
            NSLog("%@", "JRPROBE \(CACurrentMediaTime()) RESULT stall \(stall) moved \(moved) of 79")
        }
    }
}
