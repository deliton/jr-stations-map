import XCTest

final class StationStepperUITests: XCTestCase {
    static let kyoto = "Q801046"
    static let nishioji = "Q1071821"
    static let katsuragawa = "Q1071814"
    static let kyotoLine = "Q1195820-jr-west"
    static let yamanote = "Q693036-jr-east"

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    private func openLine(
        _ line: String, at station: String, language: String = "en", extra: [String] = []
    ) -> XCUIApplication {
        let locale = language == "en" ? "en_US" : "ja_JP"
        let app = AppLaunch.app(language: language, locale: locale, route: "station/\(station)")
        app.launchArguments += extra
        app.launch()
        XCTAssertTrue(AppLaunch.element(in: app, "station.\(station)").waitForExistence(timeout: 15))
        let toggle = app.buttons["station.line.\(line).toggle"]
        bring(toggle, intoViewOf: app)
        toggle.tap()
        bring(position(of: line, in: app), intoViewOf: app)
        return app
    }

    @MainActor
    private func bring(_ element: XCUIElement, intoViewOf app: XCUIApplication) {
        let bottom = app.frame.height * 0.8
        for _ in 0..<12 where !(element.exists && element.isHittable && element.frame.maxY < bottom) {
            let middle = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
            middle.press(
                forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.42)),
                withVelocity: .slow, thenHoldForDuration: 0.2
            )
        }
        XCTAssertTrue(element.isHittable)
    }

    @MainActor
    private func position(of line: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts["station.line.\(line).position"].firstMatch
    }

    @MainActor
    private func arrow(_ name: String, of line: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons["station.line.\(line).\(name)"].firstMatch
    }

    @MainActor
    private func assertDotReaches(stop: Int, of line: String, in app: XCUIApplication) {
        let label = position(of: line, in: app)
        let arrived = NSPredicate(format: "label BEGINSWITH %@", "Stop \(stop) of")
        let arrival = XCTNSPredicateExpectation(predicate: arrived, object: label)
        XCTAssertEqual(XCTWaiter.wait(for: [arrival], timeout: 5), .completed, label.label)
    }

    @MainActor
    private func tapDot(_ station: String, in app: XCUIApplication) {
        let stop = app.buttons["station.stop.\(station)"].firstMatch
        XCTAssertTrue(stop.waitForExistence(timeout: 5))
        let dot = stop.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0))
        dot.withOffset(CGVector(dx: 0, dy: 22)).tap()
    }

    @MainActor
    private func assertStripStays(
        on line: String, in app: XCUIApplication, whileGoingTo station: String, tapping: () -> Void
    ) {
        let next = arrow("next", of: line, in: app)
        let before = next.frame
        tapping()
        let screen = AppLaunch.element(in: app, "station.\(station)")
        var heights: [CGFloat] = []
        for _ in 0..<40 where !screen.exists {
            if next.exists {
                heights.append(next.frame.minY)
            }
        }
        XCTAssertTrue(screen.waitForExistence(timeout: 10))
        heights.append(next.frame.minY)
        for height in heights {
            XCTAssertEqual(height, before.minY, accuracy: 1, "strip heights on screen: \(heights)")
        }
        XCTAssertEqual(next.frame.minX, before.minX, accuracy: 1)
    }

    @MainActor
    func testAnEmptyDotOpensItsStationAndTheStripStaysInPlace() throws {
        let app = openLine(Self.kyotoLine, at: Self.kyoto)
        XCTAssertTrue(app.staticTexts["Start of line"].exists)
        XCTAssertTrue(position(of: Self.kyotoLine, in: app).label.hasPrefix("Stop 1 of"))
        AppLaunch.attach(app, named: "Kyoto before", to: self)

        assertStripStays(on: Self.kyotoLine, in: app, whileGoingTo: Self.nishioji) {
            tapDot(Self.nishioji, in: app)
        }
        XCTAssertTrue(position(of: Self.kyotoLine, in: app).label.hasPrefix("Stop 2 of"))
        XCTAssertTrue(app.buttons["station.stop.\(Self.nishioji)"].isSelected)
        XCTAssertTrue(app.staticTexts["Nishiōji Station"].exists)
        XCTAssertFalse(AppLaunch.element(in: app, "station.\(Self.kyoto)").exists)
        AppLaunch.attach(app, named: "Nishioji after", to: self)

        assertStripStays(on: Self.kyotoLine, in: app, whileGoingTo: Self.kyoto) {
            tapDot(Self.kyoto, in: app)
        }
        XCTAssertTrue(app.buttons["station.line.Q1157044-jr-west.toggle"].exists)

        app.buttons["screen.back"].firstMatch.tap()
        XCTAssertTrue(app.buttons["home.search"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testArrowsMoveTheDotButOnlyAnEmptyDotLeavesTheStation() throws {
        let app = openLine(Self.kyotoLine, at: Self.kyoto)
        let next = arrow("next", of: Self.kyotoLine, in: app)
        XCTAssertFalse(arrow("previous", of: Self.kyotoLine, in: app).isEnabled)
        for _ in 0..<7 {
            next.tap()
        }
        assertDotReaches(stop: 8, of: Self.kyotoLine, in: app)
        for _ in 0..<6 {
            arrow("previous", of: Self.kyotoLine, in: app).tap()
        }
        assertDotReaches(stop: 2, of: Self.kyotoLine, in: app)
        XCTAssertTrue(AppLaunch.element(in: app, "station.\(Self.kyoto)").exists)

        tapDot(Self.nishioji, in: app)
        XCTAssertFalse(AppLaunch.element(in: app, "station.\(Self.nishioji)").waitForExistence(timeout: 2))
        XCTAssertTrue(AppLaunch.element(in: app, "station.\(Self.kyoto)").exists)

        assertStripStays(on: Self.kyotoLine, in: app, whileGoingTo: Self.katsuragawa) {
            tapDot(Self.katsuragawa, in: app)
        }
        XCTAssertTrue(position(of: Self.kyotoLine, in: app).label.hasPrefix("Stop 3 of"))
    }

    @MainActor
    private func openPage(of line: String, andComeBackIn app: XCUIApplication) {
        let page = app.buttons["station.line.\(line).page"].firstMatch
        bring(page, intoViewOf: app)
        page.tap()
        XCTAssertTrue(AppLaunch.element(in: app, "line.\(line)").waitForExistence(timeout: 10))
        XCTAssertTrue(AppLaunch.element(in: app, "line.trace").waitForExistence(timeout: 10))
        AppLaunch.attach(app, named: "Line page from the station", to: self)
        app.buttons["screen.back"].firstMatch.tap()
        XCTAssertTrue(position(of: line, in: app).waitForExistence(timeout: 10))
        XCTAssertFalse(AppLaunch.element(in: app, "line.\(line)").exists)
    }

    @MainActor
    func testALineOpensItsPageAndBackKeepsTheStationAndTheLineOpen() throws {
        let app = openLine(Self.kyotoLine, at: Self.kyoto)
        let page = app.buttons["station.line.\(Self.kyotoLine).page"].firstMatch
        XCTAssertEqual(page.label, "See all stations and map, JR Kyoto Line")
        AppLaunch.attach(app, named: "Line page button", to: self)
        arrow("next", of: Self.kyotoLine, in: app).tap()
        assertDotReaches(stop: 2, of: Self.kyotoLine, in: app)

        openPage(of: Self.kyotoLine, andComeBackIn: app)
        XCTAssertTrue(AppLaunch.element(in: app, "station.\(Self.kyoto)").exists)
        XCTAssertTrue(position(of: Self.kyotoLine, in: app).label.hasPrefix("Stop 2 of"))

        tapDot(Self.katsuragawa, in: app)
        XCTAssertTrue(AppLaunch.element(in: app, "station.\(Self.katsuragawa)").waitForExistence(timeout: 10))
        openPage(of: Self.kyotoLine, andComeBackIn: app)
        XCTAssertTrue(AppLaunch.element(in: app, "station.\(Self.katsuragawa)").exists)
        XCTAssertTrue(position(of: Self.kyotoLine, in: app).label.hasPrefix("Stop 3 of"))
    }

    @MainActor
    func testADoubleTapOnADotMovesOneStation() throws {
        let app = openLine(Self.kyotoLine, at: Self.kyoto)
        let stop = app.buttons["station.stop.\(Self.nishioji)"]
        stop.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0)).withOffset(CGVector(dx: 0, dy: 22)).doubleTap()
        XCTAssertTrue(AppLaunch.element(in: app, "station.\(Self.nishioji)").waitForExistence(timeout: 10))
        XCTAssertFalse(AppLaunch.element(in: app, "station.\(Self.katsuragawa)").waitForExistence(timeout: 2))
        XCTAssertTrue(position(of: Self.kyotoLine, in: app).label.hasPrefix("Stop 2 of"))
    }

    @MainActor
    func testTheYamanoteLineGoesAroundAndStaysOpenWithAnotherLine() throws {
        let app = openLine(Self.yamanote, at: "Q801655")
        let other = "Q1197028-jr-east"
        app.buttons["station.line.\(other).toggle"].tap()
        XCTAssertTrue(position(of: other, in: app).waitForExistence(timeout: 5))
        bring(position(of: Self.yamanote, in: app), intoViewOf: app)
        assertStripStays(on: Self.yamanote, in: app, whileGoingTo: "Q283196") {
            app.buttons.matching(identifier: "station.stop.Q283196").allElementsBoundByIndex.last?.tap()
        }
        XCTAssertTrue(position(of: Self.yamanote, in: app).label.hasPrefix("Stop 1 of 30"))
        XCTAssertTrue(position(of: other, in: app).exists)
        AppLaunch.attach(app, named: "Tokyo with two lines open", to: self)
    }

    @MainActor
    func testTheStripStaysInJapaneseWithLargeText() throws {
        let app = openLine(
            Self.kyotoLine, at: Self.kyoto, language: "ja",
            extra: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        )
        assertStripStays(on: Self.kyotoLine, in: app, whileGoingTo: Self.nishioji) {
            tapDot(Self.nishioji, in: app)
        }
        XCTAssertTrue(app.staticTexts["西大路駅"].exists)
        AppLaunch.attach(app, named: "Nishioji in Japanese with large text", to: self)
    }
}
