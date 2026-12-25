import CoreLocation

struct UserFix: Equatable, Sendable {
    static let exactMeters: Double = 500
    static let freshSeconds: TimeInterval = 300
    static let stepMeters: Double = 10

    let coordinate: Coordinate
    let accuracyMeters: Double

    init(coordinate: Coordinate, accuracyMeters: Double) {
        self.coordinate = coordinate
        self.accuracyMeters = accuracyMeters
    }

    init?(_ location: CLLocation, now: Date = .now) {
        let age = now.timeIntervalSince(location.timestamp)
        guard location.horizontalAccuracy >= 0, age <= Self.freshSeconds else { return nil }
        self.init(
            coordinate: Coordinate(location.coordinate),
            accuracyMeters: location.horizontalAccuracy
        )
    }

    var isExact: Bool {
        accuracyMeters <= Self.exactMeters
    }

    var spot: Coordinate? { isExact ? coordinate : nil }

    func changes(_ previous: UserFix?) -> Bool {
        guard let previous else { return true }
        return coordinate.meters(to: previous.coordinate) >= Self.stepMeters
            || accuracyMeters <= previous.accuracyMeters / 2
            || isExact != previous.isExact
    }
}
