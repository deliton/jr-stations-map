import XCTest

final class StationScreenUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testKyotoStationOpensWithItsTabs() throws {
        let app = AppLaunch.app(route: "station/Q801046")
        app.launch()

        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Kyōto Station"].exists)
        XCTAssertTrue(app.staticTexts["Nara Line"].exists)
        AppLaunch.attach(app, named: "Kyoto station", to: self)

        app.buttons["History"].tap()
        XCTAssertTrue(AppLaunch.element(in: app, "history").waitForExistence(timeout: 5))

        app.buttons["screen.back"].tap()
        XCTAssertTrue(app.buttons["home.search"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testVoiceOverMeetsTheSectionsInsideOneBar() throws {
        let app = AppLaunch.app(route: "station/Q801046")
        app.launch()
        let bars = app.descendants(matching: .any).matching(identifier: "station.sections")
        XCTAssertTrue(bars.firstMatch.waitForExistence(timeout: 15))
        XCTAssertEqual(bars.count, 1, "one bar holds the sections")
        let bar = bars.firstMatch
        XCTAssertEqual(bar.buttons.allElementsBoundByIndex.map(\.label), ["Overview", "History", "Explore"])
        XCTAssertTrue(bar.buttons["Overview"].isSelected)
        bar.buttons["Explore"].tap()
        XCTAssertTrue(bar.buttons["Explore"].isSelected)
        XCTAssertFalse(bar.buttons["Overview"].isSelected)
    }

    @MainActor
    func testTheBackButtonIsReadBeforeThePage() throws {
        let app = AppLaunch.app(route: "station/Q801046")
        app.launch()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["screen.back"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["screen.back.first"].label, app.buttons["screen.back"].label)

        let either = NSPredicate(format: "identifier IN %@", ["screen.back.first", "station.Q801046", "screen.back"])
        let read = app.descendants(matching: .any).matching(either).allElementsBoundByIndex.map(\.identifier)
        XCTAssertEqual(read.first, "screen.back.first", "read in this order: \(read)")
        XCTAssertTrue(read.contains("station.Q801046"))
    }

    @MainActor
    func testKyotoCreditsItsPhotosAndArticlesOnceAtTheEnd() throws {
        let app = AppLaunch.app(route: "station/Q801046")
        app.launch()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 15))
        let fact = AppLaunch.element(in: app, "station.fact")
        XCTAssertTrue(AppLaunch.labels(in: fact, "credit.text").isEmpty, "no credit inside the fact card")
        let list = AppLaunch.openCredits(in: app)
        let texts = AppLaunch.labels(in: list, "credit.text")
        XCTAssertTrue(texts.contains { $0.contains("下京区") }, "town fact article: \(texts)")
        XCTAssertTrue(texts.contains { $0.contains("京都駅") }, "station article: \(texts)")
        let photos = AppLaunch.labels(in: list, "credit.photo")
        XCTAssertTrue(photos.contains { $0.contains("663highland") }, "hero photo author: \(photos)")
        AppLaunch.attach(app, named: "Kyoto credits", to: self)
    }

    @MainActor
    func testOpenMapIsInEverySectionAndHandsTheStationToAMapsApp() throws {
        let app = AppLaunch.app(route: "station/Q801046")
        app.launch()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 15))
        let open = app.buttons["station.openMap"]
        for section in ["History", "Explore", "Overview"] {
            app.buttons[section].tap()
            XCTAssertTrue(open.waitForExistence(timeout: 5), section)
            XCTAssertTrue(open.isHittable, section)
            XCTAssertTrue(app.buttons["screen.back"].isHittable, section)
            XCTAssertFalse(open.frame.intersects(app.buttons["screen.back"].frame), section)
        }
        open.tap()
        let maps = XCUIApplication(bundleIdentifier: "com.apple.Maps")
        XCTAssertTrue(maps.wait(for: .runningForeground, timeout: 20), "maps state \(maps.state.rawValue)")
        AppLaunch.attach(maps, named: "Kyoto station in the maps app", to: self)
        maps.terminate()
    }

    @MainActor
    func testUnknownStationSaysItIsNotFound() throws {
        let app = AppLaunch.app(route: "station/none")
        app.launch()

        XCTAssertTrue(app.staticTexts["Not found"].waitForExistence(timeout: 15))
        AppLaunch.attach(app, named: "Station not found", to: self)
    }
}
