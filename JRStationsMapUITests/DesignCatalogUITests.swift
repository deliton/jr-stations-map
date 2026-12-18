import XCTest

final class DesignCatalogUITests: XCTestCase {
    static let sections = [
        "colors", "typography", "metrics", "icons", "controls", "content", "search", "timeline", "map",
    ]

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    private func launchCatalog() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-designCatalog", "-pauseMotion"]
        app.launch()
        XCTAssertTrue(element("designCatalog.title", in: app).waitForExistence(timeout: 10))
        return app
    }

    @MainActor
    private func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    @MainActor
    private func scrollTo(_ target: XCUIElement, in app: XCUIApplication) {
        let scroll = app.scrollViews["designCatalog.scroll"]
        var attempts = 0
        while !target.isHittable && attempts < 30 {
            scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
                .press(
                    forDuration: 0.05,
                    thenDragTo: scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)))
            attempts += 1
        }
        XCTAssertTrue(target.isHittable, "Could not scroll to \(target)")
    }

    @MainActor
    private func bringToTop(_ target: XCUIElement, in app: XCUIApplication) {
        scrollTo(target, in: app)
        let scroll = app.scrollViews["designCatalog.scroll"]
        target.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(
                forDuration: 0.05,
                thenDragTo: scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)))
    }

    @MainActor
    private func capture(_ name: String, of app: XCUIApplication) {
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = name
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    @MainActor
    func testEverySectionIsReachableAndCaptured() throws {
        let app = launchCatalog()
        capture("Design catalog top", of: app)
        for section in Self.sections {
            bringToTop(element("designCatalog.section.\(section)", in: app), in: app)
            capture("Design catalog \(section)", of: app)
        }
    }

    @MainActor
    func testSelectionControlsRespondToTaps() throws {
        let app = launchCatalog()
        let list = app.buttons["List"]
        scrollTo(list, in: app)
        XCTAssertFalse(list.isSelected)
        list.tap()
        XCTAssertTrue(list.isSelected)
        XCTAssertFalse(app.buttons["Map"].isSelected)

        let museums = app.buttons["Museums"]
        XCTAssertFalse(museums.isSelected)
        museums.tap()
        XCTAssertTrue(museums.isSelected)

        let stations = app.buttons["Stations"]
        scrollTo(stations, in: app)
        XCTAssertTrue(stations.isSelected)
        stations.tap()
        XCTAssertFalse(stations.isSelected)
    }

    @MainActor
    func testClearButtonEmptiesTheSearchField() throws {
        let app = launchCatalog()
        let clear = app.buttons["Clear search"]
        scrollTo(clear, in: app)
        clear.tap()
        XCTAssertFalse(app.buttons["Clear search"].exists)
        capture("Search field after clearing", of: app)
    }
}
