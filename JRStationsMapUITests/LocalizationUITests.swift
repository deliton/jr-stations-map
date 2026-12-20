import XCTest

final class LocalizationUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testHomeScreenInJapanese() throws {
        try assertHomeScreen(language: "ja", locale: "ja_JP", title: "JR駅マップ", icon: "電車")
    }

    @MainActor
    func testHomeScreenInEnglish() throws {
        try assertHomeScreen(language: "en", locale: "en_US", title: "JR Stations", icon: "Train")
    }

    @MainActor
    func testUnsupportedLanguageFallsBackToJapanese() throws {
        try assertHomeScreen(language: "fr", locale: "fr_FR", title: "JR駅マップ", icon: "電車")
    }

    @MainActor
    private func assertHomeScreen(language: String, locale: String, title: String, icon: String) throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", locale]
        app.launch()

        let heading = app.staticTexts["home.title"]
        XCTAssertTrue(heading.waitForExistence(timeout: 10))
        XCTAssertEqual(heading.label, title)
        XCTAssertEqual(app.images["home.icon"].label, icon)

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Home screen (\(language))"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
