import QuartzCore
import XCTest

final class DragProbeUITests: XCTestCase {
    @MainActor
    func testProbe() throws {
        continueAfterFailure = true
        for variant in ["base", "translation", "center"] {
            for stall in [0, 300, 500, 700] {
                let app = AppLaunch.app()
                app.launchEnvironment = ["STALL": "\(stall)", "VARIANT": variant]
                app.launch()
                XCTAssertTrue(app.staticTexts["map.sheet.name"].waitForExistence(timeout: 30))
                let pin = app.buttons["map.station.Q801046"]
                XCTAssertTrue(pin.waitForExistence(timeout: 15))
                RunLoop.current.run(until: Date(timeIntervalSinceNow: 3))
                var moved: [String] = []
                for (width, tall) in [(0.2, 0.0), (-0.2, 0.0), (0.4, 0.0), (-0.4, 0.0), (0.2, 0.05), (-0.2, -0.05)] {
                    let before = pin.frame
                    let map = app.maps.firstMatch
                    let start = map.coordinate(withNormalizedOffset: CGVector(dx: width > 0 ? 0.15 : 0.85, dy: 0.3))
                    let by = CGVector(dx: map.frame.width * width, dy: map.frame.height * tall)
                    NSLog("%@", "JRPROBE \(CACurrentMediaTime()) STEP \(variant) \(stall) \(width) \(tall)")
                    AppLaunch.drag(from: start, by: by)
                    RunLoop.current.run(until: Date(timeIntervalSinceNow: 1))
                    let after = pin.frame
                    moved.append("\(Int(after.midX - before.midX))/\(Int(by.dx)),\(Int(after.midY - before.midY))/\(Int(by.dy))")
                }
                NSLog("%@", "JRPROBE \(CACurrentMediaTime()) RESULT \(variant) stall \(stall) moved \(moved)")
            }
        }
    }
}
