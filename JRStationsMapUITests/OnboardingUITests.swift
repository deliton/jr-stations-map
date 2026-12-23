import XCTest

final class OnboardingUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testSplashThenBrowsingTheMapIsRemembered() throws {
        let app = AppLaunch.app(onboarding: .pending)
        app.launchArguments.removeAll { $0 == "-skipSplash" }
        app.launchArguments += ["-splashSeconds", "6"]
        app.launch()

        let splash = AppLaunch.element(in: app, "splash")
        XCTAssertTrue(splash.waitForExistence(timeout: 4))
        XCTAssertTrue(splash.label.contains("Japan Station Map"), splash.label)
        AppLaunch.attach(app, named: "Splash", to: self)

        let browse = app.buttons["onboarding.browse"]
        XCTAssertTrue(browse.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["See the stations around you"].exists)
        AppLaunch.attach(app, named: "Location permission", to: self)
        browse.tap()
        XCTAssertTrue(app.buttons["home.search"].waitForExistence(timeout: 10))

        app.terminate()
        let again = AppLaunch.app(onboarding: .remembered)
        again.launch()
        XCTAssertTrue(again.buttons["home.search"].waitForExistence(timeout: 10))
        XCTAssertFalse(again.buttons["onboarding.browse"].exists)
    }

    @MainActor
    func testUsingTheLocationAsksForPermission() throws {
        let app = AppLaunch.app(onboarding: .pending)
        app.launch()

        let use = app.buttons["onboarding.useLocation"]
        XCTAssertTrue(use.waitForExistence(timeout: 10))
        use.tap()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons["Allow While Using App"]
        if allow.waitForExistence(timeout: 5) {
            AppLaunch.attach(app, named: "Location prompt", to: self)
            AppLaunch.answerLocationPrompt("Allow While Using App")
        }
        XCTAssertTrue(app.buttons["home.search"].waitForExistence(timeout: 10))
    }
}
