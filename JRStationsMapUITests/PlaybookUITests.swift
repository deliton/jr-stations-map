import XCTest

final class PlaybookUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testPlaybookListsComponentPreviews() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-playbook"]
        app.launch()

        XCTAssertTrue(app.navigationBars["Components"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Button · Primary and secondary"].waitForExistence(timeout: 10))

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Component playbook"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
