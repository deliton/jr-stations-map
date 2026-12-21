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
        let line = AppLaunch.button(in: app, containing: "Nara Line")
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
