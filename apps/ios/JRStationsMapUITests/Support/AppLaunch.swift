import XCTest

enum Onboarding {
    case done
    case pending
    case remembered
}

enum AppLaunch {
    static let onboardingKey = "-onboarding.locationChosen"

    @MainActor
    static func app(
        language: String = "en",
        locale: String = "en_US",
        onboarding: Onboarding = .done,
        route: String? = nil
    ) -> XCUIApplication {
        let app = XCUIApplication()
        var arguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", locale, "-skipSplash"]
        switch onboarding {
        case .done: arguments += [onboardingKey, "YES"]
        case .pending: arguments += [onboardingKey, "NO"]
        case .remembered: break
        }
        if let route {
            arguments += ["-route", route]
        }
        app.launchArguments = arguments
        app.resetAuthorizationStatus(for: .location)
        return app
    }

    @MainActor
    static func attach(_ app: XCUIApplication, named name: String, to test: XCTestCase) {
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = name
        screenshot.lifetime = .keepAlways
        test.add(screenshot)
    }

    @MainActor
    static func drag(from start: XCUICoordinate, by offset: CGVector) {
        start.press(
            forDuration: 0.8, thenDragTo: start.withOffset(offset), withVelocity: .slow, thenHoldForDuration: 1)
    }

    @MainActor
    static func answerLocationPrompt(_ answer: String) {
        let choice = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons[answer]
        XCTAssertTrue(choice.waitForExistence(timeout: 15), "no location prompt with \(answer)")
        for _ in 0..<5 where choice.exists {
            choice.tap()
            if choice.waitForNonExistence(timeout: 3) { return }
        }
        XCTAssertFalse(choice.exists, "the location prompt stayed open after \(answer)")
    }

    @MainActor
    static func button(in app: XCUIApplication, containing text: String) -> XCUIElement {
        app.buttons.containing(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    @MainActor
    static func element(in app: XCUIApplication, _ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }

    @MainActor
    static func labels(in element: XCUIElement, _ identifier: String) -> [String] {
        element.descendants(matching: .any).matching(identifier: identifier).allElementsBoundByIndex.map(\.label)
    }

    @MainActor
    static func openCredits(in app: XCUIApplication, scrolling: Bool = true) -> XCUIElement {
        let toggle = app.buttons["screenCredits.toggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5), "credits toggle")
        for _ in 0..<12 where scrolling && !toggle.isHittable {
            app.swipeUp()
        }
        XCTAssertEqual(toggle.value as? String, "Collapsed")
        XCTAssertFalse(element(in: app, "screenCredits.list").exists, "credits start closed")
        toggle.tap()
        XCTAssertEqual(toggle.value as? String, "Expanded")
        let list = element(in: app, "screenCredits.list")
        XCTAssertTrue(list.waitForExistence(timeout: 5), "credit list")
        if scrolling {
            app.swipeUp()
        }
        return list
    }
}
