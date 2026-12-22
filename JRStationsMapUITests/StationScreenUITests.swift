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
    func testVoiceOverMeetsTheSectionsAsATabBar() throws {
        let app = AppLaunch.app(route: "station/Q801046")
        app.launch()
        let bars = app.descendants(matching: .any).matching(identifier: "station.sections")
        XCTAssertTrue(bars.firstMatch.waitForExistence(timeout: 15))
        XCTAssertEqual(bars.count, 1, "one bar holds the sections")
        let bar = bars.firstMatch
        XCTAssertEqual(bar.elementType, .tabBar, "element type \(bar.elementType.rawValue)")
        XCTAssertEqual(bar.buttons.allElementsBoundByIndex.map(\.label), ["Overview", "History", "Explore"])
        XCTAssertTrue(bar.buttons["Overview"].isSelected)
        bar.buttons["Explore"].tap()
        XCTAssertTrue(bar.buttons["Explore"].isSelected)
        XCTAssertFalse(bar.buttons["Overview"].isSelected)
    }

    @MainActor
    func testLinesFromHereStepAlongTheLineAndOpenTheNextStation() throws {
        let app = AppLaunch.app(route: "station/Q801046")
        app.launch()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 15))

        let line = "Q1195820-jr-west"
        let toggle = app.buttons["station.line.\(line).toggle"]
        for _ in 0..<6 where !(toggle.exists && toggle.isHittable) {
            app.swipeUp()
        }
        toggle.tap()
        let position = app.staticTexts["station.line.\(line).position"]
        XCTAssertTrue(position.waitForExistence(timeout: 5))
        XCTAssertTrue(position.label.hasPrefix("Stop 1 of"), position.label)
        XCTAssertTrue(app.staticTexts["Start of line"].exists)
        app.buttons["station.line.\(line).next"].tap()
        XCTAssertTrue(position.label.hasPrefix("Stop 2 of"), position.label)
        AppLaunch.attach(app, named: "JR Kyoto Line from Kyoto", to: self)

        app.buttons["station.stop.Q1071821"].tap()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q1071821").waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Nishiōji Station"].exists)
        AppLaunch.attach(app, named: "Nishioji station", to: self)

        app.buttons["screen.back"].firstMatch.tap()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 10))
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
