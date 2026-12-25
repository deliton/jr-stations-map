import QuartzCore
import XCTest

final class DragProbeUITests: XCTestCase {
    @MainActor
    func testProbe() throws {
        continueAfterFailure = true
        for start in ["with", "without"] {
            let app = AppLaunch.app()
            app.launchEnvironment = ["VARIANT": "base"]
            app.launch()
            XCTAssertTrue(app.staticTexts["map.sheet.name"].waitForExistence(timeout: 90))
            app.maps.firstMatch.pinch(withScale: 2.5, velocity: 1.5)
            pause(6)
            var shown = true
            var times: [String] = []
            var parts: [String] = []
            for index in 0..<8 {
                let wanted = (index.isMultiple(of: 2)) == (start == "with")
                if wanted != shown {
                    AppLaunch.element(in: app, "map.layer.sights").tap()
                    AppLaunch.element(in: app, "map.layer.history").tap()
                    shown = wanted
                    pause(3)
                }
                if wanted { choose(app) }
                let callout = app.buttons["map.callout"].exists
                let taken = timeToMove(app)
                times.append("\(wanted ? "with" : "without")\(callout ? "+callout" : "") \(rounded(taken.reduce(0, +)))")
                parts.append("\(taken.map(rounded))")
            }
            say("RESULT first \(start): \(times)")
            say("RESULT parts \(parts)")
        }
    }

    @MainActor
    private func choose(_ app: XCUIApplication) {
        guard !app.buttons["map.callout"].exists else { return }
        let pins = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'map.place.'"))
        let sheet = AppLaunch.element(in: app, "map.sheet").frame.minY
        let top = app.staticTexts["map.status"].frame.maxY
        let free = pins.allElementsBoundByIndex.first {
            $0.isHittable && $0.frame.minY > top + 20 && $0.frame.maxY < sheet - 80
        }
        free?.tap()
        pause(2)
    }

    @MainActor
    private func timeToMove(_ app: XCUIApplication) -> [Double] {
        let map = app.maps.firstMatch
        let moves: [() -> Void] = [
            { map.swipeLeft() }, { map.swipeRight() },
            { map.pinch(withScale: 0.5, velocity: -1) }, { map.pinch(withScale: 2, velocity: 1) },
        ]
        return moves.map { move in
            let from = CACurrentMediaTime()
            move()
            return CACurrentMediaTime() - from
        }
    }

    private func rounded(_ number: Double) -> String {
        String(format: "%.1f", number)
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
