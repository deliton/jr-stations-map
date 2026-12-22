import CoreLocation
import XCTest

final class UserLocationDotUITests: XCTestCase {
    static let twoPulses: TimeInterval = 4.8

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testTheDotStaysStillWhileTheHaloPulses() throws {
        let app = openAtSea()
        let station = app.buttons["map.station.Q1038106"]
        XCTAssertTrue(station.waitForExistence(timeout: 15))
        let marker = AppLaunch.element(in: app, "map.user")
        XCTAssertTrue(marker.waitForExistence(timeout: 15))
        waitUntilStill(station)

        let mapBefore = CGPoint(x: station.frame.midX, y: station.frame.midY)
        let film = try record(app, around: marker.frame, for: Self.twoPulses + 0.6)
        let mapAfter = CGPoint(x: station.frame.midX, y: station.frame.midY)
        AppLaunch.attach(app, named: "Position marker at sea", to: self)

        let dots = film.compactMap(\.dot)
        let halos = MarkerFrame.halos(in: film)
        let summary = "\(film.count) frames, dot \(dots), halo \(halos)"
        print("DOT LOG \(summary)")
        XCTAssertLessThan(Self.spread([mapBefore, mapAfter]), 1, "the map moved during the recording")
        XCTAssertEqual(dots.count, film.count, "the dot was missing from a frame: \(summary)")
        XCTAssertLessThan(Self.spread(dots), 1, "the dot moved: \(summary)")

        let strengths = halos.map(\.strength)
        let change = (strengths.max() ?? 0) - (strengths.min() ?? 0)
        XCTAssertGreaterThan(change, 2, "the halo did not pulse: \(summary)")
        let visible = halos.filter { $0.strength > 2 }.map(\.offset)
        XCTAssertFalse(visible.isEmpty, summary)
        XCTAssertLessThan(visible.map { hypot($0.x, $0.y) }.max() ?? 0, 2, "the halo left the dot: \(summary)")
    }

    @MainActor
    private func openAtSea() -> XCUIApplication {
        XCUIDevice.shared.location = XCUILocation(location: CLLocation(latitude: 34.633, longitude: 135.113))
        let app = AppLaunch.app()
        app.launch()
        let locate = app.buttons["map.locate"]
        XCTAssertTrue(locate.waitForExistence(timeout: 20))
        locate.tap()
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow While Using App"]
        XCTAssertTrue(allow.waitForExistence(timeout: 15))
        allow.tap()
        return app
    }

    @MainActor
    private func waitUntilStill(_ element: XCUIElement) {
        var last = CGRect.null
        for _ in 0..<15 {
            let now = element.frame
            if now == last { return }
            last = now
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 1))
        }
        XCTFail("the map never came to rest")
    }

    @MainActor
    private func record(
        _ app: XCUIApplication, around marker: CGRect, for seconds: TimeInterval
    ) throws -> [MarkerFrame] {
        let area = MarkerFrame.area(around: marker)
        let width = app.frame.width
        var shots: [UIImage] = []
        let end = Date(timeIntervalSinceNow: seconds)
        while Date.now < end || shots.count < 10 {
            shots.append(app.screenshot().image)
            RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.2))
        }
        return try shots.map { try XCTUnwrap(MarkerFrame(screen: $0, width: width, area: area)) }
    }

    private static func spread(_ points: [CGPoint]) -> CGFloat {
        let across = points.map(\.x)
        let down = points.map(\.y)
        return max(
            (across.max() ?? 0) - (across.min() ?? 0),
            (down.max() ?? 0) - (down.min() ?? 0)
        )
    }
}

struct MarkerFrame {
    struct Halo {
        let strength: Double
        let offset: CGPoint
    }

    static let reach: CGFloat = 52
    static let dotRadius: CGFloat = 17
    static let side = Int(reach * 2)

    let dot: CGPoint?
    let reds: [Double]

    static func area(around marker: CGRect) -> CGRect {
        CGRect(
            x: marker.midX.rounded() - reach, y: marker.midY.rounded() - reach, width: reach * 2, height: reach * 2
        )
    }

    init?(screen: UIImage, width: CGFloat, area: CGRect) {
        guard let whole = screen.cgImage else { return nil }
        let scale = CGFloat(whole.width) / width
        let pixels = area.applying(CGAffineTransform(scaleX: scale, y: scale)).integral
        guard let crop = whole.cropping(to: pixels),
            crop.width == Int(pixels.width), crop.height == Int(pixels.height),
            let bytes = HomeScreenUITests.rgba(UIImage(cgImage: crop))
        else { return nil }
        dot = Self.centre(of: bytes, width: crop.width, scale: scale)
        reds = (0..<Self.side * Self.side).map { index in
            let column = Int((CGFloat(index % Self.side) + 0.5) * scale)
            let row = Int((CGFloat(index / Self.side) + 0.5) * scale)
            return Double(bytes[(row * crop.width + column) * 4])
        }
    }

    static func halos(in film: [Self]) -> [Halo] {
        guard let first = film.first else { return [] }
        let ground = first.reds.indices.map { index in film.map { $0.reds[index] }.max() ?? 0 }
        return film.compactMap { $0.halo(over: ground) }
    }

    private func halo(over ground: [Double]) -> Halo? {
        guard let dot else { return nil }
        var total = 0.0
        var points = 0.0
        var sum = CGPoint.zero
        for index in reds.indices {
            let across = CGFloat(index % Self.side) + 0.5 - dot.x
            let down = CGFloat(index / Self.side) + 0.5 - dot.y
            let distance = hypot(across, down)
            guard distance > Self.dotRadius, distance < Self.reach - 8 else { continue }
            let tint = ground[index] - reds[index]
            total += tint
            points += 1
            sum.x += across * tint
            sum.y += down * tint
        }
        guard total > 0 else { return Halo(strength: 0, offset: .zero) }
        return Halo(strength: total / points, offset: CGPoint(x: sum.x / total, y: sum.y / total))
    }

    private static func centre(of bytes: [UInt8], width: Int, scale: CGFloat) -> CGPoint? {
        var count: CGFloat = 0
        var sum = CGPoint.zero
        for index in stride(from: 0, to: bytes.count, by: 4) where isAccent(bytes, at: index) {
            count += 1
            sum.x += CGFloat(index / 4 % width)
            sum.y += CGFloat(index / 4 / width)
        }
        guard count > 500 else { return nil }
        return CGPoint(x: (sum.x / count + 0.5) / scale, y: (sum.y / count + 0.5) / scale)
    }

    private static func isAccent(_ bytes: [UInt8], at index: Int) -> Bool {
        abs(Int(bytes[index]) - 0x2F) <= 12
            && abs(Int(bytes[index + 1]) - 0x80) <= 12
            && abs(Int(bytes[index + 2]) - 0xFF) <= 12
    }
}
