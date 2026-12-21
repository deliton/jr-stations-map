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
        XCTAssertFalse(fact.descendants(matching: .any).matching(identifier: "credit.license").firstMatch.exists)
        let credits = AppLaunch.element(in: app, "screenCredits")
        let authors = credits.descendants(matching: .any).matching(identifier: "credit.authors").firstMatch
        for _ in 0..<10 where !(authors.exists && authors.isHittable) {
            app.swipeUp()
        }
        XCTAssertTrue(authors.isHittable)
        let articles = AppLaunch.labels(in: credits, "credit.article")
        XCTAssertTrue(articles.contains("下京区"), "town fact article: \(articles)")
        let photos = AppLaunch.labels(in: credits, "credit.photo")
        XCTAssertTrue(photos.contains("663highland (CC BY-SA 4.0)"), "hero photo author: \(photos)")
        AppLaunch.attach(app, named: "Kyoto credits", to: self)
    }

    @MainActor
    func testUnknownStationSaysItIsNotFound() throws {
        let app = AppLaunch.app(route: "station/none")
        app.launch()

        XCTAssertTrue(app.staticTexts["Not found"].waitForExistence(timeout: 15))
        AppLaunch.attach(app, named: "Station not found", to: self)
    }
}
