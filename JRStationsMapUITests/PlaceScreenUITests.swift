import XCTest

final class PlaceScreenUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testUnknownPlaceSaysItIsNotFoundAndGoesBack() throws {
        let app = AppLaunch.app(route: "place/none")
        app.launch()

        XCTAssertTrue(app.staticTexts["Not found"].waitForExistence(timeout: 15))
        AppLaunch.attach(app, named: "Place not found", to: self)
        app.buttons["screen.back"].tap()
        XCTAssertTrue(app.buttons["home.search"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testKyotoTowerOpensWithItsNearestStation() throws {
        let app = AppLaunch.app(route: "place/Q1201304")
        app.launch()

        XCTAssertTrue(AppLaunch.element(in: app, "place.Q1201304").waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Kyoto Tower"].exists)
        AppLaunch.attach(app, named: "Kyoto Tower", to: self)
        let station = app.buttons["place.station.Q801046"]
        XCTAssertTrue(station.waitForExistence(timeout: 5))
        station.tap()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 10))
    }

    @MainActor
    func testTojiShowsItsPhotoCreditFactsLinksAndMap() throws {
        let app = AppLaunch.app(route: "place/Q1046403")
        app.launch()

        XCTAssertTrue(AppLaunch.element(in: app, "place.Q1046403").waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Tō-ji Temple"].exists)
        XCTAssertTrue(AppLaunch.element(in: app, "place.photos").exists)
        XCTAssertTrue(app.buttons["place.maps"].exists)
        XCTAssertTrue(app.buttons["place.website"].exists)
        XCTAssertTrue(AppLaunch.element(in: app, "place.stats").exists)
        AppLaunch.attach(app, named: "Tō-ji", to: self)
        let list = AppLaunch.openCredits(in: app)
        XCTAssertTrue(AppLaunch.element(in: app, "place.map").exists)
        let photos = AppLaunch.labels(in: list, "credit.photo")
        XCTAssertFalse(photos.isEmpty, "photo credit")
        XCTAssertEqual(Set(photos).count, photos.count, "each photo credited once: \(photos)")
        XCTAssertTrue(photos.allSatisfy { $0.hasPrefix("Photo: ") && $0.contains(" · ") }, "\(photos)")
        XCTAssertTrue(app.buttons["place.station.Q55670097"].exists)
        AppLaunch.attach(app, named: "Tō-ji, stations and map", to: self)
    }

    @MainActor
    func testTojiReadsInJapanese() throws {
        let app = AppLaunch.app(language: "ja", locale: "ja_JP", route: "place/Q1046403")
        app.launch()

        XCTAssertTrue(AppLaunch.element(in: app, "place.Q1046403").waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["東寺"].exists)
        XCTAssertTrue(app.buttons["Googleマップで開く"].exists)
        XCTAssertTrue(app.buttons["公式サイト"].exists)
        AppLaunch.attach(app, named: "東寺", to: self)
    }
}
