import XCTest

final class OnboardingUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testWithoutTheLocationTheMapStillOpensAndIsRemembered() throws {
        let app = AppLaunch.app(onboarding: .pending)
        app.launchArguments.removeAll { $0 == "-skipSplash" }
        app.launchArguments += ["-splashSeconds", "6"]
        app.launch()

        let splash = AppLaunch.element(in: app, "splash")
        XCTAssertTrue(splash.waitForExistence(timeout: 4))
        XCTAssertTrue(splash.label.contains("Japan Station Map"), splash.label)
        AppLaunch.attach(app, named: "Splash", to: self)

        let next = app.buttons["onboarding.continue"]
        XCTAssertTrue(next.waitForExistence(timeout: 10))
        XCTAssertEqual(next.label, "Continue")
        XCTAssertEqual(app.buttons.count, 1, "a second button is a way around the location prompt")
        XCTAssertTrue(app.staticTexts["See the stations around you"].exists)
        AppLaunch.attach(app, named: "Location permission", to: self)
        next.tap()
        AppLaunch.answerLocationPrompt("Don’t Allow")
        XCTAssertTrue(app.buttons["home.search"].waitForExistence(timeout: 10))

        app.terminate()
        let again = AppLaunch.app(onboarding: .remembered)
        again.launch()
        XCTAssertTrue(again.buttons["home.search"].waitForExistence(timeout: 10))
        XCTAssertFalse(again.buttons["onboarding.continue"].exists)
    }

    @MainActor
    func testContinuingAsksForTheLocation() throws {
        let app = AppLaunch.app(onboarding: .pending)
        app.launch()

        let next = app.buttons["onboarding.continue"]
        XCTAssertTrue(next.waitForExistence(timeout: 10))
        next.tap()
        AppLaunch.answerLocationPrompt("Allow While Using App")
        XCTAssertTrue(app.buttons["home.search"].waitForExistence(timeout: 10))
    }
}
