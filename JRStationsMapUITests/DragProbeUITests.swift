import CoreLocation
import QuartzCore
import XCTest

final class DragProbeUITests: XCTestCase {
    @MainActor
    func testProbe() throws {
        continueAfterFailure = true
        for round in 0..<2 {
            for variant in ["base", "touch", "duration"] {
                let app = open(variant)
                let home = app.buttons["map.station.Q801655"]
                let other = app.buttons["map.station.Q801436"]
                let locate = app.buttons["map.locate"]
                var taps: [Int] = []
                var locates: [Int] = []
                for _ in 0..<4 {
                    guard other.waitForExistence(timeout: 10) else { break }
                    say("STEP \(variant) tap")
                    other.tap()
                    pause(3)
                    taps.append(moved(app, other, across: -0.3))
                    say("STEP \(variant) tap moved \(taps.last ?? -1)")
                    locate.tap()
                    pause(4)
                    guard home.waitForExistence(timeout: 10) else { break }
                    locates.append(moved(app, home, across: 0.2))
                    say("STEP \(variant) locate moved \(locates.last ?? -1)")
                    locate.tap()
                    pause(4)
                }
                say("RESULT round \(round) \(variant) after tap \(taps) after locate \(locates)")
            }
        }
    }

    @MainActor
    private func say(_ text: String) {
        NSLog("%@", "JRPROBE \(String(format: "%.3f", CACurrentMediaTime())) \(text)")
    }

    @MainActor
    private func moved(_ app: XCUIApplication, _ pin: XCUIElement, across width: Double) -> Int {
        let before = pin.frame.midX
        let map = app.maps.firstMatch
        let start = map.coordinate(withNormalizedOffset: CGVector(dx: width > 0 ? 0.15 : 0.85, dy: 0.3))
        AppLaunch.drag(from: start, by: CGVector(dx: map.frame.width * width, dy: 0))
        pause(2)
        return pin.exists ? Int(abs(pin.frame.midX - before)) : 999
    }

    @MainActor
    private func open(_ variant: String) -> XCUIApplication {
        let place = CLLocation(latitude: 35.6745, longitude: 139.7628)
        XCUIDevice.shared.location = XCUILocation(location: place)
        let app = AppLaunch.app(onboarding: .pending)
        app.launchEnvironment = ["VARIANT": variant]
        app.launch()
        let next = app.buttons["onboarding.continue"]
        XCTAssertTrue(next.waitForExistence(timeout: 30))
        next.tap()
        AppLaunch.answerLocationPrompt("Allow While Using App")
        XCTAssertTrue(app.buttons["map.station.Q801655"].waitForExistence(timeout: 30))
        pause(4)
        return app
    }

    @MainActor
    private func pause(_ seconds: TimeInterval) {
        RunLoop.current.run(until: Date(timeIntervalSinceNow: seconds))
    }
}
