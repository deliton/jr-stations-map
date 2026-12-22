import XCTest

final class LocalizationUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testHomeMapInJapanese() throws {
        try assertHomeMap(language: "ja", locale: "ja_JP", status: "JRの駅 [0-9]+件(中[0-9]+件)?", station: "京都駅")
    }

    @MainActor
    func testHomeMapInEnglish() throws {
        try assertHomeMap(
            language: "en", locale: "en_US", status: "([0-9]+ of )?[0-9]+ JR stations", station: "Kyōto Station")
    }

    @MainActor
    func testUnsupportedLanguageFallsBackToEnglish() throws {
        try assertHomeMap(
            language: "fr", locale: "fr_FR", status: "([0-9]+ of )?[0-9]+ JR stations", station: "Kyōto Station")
    }

    @MainActor
    private func assertHomeMap(language: String, locale: String, status: String, station: String) throws {
        let app = AppLaunch.app(language: language, locale: locale)
        app.launch()

        let line = app.staticTexts["map.status"]
        XCTAssertTrue(line.waitForExistence(timeout: 15))
        let loaded = expectation(for: NSPredicate(format: "label MATCHES %@", status), evaluatedWith: line)
        XCTAssertEqual(XCTWaiter().wait(for: [loaded], timeout: 20), .completed, line.label)

        let named = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'map.station.' AND label == %@", station))
        XCTAssertTrue(named.firstMatch.waitForExistence(timeout: 10), "no station labelled \(station)")

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Home map (\(language))"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
