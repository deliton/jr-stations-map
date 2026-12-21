import XCTest

final class ExploreUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<6 where !(element.exists && element.isHittable) {
            app.swipeUp()
        }
    }

    @MainActor
    func openKyotoExplore() -> XCUIApplication {
        let app = AppLaunch.app(route: "station/Q801046")
        app.launch()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 15))
        app.buttons["Explore"].tap()
        XCTAssertTrue(AppLaunch.element(in: app, "explore").waitForExistence(timeout: 5))
        return app
    }

    @MainActor
    func testKyotoFiltersItsPlacesByCategory() throws {
        let app = openKyotoExplore()
        let tower = app.buttons["placeCard.Q1201304"]
        XCTAssertTrue(tower.waitForExistence(timeout: 5))
        let food = app.buttons["filter.food"]
        reveal(food, in: app)
        food.tap()
        XCTAssertTrue(app.buttons["placeCard.osm:node/5504886325"].waitForExistence(timeout: 5))
        XCTAssertFalse(tower.exists)
        AppLaunch.attach(app, named: "Kyoto food", to: self)

        app.buttons["filter.all"].tap()
        XCTAssertTrue(tower.waitForExistence(timeout: 5))
    }

    @MainActor
    func testTheCreditsAtTheEndNameOpenStreetMap() throws {
        let app = openKyotoExplore()
        let osm = AppLaunch.element(in: app, "credit.openStreetMap")
        for _ in 0..<12 where !(osm.exists && osm.isHittable) {
            app.swipeUp()
        }
        XCTAssertTrue(osm.isHittable, "OpenStreetMap credit")
        XCTAssertTrue(osm.label.contains("OpenStreetMap contributors"), osm.label)
        XCTAssertTrue(AppLaunch.element(in: app, "credit.odbl").exists, "ODbL licence")
        AppLaunch.attach(app, named: "Kyoto explore credits", to: self)
    }

    @MainActor
    func testARideShowsItsStopsAndTheStationToWalkFrom() throws {
        let app = openKyotoExplore()
        let inari = app.buttons["placeCard.Q714828"]
        XCTAssertTrue(inari.waitForExistence(timeout: 5))
        reveal(inari, in: app)
        XCTAssertTrue(inari.label.contains("2 stops"), inari.label)
        XCTAssertTrue(inari.label.contains("4 min walk from Inari Station"), inari.label)
        AppLaunch.attach(app, named: "Kyoto rides", to: self)
    }

    @MainActor
    func testACardOpensItsPlaceAndBackReturnsToExplore() throws {
        let app = openKyotoExplore()
        let tower = app.buttons["placeCard.Q1201304"]
        XCTAssertTrue(tower.waitForExistence(timeout: 5))
        reveal(tower, in: app)
        tower.tap()
        XCTAssertTrue(AppLaunch.element(in: app, "place.Q1201304").waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Kyoto Tower"].exists)
        app.buttons["screen.back"].firstMatch.tap()
        XCTAssertTrue(tower.waitForExistence(timeout: 10))
    }
}
