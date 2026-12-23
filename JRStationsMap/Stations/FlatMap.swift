import CoreGraphics
import MapKit
import SwiftUI

struct SettledCamera {
    let region: MKCoordinateRegion
    let rect: MKMapRect
    let heading: Double
}

extension SettledCamera {
    init(_ context: MapCameraUpdateContext) {
        self.init(region: context.region, rect: context.rect, heading: context.camera.heading)
    }
}

struct FlatMap {
    let centre: MKMapPoint
    let scale: Double
    let heading: Double

    init?(_ camera: SettledCamera, size: CGSize) {
        guard size.width > 0, camera.rect.width > 0 else { return nil }
        centre = MKMapPoint(x: camera.rect.midX, y: camera.rect.midY)
        heading = camera.heading * .pi / 180
        scale = (size.width * abs(cos(heading)) + size.height * abs(sin(heading))) / camera.rect.width
    }

    func place(_ coordinate: Coordinate) -> CGPoint {
        let point = MKMapPoint(coordinate.point)
        let east = (point.x - centre.x) * scale
        let south = (point.y - centre.y) * scale
        return CGPoint(
            x: east * cos(heading) + south * sin(heading),
            y: south * cos(heading) - east * sin(heading)
        )
    }
}
