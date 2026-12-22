import XCTest

final class HistoryScreenUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testKyotoHistoryShowsTheTimelineWithItsSources() throws {
        let app = AppLaunch.app(route: "station/Q801046")
        app.launch()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 15))

        app.buttons["History"].tap()
        let timeline = AppLaunch.element(in: app, "history.timeline")
        XCTAssertTrue(timeline.waitForExistence(timeout: 5), "timeline")
        XCTAssertTrue(app.staticTexts["Timeline"].firstMatch.exists, "Timeline heading")
        let opening = timeline.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '1877'"))
        XCTAssertTrue(opening.firstMatch.waitForExistence(timeout: 5), "1877 event")
        AppLaunch.attach(app, named: "Kyoto history", to: self)

        XCTAssertTrue(AppLaunch.labels(in: timeline, "credit.text").isEmpty, "no credit inside the timeline")
        let list = AppLaunch.openCredits(in: app)
        let texts = AppLaunch.labels(in: list, "credit.text")
        XCTAssertTrue(texts.contains { $0.contains("下京区") }, "town article credit: \(texts)")
        XCTAssertTrue(texts.contains { $0.contains("京都駅") }, "station article credit: \(texts)")
        AppLaunch.attach(app, named: "Kyoto history sources", to: self)
    }

    @MainActor
    func testHistoryOpensOnTheDescriptionAndEndsInThePresent() throws {
        let app = AppLaunch.app(route: "station/Q801046")
        app.launch()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 15))
        app.buttons["History"].tap()
        XCTAssertTrue(app.staticTexts["history.title"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["history.title"].isHittable)
        XCTAssertFalse(app.staticTexts["history.intro"].label.isEmpty)
        AppLaunch.attach(app, named: "Kyoto history header", to: self)

        let nearby = app.buttons["history.nearby"]
        for _ in 0..<20 where !(nearby.exists && nearby.isHittable) {
            app.swipeUp()
        }
        XCTAssertTrue(AppLaunch.element(in: app, "history.present").exists)
        AppLaunch.attach(app, named: "Kyoto present card", to: self)
        nearby.tap()
        XCTAssertTrue(AppLaunch.element(in: app, "explore.header").waitForExistence(timeout: 5))
    }

    @MainActor
    func testKyotoCuriositiesComeAfterTheTimeline() throws {
        let app = AppLaunch.app(route: "station/Q801046")
        app.launch()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 15))
        app.buttons["History"].tap()
        XCTAssertTrue(AppLaunch.element(in: app, "history.timeline").waitForExistence(timeout: 5))

        let curiosities = app.staticTexts["Curiosities"]
        for _ in 0..<12 where !(curiosities.exists && curiosities.isHittable) {
            app.swipeUp()
        }
        XCTAssertTrue(curiosities.isHittable)
        let toggle = app.buttons["history.curiosity.0"]
        if toggle.exists {
            toggle.tap()
        }
        let text = AppLaunch.element(in: app, "history.curiosity.0.text")
        XCTAssertTrue(text.waitForExistence(timeout: 5))
        AppLaunch.attach(app, named: "Kyoto curiosities", to: self)
    }

    @MainActor
    func testTheClockIsReadableOverTheDarkHeaderAndTheLightPage() throws {
        let app = AppLaunch.app(route: "station/Q801046")
        app.launch()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 15))
        app.buttons["History"].tap()
        XCTAssertTrue(AppLaunch.element(in: app, "history.timeline").waitForExistence(timeout: 5))
        let settled = expectation(description: "header settles")
        settled.isInverted = true
        wait(for: [settled], timeout: 1)
        let header = try StatusBarPixels.onScreen()
        XCTAssertGreaterThan(header.dark, 0.8, "dark header \(header)")
        XCTAssertGreaterThan(header.light, 0.01, "light clock \(header)")
        AppLaunch.attach(app, named: "Clock over the History header", to: self)

        app.swipeUp()
        app.swipeUp()
        let moved = expectation(description: "scroll settles")
        moved.isInverted = true
        wait(for: [moved], timeout: 1)
        let page = try StatusBarPixels.onScreen()
        XCTAssertGreaterThan(page.light, 0.5, "light page \(page)")
        XCTAssertGreaterThan(page.dark, 0.01, "dark clock \(page)")
    }
}
