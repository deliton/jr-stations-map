import XCTest

enum MapStations {
    static let prefix = "map.station."

    @MainActor
    static func other(in app: XCUIApplication) throws -> String {
        let floor = AppLaunch.element(in: app, "map.sheet").frame.minY - 60
        let ceiling = app.staticTexts["map.status"].frame.maxY + 20
        let stations = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix))
            .allElementsBoundByIndex
        let frames = stations.map(\.frame)
        let found = zip(stations, frames).first { station, frame in
            let centre = CGPoint(x: frame.midX, y: frame.midY)
            return frame.minY > ceiling && frame.maxY < floor && frames.filter { $0.contains(centre) }.count == 1
                && station.isHittable && !station.isSelected
        }?.0
        return try XCTUnwrap(found).identifier
    }
}
