import XCTest

final class PlacePhotoUITests: XCTestCase {
    static let count = 5

    override func setUpWithError() throws {
        continueAfterFailure = true
    }

    @MainActor
    func openPlaceWithFivePhotos() -> XCUIApplication {
        let app = AppLaunch.app(route: "place/Q11592098")
        app.launchArguments.append("-drawnPhotos")
        app.launch()
        XCTAssertTrue(thumb(Self.count - 1, in: app).waitForExistence(timeout: 15), "five thumbnails")
        Thread.sleep(forTimeInterval: 2)
        return app
    }

    @MainActor
    func thumb(_ index: Int, in app: XCUIApplication) -> XCUIElement {
        app.buttons["place.photo.\(index)"]
    }

    @MainActor
    func wait(_ message: String, until condition: () -> Bool) {
        let deadline = Date(timeIntervalSinceNow: 5)
        while !condition(), Date() < deadline {
            Thread.sleep(forTimeInterval: 0.2)
        }
        XCTAssertTrue(condition(), message)
    }

    @MainActor
    func testFivePhotosKeepThePageInsideTheScreenAndTheBackButtonInReach() throws {
        let app = openPlaceWithFivePhotos()
        let screen = app.windows.firstMatch.frame
        let back = app.buttons["screen.back"]
        let photo = AppLaunch.element(in: app, "place.photos").frame
        AppLaunch.attach(app, named: "Five photos", to: self)

        XCTAssertGreaterThanOrEqual(back.frame.minX, screen.minX, "back button \(back.frame)")
        XCTAssertEqual(photo.width, screen.width, accuracy: 1, "big photo \(photo)")
        XCTAssertEqual(photo.height, screen.width * 3 / 4, accuracy: 1, "big photo \(photo)")
        back.tap()
        XCTAssertTrue(app.buttons["home.search"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testThumbnailsShareOneSizeAndEachSelectsItsOwnPhoto() throws {
        let app = openPlaceWithFivePhotos()
        let sizes = (0..<Self.count).map { thumb($0, in: app).frame.size }

        for size in sizes {
            XCTAssertEqual(size.width, 82, accuracy: 5, "\(sizes)")
            XCTAssertEqual(size.height, 61.5, accuracy: 5, "\(sizes)")
        }
        for index in 0..<Self.count {
            thumb(index, in: app).tap()
            wait("photo \(index) selected") { thumb(index, in: app).isSelected }
        }
        AppLaunch.attach(app, named: "Last photo selected", to: self)
    }

    @MainActor
    func testTheThumbnailRowFollowsTheBigPhotoAndScrollsSideways() throws {
        let app = openPlaceWithFivePhotos()
        let screen = app.windows.firstMatch.frame
        let first = thumb(0, in: app)
        let last = thumb(Self.count - 1, in: app)
        XCTAssertGreaterThan(last.frame.maxX, screen.maxX, "the last thumbnail starts past the edge")

        for index in 1..<Self.count {
            AppLaunch.element(in: app, "place.photos").swipeLeft()
            wait("photo \(index) selected") { thumb(index, in: app).isSelected }
        }
        wait("the last thumbnail is in view") { last.frame.maxX <= screen.maxX && last.frame.minX >= screen.minX }
        XCTAssertLessThan(first.frame.minX, screen.minX, "the first thumbnail scrolled out")
        AppLaunch.attach(app, named: "Row at the last photo", to: self)

        let row = thumb(2, in: app).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        row.press(forDuration: 0.05, thenDragTo: row.withOffset(CGVector(dx: 200, dy: 0)))
        wait("the first thumbnail is back") { first.frame.minX >= screen.minX }
        XCTAssertTrue(last.isSelected, "scrolling the row keeps the photo")
    }
}
