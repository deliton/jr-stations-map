import XCTest

final class SearchUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testSearchFindsKyotoAndOpensItsStation() throws {
        let app = AppLaunch.app()
        app.launch()
        let field = openSearch(in: app)
        field.typeText("kyoto")

        let kyoto = AppLaunch.button(in: app, containing: "Kyōto Station")
        XCTAssertTrue(kyoto.waitForExistence(timeout: 10))
        XCTAssertTrue(AppLaunch.button(in: app, containing: "JR Kyoto Line").exists)
        AppLaunch.attach(app, named: "Search results for kyoto", to: self)
        kyoto.tap()

        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 10))
        AppLaunch.attach(app, named: "Station opened from search", to: self)
    }

    @MainActor
    func testNoMatchSaysSoAndRecentSearchesComeBack() throws {
        let app = AppLaunch.app()
        app.launch()
        let field = openSearch(in: app)
        field.typeText("zzqx")
        XCTAssertTrue(AppLaunch.element(in: app, "search.empty").waitForExistence(timeout: 10))
        AppLaunch.attach(app, named: "Search without results", to: self)

        app.buttons["Clear search"].tap()
        field.typeText("nara")
        let line = AppLaunch.button(in: app, containing: "Kyōto → Nara")
        XCTAssertTrue(line.waitForExistence(timeout: 10))
        line.tap()
        XCTAssertTrue(AppLaunch.element(in: app, "line.Q1157044-jr-west").waitForExistence(timeout: 10))

        app.buttons["screen.back"].tap()
        app.buttons["home.search"].tap()
        let recent = AppLaunch.button(in: app, containing: "nara")
        XCTAssertTrue(recent.waitForExistence(timeout: 5))
        AppLaunch.attach(app, named: "Recent searches", to: self)
    }

    @MainActor
    func testRomajiWithoutHyphensFindsPlacesAndLines() throws {
        let app = AppLaunch.app()
        app.launch()
        let field = openSearch(in: app)
        field.typeText("sanyo")
        let line = AppLaunch.button(in: app, containing: "San’yō Main Line")
        XCTAssertTrue(line.waitForExistence(timeout: 10))
        AppLaunch.attach(app, named: "Search results for sanyo", to: self)

        app.buttons["Clear search"].tap()
        field.typeText("toji")
        let temple = AppLaunch.button(in: app, containing: "Tō-ji Temple")
        XCTAssertTrue(temple.waitForExistence(timeout: 10))
        XCTAssertTrue(temple.label.contains("Temple · "))
        AppLaunch.attach(app, named: "Search results for toji", to: self)
        temple.tap()
        XCTAssertTrue(AppLaunch.element(in: app, "place.Q1046403").waitForExistence(timeout: 10))
    }

    @MainActor
    func testAParkIsNotCalledATemple() throws {
        let app = AppLaunch.app()
        app.launch()
        let field = openSearch(in: app)
        field.typeText("yoyogi park")
        let park = AppLaunch.button(in: app, containing: "Yoyogi Park")
        XCTAssertTrue(park.waitForExistence(timeout: 10))
        XCTAssertTrue(park.label.contains("Park · "))
        XCTAssertFalse(park.label.contains("Temple"))
        AppLaunch.attach(app, named: "Search results for a park", to: self)
    }

    @MainActor
    func testStationResultsNameTheirLines() throws {
        let app = AppLaunch.app()
        app.launch()
        let field = openSearch(in: app)
        field.typeText("kyoto")
        let kyoto = AppLaunch.button(in: app, containing: "JR Kyoto Line ·")
        XCTAssertTrue(kyoto.waitForExistence(timeout: 10))
        XCTAssertTrue(kyoto.label.contains("Kyōto Station"))
        AppLaunch.attach(app, named: "Station results with their lines", to: self)
    }

    @MainActor
    private func openSearch(in app: XCUIApplication) -> XCUIElement {
        let bar = app.buttons["home.search"]
        XCTAssertTrue(bar.waitForExistence(timeout: 15))
        bar.tap()
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        return field
    }
}
