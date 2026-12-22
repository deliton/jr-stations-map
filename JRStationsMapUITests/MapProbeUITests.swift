import XCTest

final class MapProbeUITests: XCTestCase {
    static let places = [
        ("okayama", "34.6664,133.9186,0.026"), ("okayama-close", "34.6664,133.9186,0.009"),
        ("tokyo", "35.6812,139.7671,0.026"), ("tokyo-close", "35.6812,139.7671,0.011"),
        ("shinjuku", "35.6896,139.7005,0.026"), ("osaka", "34.7025,135.4961,0.03"),
        ("nagoya", "35.1709,136.8815,0.026"), ("kyoto", "34.9858,135.7588,0.026"),
        ("hakata", "33.5898,130.4207,0.026"), ("sapporo", "43.0686,141.3508,0.026"),
        ("tokyo-wide", "35.6812,139.7671,0.15"),
    ]

    @MainActor
    func testPictures() throws {
        for (name, region) in Self.places {
            for old in ["YES", "NO"] {
                let app = AppLaunch.app(language: "ja", locale: "ja_JP")
                app.launchArguments += ["-probeOld", old, "-probeRegion", region]
                app.launch()
                XCTAssertTrue(app.staticTexts["map.status"].waitForExistence(timeout: 30))
                RunLoop.current.run(until: Date(timeIntervalSinceNow: 5))
                AppLaunch.attach(app, named: "\(name)-\(old == "YES" ? "before" : "after")", to: self)
            }
        }
    }

    @MainActor
    func testZoom() throws {
        let app = AppLaunch.app(language: "ja", locale: "ja_JP")
        app.launchArguments += ["-probeRegion", "34.67,133.92,1.5"]
        app.launch()
        XCTAssertTrue(app.staticTexts["map.status"].waitForExistence(timeout: 30))
        for step in 0..<4 {
            app.maps.firstMatch.pinch(withScale: 4, velocity: 3)
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 4))
            AppLaunch.attach(app, named: "zoom-\(step)", to: self)
        }
    }
}
