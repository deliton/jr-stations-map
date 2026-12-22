import Foundation

extension TravelDistance {
    static let userLimit: Double = 3_000_000

    static func from(_ fix: UserFix?, to target: Coordinate?) -> TravelDistance? {
        guard let fix, let target else { return nil }
        let meters = fix.coordinate.meters(to: target)
        guard meters <= userLimit, fix.isExact || meters > fix.accuracyMeters else { return nil }
        return away(meters)
    }

    static func away(_ meters: Double) -> TravelDistance {
        let tens = (meters / 10).rounded() * 10
        if tens < 1000 {
            return .meters(tens)
        }
        let kilometers = meters / 1000
        return .roughKilometers(kilometers < 9.95 ? (kilometers * 10).rounded() / 10 : kilometers.rounded())
    }
}
