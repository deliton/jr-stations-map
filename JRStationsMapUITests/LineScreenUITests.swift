import XCTest

final class LineScreenUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testNaraLineListsItsStationsAndOpensOne() throws {
        let app = AppLaunch.app(route: "line/Q1157044-jr-west")
        app.launch()

        XCTAssertTrue(AppLaunch.element(in: app, "line.Q1157044-jr-west").waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["Kyōto → Nara"].exists)
        XCTAssertTrue(AppLaunch.element(in: app, "line.trace").exists)
        let kyoto = app.buttons["line.stop.Q801046"]
        XCTAssertTrue(kyoto.label.contains("D01"))
        AppLaunch.attach(app, named: "Nara Line", to: self)
        let list = AppLaunch.openCredits(in: app)
        let shapes = AppLaunch.labels(in: list, "credit.lineShapes")
        XCTAssertEqual(shapes.count, 1, "\(shapes)")
        XCTAssertTrue(shapes.first?.contains("国土数値情報") == true, "\(shapes)")
        AppLaunch.attach(app, named: "Nara Line credits", to: self)
        for _ in 0..<12 where !kyoto.isHittable {
            app.swipeDown()
        }

        kyoto.tap()
        XCTAssertTrue(AppLaunch.element(in: app, "station.Q801046").waitForExistence(timeout: 10))
    }

    @MainActor
    func testPopularLineLeadsToItsOfficialLineAndBack() throws {
        let app = AppLaunch.app(route: "line/Q1195820-jr-west")
        app.launch()

        XCTAssertTrue(AppLaunch.element(in: app, "line.Q1195820-jr-west").waitForExistence(timeout: 15))
        let section = app.buttons["line.section.1"]
        XCTAssertTrue(section.waitForExistence(timeout: 5))
        XCTAssertTrue(section.label.contains("Tōkaidō Main Line"))
        AppLaunch.attach(app, named: "JR Kyoto Line", to: self)
        section.tap()

        XCTAssertTrue(AppLaunch.element(in: app, "line.Q1190152-jr-west").waitForExistence(timeout: 10))
        let stretch = app.buttons["line.stretch.Q1195820-jr-west"]
        XCTAssertTrue(stretch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["line.stretch.Q804135-jr-west"].exists)
        AppLaunch.attach(app, named: "Tōkaidō Main Line with its popular names", to: self)
        stretch.tap()

        XCTAssertTrue(app.buttons["line.section.1"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testBranchStationsHaveTheirOwnSection() throws {
        let app = AppLaunch.app(route: "line/Q1056202-jr-east")
        app.launch()

        XCTAssertTrue(AppLaunch.element(in: app, "line.Q1056202-jr-east").waitForExistence(timeout: 15))
        XCTAssertTrue(AppLaunch.element(in: app, "line.group.title.main").waitForExistence(timeout: 5))
        let branch = AppLaunch.element(in: app, "line.group.title.Q6357196")
        XCTAssertTrue(branch.waitForExistence(timeout: 5))
        XCTAssertTrue(branch.label.localizedCaseInsensitiveContains("Kami-Sugaya"))
        AppLaunch.attach(app, named: "Suigun Line branch", to: self)
    }
}
