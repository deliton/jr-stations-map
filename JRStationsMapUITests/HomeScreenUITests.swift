import XCTest

final class HomeScreenUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testHomeScreenShowsTitleAndIcon() throws {
        let app = XCUIApplication()
        app.launch()

        let title = app.staticTexts["home.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        XCTAssertEqual(title.label, "JR Stations")
        XCTAssertTrue(app.images["home.icon"].exists)

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Home screen"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
