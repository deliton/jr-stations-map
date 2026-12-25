import Foundation

struct StationTrip: Equatable {
    static let longestWalk = 60
    static let detour = 1.2
    static let metersPerMinute: Double = 80

    let distance: TravelDistance
    let walkMinutes: Int?
}

extension StationTrip {
    init?(from fix: UserFix?, to station: Coordinate) {
        guard let fix, let distance = TravelDistance.from(fix, to: station) else { return nil }
        let minutes = Self.minutes(for: fix.coordinate.meters(to: station))
        self.init(distance: distance, walkMinutes: fix.isExact && minutes <= Self.longestWalk ? minutes : nil)
    }

    static func minutes(for meters: Double) -> Int {
        max(1, Int((meters * detour / metersPerMinute).rounded(.up)))
    }
}
