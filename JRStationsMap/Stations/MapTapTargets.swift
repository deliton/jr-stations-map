import CoreGraphics

enum MapTapTarget: Hashable {
    case station(String)
    case place(String)
}

struct MapTapSpot {
    let id: String
    let point: CGPoint

    func distance(to tap: CGPoint) -> CGFloat {
        hypot(point.x - tap.x, point.y - tap.y)
    }
}

struct MapTapTargets {
    static let reach: CGFloat = Size.hit / 2

    let stations: [MapTapSpot]
    let pins: [MapTapSpot]

    func target(at tap: CGPoint) -> MapTapTarget? {
        let nearest = stations.min { $0.distance(to: tap) < $1.distance(to: tap) }
        if let nearest, nearest.distance(to: tap) <= MapPinLayout.dotReach {
            return .station(nearest.id)
        }
        if let pin = pins.first(where: { MapPinLayout.box(at: $0.point).contains(tap) }) {
            return .place(pin.id)
        }
        guard let nearest, nearest.distance(to: tap) <= Self.reach else { return nil }
        return .station(nearest.id)
    }
}
