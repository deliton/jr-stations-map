import CoreGraphics
import Foundation

struct MapScale: Hashable {
    static let metersPerDegree: Double = 111_320

    let origin: Coordinate
    let metersPerPoint: Double

    var degreesPerPoint: (latitude: Double, longitude: Double) {
        let latitude = metersPerPoint / Self.metersPerDegree
        return (latitude, latitude / cos(origin.latitude * .pi / 180))
    }

    func offset(of coordinate: Coordinate) -> CGSize {
        let step = degreesPerPoint
        return CGSize(
            width: (coordinate.longitude - origin.longitude) / step.longitude,
            height: (origin.latitude - coordinate.latitude) / step.latitude
        )
    }

    func coordinate(at offset: CGSize) -> Coordinate {
        let step = degreesPerPoint
        return Coordinate(
            latitude: origin.latitude - offset.height * step.latitude,
            longitude: origin.longitude + offset.width * step.longitude
        )
    }
}
