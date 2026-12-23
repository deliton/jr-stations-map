import XCTest

final class ShinkansenMapUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testKyotoSaysTheShinkansenStopsThereAndItsLineMoves() throws {
        let app = AppLaunch.app()
        app.launch()
        XCTAssertTrue(app.staticTexts["map.sheet.name"].waitForExistence(timeout: 30))
        let kyoto = app.buttons["map.station.Q801046"]
        XCTAssertTrue(kyoto.waitForExistence(timeout: 15))
        XCTAssertTrue(kyoto.isSelected)
        XCTAssertEqual(kyoto.value as? String, "Shinkansen stop")
        let other = app.buttons[try MapStations.other(in: app)]
        XCTAssertNotEqual(other.value as? String, "Shinkansen stop")

        RunLoop.current.run(until: Date(timeIntervalSinceNow: 3))
        let line = CGRect(
            x: kyoto.frame.maxX + 40, y: kyoto.frame.midY - 40,
            width: app.frame.maxX - kyoto.frame.maxX - 40, height: 160
        )
        XCTAssertLessThan(line.maxY, app.staticTexts["map.sheet.name"].frame.minY)
        let film = (0..<6).map { _ in app.screenshot().image }
        AppLaunch.attach(app, named: "Shinkansen at Kyoto", to: self)
        let frames = try film.map { try XCTUnwrap(Self.bytes(of: $0, in: line, width: app.frame.width)) }
        let changes = zip(frames, frames.dropFirst()).map { before, after in
            zip(before, after).filter { abs(Int($0) - Int($1)) > 24 }.count
        }
        XCTAssertGreaterThan(changes.max() ?? 0, 200, "nothing moves in \(line) beside \(kyoto.frame): \(changes)")
    }

    @MainActor
    private static func bytes(of image: UIImage, in area: CGRect, width: CGFloat) -> [UInt8]? {
        guard let whole = image.cgImage else { return nil }
        let scale = CGFloat(whole.width) / width
        let pixels = area.applying(CGAffineTransform(scaleX: scale, y: scale))
        return whole.cropping(to: pixels).flatMap { HomeScreenUITests.rgba(UIImage(cgImage: $0)) }
    }
}
