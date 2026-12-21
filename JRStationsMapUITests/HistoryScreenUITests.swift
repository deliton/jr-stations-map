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

        XCTAssertFalse(
            timeline.descendants(matching: .any).matching(identifier: "credit.license").firstMatch.exists,
            "no credit inside the timeline"
        )
        let credits = AppLaunch.element(in: app, "screenCredits")
        let license = credits.descendants(matching: .any).matching(identifier: "credit.license").firstMatch
        for _ in 0..<12 where !(license.exists && license.isHittable) {
            app.swipeUp()
        }
        XCTAssertTrue(license.isHittable, "license at the end of the screen")
        let articles = AppLaunch.labels(in: credits, "credit.article")
        XCTAssertTrue(articles.contains("下京区"), "town article credit: \(articles)")
        AppLaunch.attach(app, named: "Kyoto history sources", to: self)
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
}
