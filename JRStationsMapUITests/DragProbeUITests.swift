import QuartzCore
import XCTest

final class DragProbeUITests: XCTestCase {
    @MainActor
    func testProbe() throws {
        continueAfterFailure = true
        for (variant, stalls) in [("own", [0, 300, 500, 700]), ("base", [300, 500, 700])] {
            for stall in stalls {
                let app = AppLaunch.app()
                app.launchEnvironment = ["STALL": "\(stall)", "VARIANT": variant]
                app.launch()
                XCTAssertTrue(app.staticTexts["map.sheet.name"].waitForExistence(timeout: 90))
                let pin = app.buttons["map.station.Q801046"]
                XCTAssertTrue(pin.waitForExistence(timeout: 15))
                pause(3)
                var moved: [String] = []
                let steps = [(0.2, 0.0), (-0.2, 0.0), (0.4, 0.0), (-0.4, 0.0), (0.2, 0.05), (-0.2, -0.05)]
                for (width, tall) in steps {
                    let before = pin.frame
                    let map = app.maps.firstMatch
                    let start = map.coordinate(withNormalizedOffset: CGVector(dx: width > 0 ? 0.15 : 0.85, dy: 0.3))
                    let by = CGVector(dx: map.frame.width * width, dy: map.frame.height * tall)
                    say("STEP \(variant) \(stall) \(width) \(tall)")
                    AppLaunch.drag(from: start, by: by)
                    pause(1)
                    let after = pin.frame
                    moved.append("\(Int(after.midX - before.midX))/\(Int(by.dx)),\(Int(after.midY - before.midY))/\(Int(by.dy))")
                }
                for side in [80.0, -80] where stall == 0 {
                    let before = pin.frame
                    let map = app.maps.firstMatch
                    let start = map.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.3))
                    start.press(
                        forDuration: 0, thenDragTo: start.withOffset(CGVector(dx: side, dy: 0)),
                        withVelocity: 3000, thenHoldForDuration: 1)
                    pause(1)
                    moved.append("fast \(Int(pin.frame.midX - before.midX))/\(Int(side))")
                }
                say("RESULT \(variant) stall \(stall) moved \(moved)")
            }
        }
    }

    @MainActor
    private func say(_ text: String) {
        NSLog("%@", "JRPROBE \(String(format: "%.3f", CACurrentMediaTime())) \(text)")
    }

    @MainActor
    private func pause(_ seconds: TimeInterval) {
        RunLoop.current.run(until: Date(timeIntervalSinceNow: seconds))
    }
}
