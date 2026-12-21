import XCTest

final class LineScreenUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testNaraLineListsItsStationsAndOpensOne() throws {
        let app = AppLaunch.app(route: "line/Q1157044-jr-west")
        app.launch()

        XCTAssertTrue(AppLaunch.element(in: app, "line.Q1157044-jr-west").waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Kyōto → Nara"].exists)
        AppLaunch.attach(app, named: "Nara Line", to: self)

        app.buttons["line.stop.Q801046"].tap()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 10))
    }
}
