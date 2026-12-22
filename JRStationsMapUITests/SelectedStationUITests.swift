import XCTest

final class SelectedStationUITests: XCTestCase {
    static let kyoto = "map.station.Q801046"

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testTheTappedStationTakesTheLargePinAndTheMapStaysStill() throws {
        let app = launch()
        let kyoto = app.buttons[Self.kyoto]
        XCTAssertTrue(kyoto.isSelected)
        XCTAssertGreaterThan(kyoto.frame.width, 50)
        AppLaunch.attach(app, named: "Kyoto selected", to: self)

        let other = try otherStation(in: app)
        let id = other.identifier
        let name = other.label
        XCTAssertLessThan(other.frame.width, 50)
        let before = kyoto.frame
        other.tap()

        let sheet = expectation(
            for: NSPredicate(format: "label == %@", name), evaluatedWith: app.staticTexts["map.sheet.name"])
        XCTAssertEqual(XCTWaiter().wait(for: [sheet], timeout: 10), .completed, name)
        XCTAssertTrue(app.buttons[id].isSelected)
        XCTAssertGreaterThan(app.buttons[id].frame.width, 50)
        XCTAssertFalse(kyoto.isSelected)
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 2))
        XCTAssertEqual(kyoto.frame.midX, before.midX, accuracy: 2, "the map moved sideways")
        XCTAssertEqual(kyoto.frame.midY, before.midY, accuracy: 2, "the map moved up or down")
        AppLaunch.attach(app, named: "Another station selected", to: self)
    }

    @MainActor
    func testWhatsNearbyOpensTheExploreSection() throws {
        let app = launch()
        XCTAssertTrue(AppLaunch.element(in: app, "map.sheet.lines").exists)
        app.buttons["map.sheet.nearby"].tap()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["Explore"].isSelected)
        XCTAssertTrue(AppLaunch.element(in: app, "explore").exists)
        AppLaunch.attach(app, named: "What's nearby", to: self)
        app.buttons["screen.back"].tap()
        XCTAssertTrue(app.staticTexts["map.sheet.name"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testTheSheetReachesTheBottomOfTheScreen() throws {
        let app = launch()
        let image = try XCTUnwrap(app.screenshot().image.cgImage)
        let strip = CGRect(x: 0, y: image.height - 6, width: image.width, height: 3)
        let row = try XCTUnwrap(image.cropping(to: strip))
        let size = CGSize(width: 64, height: 1)
        let pixels = UIGraphicsImageRenderer(size: size).image { _ in
            UIImage(cgImage: row).draw(in: CGRect(origin: .zero, size: size))
        }
        let blank = UIGraphicsImageRenderer(size: size).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
        XCTAssertEqual(pixels.pngData(), blank.pngData(), "something other than the sheet shows at the bottom")
    }

    @MainActor
    private func launch() -> XCUIApplication {
        let app = AppLaunch.app()
        app.launch()
        XCTAssertTrue(app.staticTexts["map.sheet.name"].waitForExistence(timeout: 30))
        XCTAssertTrue(app.buttons[Self.kyoto].waitForExistence(timeout: 15))
        return app
    }

    @MainActor
    private func otherStation(in app: XCUIApplication) throws -> XCUIElement {
        let floor = AppLaunch.element(in: app, "map.sheet").frame.minY - 60
        let ceiling = app.staticTexts["map.status"].frame.maxY + 20
        let stations = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'map.station.'"))
            .allElementsBoundByIndex
        let frames = stations.map(\.frame)
        let found = zip(stations, frames).first { station, frame in
            let centre = CGPoint(x: frame.midX, y: frame.midY)
            return frame.minY > ceiling && frame.maxY < floor && frames.filter { $0.contains(centre) }.count == 1
                && station.isHittable && !station.isSelected
        }?.0
        return try XCTUnwrap(found)
    }
}
