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
        let app = kyotoHistory()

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
    func testTheClockStaysReadableWhileTheDarkHeaderIsUnderIt() throws {
        let app = kyotoHistory()
        settle()
        let whole = try StatusBarPixels.onScreen()
        XCTAssertGreaterThan(whole.dark, 0.8, "dark header \(whole)")
        XCTAssertGreaterThan(whole.light, 0.01, "light clock \(whole)")
        AppLaunch.attach(app, named: "Clock over the History header", to: self)

        let sections = app.buttons["History"]
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
        let end = start.withOffset(CGVector(dx: 0, dy: 120 - sections.frame.minY))
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.3)
        settle()
        XCTAssertTrue((80...180).contains(sections.frame.minY), "header bottom at \(sections.frame.minY)")
        let last = try StatusBarPixels.onScreen()
        XCTAssertGreaterThan(last.dark, 0.8, "dark header \(last)")
        XCTAssertGreaterThan(last.light, 0.01, "light clock \(last)")
        AppLaunch.attach(app, named: "Clock over the end of the History header", to: self)
    }

    @MainActor
    private func kyotoHistory() -> XCUIApplication {
        let app = AppLaunch.app(route: "station/Q801046")
        app.launch()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 15))
        app.buttons["History"].tap()
        XCTAssertTrue(AppLaunch.element(in: app, "history.timeline").waitForExistence(timeout: 5))
        return app
    }

    @MainActor
    private func settle() {
        let pause = expectation(description: "movement ends")
        pause.isInverted = true
        wait(for: [pause], timeout: 1)
    }
}
