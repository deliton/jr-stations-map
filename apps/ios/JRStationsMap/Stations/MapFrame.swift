import CoreGraphics
import Foundation

struct MapFrame: Equatable {
    static let ruler: CGFloat = 100
    static let world = 1_000_000.0

    let toWorld: CGAffineTransform
    let toScreen: CGAffineTransform

    init?(around middle: CGPoint, place: (CGPoint) -> Coordinate?) {
        let marks = [
            middle, CGPoint(x: middle.x + Self.ruler, y: middle.y), CGPoint(x: middle.x, y: middle.y + Self.ruler),
        ]
        let corners = marks.compactMap(place).map(Self.spot)
        guard corners.count == 3 else { return nil }
        let turn = CGAffineTransform(
            a: (corners[1].x - corners[0].x) / Self.ruler, b: (corners[1].y - corners[0].y) / Self.ruler,
            c: (corners[2].x - corners[0].x) / Self.ruler, d: (corners[2].y - corners[0].y) / Self.ruler,
            tx: corners[0].x, ty: corners[0].y
        )
        guard abs(turn.a * turn.d - turn.b * turn.c) > 0 else { return nil }
        toWorld = CGAffineTransform(translationX: -middle.x, y: -middle.y).concatenating(turn)
        toScreen = toWorld.inverted()
    }

    var scale: Double {
        Self.world / Double(hypot(toWorld.a, toWorld.b))
    }

    static func spot(_ place: Coordinate) -> CGPoint {
        let position = StationDensity.position(place) * world
        return CGPoint(x: position.x, y: position.y)
    }

    static func place(_ spot: CGPoint) -> Coordinate {
        let latitude = atan(sinh((0.5 - Double(spot.y) / world) * 2 * .pi)) * 180 / .pi
        return Coordinate(latitude: latitude, longitude: (Double(spot.x) / world - 0.5) * 360)
    }

    func point(_ place: Coordinate) -> CGPoint {
        Self.spot(place).applying(toScreen)
    }

    func drift(to other: MapFrame) -> CGAffineTransform {
        toWorld.concatenating(other.toScreen)
    }
}
