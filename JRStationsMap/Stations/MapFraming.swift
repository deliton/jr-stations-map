import MapKit

extension Coordinate {
    init(_ point: CLLocationCoordinate2D) {
        self.init(latitude: point.latitude, longitude: point.longitude)
    }

    var point: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

enum MapFraming {
    static let closest: Double = 0.05
    static let margin: Double = 2.6
    static let metersPerDegree: Double = 111_320

    static func region(around center: Coordinate, showing other: Coordinate, accuracy: Double) -> MKCoordinateRegion {
        let circle = accuracy / metersPerDegree
        let latitude = abs(center.latitude - other.latitude) + circle
        let longitude = abs(center.longitude - other.longitude) + circle
        return MKCoordinateRegion(
            center: center.point,
            span: MKCoordinateSpan(
                latitudeDelta: max(closest, latitude * margin),
                longitudeDelta: max(closest, longitude * margin)
            )
        )
    }
}
