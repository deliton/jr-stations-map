import Foundation

struct Coordinate: Hashable, Sendable {
    let latitude: Double
    let longitude: Double

    func reach(ofDegrees span: Double) -> Double {
        meters(to: Coordinate(latitude: latitude, longitude: longitude + span))
    }

    func meters(to other: Coordinate) -> Double {
        let radius = 6_371_000.0
        let lat1 = latitude * .pi / 180
        let lat2 = other.latitude * .pi / 180
        let dLat = lat2 - lat1
        let dLon = (other.longitude - longitude) * .pi / 180
        let haversine = sin(dLat / 2) * sin(dLat / 2) + cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2)
        return 2 * radius * atan2(haversine.squareRoot(), (1 - haversine).squareRoot())
    }
}
