import XCTest

final class CreditsUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testCreditsOpenFromTheMapAndListTheSources() throws {
        let app = AppLaunch.app()
        app.launch()

        let credits = app.buttons["home.credits"]
        XCTAssertTrue(credits.waitForExistence(timeout: 15))
        credits.tap()
        XCTAssertTrue(AppLaunch.element(in: app, "credits").waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Line shapes"].exists)
        for page in ["Privacy policy": "about.privacy", "Support": "about.support"] {
            let link = AppLaunch.element(in: app, page.value)
            XCTAssertTrue(link.isHittable, page.value)
            XCTAssertEqual(link.label, page.key)
        }
        XCTAssertTrue(app.staticTexts["about.unofficial"].exists)
        AppLaunch.attach(app, named: "Credits", to: self)

        app.buttons["screen.back"].tap()
        XCTAssertTrue(app.buttons["home.search"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testTheSourcesAreInJapaneseOnAJapanesePhone() throws {
        let app = AppLaunch.app(language: "ja", locale: "ja_JP")
        app.launch()

        let credits = app.buttons["home.credits"]
        XCTAssertTrue(credits.waitForExistence(timeout: 15))
        credits.tap()
        XCTAssertTrue(app.staticTexts["路線の形"].waitForExistence(timeout: 10))
        for source in ["駅のデータ", "写真", "駅と町の文章", "都道府県と市区町村"] {
            XCTAssertTrue(app.staticTexts[source].exists, source)
        }
        AppLaunch.attach(app, named: "Credits in Japanese", to: self)
    }
}
