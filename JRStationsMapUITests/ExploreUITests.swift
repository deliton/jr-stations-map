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
        openExplore(of: "Q801046")
    }

    @MainActor
    func openExplore(of station: String) -> XCUIApplication {
        let app = AppLaunch.app(route: "station/\(station)")
        app.launch()
        XCTAssertTrue(AppLaunch.element(in: app, "station.\(station)").waitForExistence(timeout: 15))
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
    func testExploreOpensOnAMapOfTheStationWithItsPlaces() throws {
        let app = openKyotoExplore()
        let map = AppLaunch.element(in: app, "explore.map")
        XCTAssertTrue(map.waitForExistence(timeout: 5))
        XCTAssertEqual(map.label, "Map of Kyōto Station")
        XCTAssertTrue((map.value as? String)?.contains("Higashi Hongan-ji") == true, "\(map.value ?? "")")
        XCTAssertTrue(app.staticTexts["Things to do"].exists)
        AppLaunch.attach(app, named: "Kyoto explore map", to: self)
        let before = app.buttons["station.openMap"].frame.minY
        map.swipeUp()
        XCTAssertLessThan(app.buttons["station.openMap"].frame.minY, before, "the page scrolls from the map")
    }

    @MainActor
    func testTheCreditsAtTheEndNameOpenStreetMap() throws {
        let app = openKyotoExplore()
        let list = AppLaunch.openCredits(in: app)
        let osm = AppLaunch.labels(in: list, "credit.openStreetMap")
        XCTAssertEqual(osm.count, 1, "\(osm)")
        XCTAssertTrue(osm.first?.contains("© OpenStreetMap contributors") == true, "\(osm)")
        XCTAssertTrue(osm.first?.contains("ODbL") == true, "\(osm)")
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
    func testAStationWithOutingsFiltersThemAsLeisure() throws {
        let app = openExplore(of: "Q899411")
        let roadside = app.buttons["placeCard.Q126123721"]
        XCTAssertTrue(roadside.waitForExistence(timeout: 5))
        XCTAssertFalse(AppLaunch.element(in: app, "explore.empty").exists)
        let leisure = app.buttons["filter.leisure"]
        reveal(leisure, in: app)
        leisure.tap()
        let onsen = app.buttons["placeCard.Q11528535"]
        XCTAssertTrue(onsen.waitForExistence(timeout: 5))
        XCTAssertTrue(onsen.label.contains("Onsen"), onsen.label)
        XCTAssertTrue(roadside.waitForNonExistence(timeout: 5))
        AppLaunch.attach(app, named: "Matsuzaki leisure", to: self)
    }

    @MainActor
    func testAStationWithNothingCloseSaysHowFarItsPlacesAre() throws {
        let app = openExplore(of: "Q7402725")
        let castle = app.buttons["placeCard.Q11584366"]
        XCTAssertTrue(castle.waitForExistence(timeout: 5))
        XCTAssertTrue(castle.label.contains("41 min"), castle.label)
        let beach = app.buttons["placeCard.Q120634798"]
        reveal(beach, in: app)
        XCTAssertTrue(beach.label.contains("1 stop"), beach.label)
        XCTAssertTrue(beach.label.contains("5 min walk from Mizushiri Station"), beach.label)
        AppLaunch.attach(app, named: "Saka far walk and next stop", to: self)
    }

    @MainActor
    func testAnIslandIsAFerryAwayAndNotAWalk() throws {
        let app = openExplore(of: "Q875417")
        let shrine = app.buttons["placeCard.Q191763"]
        XCTAssertTrue(shrine.waitForExistence(timeout: 5))
        reveal(shrine, in: app)
        XCTAssertTrue(shrine.label.contains("10 min by ferry"), shrine.label)
        AppLaunch.attach(app, named: "Miyajimaguchi by ferry", to: self)
        shrine.tap()
        XCTAssertTrue(AppLaunch.element(in: app, "place.Q191763").waitForExistence(timeout: 10))
        let station = app.buttons["place.station.Q875417"]
        reveal(station, in: app)
        XCTAssertTrue(station.label.contains("10 min by ferry"), station.label)
    }

    @MainActor
    func testAStationWithNothingInReachSaysSo() throws {
        let app = openExplore(of: "Q7813757")
        XCTAssertTrue(AppLaunch.element(in: app, "explore.empty").waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["filter.all"].exists)
        AppLaunch.attach(app, named: "Station without places", to: self)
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
